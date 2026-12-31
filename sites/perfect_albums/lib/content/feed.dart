import 'dart:convert';

import 'catalog.dart';
import 'site.dart';

/// The reviews as an RSS feed, newest first, with their whole write-ups.
String rssFeed(Catalog catalog) {
  final escape = const HtmlEscape(HtmlEscapeMode.element).convert;
  final items = [
    for (final album in catalog.reviews)
      '''
    <item>
      <title>${escape('${album.title} by ${catalog.artistNames(album)}')}</title>
      <link>$siteUrl${album.path}</link>
      <guid>$siteUrl${album.path}</guid>
      <pubDate>${_date(album.written!)}</pubDate>
      <description>${escape('<p>${escape(album.title)} is a perfect album. ★</p>\n${_withFullAddresses(album.html)}')}</description>
    </item>
''',
  ];
  return '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>${escape(siteName)}</title>
    <link>$siteUrl/</link>
    <description>${escape(siteDescription)}</description>
    <language>en</language>
    <atom:link href="$siteUrl/feed.xml" rel="self" type="application/rss+xml"/>
${items.join()}  </channel>
</rss>
''';
}

/// Feed readers don't know which site `/images/…` is on.
String _withFullAddresses(String html) =>
    html.replaceAllMapped(RegExp(r'(src|href)="/(?!/)'), (match) => '${match[1]}="$siteUrl/');

String _date(DateTime day) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int number) => '$number'.padLeft(2, '0');
  return '${days[day.weekday - 1]}, ${two(day.day)} ${months[day.month - 1]} ${day.year} '
      '${two(day.hour)}:${two(day.minute)}:00 GMT';
}
