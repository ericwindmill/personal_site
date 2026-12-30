import 'album.dart';

enum SortField {
  tier('by tier'),
  year('by year'),
  title('A to Z');

  const SortField(this.label);

  final String label;
}

enum WallSort {
  tier(.tier, 'Perfect first'),
  tierReversed(.tier, 'Perfect last', isReversed: true),
  oldest(.year, 'Oldest first'),
  newest(.year, 'Newest first', isReversed: true),
  title(.title, 'A to Z'),
  titleReversed(.title, 'Z to A', isReversed: true);

  const WallSort(this.field, this.label, {this.isReversed = false});

  /// The way a field is sorted until it's turned around.
  factory WallSort.by(SortField field) => values.firstWhere((sort) => sort.field == field && !sort.isReversed);

  final SortField field;
  final String label;
  final bool isReversed;

  WallSort get reversed => values.firstWhere((sort) => sort.field == field && sort.isReversed != isReversed);
}

enum WallLayout { grid, list }

/// A run of albums in the list that share a year, a first letter or a tier.
/// The mark is a label short enough for the strip beside the list.
typedef WallSection = ({String label, String mark, int start, int count});

/// Which albums the wall shows, in what order, and how they're laid out. Kept in the page's address so a view can be shared.
class WallFilter {
  const WallFilter({
    this.tier = .ten,
    this.genres = const {},
    this.from,
    this.to,
    this.sort = .tier,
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
    sort: WallSort.values.asNameMap()[query['sort']] ?? .tier,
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
      // Oldest first inside each tier, whichever way the tiers go.
      .tier => (a, b) => a.tier == b.tier ? byYear(a, b) : b.tier.index.compareTo(a.tier.index),
      .tierReversed => (a, b) => a.tier == b.tier ? byYear(a, b) : a.tier.index.compareTo(b.tier.index),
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
      final label = switch (sort.field) {
        .year => '${album.year}',
        .title => _firstLetter(album),
        .tier => album.tier.label,
      };
      if (sections.lastOrNull case final last? when last.label == label) {
        sections.last = (label: label, mark: last.mark, start: last.start, count: last.count + 1);
      } else {
        final mark = sort.field != .tier
            ? label
            : switch (album.tier) {
                .ten => '10',
                .masterpiece => 'M',
                .perfect => '★',
              };
        sections.add((label: label, mark: mark, start: i, count: 1));
      }
    }
    return sections;
  }

  /// Titles that start with a number or a symbol share a "#".
  static String _firstLetter(AlbumEntry album) {
    final first = _sortTitle(album)[0].toUpperCase();
    return first.toLowerCase() == first ? '#' : first;
  }

  /// The address for this view, such as `/wall?tier=perfect`.
  String toPath() {
    final query = {
      if (tier != .ten) 'tier': tier.name,
      if (genres.isNotEmpty) 'genre': [for (final genre in genres) genre.name].join(','),
      if (from != null) 'from': '$from',
      if (to != null) 'to': '$to',
      if (sort != .tier) 'sort': sort.name,
      if (layout != .grid) 'view': layout.name,
    };
    return query.isEmpty
        ? '/wall'
        : '/wall?${[for (final entry in query.entries) '${entry.key}=${entry.value}'].join('&')}';
  }
}
