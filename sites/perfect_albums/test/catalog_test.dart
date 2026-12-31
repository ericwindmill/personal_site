import 'dart:convert';
import 'dart:io';

import 'package:perfect_albums/content/album.dart';
import 'package:perfect_albums/content/catalog.dart';
import 'package:perfect_albums/content/feed.dart';
import 'package:perfect_albums/content/review_sort.dart';
import 'package:perfect_albums/content/site.dart';
import 'package:perfect_albums/content/wall_filter.dart';
import 'package:test/test.dart';

String _album({String artists = 'a', String tier = 'Perfect', String genres = 'Rock, R&B'}) =>
    '---\ntitle: "1999"\nartists: [$artists]\nyear: 1982\nlabel: Warner\nwritten: 2026-12-30\ntier: $tier\ngenres: [$genres]\n---\n\nIt is *good*.\n';

Album _named(String slug, List<String> artists) => Album.parse(slug, _album(artists: artists.join(', ')));

AlbumEntry _wall(String title, int year, {Tier tier = .ten, List<Genre> genres = const []}) =>
    AlbumEntry(slug: title, title: title, artist: 'Someone', year: year, tier: tier, genres: genres);

void main() {
  test('parses an album', () {
    final album = Album.parse('1999', _album());
    expect(album.title, '1999');
    expect(album.tier, Tier.perfect);
    expect(album.genres, [Genre.rock, Genre.rnb]);
    expect(album.html, contains('<em>good</em>'));
    expect(album.recordLabel, 'Warner');
    expect(album.isPlaceholder, isFalse);
  });

  test('a mistake in an entry names the file and the choices', () {
    Matcher fails(String text) => throwsA(isA<FormatException>().having((e) => e.message, 'message', contains(text)));
    expect(() => Album.parse('x', _album(tier: 'Good')), fails('albums/x.md: "Good" is not a tier. Use 10/10'));
    expect(() => Album.parse('x', _album(genres: 'Polka')), fails('"Polka" is not a genre'));
    expect(() => Album.parse('x', _album().replaceFirst('year: 1982\n', '')), fails('missing "year"'));
    expect(() => Album.parse('x', _album().replaceFirst('year:', 'hidden: yep\nyear:')), fails('Use true or false'));
  });

  test('capitals and a missing write-up are fine', () {
    final album = Album.parse('x', _album(tier: 'perfect', genres: 'rock').replaceFirst('It is *good*.', ''));
    expect(album.tier, Tier.perfect);
    expect(album.genres, [Genre.rock]);
    expect(album.html, isEmpty);
  });

  test('an album can end right after its front matter, without a line break', () {
    final source = _album();
    final end = source.indexOf('\n---', 3) + 4;
    expect(Album.parse('x', source.substring(0, end)).html, isEmpty);
  });

  test('hidden albums show up nowhere', () {
    Album hidden(String slug, String artist) =>
        Album.parse(slug, _album(artists: artist).replaceFirst('year:', 'hidden: true\nyear:'));
    final catalog = Catalog(
      artists: const [
        Artist(id: 'a', name: 'A'),
        Artist(id: 'b', name: 'B'),
      ],
      albums: [
        _named('best', ['a']),
        hidden('other', 'a'),
        hidden('gone', 'b'),
      ],
    );
    expect([for (final album in catalog.albums) album.slug], ['best']);
    expect(catalog.otherPicks(catalog.albums.single), isEmpty);
  });

  test('an album lists the others by each of its artists', () {
    final catalog = Catalog(
      artists: const [
        Artist(id: 'a', name: 'A'),
        Artist(id: 'b', name: 'B'),
      ],
      albums: [
        _named('solo', ['a']),
        _named('together', ['a', 'b']),
      ],
    );
    final [solo, together] = catalog.albums;
    expect(catalog.otherPicks(solo).values.single, [together]);
    expect(catalog.otherPicks(together).map((artist, albums) => MapEntry(artist.id, albums)), {
      'a': [solo],
    });
  });

  test('an entry survives the trip to the browser', () {
    final catalog = Catalog(
      artists: const [Artist(id: 'a', name: 'A')],
      albums: [
        _named('best', ['a']),
        _named('other', ['a']),
      ],
    );
    final entry = catalog.entry(catalog.albums.first, withOthers: true);
    final copy = AlbumEntry.fromMap(jsonDecode(jsonEncode(entry.toMap())) as Map<String, dynamic>);
    expect(copy.toMap(), entry.toMap());
    expect(copy.others.single.albums.single.slug, 'other');
    expect(copy.written, DateTime(2026, 12, 30));
  });

  test('perfect albums are the reviews, starting with the last one written', () {
    Album written(String slug, String day, {String tier = 'Perfect'}) =>
        Album.parse(slug, _album(tier: tier).replaceFirst('2026-12-30', day));
    final catalog = Catalog(
      artists: const [Artist(id: 'a', name: 'A')],
      albums: [
        written('morning', '2026-12-29 09:30'),
        written('good', '2026-12-31', tier: 'Masterpiece'),
        written('newest', '2026-12-30'),
        written('evening', '2026-12-29 18:00'),
      ],
    );
    expect([for (final album in catalog.reviews) album.slug], ['newest', 'evening', 'morning']);
    expect(catalog.albums, hasLength(4));
  });

  test('reviews sort by when they were written or when the album came out', () {
    AlbumEntry review(String title, int year, int day) => AlbumEntry(
      slug: title,
      title: title,
      artist: 'Someone',
      year: year,
      tier: .perfect,
      written: DateTime(2026, 12, day),
    );
    final reviews = [review('a', 2020, 1), review('b', 1984, 3), review('c', 2020, 2)];
    String order(ReviewSort sort) => [for (final album in sort.apply(reviews)) album.title].join();
    expect(order(.newestReview), 'bca');
    expect(order(.oldestReview), 'acb');
    expect(order(.newestAlbum), 'cab');
    expect(order(.oldestAlbum), 'bac');
    for (final sort in ReviewSort.values) {
      expect(ReviewSort.fromQuery(Uri.parse(sort.toPath()).queryParameters), sort);
    }
  });

  test('a perfect album needs a date, and the others can go without', () {
    Catalog catalog(String tier) => Catalog(
      artists: const [Artist(id: 'a', name: 'A')],
      albums: [Album.parse('x', _album(tier: tier).replaceFirst('written: 2026-12-30\n', ''))],
    );
    expect(() => catalog('Perfect'), throwsFormatException);
    expect(catalog('10/10').albums.single.written, isNull);
    expect(() => Album.parse('x', _album().replaceFirst('2026-12-30', 'yesterday')), throwsFormatException);
  });

  test('the feed has whole addresses and safe markup', () {
    final feed = rssFeed(
      Catalog(
        artists: const [Artist(id: 'a', name: 'A & B')],
        albums: [Album.parse('x', _album().replaceFirst('It is *good*.', '![A cat](/images/cat.png)'))],
      ),
    );
    expect(feed, contains('<title>1999 by A &amp; B</title>'));
    expect(feed, contains('<pubDate>Wed, 30 Dec 2026 00:00:00 GMT</pubDate>'));
    expect(feed, contains('src="$siteUrl/images/cat.png"'));
    expect(feed, isNot(contains('<img')));
    expect(feed, contains('1999 is a perfect album. ★'));
  });

  test('the real list has no mistakes', () => expect(Catalog.load().reviews, isNotEmpty));

  test('a folder inside albums/ changes nothing, but an album can only be in one place', () {
    final root = Directory.systemTemp.createTempSync('albums');
    addTearDown(() => root.deleteSync(recursive: true));
    void write(String path, String text) => File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write('artists.yaml', 'a: {name: A}');
    write('albums/hidden/x.md', _album());
    expect(Catalog.load(root.path).albums.single.path, '/x');
    write('albums/x.md', _album());
    expect(() => Catalog.load(root.path), throwsFormatException);
  });

  group('the wall', () {
    final albums = [
      _wall('The Zoo', 2001, tier: .perfect, genres: [.pop]),
      _wall('Beta', 1980, tier: .masterpiece, genres: [.rock, .punk]),
      _wall('Alpha', 1990),
    ];
    List<String> titles(WallFilter filter) => [for (final album in filter.apply(albums)) album.title];

    test('sorts', () {
      expect(titles(const WallFilter(sort: .oldest)), ['Beta', 'Alpha', 'The Zoo']);
      expect(titles(const WallFilter(sort: .newest)), ['The Zoo', 'Alpha', 'Beta']);
      expect(titles(const WallFilter(sort: .title)), ['Alpha', 'Beta', 'The Zoo']);
      expect(titles(const WallFilter(sort: .titleReversed)), ['The Zoo', 'Beta', 'Alpha']);
    });

    test('sorts by tier, oldest first inside each one', () {
      final more = [...albums, _wall('Early', 1970, tier: .perfect)];
      List<String> sorted(WallSort sort) => [for (final album in WallFilter(sort: sort).apply(more)) album.title];
      expect(sorted(.tier), ['Early', 'The Zoo', 'Beta', 'Alpha']);
      expect(sorted(.tierReversed), ['Alpha', 'Beta', 'Early', 'The Zoo']);
    });

    test('a tier shows every tier inside it', () {
      expect(titles(const WallFilter(tier: .masterpiece)), ['The Zoo', 'Beta']);
      expect(titles(const WallFilter(tier: .perfect)), ['The Zoo']);
    });

    test('shows albums that are every picked genre, between the years', () {
      expect(titles(const WallFilter(genres: {.rock})), ['Beta']);
      expect(titles(const WallFilter(genres: {.punk, .rock})), ['Beta']);
      expect(titles(const WallFilter(genres: {.punk, .pop})), isEmpty);
      expect(titles(const WallFilter(from: 1990)), ['The Zoo', 'Alpha']);
      expect(titles(const WallFilter(from: 1981, to: 1990)), ['Alpha']);
    });

    test('marks the list by year, letter or tier', () {
      List<String> labels(WallFilter filter, List<AlbumEntry> albums) => [
        for (final section in filter.sections(filter.apply(albums)))
          '${section.label} ${section.start} ${section.count}',
      ];
      final more = [...albums, _wall('An Apple', 1980), _wall('1999', 1982)];
      expect(labels(const WallFilter(sort: .oldest), more), ['1980 0 2', '1982 2 1', '1990 3 1', '2001 4 1']);
      expect(labels(const WallFilter(sort: .title), more), ['# 0 1', 'A 1 2', 'B 3 1', 'Z 4 1']);
      expect(labels(const WallFilter(sort: .tier), more), ['Perfect 0 1', 'Masterpiece 1 1', '10/10 2 3']);
    });

    test('survives a trip through the address', () {
      const path = '/wall?tier=perfect&genre=pop,rnb&from=1990&to=2005&sort=title&view=list';
      expect(WallFilter.fromQuery(Uri.parse(path).queryParameters).toPath(), path);
      expect(WallFilter.fromQuery({'sort': 'oldest'}).toPath(), '/wall?sort=oldest');
      expect(WallFilter.fromQuery({'sort': 'tier'}).toPath(), '/wall');
      expect(WallFilter.fromQuery({'tier': 'huh', 'genre': 'polka', 'from': '19'}).toPath(), '/wall');
    });
  });
}
