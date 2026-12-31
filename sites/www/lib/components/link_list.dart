import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/links.dart';
import '../content/writing_item.dart';
import '../theme.dart';
import 'perfect_albums_link.dart';

const _titleSize = 'clamp(23px, 2.5vw, 32px)';

/// A pushpin leaning up and to the left. Its needle ends in the bottom right corner.
const _pin =
    '<svg class="pin" viewBox="-46 -46 46 46" role="img" aria-label="Pinned"><g transform="rotate(-45)">'
    '<path d="M-1.7-20V-5L0 0L1.7-5V-20z" fill="#7C86AE"/>'
    '<path d="M-15-22C-15-29-8-29-7.5-34H7.5C8-29 15-29 15-22C15-16.5-15-16.5-15-22z" fill="#F2683C"/>'
    '<path d="M3-34H7.5C8-29 15-29 15-22C15-19 9-17.9 3-17.8C6-23 3-28 3-34z" fill="#C94A25"/>'
    '<path d="M-7.5-33L-6.5-49H6.5L7.5-33C7.5-30.5-7.5-30.5-7.5-33z" fill="#F2683C"/>'
    '<path d="M2.5-49H6.5L7.5-33C7.5-31.8 5-31.2 2.5-31.1z" fill="#C94A25"/>'
    '<path d="M-10-53V-49.5C-10-45.5 10-45.5 10-49.5V-53z" fill="#C94A25"/>'
    '<ellipse cy="-53" rx="10" ry="3.2" fill="$orange"/></g></svg>';

/// Ruled rows with a large link on the left and a short note on the right.
///
/// Pinned rows get a pushpin stuck in the first letter, and a thick rule between them and the rest.
class LinkList extends StatelessComponent {
  const LinkList(this.rows, {super.key});

  LinkList.writing(Iterable<WritingItem> items, {super.key})
    : rows = [
        for (final item in items)
          (
            title: item.title,
            url: item.url,
            note: item.note,
            isBook: item.kind == .book,
            pinned: item.pinned,
          ),
      ];

  final List<({String title, String url, String note, bool isBook, bool pinned})> rows;

  @override
  Component build(BuildContext context) {
    return ul(classes: 'link-list', [
      for (final row in rows)
        li(key: ValueKey(row.url), classes: row.pinned ? 'pinned' : null, [
          if (row.pinned) const RawText(_pin),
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
          'font-size': _titleSize,
          'line-height': '1.25',
          'text-decoration': 'none',
        },
      ),
      css('a:hover').styles(raw: {'text-decoration': 'underline'}),
      css('span').styles(raw: {'font': '17px/1.6 $sans'}),
      css('.pinned').styles(raw: {'grid-template-columns': 'auto minmax(0, 1fr) 15em', 'column-gap': '0'}),
      css('.pinned + li:not(.pinned)').styles(raw: {'border-top-width': '6px'}),
      // Sized to the title, and moved so the needle lands on the top left of its first letter.
      css('.pin').styles(
        raw: {
          'position': 'relative',
          'z-index': '1',
          'right': '-.17em',
          'bottom': '.53em',
          'width': '.95em',
          'height': '.95em',
          'overflow': 'visible',
          'font-size': _titleSize,
          'pointer-events': 'none',
        },
      ),
      // Keeps this pin above the star that grows behind the link.
      css('.pin:has(+ .perfect-albums)').styles(raw: {'z-index': '4'}),
      css.media(narrow, [
        css('.pinned').styles(raw: {'grid-template-columns': 'auto minmax(0, 1fr)'}),
        css('.pinned > span').styles(raw: {'grid-column': '2'}),
        css('li:not(.pinned)').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)'}),
      ]),
    ]),
  ];
}
