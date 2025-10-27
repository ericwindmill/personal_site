import '../models/artist.dart';

class ContentData {
  final List<Artist> artists;
  final List<String> ranking;

  ContentData({required this.artists, required this.ranking});

  factory ContentData.fromData(Map<String, dynamic> data) {
    final artists = (data['albums'] as List).map((artistMap) => Artist.fromMap(artistMap)).toList();

    final ranking = (data['ranking'] as List).map((albumId) => albumId.toString()).toList();

    return ContentData(artists: artists, ranking: ranking);
  }
}
