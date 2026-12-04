import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/markdown_description.dart';
import '../feedback.dart';

TextDirection descriptionDirection(String value) {
  // First strong letter determines the paragraph's base direction. Numbers,
  // punctuation and Markdown markers should not force Persian text to LTR.
  for (final rune in value.runes) {
    if ((rune >= 0x590 && rune <= 0x8ff) ||
        (rune >= 0xfb1d && rune <= 0xfdff) ||
        (rune >= 0xfe70 && rune <= 0xfefc)) {
      return TextDirection.rtl;
    }
    if (RegExp(r'[A-Za-z\u00c0-\u02af]').hasMatch(String.fromCharCode(rune))) {
      return TextDirection.ltr;
    }
  }
  return TextDirection.ltr;
}

Future<void> openDescriptionLink(
  BuildContext context,
  String destination,
) async {
  if (!MarkdownDescription.isSafeUrl(destination)) {
    showMessage(context, 'This link is blocked because its URL is unsafe.');
    return;
  }
  try {
    final opened = await launchUrl(
      Uri.base.resolve(destination),
      mode: LaunchMode.platformDefault,
      webOnlyWindowName: '_blank',
    );
    if (!opened && context.mounted) {
      showMessage(context, 'Could not open this link.');
    }
  } on Exception {
    if (context.mounted) showMessage(context, 'Could not open this link.');
  }
}

// A harmless image for rejected destinations in the editable projection.
final _emptyImage = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  ),
);

ImageProvider safeDescriptionImage(String destination) {
  if (!MarkdownDescription.isSafeUrl(destination)) return _emptyImage;
  final uri = Uri.base.resolve(destination);
  if (uri.scheme != 'http' && uri.scheme != 'https') return _emptyImage;
  return NetworkImage(uri.toString());
}

class DescriptionReader extends StatelessWidget {
  const DescriptionReader({required this.value, this.direction, super.key});
  final String? value;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) {
    final text = value ?? '';
    if (text.isEmpty) {
      return Text(
        'No description.',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return Directionality(
      textDirection: direction ?? descriptionDirection(text),
      child: MarkdownBody(
        data: text,
        selectable: true,
        extensionSet: md.ExtensionSet.commonMark,
        // Flutter Markdown does not interpret raw HTML. Never use an HTML view.
        onTapLink: (_, href, _) {
          if (href != null) openDescriptionLink(context, href);
        },
        imageBuilder: (uri, title, alt) {
          if (!MarkdownDescription.isSafeUrl(uri.toString()) ||
              !const {
                'http',
                'https',
              }.contains(Uri.base.resolveUri(uri).scheme)) {
            return Text(alt ?? 'Blocked image');
          }
          return Image(
            image: safeDescriptionImage(uri.toString()),
            semanticLabel: alt,
            errorBuilder: (_, _, _) => Text(alt ?? 'Image unavailable'),
          );
        },
        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
          code: TextStyle(
            fontFamily: 'monospace',
            color: Theme.of(context).colorScheme.onSurface,
            backgroundColor: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest,
          ),
        ),
      ),
    );
  }
}
