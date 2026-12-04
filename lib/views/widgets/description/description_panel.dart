import 'package:flutter/material.dart';

import '../../../domain/markdown_description.dart';
import '../api_feedback.dart';
import 'description_editor.dart';

/// Detail-page editor. Failed saves retain the document and its editing history.
class DescriptionPanel extends StatefulWidget {
  const DescriptionPanel({
    required this.value,
    required this.onSave,
    super.key,
  });
  final String? value;
  final Future<void> Function(String?) onSave;

  @override
  State<DescriptionPanel> createState() => _DescriptionPanelState();
}

class _DescriptionPanelState extends State<DescriptionPanel> {
  late String? _draft = widget.value;
  late String? _saved = widget.value;
  bool _saving = false;
  String? _error;
  int _revision = 0;

  @override
  void didUpdateWidget(DescriptionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && _draft == _saved && !_saving) {
      _draft = _saved = widget.value;
      _revision++;
    }
  }

  Future<void> _save() async {
    final error = MarkdownDescription.validate(_draft);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_draft);
      if (mounted) setState(() => _saved = _draft);
    } catch (error) {
      if (mounted) setState(() => _error = planningError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DescriptionEditor(
          key: ValueKey(_revision),
          initialValue: _saved,
          initialMode: DescriptionMode.reading,
          enabled: !_saving,
          onChanged: (value) => setState(() => _draft = value),
        ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_draft != _saved || _saving)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save description'),
            ),
          ),
      ],
    ),
  );
}
