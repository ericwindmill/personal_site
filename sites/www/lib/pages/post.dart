import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../content/posts.dart';
import '../content/site.dart';
import '../theme.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

class PostPage extends StatelessComponent {
  const PostPage(this.post, {super.key});

  final Post post;

  String get _subtitle {
    final date = '${post.date.day} ${_months[post.date.month - 1]} ${post.date.year}';
    final tags = post.tags;
    return switch (tags.length) {
      0 => date,
      1 => '$date, on ${tags.single}',
      _ => '$date, on ${tags.take(tags.length - 1).join(', ')} and ${tags.last}',
    };
  }

  @override
  Component build(BuildContext context) {
    return .fragment([
      Banner(title: post.title, subtitle: _subtitle),
      main_(classes: 'post gutter', [RawText(post.html)]),
      p(classes: 'post-end gutter', [
        a(classes: 'arrow-link', href: '/writing', [.text('See all ${writingTitle.toLowerCase()}')]),
      ]),
      const SiteFooter(),
    ]);
  }

  // Markdown blocks sit directly on a 12-column grid: text on the left, code across the full
  // width, and `> [!NOTE]` asides in the margin beside the paragraph before them.
  @css
  static List<StyleRule> get styles => [
    css('.post', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'repeat(12, minmax(0, 1fr))',
          'column-gap': '32px',
          'padding-top': 'clamp(32px, 5vw, 64px)',
          'padding-bottom': '40px',
          'font-size': '21px',
          'line-height': '1.65',
        },
      ),
      css('& > *').styles(raw: {'grid-column': '1 / span 7', 'margin': '0 0 24px'}),
      css('& > h2, .post > h3').styles(
        raw: {'margin': '32px 0 10px', 'font-size': '32px', 'line-height': '1.2', 'scroll-margin-top': '24px'},
      ),
      css('& > h3').styles(raw: {'font-size': '25px'}),
      css('& > pre').styles(
        raw: {
          'grid-column': '1 / -1',
          'margin': '8px 0 32px',
          'padding': '28px',
          'overflow-x': 'auto',
          'background': codeBackground,
          'font': '15px/1.7 $mono',
        },
      ),
      css(':not(pre) > code').styles(
        raw: {'padding': '.1em .3em', 'background': codeBackground, 'font': '.85em $mono'},
      ),
      css('& > .markdown-alert').styles(
        raw: {'grid-column': '9 / span 4', 'padding-top': '4px', 'font': '16px/1.5 $sans'},
      ),
      css('.markdown-alert-title').styles(raw: {'display': 'none'}),
      css('blockquote').styles(raw: {'padding-left': '20px', 'border-left': '4px solid $orange'}),
      css('img').styles(raw: {'max-width': '100%', 'height': 'auto'}),
      css('.tok-name').styles(raw: {'color': navy}),
      css('.tok-comment').styles(raw: {'color': muted}),
      css('.tok-string').styles(raw: {'color': '#A8330F'}),
      css.media(const MediaQuery.all(maxWidth: Unit.pixels(900)), [
        css('&').styles(raw: {'display': 'block'}),
        css('& > .markdown-alert').styles(raw: {'margin-bottom': '32px'}),
      ]),
    ]),
    css('.post-end').styles(raw: {'padding-bottom': '72px'}),
  ];
}
