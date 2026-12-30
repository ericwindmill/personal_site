import 'dart:io';

import 'package:perfect_albums/content/catalog.dart';
import 'package:perfect_albums/content/feed.dart';

/// Writes the RSS feed to `web/feed.xml`. The deploy runs this before each build, so the feed isn't saved in git.
void main() => File('web/feed.xml').writeAsStringSync(rssFeed(Catalog.load()));
