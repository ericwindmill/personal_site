import 'dart:io';

import 'package:markdown/markdown.dart';
import 'package:yaml/yaml.dart';

import 'highlight.dart';
import 'writing_item.dart';

/// A blog post, read from a Markdown file in `posts/`.
class Post {
  const Post({
    required this.slug,
    required this.title,
    required this.date,
    required this.summary,
    required this.tags,
    required this.html,
  });

  /// Parses a post. Throws a [FormatException] naming [slug] if the front matter is wrong,
  /// so a bad post fails the build instead of publishing half-finished.
  factory Post.parse(String slug, String source) {
    final match = RegExp(r'^---\r?\n(.*?)\r?\n---\r?\n(.*)$', dotAll: true).firstMatch(source);
    final front = match == null ? null : loadYaml(match.group(1)!);
    if (front is! YamlMap) throw FormatException('posts/$slug.md needs front matter between --- lines');

    String field(String name) => switch (front[name]) {
      final Object value when '$value'.trim().isNotEmpty => '$value'.trim(),
      _ => throw FormatException('posts/$slug.md is missing "$name"'),
    };

    final date = DateTime.tryParse(field('date'));
    if (date == null) throw FormatException('posts/$slug.md needs a date like 2026-12-31');

    return Post(
      slug: slug,
      title: field('title'),
      date: date,
      summary: field('summary'),
      tags: [for (final tag in front['tags'] as YamlList? ?? const []) '$tag'],
      html: markdownToHtml(
        match!.group(2)!,
        extensionSet: ExtensionSet.gitHubWeb,
        blockSyntaxes: const [HighlightedCodeSyntax()],
      ),
    );
  }

  final String slug;
  final String title;
  final DateTime date;
  final String summary;
  final List<String> tags;
  final String html;

  String get path => '/writing/$slug';

  WritingItem get item => WritingItem(
    kind: .post,
    title: title,
    url: path,
    label: 'Post',
    date: date.toIso8601String().substring(0, 10),
  );
}

/// Every post, newest first.
List<Post> loadPosts([String folder = 'posts']) {
  final directory = Directory(folder);
  if (!directory.existsSync()) return const [];
  return [
    for (final file in directory.listSync().whereType<File>())
      if (file.uri.pathSegments.last case final name when name.endsWith('.md') && name != 'README.md')
        Post.parse(name.substring(0, name.length - 3), file.readAsStringSync()),
  ]..sort((a, b) => b.date.compareTo(a.date));
}
