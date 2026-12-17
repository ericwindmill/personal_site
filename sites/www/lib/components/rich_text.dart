import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

final _inline = RegExp(r'\[([^\]]+)\]\(([^)]+)\)|`([^`]+)`|\*([^*]+)\*');

/// Renders a string with minimal inline markup:
/// `[label](url)` → link, `` `code` `` → code, `*text*` → emphasis.
List<Component> rich(String source) {
  final out = <Component>[];
  var last = 0;
  for (final m in _inline.allMatches(source)) {
    if (m.start > last) out.add(.text(source.substring(last, m.start)));
    if (m.group(1) case final label?) {
      out.add(a(href: m.group(2)!, [.text(label)]));
    } else if (m.group(3) case final snippet?) {
      out.add(code([.text(snippet)]));
    } else if (m.group(4) case final text?) {
      out.add(em([.text(text)]));
    }
    last = m.end;
  }
  if (last < source.length) out.add(.text(source.substring(last)));
  return out;
}
