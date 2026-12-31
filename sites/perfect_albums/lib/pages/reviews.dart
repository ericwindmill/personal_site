import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/reviews.dart';
import '../components/swell.dart';
import '../components/view_nav.dart';
import '../components/wordmark.dart';
import '../content/album.dart';
import '../content/site.dart';
import '../theme.dart';

/// The home page: a small wall of the perfect albums, then all of them in full, like a blog.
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
        Reviews(reviews: reviews),
        const div(classes: 'see-all gutter', [SwellLink('All albums', href: '/wall')]),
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
    css('.see-all .swell').styles(raw: {'justify-items': 'center'}),
    css('.see-all').styles(
      raw: {
        'padding-bottom': 'clamp(56px, 7vw, 104px)',
        'font-size': 'clamp(34px, 5vw, 72px)',
        'letter-spacing': '-.035em',
        'text-align': 'center',
      },
    ),
  ];
}
