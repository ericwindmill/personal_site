// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:perfect_albums/components/back_link.dart'
    deferred as _back_link;
import 'package:perfect_albums/components/random_link.dart'
    deferred as _random_link;
import 'package:perfect_albums/components/review_tabs.dart'
    deferred as _review_tabs;
import 'package:perfect_albums/components/wall.dart' deferred as _wall;
import 'package:perfect_albums/components/wordmark.dart' deferred as _wordmark;
import 'package:perfect_albums/content/album.dart' as _album;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(clients: _$clients);

// A top-level function, so hot reload picks up added or removed clients.
Map<String, ClientLoader> _$clients() => {
  'back_link': ClientLoader(
    (p) => _back_link.BackLink(),
    loader: _back_link.loadLibrary,
    libraryId: kDebugMode
        ? 'package:perfect_albums/components/back_link.dart'
        : null,
  ),
  'random_link': ClientLoader(
    (p) => _random_link.RandomLink(
      paths: p.get<List<Object?>>('paths').cast<String>(),
    ),
    loader: _random_link.loadLibrary,
    libraryId: kDebugMode
        ? 'package:perfect_albums/components/random_link.dart'
        : null,
  ),
  'review_tabs': ClientLoader(
    (p) => _review_tabs.ReviewTabs(
      paths: p.get<List<Object?>>('paths').cast<String>(),
    ),
    loader: _review_tabs.loadLibrary,
    libraryId: kDebugMode
        ? 'package:perfect_albums/components/review_tabs.dart'
        : null,
  ),
  'wall': ClientLoader(
    (p) => _wall.Wall(
      albums: p
          .get<List<Object?>>('albums')
          .cast<Map<String, dynamic>>()
          .map((i) => _album.AlbumEntry.fromMap(i))
          .toList(),
    ),
    loader: _wall.loadLibrary,
    libraryId: kDebugMode
        ? 'package:perfect_albums/components/wall.dart'
        : null,
  ),
  'wordmark': ClientLoader(
    (p) => _wordmark.Wordmark(hasIntro: p.get<bool>('hasIntro')),
    loader: _wordmark.loadLibrary,
    libraryId: kDebugMode
        ? 'package:perfect_albums/components/wordmark.dart'
        : null,
  ),
};
