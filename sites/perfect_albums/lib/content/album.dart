import 'package:jaspr/jaspr.dart';

/// How good a 10/10 is. Each tier sits completely inside the one before it.
enum Tier {
  ten('10/10', '10/10', '10/10 albums'),
  masterpiece('Masterpiece', 'Masterpieces', 'Masterpieces'),
  perfect('Perfect', 'Perfect', 'Perfect albums');

  const Tier(this.label, this.plural, this.heading);

  final String label;
  final String plural;

  /// Goes above the tier's albums when they're sorted by tier.
  final String heading;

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

/// An album ready to show, with its artist's name and their other picks filled in.
class AlbumEntry {
  const AlbumEntry({
    required this.slug,
    required this.title,
    required this.artist,
    required this.year,
    required this.tier,
    this.genres = const [],
    this.html = '',
    this.tracks = const [],
    this.links = const {},
    this.recordLabel,
    this.found,
    this.cover,
    this.smallCover,
    this.isPlaceholder = false,
    this.written,
    this.others = const [],
  });

  final String slug;
  final String title;
  final String artist;
  final int year;
  final Tier tier;
  final List<Genre> genres;

  /// The write-up.
  final String html;
  final List<String> tracks;

  /// Where to listen, by name.
  final Map<String, String> links;

  /// The record label that put it out, if it's filled in.
  final String? recordLabel;

  /// When Eric found it: a year, or something like "college".
  final String? found;

  /// The cover's path, or null while there is no image for it.
  final String? cover;

  /// A smaller copy of the cover for the wall, or null while there isn't one.
  final String? smallCover;

  /// Whether the tier, genres and words are stand-ins until Eric writes the real ones.
  final bool isPlaceholder;

  /// When Eric wrote about it.
  final DateTime? written;

  /// The other albums by each of its artists. Only filled in for perfect albums, which show them on their page.
  final List<OtherPicks> others;

  String get path => '/$slug';

  /// Whether it has a page of its own and is on the home page. The rest open in a panel.
  bool get isPerfect => tier == .perfect;

  // These let the list be handed from the pre-rendered page to the client.
  @decoder
  static AlbumEntry fromMap(Map<String, dynamic> map) => AlbumEntry(
    slug: map['slug'] as String,
    title: map['title'] as String,
    artist: map['artist'] as String,
    year: map['year'] as int,
    tier: Tier.values.byName(map['tier'] as String),
    genres: [for (final name in map['genres'] as List) Genre.values.byName(name as String)],
    html: map['html'] as String,
    tracks: [...(map['tracks'] as List).cast<String>()],
    links: {...(map['links'] as Map).cast<String, String>()},
    recordLabel: map['recordLabel'] as String?,
    found: map['found'] as String?,
    cover: map['cover'] as String?,
    smallCover: map['smallCover'] as String?,
    isPlaceholder: map['isPlaceholder'] as bool,
    written: map['written'] == null ? null : DateTime.parse(map['written'] as String),
    others: [
      for (final group in (map['others'] as List).cast<Map>())
        OtherPicks(
          artist: group['artist'] as String,
          albums: [for (final album in group['albums'] as List) fromMap((album as Map).cast<String, dynamic>())],
        ),
    ],
  );

  @encoder
  Map<String, dynamic> toMap() => {
    'slug': slug,
    'title': title,
    'artist': artist,
    'year': year,
    'tier': tier.name,
    'genres': [for (final genre in genres) genre.name],
    'html': html,
    'tracks': tracks,
    'links': links,
    'recordLabel': recordLabel,
    'found': found,
    'cover': cover,
    'smallCover': smallCover,
    'isPlaceholder': isPlaceholder,
    'written': written?.toIso8601String(),
    'others': [
      for (final group in others)
        {
          'artist': group.artist,
          'albums': [for (final album in group.albums) album.toMap()],
        },
    ],
  };
}

/// The albums an artist has on the list besides the one being shown.
class OtherPicks {
  const OtherPicks({required this.artist, required this.albums});

  final String artist;
  final List<AlbumEntry> albums;
}
