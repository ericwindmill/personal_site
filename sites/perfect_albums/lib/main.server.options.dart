// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:perfect_albums/components/album_view.dart' as _album_view;
import 'package:perfect_albums/components/back_link.dart' as _back_link;
import 'package:perfect_albums/components/chrome.dart' as _chrome;
import 'package:perfect_albums/components/cover.dart' as _cover;
import 'package:perfect_albums/components/icons.dart' as _icons;
import 'package:perfect_albums/components/panel.dart' as _panel;
import 'package:perfect_albums/components/pixel_fire.dart' as _pixel_fire;
import 'package:perfect_albums/components/random_link.dart' as _random_link;
import 'package:perfect_albums/components/roast.dart' as _roast;
import 'package:perfect_albums/components/scrubber.dart' as _scrubber;
import 'package:perfect_albums/components/side_tabs.dart' as _side_tabs;
import 'package:perfect_albums/components/star.dart' as _star;
import 'package:perfect_albums/components/tier_venn.dart' as _tier_venn;
import 'package:perfect_albums/components/wall.dart' as _wall;
import 'package:perfect_albums/components/wordmark.dart' as _wordmark;
import 'package:perfect_albums/pages/not_found.dart' as _not_found;
import 'package:perfect_albums/pages/wall.dart' as _pages_wall;
import 'package:perfect_albums/theme.dart' as _theme;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _back_link.BackLink: ClientTarget<_back_link.BackLink>('back_link'),
    _random_link.RandomLink: ClientTarget<_random_link.RandomLink>(
      'random_link',
      params: __random_linkRandomLink,
    ),
    _wall.Wall: ClientTarget<_wall.Wall>('wall', params: __wallWall),
    _wordmark.Wordmark: ClientTarget<_wordmark.Wordmark>('wordmark'),
  },
  styles: () => [
    ..._theme.styles,
    ..._icons.iconStyles,
    ..._album_view.AlbumView.styles,
    ..._back_link.BackLink.styles,
    ..._chrome.SiteFooter.styles,
    ..._chrome.SiteHeader.styles,
    ..._cover.Cover.styles,
    ..._panel.Panel.styles,
    ..._pixel_fire.PixelFire.styles,
    ..._roast.Roast.styles,
    ..._scrubber.Scrubber.styles,
    ..._side_tabs.SideTabs.styles,
    ..._star.TierName.styles,
    ..._tier_venn.TierVenn.styles,
    ..._wall.Wall.styles,
    ..._wordmark.Wordmark.styles,
    ..._not_found.NotFoundPage.styles,
    ..._pages_wall.WallPage.styles,
  ],
);

Map<String, Object?> __random_linkRandomLink(_random_link.RandomLink c) => {
  'paths': c.paths,
};
Map<String, Object?> __wallWall(_wall.Wall c) => {
  'albums': c.albums.map((i) => i.toMap()).toList(),
};
