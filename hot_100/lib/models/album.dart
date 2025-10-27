class Album {
  final String id;
  final String title;
  final DateTime releaseDate;
  final String genre;

  Album({
    required this.id,
    required this.title,
    required this.releaseDate,
    required this.genre,
  });

  factory Album.fromMap(Map<String, dynamic> map) {
    return Album(
      id: map['id'],
      title: map['title'],
      releaseDate: DateTime.parse(map['release_date']),
      genre: map['genre'],
    );
  }
}
