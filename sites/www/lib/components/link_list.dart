import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/links.dart';
import '../content/writing_item.dart';
import '../theme.dart';
import 'perfect_albums_link.dart';

/// Ruled rows with a large link on the left and a short note on the right.
class LinkList extends StatelessComponent {
  const LinkList(this.rows, {super.key});

  LinkList.writing(Iterable<WritingItem> items, {super.key})
    : rows = [
        for (final item in items)
          (title: item.title, url: item.url, note: '${item.label}, ${item.year}', isBook: item.kind == .book),
      ];

  final List<({String title, String url, String note, bool isBook})> rows;

  @override
  Component build(BuildContext context) {
    return ul(classes: 'link-list', [
      for (final row in rows)
        li(key: ValueKey(row.url), [
          if (row.url == perfectAlbumsUrl)
            const PerfectAlbumsLink()
          else
            a(href: row.url, [
              if (row.isBook) em([.text(row.title)]) else .text(row.title),
            ]),
          span([.text(row.note)]),
        ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.link-list', [
      css('&').styles(raw: {'padding': '0', 'list-style': 'none', 'border-bottom': '1px solid $navy'}),
      css('li').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0, 1fr) 15em',
          'align-items': 'baseline',
          'gap': '2px 32px',
          'padding': '18px 0',
          'border-top': '1px solid $navy',
        },
      ),
      css('a').styles(
        raw: {
          'justify-self': 'start',
          'font-size': 'clamp(23px, 2.5vw, 32px)',
          'line-height': '1.25',
          'text-decoration': 'none',
        },
      ),
      css('a:hover').styles(raw: {'text-decoration': 'underline'}),
      css('span').styles(raw: {'font': '17px/1.6 $sans'}),
      css.media(narrow, [
        css('li').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)'}),
      ]),
    ]),
  ];
}
