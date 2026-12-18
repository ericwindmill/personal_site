import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../constants/theme.dart';
import '../data/cv.dart' show Highlight;
import 'rich_text.dart';

/// A single line item in a CV section: a title, a subtitle, dates, and
/// optional grouped highlights.
class Entry extends StatelessComponent {
  const Entry({
    required this.title,
    required this.subtitle,
    this.dates,
    this.titleUrl,
    this.subtitleUrl,
    this.note,
    this.highlights = const [],
    super.key,
  });

  final String title;
  final String? titleUrl;
  final String subtitle;
  final String? subtitleUrl;
  final String? dates;
  final String? note;
  final List<Highlight> highlights;

  @override
  Component build(BuildContext context) {
    return li(classes: 'entry', [
      div(classes: 'entry-head', [
        div([
          h3([
            if (titleUrl case final url?) a(href: url, [.text(title)]) else .text(title),
          ]),
          p(classes: 'entry-sub', [
            if (subtitleUrl case final url?) a(href: url, [.text(subtitle)]) else ...rich(subtitle),
            if (note case final note?) span(classes: 'entry-note', [.text(' · $note')]),
          ]),
        ]),
        if (dates case final dates?) span(classes: 'entry-dates', [.text(dates)]),
      ]),
      for (final h in highlights)
        div(classes: 'highlight', [
          h4([.text(h.heading)]),
          ul([for (final b in h.bullets) li(rich(b))]),
        ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.entry', [
      css('&').styles(padding: .symmetric(vertical: (unit * 0.6).px)),
      css('.entry-head').styles(
        display: .flex,
        justifyContent: .spaceBetween,
        alignItems: .baseline,
        gap: Gap.all((unit * 1.6).px),
      ),
      css('h3').styles(fontSize: 1.rem, fontWeight: .w500),
      css('.entry-sub').styles(color: colorMuted),
      css('.entry-note').styles(fontSize: 0.9.rem),
      css('.entry-dates').styles(
        color: colorMuted,
        fontSize: 0.9.rem,
        whiteSpace: .noWrap,
        raw: {'font-variant-numeric': 'tabular-nums'},
      ),
      css('.highlight', [
        css('&').styles(margin: .only(top: (unit * 1.4).px)),
        css('h4').styles(
          margin: .only(bottom: (unit * 0.4).px),
          fontSize: 0.95.rem,
          fontWeight: .w500,
        ),
        css('ul').styles(
          margin: .zero,
          padding: .only(left: (unit * 2).px),
          fontSize: 0.95.rem,
        ),
        css('li').styles(margin: .only(bottom: (unit * 0.4).px)),
      ]),
    ]),
    css('code').styles(
      padding: .symmetric(horizontal: 0.25.em),
      radius: .circular(3.px),
      backgroundColor: const Color('#f1f3f4'),
      fontFamily: const FontFamily.list([FontFamily('Google Sans Mono'), FontFamilies.monospace]),
      fontSize: 0.9.em,
    ),
  ];
}
