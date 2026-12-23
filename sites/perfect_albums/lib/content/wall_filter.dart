import 'album.dart';

enum WallSort {
  oldest('Oldest first'),
  newest('Newest first'),
  title('A to Z'),
  titleReversed('Z to A');

  const WallSort(this.label);

  final String label;

  bool get isByTitle => this == title || this == titleReversed;
  bool get isReversed => this == newest || this == titleReversed;

  WallSort get reversed => switch (this) {
    oldest => newest,
    newest => oldest,
    title => titleReversed,
    titleReversed => title,
  };
}

enum WallLayout { grid, list }

/// A run of albums in the list that share a year or a first letter.
typedef WallSection = ({String label, int start, int count});

/// Which albums the wall shows, in what order, and how they're laid out. Kept in the page's address so a view can be shared.
class WallFilter {
  const WallFilter({
    this.tier = .ten,
    this.genres = const {},
    this.from,
    this.to,
    this.sort = .oldest,
    this.layout = .grid,
  });

  /// Ignores anything it doesn't recognize, since people can type whatever they like in an address.
  factory WallFilter.fromQuery(Map<String, String> query) => WallFilter(
    tier: Tier.values.asNameMap()[query['tier']] ?? .ten,
    genres: {
      for (final name in (query['genre'] ?? '').split(',')) ?Genre.values.asNameMap()[name],
    },
    from: parseYear(query['from'] ?? ''),
    to: parseYear(query['to'] ?? ''),
    sort: WallSort.values.asNameMap()[query['sort']] ?? .oldest,
    layout: WallLayout.values.asNameMap()[query['view']] ?? .grid,
  );

  final Tier tier;

  /// Albums that are all of these at once show. Empty means every album.
  final Set<Genre> genres;
  final int? from;
  final int? to;
  final WallSort sort;
  final WallLayout layout;

  /// Whether anything is hidden from the wall.
  bool get isActive => tier != .ten || genres.isNotEmpty || from != null || to != null;

  static int? parseYear(String text) => RegExp(r'^\d{4}$').hasMatch(text) ? int.parse(text) : null;

  /// How many choices are narrowing it down.
  int get count => (tier == .ten ? 0 : 1) + genres.length + (from == null && to == null ? 0 : 1);

  WallFilter withTier(Tier tier) => _copy(tier: tier);
  WallFilter withSort(WallSort sort) => _copy(sort: sort);
  WallFilter withLayout(WallLayout layout) => _copy(layout: layout);
  WallFilter withYears(int? from, int? to) =>
      WallFilter(tier: tier, genres: genres, from: from, to: to, sort: sort, layout: layout);
  WallFilter toggleGenre(Genre genre) =>
      _copy(genres: genres.contains(genre) ? genres.difference({genre}) : {...genres, genre});

  /// Everything showing, with the same order and layout.
  WallFilter cleared() => WallFilter(sort: sort, layout: layout);

  WallFilter _copy({Tier? tier, Set<Genre>? genres, WallSort? sort, WallLayout? layout}) => WallFilter(
    tier: tier ?? this.tier,
    genres: genres ?? this.genres,
    from: from,
    to: to,
    sort: sort ?? this.sort,
    layout: layout ?? this.layout,
  );

  List<AlbumEntry> apply(Iterable<AlbumEntry> albums) {
    int byTitle(AlbumEntry a, AlbumEntry b) => _sortTitle(a).compareTo(_sortTitle(b));
    int byYear(AlbumEntry a, AlbumEntry b) => a.year == b.year ? byTitle(a, b) : a.year.compareTo(b.year);
    return albums.where(_shows).toList()..sort(switch (sort) {
      .oldest => byYear,
      .newest => (a, b) => byYear(b, a),
      .title => byTitle,
      .titleReversed => (a, b) => byTitle(b, a),
    });
  }

  bool _shows(AlbumEntry album) =>
      tier.includes(album.tier) &&
      album.genres.toSet().containsAll(genres) &&
      album.year >= (from ?? album.year) &&
      album.year <= (to ?? album.year);

  static String _sortTitle(AlbumEntry album) => album.title.toLowerCase().replaceFirst(RegExp('^(the|a|an) '), '');

  /// Splits [shown], which is already in order, by whatever it is sorted by.
  List<WallSection> sections(List<AlbumEntry> shown) {
    final sections = <WallSection>[];
    for (final (i, album) in shown.indexed) {
      final label = sort.isByTitle ? _firstLetter(album) : '${album.year}';
      if (sections.lastOrNull case (label: final last, :final start, :final count) when last == label) {
        sections.last = (label: label, start: start, count: count + 1);
      } else {
        sections.add((label: label, start: i, count: 1));
      }
    }
    return sections;
  }

  /// Titles that start with a number or a symbol share a "#".
  static String _firstLetter(AlbumEntry album) {
    final first = _sortTitle(album)[0].toUpperCase();
    return first.toLowerCase() == first ? '#' : first;
  }

  /// The address for this view, such as `/?tier=perfect`.
  String toPath() {
    final query = {
      if (tier != .ten) 'tier': tier.name,
      if (genres.isNotEmpty) 'genre': [for (final genre in genres) genre.name].join(','),
      if (from != null) 'from': '$from',
      if (to != null) 'to': '$to',
      if (sort != .oldest) 'sort': sort.name,
      if (layout != .grid) 'view': layout.name,
    };
    return query.isEmpty ? '/' : '/?${[for (final entry in query.entries) '${entry.key}=${entry.value}'].join('&')}';
  }
}
