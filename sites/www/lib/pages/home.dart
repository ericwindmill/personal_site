import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/link_list.dart';
import '../components/rich_text.dart';
import '../components/timeline.dart';
import '../components/windmill.dart';
import '../content/links.dart';
import '../content/site.dart';
import '../content/writing_item.dart';
import '../theme.dart';

class HomePage extends StatelessComponent {
  const HomePage({required this.writing, super.key});

  /// Everything published, newest first.
  final List<WritingItem> writing;

  @override
  Component build(BuildContext context) {
    final now = DateTime.now();
    // The latest few, and always the book.
    final highlights = [
      ...writing.where((item) => item.kind != .book).take(4),
      ...writing.where((item) => item.kind == .book),
    ];

    return .fragment([
      div(classes: 'hero', [
        const SunsetScene(),
        const SiteNav(home: true),
        h1(classes: 'gutter', [.text('Eric'), br(), .text('Windmill')]),
      ]),
      main_(classes: 'home', [
        p(classes: 'bio gutter', [span(rich(bio))]),
        section(
          attributes: {'aria-labelledby': 'work'},
          [
            h2(id: 'work', classes: 'section-title gutter', [.text('Work')]),
            Timeline(year: now.year, month: now.month),
          ],
        ),
        section(
          classes: 'gutter',
          attributes: {'aria-labelledby': 'writing'},
          [
            h2(id: 'writing', classes: 'section-title', [.text(writingTitle)]),
            LinkList.writing(highlights),
            a(classes: 'arrow-link', href: '/writing', [
              .text('See all ${writingTitle.toLowerCase()}'),
              const RawText(
                '<svg aria-hidden="true" width="20" height="14" viewBox="0 0 20 14">'
                '<path d="M1 7h17M12 1l6 6-6 6" fill="none" stroke="currentColor" stroke-width="2"/></svg>',
              ),
            ]),
          ],
        ),
        section(
          classes: 'gutter',
          attributes: {'aria-labelledby': 'projects'},
          [
            h2(id: 'projects', classes: 'section-title', [.text('Projects')]),
            LinkList([
              for (final project in projects)
                (title: project.title, url: project.url, note: project.about, isBook: false),
            ]),
          ],
        ),
      ]),
      const SiteFooter(),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.hero', [
      css('&').styles(raw: {'position': 'relative', 'min-height': 'clamp(600px, 50vw, 760px)', 'background': sky}),
      css('h1').styles(
        raw: {
          'position': 'relative',
          'padding-top': 'clamp(8px, 4vw, 56px)',
          'font-size': 'clamp(58px, 10vw, 134px)',
          'line-height': '.94',
          'letter-spacing': '-.03em',
        },
      ),
    ]),
    css('.home', [
      css('&').styles(
        raw: {
          'display': 'flex',
          'flex-direction': 'column',
          'gap': 'clamp(64px, 9vw, 128px)',
          'padding': 'clamp(40px, 6vw, 84px) 0 clamp(64px, 9vw, 128px)',
        },
      ),
      css('.bio').styles(raw: {'font-size': 'clamp(22px, 2.5vw, 32px)', 'line-height': '1.4'}),
      css('.bio > span').styles(raw: {'display': 'block', 'max-width': '30em'}),
      css('.section-title').styles(raw: {'padding-bottom': '28px'}),
      css('#work').styles(raw: {'padding-bottom': 'clamp(24px, 4vw, 60px)'}),
      css('.arrow-link').styles(raw: {'margin-top': '14px'}),
    ]),
  ];
}
