import 'package:test/test.dart';
import 'package:www/content/feed.dart';
import 'package:www/content/highlight.dart';
import 'package:www/content/jobs.dart';
import 'package:www/content/links.dart';
import 'package:www/content/posts.dart';
import 'package:www/content/writing_item.dart';

const _source = '''
---
title: Types & <things>
date: 2026-12-21
summary: A summary.
tags: [Dart, type]
---

Hello *there*.

> [!NOTE]
> An aside.

```dart
final x = List<int>.empty(); // a & b
final y = 1;
```
''';

void main() {
  setUpAll(initializeHighlighting);

  test('parses a post', () {
    final post = Post.parse('types', _source);
    expect(post.path, '/writing/types');
    expect(post.date, DateTime(2026, 12, 21));
    expect(post.tags, ['Dart', 'type']);
    expect(post.html, contains('<em>there</em>'));
    expect(post.html, contains('markdown-alert'));
    expect(post.item.year, '2026');
  });

  test('highlights Dart and escapes it exactly once', () {
    final html = Post.parse('types', _source).html;
    expect(html, contains('<span class="tok-comment">// a &amp; b</span>'));
    expect(html, contains('&lt;'));
    expect(html, isNot(contains('&amp;lt;')));
    // No raw line breaks inside code, or Jaspr would indent them.
    expect(RegExp('<pre>.*</pre>').hasMatch(html), isTrue);
  });

  test('a post without a title fails, naming the file', () {
    final source = _source.replaceFirst(RegExp('title: .*\n'), '');
    expect(
      () => Post.parse('types', source),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('posts/types.md'))),
    );
  });

  test('the feed escapes titles', () {
    final feed = atomFeed([Post.parse('types', _source)], builtAt: DateTime(2026));
    expect(feed, contains('<title>Types &amp; &lt;things&gt;</title>'));
    expect(feed, contains('<id>https://ericwindmill.com/writing/types</id>'));
  });

  test('jobs are in order and links are dated', () {
    final starts = [for (final job in jobs) job.from];
    expect(starts, [...starts]..sort());
    expect(publishedElsewhere.every((item) => DateTime.tryParse(item.date ?? '') != null), isTrue);
  });

  test('pinned items survive the trip to the client, with or without a date', () {
    expect(pinnedWriting.every((item) => item.pinned), isTrue);
    final sent = [for (final item in pinnedWriting) WritingItem.fromMap(item.toMap())];
    expect(sent.map((item) => item.pinned), everyElement(isTrue));
    expect(sent.map((item) => item.note), ['Blog about my favorite albums', 'Book, 2020']);
  });
}
