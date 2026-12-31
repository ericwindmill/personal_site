import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/view_nav.dart';
import '../components/wall.dart';
import '../components/wordmark.dart';
import '../content/album.dart';

/// Every album, with ways to sort and filter them.
class WallPage extends StatelessComponent {
  const WallPage(this.albums, {super.key});

  final List<AlbumEntry> albums;

  @override
  Component build(BuildContext context) {
    return .fragment([
      main_([
        const Wordmark(hasIntro: false),
        const ViewNav(path: '/wall'),
        Wall(albums: albums),
      ]),
      const SiteFooter(),
    ]);
  }
}
