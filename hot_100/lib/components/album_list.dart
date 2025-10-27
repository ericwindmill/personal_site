import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../data/content_data.dart';
import '../models/album.dart';

class AlbumList extends StatelessComponent {
  @override
  Component build(BuildContext context) {
    final contentData = ContentData.fromData(context.page.data);

    // Create a quick lookup map for albums by their ID.
    final albumMap = <String, Album>{};
    for (var artist in contentData.artists) {
      for (var album in artist.albums) {
        albumMap[album.id] = album;
      }
    }

    // Create a list of albums in the correct ranked order.
    final rankedAlbums = contentData.ranking
        .map((albumId) => albumMap[albumId])
        .where((album) => album != null)
        .toList();

    return ul(
      rankedAlbums.map((album) {
        return li([text(album!.title)]);
      }).toList(),
    );
  }
}
