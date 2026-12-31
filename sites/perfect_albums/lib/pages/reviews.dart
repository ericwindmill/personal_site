import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/album_view.dart';
import '../components/chrome.dart';
import '../components/review_tabs.dart';
import '../components/view_nav.dart';
import '../components/wordmark.dart';
import '../content/album.dart';
import '../content/site.dart';
import '../theme.dart';

/// The home page: every perfect album in full, like a blog.
class ReviewsPage extends StatelessComponent {
  const ReviewsPage(this.reviews, {super.key});

  /// Newest first.
  final List<AlbumEntry> reviews;

  @override
  Component build(BuildContext context) {
    return .fragment([
      main_([
        const Wordmark(),
        const ViewNav(path: '/'),
        div(classes: 'about gutter', [
          for (final paragraph in about.split(RegExp(r'\n\s*\n'))) p([.text(paragraph)]),
        ]),
        const hr(classes: 'divider'),
        ReviewTabs(paths: [for (final album in reviews) album.path]),
        ul(classes: 'reviews gutter', [
          for (final album in reviews) li(id: album.slug, [AlbumView(album, isInList: true)]),
        ]),
      ]),
      const SiteFooter(),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.about').styles(
      raw: {
        'max-width': 'calc(38em + 2 * $gutter)',
        'margin': '0 auto',
        'padding-top': 'clamp(24px, 3.4vw, 48px)',
        'font-size': 'clamp(19px, 1.7vw, 23px)',
      },
    ),
    css('.about p + p').styles(raw: {'margin-top': '1em'}),
    css('.reviews > li', [
      css('&').styles(raw: {'padding': 'clamp(36px, 5vw, 72px) 0 clamp(64px, 9vw, 128px)'}),
      css('& + li').styles(raw: {'border-top': '1px solid $white'}),
    ]),
  ];
}
