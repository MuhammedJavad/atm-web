import 'dart:convert';

import 'package:markdown/markdown.dart' as md;

/// CommonMark validation shared by commands and editing surfaces.
abstract final class MarkdownDescription {
  static const maxBytes = 65535;

  static int byteLength(String? value) => utf8.encode(value ?? '').length;

  static String? validate(String? value) {
    if (value == null) return null;
    final bytes = byteLength(value);
    if (bytes > maxBytes) {
      return 'Description is $bytes bytes. Remove ${bytes - maxBytes} bytes to fit the 65,535-byte limit.';
    }
    if (RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]').hasMatch(value)) {
      return 'Remove control characters from the description.';
    }
    var hasHtml = false;
    final document = md.Document(
      extensionSet: md.ExtensionSet.commonMark,
      encodeHtml: false,
      blockSyntaxes: [_RejectHtmlBlock(() => hasHtml = true)],
      inlineSyntaxes: [_RejectInlineHtml(() => hasHtml = true)],
    );
    final nodes = document.parse(value);
    if (hasHtml) {
      return 'Raw HTML is not allowed. Put HTML examples inside inline code or a fenced code block.';
    }
    if (!_safeNodes(nodes)) {
      return 'Use http, https, mailto, or relative links and images. Protocol-relative URLs, backslashes, and encoded unsafe schemes are not allowed.';
    }
    return null;
  }

  static bool _safeNodes(Iterable<md.Node> nodes) {
    for (final node in nodes.whereType<md.Element>()) {
      final url = node.attributes[node.tag == 'img' ? 'src' : 'href'];
      if (url != null && !isSafeUrl(url)) return false;
      if (!_safeNodes(node.children ?? const [])) return false;
    }
    return true;
  }

  /// Check decoded destinations as well as their written representation.
  /// Call this again at every link-opening and image-loading boundary.
  static bool isSafeUrl(String destination) {
    var value = md.Document(
      encodeHtml: false,
      withDefaultInlineSyntaxes: false,
      inlineSyntaxes: [md.DecodeHtmlSyntax()],
    ).parseInline(destination).map((node) => node.textContent).join();
    try {
      for (var i = 0; i <= destination.length; i++) {
        final decoded = Uri.decodeComponent(value);
        if (decoded == value) break;
        value = decoded;
      }
      value = value.replaceAll(
        RegExp(
          r'[\s\x00-\x20\x7f-\x9f\u00a0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000]',
        ),
        '',
      );
      if (value.startsWith('//') || value.contains(r'\')) return false;
      final uri = Uri.tryParse(value);
      return uri != null &&
          const {
            '',
            'http',
            'https',
            'mailto',
          }.contains(uri.scheme.toLowerCase());
    } on FormatException {
      return false;
    }
  }
}

class _RejectHtmlBlock extends md.HtmlBlockSyntax {
  const _RejectHtmlBlock(this.onHtml);
  final void Function() onHtml;

  @override
  md.Node parse(md.BlockParser parser) {
    onHtml();
    return super.parse(parser);
  }
}

class _RejectInlineHtml extends md.InlineHtmlSyntax {
  _RejectInlineHtml(this.onHtml);
  final void Function() onHtml;

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    onHtml();
    return super.onMatch(parser, match);
  }
}
