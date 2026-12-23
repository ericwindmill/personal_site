import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/roast.dart';
import '../components/wall.dart';
import '../components/wordmark.dart';
import '../content/album.dart';
import '../content/site.dart';
import '../theme.dart';

class WallPage extends StatelessComponent {
  const WallPage(this.albums, {super.key});

  final List<AlbumEntry> albums;

  @override
  Component build(BuildContext context) {
    return .fragment([
      main_([
        const Wordmark(),
        p(classes: 'about gutter', [.text(about)]),
        const Roast(),
        Wall(albums: albums),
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
  ];
}
