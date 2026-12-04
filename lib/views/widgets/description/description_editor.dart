import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:livemd_flutter/livemd_flutter.dart';

import '../../../domain/markdown_description.dart';
import 'description_reader.dart';

enum DescriptionMode { source, live, reading }

/// One canonical Markdown document and undo stack across all three modes.
/// The source TextField is an adapter; it never serializes a rendered document.
class DescriptionEditor extends StatefulWidget {
  const DescriptionEditor({
    required this.initialValue,
    required this.onChanged,
    this.initialMode = DescriptionMode.live,
    this.enabled = true,
    super.key,
  });

  final String? initialValue;
  final ValueChanged<String?> onChanged;
  final DescriptionMode initialMode;
  final bool enabled;

  @override
  State<DescriptionEditor> createState() => _DescriptionEditorState();
}

class _DescriptionEditorState extends State<DescriptionEditor> {
  final _field = GlobalKey<FormFieldState<String>>();
  final _sourceFocus = FocusNode();
  final _sourceScroll = ScrollController();
  final _liveScroll = ScrollController();
  late final LiveMarkdownController _document;
  late final TextEditingController _source;
  late DescriptionMode _mode;
  late bool _present;
  bool _syncing = false;
  TextDirection? _direction;
  late String _lastText;
  String? _validation;
  int _bytes = 0;

  String? get _value => _present ? _document.text : null;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _present = widget.initialValue != null;
    _lastText = widget.initialValue ?? '';
    _document = LiveMarkdownController(text: _lastText);
    _source = TextEditingController.fromValue(_document.value);
    _bytes = MarkdownDescription.byteLength(_value);
    _validation = MarkdownDescription.validate(_value);
    _document.addListener(_documentChanged);
    _source.addListener(_sourceChanged);
  }

  void _sourceChanged() {
    if (_syncing || _mode != DescriptionMode.source) return;
    _document.setValue(_source.value);
  }

  void _documentChanged() {
    if (_source.value != _document.value) {
      _syncing = true;
      _source.value = _document.value;
      _syncing = false;
    }
    if (_lastText != _document.text) {
      _lastText = _document.text;
      _present = true;
      _notifyChange();
    } else {
      // Selection/history changes also update toolbar availability.
      setState(() {});
    }
  }

  void _notifyChange() {
    _bytes = MarkdownDescription.byteLength(_value);
    _validation = MarkdownDescription.validate(_value);
    _field.currentState?.didChange(_value);
    widget.onChanged(_value);
    setState(() {});
  }

  void _switchMode(DescriptionMode mode) {
    // Commit composition and retain the same source offsets/history.
    _document.setValue(
      _document.value.copyWith(composing: TextRange.empty),
      addToHistory: false,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _mode = mode);
  }

  void _wrap(String prefix, [String? suffix]) {
    if (!widget.enabled || _mode == DescriptionMode.reading) return;
    final selection = _document.selection;
    final selected = selection.textInside(_document.text);
    final ending = suffix ?? prefix;
    _document.replaceRange(
      selection.start,
      selection.end,
      '$prefix$selected$ending',
      selection: TextSelection(
        baseOffset: selection.start + prefix.length,
        extentOffset: selection.start + prefix.length + selected.length,
      ),
    );
    if (_mode == DescriptionMode.source) _sourceFocus.requestFocus();
  }

  void _prefix(String prefix) {
    if (!widget.enabled || _mode == DescriptionMode.reading) return;
    final selection = _document.selection;
    final start = _document.text.lastIndexOf(
      '\n',
      (selection.start - 1).clamp(0, _document.text.length),
    );
    final offset = selection.start == 0 ? 0 : start + 1;
    _document.replaceRange(
      offset,
      offset,
      prefix,
      selection: TextSelection(
        baseOffset: selection.baseOffset + prefix.length,
        extentOffset: selection.extentOffset + prefix.length,
      ),
    );
  }

  @override
  void dispose() {
    _document.removeListener(_documentChanged);
    _source.removeListener(_sourceChanged);
    _document.dispose();
    _source.dispose();
    _sourceFocus.dispose();
    _sourceScroll.dispose();
    _liveScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final editing = widget.enabled && _mode != DescriptionMode.reading;
    final direction = _direction ?? descriptionDirection(_document.text);
    return FormField<String>(
      key: _field,
      initialValue: widget.initialValue,
      validator: (_) => _validation,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Description',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final (mode, label) in const [
                (DescriptionMode.source, 'Source'),
                (DescriptionMode.live, 'Live Preview'),
                (DescriptionMode.reading, 'Reading'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _mode == mode,
                  showCheckmark: false,
                  onSelected: widget.enabled ? (_) => _switchMode(mode) : null,
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_mode != DescriptionMode.reading)
            Focus(
              canRequestFocus: false,

              child: Wrap(
                spacing: 0,
                children: [
                  _FormatButton(
                    label: 'Undo (Ctrl/Cmd+Z)',
                    icon: Icons.undo,
                    onPressed: editing && _document.canUndo
                        ? _document.undo
                        : null,
                  ),
                  _FormatButton(
                    label: 'Redo (Ctrl/Cmd+Shift+Z)',
                    icon: Icons.redo,
                    onPressed: editing && _document.canRedo
                        ? _document.redo
                        : null,
                  ),
                  _FormatButton(
                    label: 'Heading (Ctrl/Cmd+Alt+1)',
                    icon: Icons.title,
                    onPressed: editing ? () => _prefix('# ') : null,
                  ),
                  _FormatButton(
                    label: 'Bold (Ctrl/Cmd+B)',
                    icon: Icons.format_bold,
                    onPressed: editing ? () => _wrap('**') : null,
                  ),
                  _FormatButton(
                    label: 'Italic (Ctrl/Cmd+I)',
                    icon: Icons.format_italic,
                    onPressed: editing ? () => _wrap('*') : null,
                  ),
                  _FormatButton(
                    label: 'Bullet list',
                    icon: Icons.format_list_bulleted,
                    onPressed: editing ? () => _prefix('- ') : null,
                  ),
                  _FormatButton(
                    label: 'Numbered list',
                    icon: Icons.format_list_numbered,
                    onPressed: editing ? () => _prefix('1. ') : null,
                  ),
                  _FormatButton(
                    label: 'Blockquote',
                    icon: Icons.format_quote,
                    onPressed: editing ? () => _prefix('> ') : null,
                  ),
                  _FormatButton(
                    label: 'Link (Ctrl/Cmd+K)',
                    icon: Icons.link,
                    onPressed: editing
                        ? () => _wrap('[', '](https://example.com)')
                        : null,
                  ),
                  _FormatButton(
                    label: 'Inline code (Ctrl/Cmd+E)',
                    icon: Icons.code,
                    onPressed: editing ? () => _wrap('`') : null,
                  ),
                  _FormatButton(
                    label: 'Code block',
                    icon: Icons.data_object,
                    onPressed: editing
                        ? () => _wrap('\n```\n', '\n```\n')
                        : null,
                  ),
                  _FormatButton(
                    label: 'Horizontal rule',
                    icon: Icons.horizontal_rule,
                    onPressed: editing ? () => _wrap('\n\n---\n\n', '') : null,
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  _mode == DescriptionMode.live
                      ? 'Edit formatted text. Move the caret into formatting to reveal its source.'
                      : _mode == DescriptionMode.source
                      ? 'Raw CommonMark · no HTML'
                      : 'Reading · changes are disabled',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              PopupMenuButton<int>(
                tooltip: 'Text direction',
                icon: Icon(
                  direction == TextDirection.rtl
                      ? Icons.format_textdirection_r_to_l
                      : Icons.format_textdirection_l_to_r,
                ),
                onSelected: (value) => setState(
                  () => _direction = switch (value) {
                    1 => TextDirection.rtl,
                    2 => TextDirection.ltr,
                    _ => null,
                  },
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 0, child: Text('Automatic direction')),
                  PopupMenuItem(value: 1, child: Text('Right to left · فارسی')),
                  PopupMenuItem(value: 2, child: Text('Left to right')),
                ],
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _validation == null
                    ? scheme.outlineVariant
                    : scheme.error,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 300,
              child: Actions(
                actions: {
                  UndoTextIntent: CallbackAction<UndoTextIntent>(
                    onInvoke: (_) {
                      if (editing) _document.undo();
                      return null;
                    },
                  ),
                  RedoTextIntent: CallbackAction<RedoTextIntent>(
                    onInvoke: (_) {
                      if (editing) _document.redo();
                      return null;
                    },
                  ),
                },
                child: CallbackShortcuts(
                  bindings: {
                    for (final meta in [false, true]) ...{
                      SingleActivator(
                        LogicalKeyboardKey.keyB,
                        control: !meta,
                        meta: meta,
                      ): () =>
                          _wrap('**'),
                      SingleActivator(
                        LogicalKeyboardKey.keyI,
                        control: !meta,
                        meta: meta,
                      ): () =>
                          _wrap('*'),
                      SingleActivator(
                        LogicalKeyboardKey.keyK,
                        control: !meta,
                        meta: meta,
                      ): () =>
                          _wrap('[', '](https://example.com)'),
                      SingleActivator(
                        LogicalKeyboardKey.keyE,
                        control: !meta,
                        meta: meta,
                      ): () =>
                          _wrap('`'),
                      SingleActivator(
                        LogicalKeyboardKey.digit1,
                        alt: true,
                        control: !meta,
                        meta: meta,
                      ): () =>
                          _prefix('# '),
                    },
                  },
                  child: Directionality(
                    textDirection: direction,
                    child: _mode == DescriptionMode.reading
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: DescriptionReader(
                              value: _value,
                              direction: direction,
                            ),
                          )
                        : _mode == DescriptionMode.source
                        ? TextField(
                            key: const Key('description-source'),
                            controller: _source,
                            focusNode: _sourceFocus,
                            scrollController: _sourceScroll,
                            enabled: widget.enabled,
                            expands: true,
                            minLines: null,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            textAlignVertical: TextAlignVertical.top,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              color: scheme.onSurface,
                              fontSize: 14,
                            ),
                            autocorrect: false,
                            enableSuggestions: false,
                            smartDashesType: SmartDashesType.disabled,
                            smartQuotesType: SmartQuotesType.disabled,
                            decoration: const InputDecoration(
                              hintText: 'Write a Markdown description…',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              filled: false,
                            ),
                          )
                        : ExcludeFocus(
                            excluding: !widget.enabled,
                            child: IgnorePointer(
                              ignoring: !widget.enabled,
                              child: LiveMarkdownEditor(
                                controller: _document,
                                scrollController: _liveScroll,
                                imageResolver: safeDescriptionImage,
                                onLinkTap: (destination, _) =>
                                    openDescriptionLink(context, destination),
                                padding: const EdgeInsets.all(16),
                                theme: LiveMarkdownThemeData(
                                  bodyStyle: TextStyle(
                                    fontFamily: 'PlannerSans',
                                    fontSize: 15,
                                    height: 1.5,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          if (_validation != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_validation!, style: TextStyle(color: scheme.error)),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$_bytes / 65,535 UTF-8 bytes',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              TextButton(
                onPressed: !editing
                    ? null
                    : () {
                        if (_present) _document.setText('');
                        _present = !_present;
                        _notifyChange();
                      },
                child: Text(
                  _present ? 'Remove description' : 'Add description',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormatButton extends StatelessWidget {
  const _FormatButton({
    required this.label,
    required this.icon,
    this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    visualDensity: VisualDensity.compact,
  );
}
