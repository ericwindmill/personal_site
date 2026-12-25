// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:www/components/perfect_albums_link.dart'
    deferred as _perfect_albums_link;
import 'package:www/components/timeline.dart' deferred as _timeline;
import 'package:www/components/writing_list.dart' deferred as _writing_list;
import 'package:www/content/writing_item.dart' as _writing_item;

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
  'perfect_albums_link': ClientLoader(
    (p) => _perfect_albums_link.PerfectAlbumsLink(),
    loader: _perfect_albums_link.loadLibrary,
    libraryId: kDebugMode
        ? 'package:www/components/perfect_albums_link.dart'
        : null,
  ),
  'timeline': ClientLoader(
    (p) => _timeline.Timeline(
      year: p.get<int>('year'),
      month: p.get<int>('month'),
    ),
    loader: _timeline.loadLibrary,
    libraryId: kDebugMode ? 'package:www/components/timeline.dart' : null,
  ),
  'writing_list': ClientLoader(
    (p) => _writing_list.WritingList(
      items: p
          .get<List<Object?>>('items')
          .cast<Map<String, dynamic>>()
          .map((i) => _writing_item.WritingItem.fromMap(i))
          .toList(),
    ),
    loader: _writing_list.loadLibrary,
    libraryId: kDebugMode ? 'package:www/components/writing_list.dart' : null,
  ),
};
