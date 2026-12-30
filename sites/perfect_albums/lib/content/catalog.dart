import 'dart:io';

import 'package:markdown/markdown.dart';
import 'package:yaml/yaml.dart';

import 'album.dart';

class Artist {
  const Artist({required this.id, required this.name, required this.featured, this.isHidden = false});

  final String id;
  final String name;

  /// The slug of this artist's one featured album.
  final String featured;

  /// Whether to leave all of their albums off the site.
  final bool isHidden;
}

/// An album, read from a Markdown file in `albums/` or a folder inside it. Featured or not, they all use the same format.
class Album {
  const Album({
    required this.slug,
    required this.title,
    required this.artistIds,
    required this.year,
    required this.tier,
    required this.genres,
    required this.tracks,
    required this.links,
    required this.html,
    required this.isPlaceholder,
    this.isHidden = false,
    this.found,
    this.cover,
    this.smallCover,
  });

  /// Parses an album. Throws a [FormatException] naming the file if something is wrong,
  /// so a bad entry fails the build instead of publishing half-finished.
  factory Album.parse(String slug, String source, {String? cover, String? smallCover, String folder = 'albums'}) {
    final file = '$folder/$slug.md';
    final match = RegExp(r'^---\r?\n(.*?)\r?\n---[ \t]*(?:\r?\n(.*))?$', dotAll: true).firstMatch(source);
    final front = match == null ? null : loadYaml(match.group(1)!);
    if (front is! YamlMap) throw FormatException('$file needs front matter between --- lines');

    String? optional(String name) => switch (front[name]) {
      final Object value when '$value'.trim().isNotEmpty => '$value'.trim(),
      _ => null,
    };
    String field(String name) => optional(name) ?? (throw FormatException('$file is missing "$name"'));
    List<String> list(String name) => switch (front[name]) {
      null => const [],
      final YamlList values => [for (final value in values) '$value'],
      _ => throw FormatException('$file: "$name" needs to be a list, like [one, two]'),
    };
    bool flag(String name) => switch (front[name]) {
      null => false,
      final bool value => value,
      final value => throw FormatException('$file: "$name" is "$value". Use true or false'),
    };
    // Capitals don't matter.
    T oneOf<T>(String name, String text, Map<String, T> options) =>
        options.map((label, option) => MapEntry(label.toLowerCase(), option))[text.toLowerCase()] ??
        (throw FormatException('$file: "$text" is not a $name. Use ${options.keys.join(', ')}'));

    final artistIds = list('artists');
    if (artistIds.isEmpty) throw FormatException('$file is missing "artists"');
    final links = front['links'];
    if (links is! YamlMap?) throw FormatException('$file: "links" needs a name and address on each line');

    return Album(
      slug: slug,
      title: field('title'),
      artistIds: artistIds,
      year: int.tryParse(field('year')) ?? (throw FormatException('$file needs a year like 1979')),
      tier: oneOf('tier', field('tier'), {for (final tier in Tier.values) tier.label: tier}),
      genres: [
        for (final name in list('genres')) oneOf('genre', name, {for (final genre in Genre.values) genre.label: genre}),
      ],
      tracks: list('tracks'),
      links: {for (final entry in (links ?? const {}).entries) '${entry.key}': '${entry.value}'},
      html: markdownToHtml((match!.group(2) ?? '').trim(), extensionSet: ExtensionSet.gitHubWeb).trim(),
      isPlaceholder: flag('placeholder'),
      isHidden: flag('hidden'),
      found: optional('found'),
      cover: cover,
      smallCover: smallCover,
    );
  }

  final String slug;
  final String title;
  final List<String> artistIds;
  final int year;
  final Tier tier;
  final List<Genre> genres;
  final List<String> tracks;

  /// Where to listen, by name.
  final Map<String, String> links;

  /// The write-up, which can be empty.
  final String html;

  /// Whether the tier, genres and words are stand-ins until Eric writes the real ones.
  final bool isPlaceholder;

  /// Whether to leave it off the site, for when an opinion changes.
  final bool isHidden;

  /// When Eric found it: a year, or something like "college".
  final String? found;
  final String? cover;

  /// The copy that `tool/small_covers.dart` makes, if it has run.
  final String? smallCover;

  String get path => '/$slug';
}

/// Every album and artist, checked against each other.
class Catalog {
  Catalog({required Iterable<Album> albums, required Iterable<Artist> artists})
    : _albums = {for (final album in albums) album.slug: album},
      _artists = {for (final artist in artists) artist.id: artist} {
    for (final artist in _artists.values) {
      final album = _albums[artist.featured];
      if (album == null) throw FormatException('artists.yaml: ${artist.id} features "${artist.featured}", not found');
      if (!album.artistIds.contains(artist.id)) {
        throw FormatException('${album.slug}.md does not list ${artist.id}, whose featured album it is');
      }
    }
    for (final album in _albums.values) {
      for (final id in album.artistIds) {
        if (!_artists.containsKey(id)) throw FormatException('${album.slug}.md: add $id to artists.yaml');
      }
    }
  }

  factory Catalog.load([String root = '.']) {
    String? cover(String slug) {
      for (final type in ['jpg', 'png', 'webp']) {
        if (File('$root/web/covers/$slug.$type').existsSync()) return '/covers/$slug.$type';
      }
      return null;
    }

    // Folders inside albums/ are only for sorting the files. They don't change an address or hide anything.
    final albums = <String, Album>{};
    for (final file in Directory('$root/albums').listSync(recursive: true).whereType<File>()) {
      final [..., folder, name] = file.uri.pathSegments;
      if (!name.endsWith('.md') || name == 'README.md') continue;
      final slug = name.substring(0, name.length - 3);
      if (albums.containsKey(slug)) throw FormatException('$name is in albums/ twice. Delete one of them');
      albums[slug] = Album.parse(
        slug,
        file.readAsStringSync(),
        cover: cover(slug),
        smallCover: File('$root/web/covers/small/$slug.jpg').existsSync() ? '/covers/small/$slug.jpg' : null,
        folder: folder == 'albums' ? folder : 'albums/$folder',
      );
    }
    return Catalog(artists: parseArtists(File('$root/artists.yaml').readAsStringSync()), albums: albums.values);
  }

  static List<Artist> parseArtists(String source) => [
    for (final MapEntry(:key, :value) in (loadYaml(source) as YamlMap).entries)
      if (value case {'name': final Object name, 'featured': final Object featured})
        Artist(id: '$key', name: '$name', featured: '$featured', isHidden: value['hidden'] == true)
      else
        throw FormatException('artists.yaml: $key needs a "name" and a "featured" album'),
  ];

  final Map<String, Album> _albums;
  final Map<String, Artist> _artists;

  /// The albums on the wall. An album can be featured for one artist and a side pick for another.
  late final List<Album> featured = [
    for (final album in _albums.values)
      if (isFeatured(album)) album,
  ]..sort((a, b) => a.year.compareTo(b.year));

  bool isFeatured(Album album) => album.artistIds.any((id) => _featured[id] == album);

  /// Each artist's album for the wall. While the one in `artists.yaml` is hidden, their best other one stands in.
  late final Map<String, Album?> _featured = {
    for (final artist in _artists.values)
      artist.id: _isShown(_albums[artist.featured]!) ? _albums[artist.featured] : _standIn(artist),
  };

  Album? _standIn(Artist artist) => ([
    for (final album in _albums.values)
      if (album.artistIds.contains(artist.id) && _isShown(album)) album,
  ]..sort((a, b) => a.tier == b.tier ? a.year.compareTo(b.year) : b.tier.index.compareTo(a.tier.index))).firstOrNull;

  bool _isShown(Album album) => !album.isHidden && !album.artistIds.any((id) => _artists[id]!.isHidden);

  String artistNames(Album album) => [for (final id in album.artistIds) _artists[id]!.name].join(' & ');

  /// The other albums by each artist who has [album] as their featured one.
  Map<Artist, List<Album>> otherPicks(Album album) => {
    for (final id in album.artistIds)
      if (_artists[id]! case final artist when _featured[id] == album)
        if (_othersBy(artist) case final others when others.isNotEmpty) artist: others,
  };

  List<Album> _othersBy(Artist artist) => [
    for (final album in _albums.values)
      if (album.artistIds.contains(artist.id) && album != _featured[artist.id] && _isShown(album)) album,
  ]..sort((a, b) => a.year.compareTo(b.year));

  /// [album] with everything needed to show it. Other picks don't list picks of their own.
  AlbumEntry entry(Album album, {bool withOthers = true}) => AlbumEntry(
    slug: album.slug,
    title: album.title,
    artist: artistNames(album),
    year: album.year,
    tier: album.tier,
    genres: album.genres,
    html: album.html,
    tracks: album.tracks,
    links: album.links,
    found: album.found,
    cover: album.cover,
    smallCover: album.smallCover,
    isPlaceholder: album.isPlaceholder,
    isFeatured: isFeatured(album),
    others: [
      if (withOthers)
        for (final MapEntry(key: artist, value: albums) in otherPicks(album).entries)
          OtherPicks(artist: artist.name, albums: [for (final other in albums) entry(other, withOthers: false)]),
    ],
  );
}
