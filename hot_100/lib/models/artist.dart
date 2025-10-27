import 'album.dart';

class Artist {
  final String id;
  final String name;
  final List<Album> albums;

  Artist({
    required this.id,
    required this.name,
    required this.albums,
  });

  factory Artist.fromMap(Map<String, dynamic> map) {
    return Artist(
      id: map['id'],
      name: map['name'],
      albums: (map['albums'] as List)
          .map((albumMap) => Album.fromMap(albumMap))
          .toList(),
    );
  }
}
