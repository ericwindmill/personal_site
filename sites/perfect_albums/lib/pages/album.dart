import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/album_view.dart';
import '../components/chrome.dart';
import '../content/album.dart';

/// A featured album's own page.
class AlbumPage extends StatelessComponent {
  const AlbumPage(this.album, {required this.otherPaths, super.key});

  final AlbumEntry album;

  /// Where "Play me something" can land.
  final List<String> otherPaths;

  @override
  Component build(BuildContext context) {
    return .fragment([
      SiteHeader(otherPaths: otherPaths),
      main_(classes: 'album-page gutter', [AlbumView(album)]),
      const SiteFooter(),
    ]);
  }
}
