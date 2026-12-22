import 'posts.dart';
import 'site.dart';

/// An Atom feed of the blog posts on this site.
String atomFeed(List<Post> posts, {required DateTime builtAt}) {
  String escape(String text) =>
      text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
  String time(DateTime date) => DateTime.utc(date.year, date.month, date.day).toIso8601String();

  return '''
<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>$siteName</title>
  <id>$siteUrl/</id>
  <link href="$siteUrl/"/>
  <link rel="self" href="$siteUrl/feed.xml"/>
  <updated>${time(posts.firstOrNull?.date ?? builtAt)}</updated>
  <author><name>$siteName</name></author>
${[
    for (final post in posts) '''
  <entry>
    <title>${escape(post.title)}</title>
    <id>$siteUrl${post.path}</id>
    <link href="$siteUrl${post.path}"/>
    <updated>${time(post.date)}</updated>
    <summary>${escape(post.summary)}</summary>
    <content type="html">${escape(post.html)}</content>
  </entry>
''',
  ].join()}</feed>
''';
}
