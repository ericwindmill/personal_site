import 'package:markdown/markdown.dart';
import 'package:syntax_highlight_lite/syntax_highlight_lite.dart';

/// Fenced code blocks, with Dart highlighted. Other languages render as plain code.
class HighlightedCodeSyntax extends FencedCodeBlockSyntax {
  const HighlightedCodeSyntax();

  @override
  Node parse(BlockParser parser) {
    // The text comes back already escaped, since `markdownToHtml` turns on `encodeHtml`.
    final block = super.parse(parser) as Element;
    final code = block.children!.single as Element;
    final escaped = code.textContent.trimRight();
    final html = code.attributes['class'] == 'language-dart' ? highlightDart(unescapeHtml(escaped)) : escaped;
    code.children!
      ..clear()
      // Jaspr indents raw HTML line by line, which would show up inside <pre>.
      ..add(Text(html.replaceAll('\n', '&#10;')));
    return block;
  }
}

String unescapeHtml(String text) =>
    text.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&amp;', '&');

late final Highlighter _dart;

/// Loads the grammar. Call once before parsing posts.
Future<void> initializeHighlighting() async {
  await Highlighter.initialize(['dart']);
  _dart = Highlighter(language: 'dart', theme: await HighlighterTheme.loadLightTheme());
}

/// Returns [source] as HTML, with `tok-*` spans around the parts that get a color.
String highlightDart(String source) {
  final html = StringBuffer();
  void write(TextSpan span) {
    if (span.text case final text?) {
      final kind = _tokenKind(span.scopes);
      html.write(kind == null ? escapeHtml(text) : '<span class="tok-$kind">${escapeHtml(text)}</span>');
    }
    span.children.forEach(write);
  }

  write(_dart.highlight(source));
  return html.toString();
}

String? _tokenKind(List<String> scopes) {
  bool has(String prefix) => scopes.any((scope) => scope.startsWith(prefix));
  if (has('comment')) return 'comment';
  if (has('string')) return 'string';
  if (has('keyword') || has('storage') || has('support.class') || has('entity.name')) return 'name';
  return null;
}

String escapeHtml(String text) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
