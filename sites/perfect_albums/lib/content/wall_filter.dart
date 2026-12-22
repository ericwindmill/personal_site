import 'album.dart';

enum WallSort {
  oldest('Oldest first'),
  newest('Newest first'),
  title('A to Z');

  const WallSort(this.label);

  final String label;
}

/// Which albums the wall shows, and in what order. Kept in the page's address so a view can be shared.
class WallFilter {
  const WallFilter({this.tier = .ten, this.genres = const {}, this.from, this.to, this.sort = .oldest});

  /// Ignores anything it doesn't recognize, since people can type whatever they like in an address.
  factory WallFilter.fromQuery(Map<String, String> query) => WallFilter(
    tier: Tier.values.asNameMap()[query['tier']] ?? .ten,
    genres: {
      for (final name in (query['genre'] ?? '').split(',')) ?Genre.values.asNameMap()[name],
    },
    from: parseYear(query['from'] ?? ''),
    to: parseYear(query['to'] ?? ''),
    sort: WallSort.values.asNameMap()[query['sort']] ?? .oldest,
  );

  final Tier tier;

  /// Albums in any of these show. Empty means all of them.
  final Set<Genre> genres;
  final int? from;
  final int? to;
  final WallSort sort;

  /// Whether anything is hidden from the wall.
  bool get isActive => tier != .ten || genres.isNotEmpty || from != null || to != null;

  static int? parseYear(String text) => RegExp(r'^\d{4}$').hasMatch(text) ? int.parse(text) : null;

  WallFilter withTier(Tier tier) => WallFilter(tier: tier, genres: genres, from: from, to: to, sort: sort);
  WallFilter withYears(int? from, int? to) => WallFilter(tier: tier, genres: genres, from: from, to: to, sort: sort);
  WallFilter withSort(WallSort sort) => WallFilter(tier: tier, genres: genres, from: from, to: to, sort: sort);
  WallFilter toggleGenre(Genre genre) => WallFilter(
    tier: tier,
    genres: genres.contains(genre) ? genres.difference({genre}) : {...genres, genre},
    from: from,
    to: to,
    sort: sort,
  );

  List<WallAlbum> apply(Iterable<WallAlbum> albums) {
    int byTitle(WallAlbum a, WallAlbum b) => _sortTitle(a).compareTo(_sortTitle(b));
    int byYear(WallAlbum a, WallAlbum b) => a.year == b.year ? byTitle(a, b) : a.year.compareTo(b.year);
    return albums.where(_shows).toList()..sort(switch (sort) {
      .oldest => byYear,
      .newest => (a, b) => byYear(b, a),
      .title => byTitle,
    });
  }

  bool _shows(WallAlbum album) =>
      tier.includes(album.tier) &&
      (genres.isEmpty || album.genres.any(genres.contains)) &&
      album.year >= (from ?? album.year) &&
      album.year <= (to ?? album.year);

  static String _sortTitle(WallAlbum album) => album.title.toLowerCase().replaceFirst(RegExp('^(the|a|an) '), '');

  /// The address for this view, such as `/?tier=perfect`.
  String toPath() {
    final query = {
      if (tier != .ten) 'tier': tier.name,
      if (genres.isNotEmpty) 'genre': [for (final genre in genres) genre.name].join(','),
      if (from != null) 'from': '$from',
      if (to != null) 'to': '$to',
      if (sort != .oldest) 'sort': sort.name,
    };
    return query.isEmpty ? '/' : '/?${[for (final entry in query.entries) '${entry.key}=${entry.value}'].join('&')}';
  }
}
