import 'package:jaspr/jaspr.dart';

/// How good a 10/10 is. Each tier sits completely inside the one before it.
enum Tier {
  ten('10/10', '10/10'),
  masterpiece('Masterpiece', 'Masterpieces'),
  perfect('Perfect', 'Perfect');

  const Tier(this.label, this.plural);

  final String label;
  final String plural;

  /// Whether an album in [other] also counts as this tier.
  bool includes(Tier other) => other.index >= index;
}

/// The seven genres from the book *Major Labels*.
enum Genre {
  rock('Rock'),
  pop('Pop'),
  hipHop('Hip Hop'),
  country('Country'),
  dance('Dance'),
  rnb('R&B'),
  punk('Punk');

  const Genre(this.label);

  final String label;
}

/// What the wall needs to know about a featured album.
class WallAlbum {
  const WallAlbum({
    required this.slug,
    required this.title,
    required this.artist,
    required this.year,
    required this.tier,
    required this.genres,
    this.cover,
  });

  final String slug;
  final String title;
  final String artist;
  final int year;
  final Tier tier;
  final List<Genre> genres;

  /// The cover's path, or null while there is no image for it.
  final String? cover;

  String get path => '/$slug';

  // These let the list be handed from the pre-rendered page to the client.
  @decoder
  static WallAlbum fromMap(Map<String, dynamic> map) => WallAlbum(
    slug: map['slug'] as String,
    title: map['title'] as String,
    artist: map['artist'] as String,
    year: map['year'] as int,
    tier: Tier.values.byName(map['tier'] as String),
    genres: [for (final name in map['genres'] as List) Genre.values.byName(name as String)],
    cover: map['cover'] as String?,
  );

  @encoder
  Map<String, dynamic> toMap() => {
    'slug': slug,
    'title': title,
    'artist': artist,
    'year': year,
    'tier': tier.name,
    'genres': [for (final genre in genres) genre.name],
    'cover': cover,
  };
}
