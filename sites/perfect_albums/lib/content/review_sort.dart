import 'album.dart';

enum ReviewSortField {
  written('by review date'),
  released('by release date');

  const ReviewSortField(this.label);

  final String label;
}

/// The order of the reviews. Kept in the page's address so it can be shared.
enum ReviewSort {
  newestReview(.written, 'Newest review first'),
  oldestReview(.written, 'Oldest review first', isReversed: true),
  newestAlbum(.released, 'Newest album first'),
  oldestAlbum(.released, 'Oldest album first', isReversed: true);

  const ReviewSort(this.field, this.label, {this.isReversed = false});

  /// The way a field is sorted until it's turned around.
  factory ReviewSort.by(ReviewSortField field) => values.firstWhere((sort) => sort.field == field && !sort.isReversed);

  factory ReviewSort.fromQuery(Map<String, String> query) => values.asNameMap()[query['sort']] ?? .newestReview;

  final ReviewSortField field;
  final String label;
  final bool isReversed;

  ReviewSort get reversed => values.firstWhere((sort) => sort.field == field && sort.isReversed != isReversed);

  List<AlbumEntry> apply(Iterable<AlbumEntry> reviews) {
    int byWritten(AlbumEntry a, AlbumEntry b) => a.written!.compareTo(b.written!);
    // Albums from the same year go by when they were written about.
    int byYear(AlbumEntry a, AlbumEntry b) => a.year == b.year ? byWritten(a, b) : a.year.compareTo(b.year);
    return reviews.toList()..sort(switch (this) {
      .newestReview => (a, b) => byWritten(b, a),
      .oldestReview => byWritten,
      .newestAlbum => (a, b) => byYear(b, a),
      .oldestAlbum => byYear,
    });
  }

  /// The address for this order, such as `/?sort=newestAlbum`.
  String toPath() => this == .newestReview ? '/' : '/?sort=$name';
}
