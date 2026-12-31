import 'dart:io';

import 'package:markdown/markdown.dart';
import 'package:yaml/yaml.dart';

import 'album.dart';

class Artist {
  const Artist({required this.id, required this.name, this.isHidden = false});

  final String id;
  final String name;

  /// Whether to leave all of their albums off the site.
  final bool isHidden;
}

/// An album, read from a Markdown file in `albums/` or a folder inside it.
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
    this.recordLabel,
    this.found,
    this.written,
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
      recordLabel: optional('label'),
      found: optional('found'),
      written: switch (optional('written')) {
        null => null,
        final text =>
          DateTime.tryParse(text) ?? (throw FormatException('$file: "written" is "$text". Use a day like 2026-12-30')),
      },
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

  /// The record label that put it out.
  final String? recordLabel;

  /// When Eric found it: a year, or something like "college".
  final String? found;

  /// The day Eric wrote about it, with a time if that matters for the order.
  final DateTime? written;
  final String? cover;

  /// The copy that `tool/small_covers.dart` makes, if it has run.
  final String? smallCover;

  String get path => '/$slug';
}

/// Every album and artist, checked against each other.
class Catalog {
  Catalog({required Iterable<Album> albums, required Iterable<Artist> artists})
    : _artists = {for (final artist in artists) artist.id: artist} {
    for (final album in albums) {
      for (final id in album.artistIds) {
        if (!_artists.containsKey(id)) throw FormatException('${album.slug}.md: add $id to artists.yaml');
      }
      if (album.isHidden || album.artistIds.any((id) => _artists[id]!.isHidden)) continue;
      if (album.tier == .perfect && album.written == null) {
        throw FormatException(
          '${album.slug}.md is perfect, so it needs the day you wrote it, like "written: 2026-12-30"',
        );
      }
      this.albums.add(album);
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
      if (value case {'name': final Object name})
        Artist(id: '$key', name: '$name', isHidden: value['hidden'] == true)
      else
        throw FormatException('artists.yaml: $key needs a "name"'),
  ];

  final Map<String, Artist> _artists;

  /// Every album that isn't hidden.
  final List<Album> albums = [];

  /// The perfect albums, starting with the one written about last.
  late final List<Album> reviews = [
    for (final album in albums)
      if (album.tier == .perfect) album,
  ]..sort((a, b) => a.written == b.written ? a.title.compareTo(b.title) : b.written!.compareTo(a.written!));

  String artistNames(Album album) => [for (final id in album.artistIds) _artists[id]!.name].join(' & ');

  /// The other albums by each of [album]'s artists, oldest first.
  Map<Artist, List<Album>> otherPicks(Album album) => {
    for (final id in album.artistIds)
      if ([
            for (final other in albums)
              if (other != album && other.artistIds.contains(id)) other,
          ]
          case final others when others.isNotEmpty)
        _artists[id]!: others..sort((a, b) => a.year.compareTo(b.year)),
  };

  /// [album] with everything needed to show it.
  AlbumEntry entry(Album album, {bool withOthers = false}) => AlbumEntry(
    slug: album.slug,
    title: album.title,
    artist: artistNames(album),
    year: album.year,
    tier: album.tier,
    genres: album.genres,
    html: album.html,
    tracks: album.tracks,
    links: album.links,
    recordLabel: album.recordLabel,
    found: album.found,
    cover: album.cover,
    smallCover: album.smallCover,
    isPlaceholder: album.isPlaceholder,
    written: album.written,
    others: [
      if (withOthers)
        for (final MapEntry(key: artist, value: albums) in otherPicks(album).entries)
          OtherPicks(artist: artist.name, albums: [for (final other in albums) entry(other)]),
    ],
  );
}
