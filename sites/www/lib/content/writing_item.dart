import 'package:jaspr/jaspr.dart';

enum WritingKind {
  post('Posts'),
  article('Articles'),
  video('Talks and videos'),
  book('Books');

  const WritingKind(this.filterLabel);

  final String filterLabel;
}

/// One line in the writing list: a post on this site, or something published elsewhere.
class WritingItem {
  const WritingItem({
    required this.kind,
    required this.title,
    required this.url,
    required this.label,
    required this.date,
  });

  final WritingKind kind;
  final String title;
  final String url;

  /// What it is and where it ran, such as "Video on YouTube".
  final String label;

  /// ISO 8601, so items sort as text.
  final String date;

  String get year => date.substring(0, 4);

  // These let the list be handed from the pre-rendered page to the client.
  @decoder
  static WritingItem fromMap(Map<String, dynamic> map) => WritingItem(
    kind: WritingKind.values.byName(map['kind'] as String),
    title: map['title'] as String,
    url: map['url'] as String,
    label: map['label'] as String,
    date: map['date'] as String,
  );

  @encoder
  Map<String, dynamic> toMap() => {'kind': kind.name, 'title': title, 'url': url, 'label': label, 'date': date};
}
