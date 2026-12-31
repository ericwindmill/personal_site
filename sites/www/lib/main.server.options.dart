// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:www/components/chrome.dart' as _chrome;
import 'package:www/components/link_list.dart' as _link_list;
import 'package:www/components/perfect_albums_link.dart'
    as _perfect_albums_link;
import 'package:www/components/timeline.dart' as _timeline;
import 'package:www/components/windmill.dart' as _windmill;
import 'package:www/components/writing_list.dart' as _writing_list;
import 'package:www/pages/home.dart' as _home;
import 'package:www/pages/post.dart' as _post;
import 'package:www/pages/writing.dart' as _writing;
import 'package:www/theme.dart' as _theme;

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
    _perfect_albums_link.PerfectAlbumsLink:
        ClientTarget<_perfect_albums_link.PerfectAlbumsLink>(
          'perfect_albums_link',
        ),
    _timeline.Timeline: ClientTarget<_timeline.Timeline>(
      'timeline',
      params: __timelineTimeline,
    ),
    _writing_list.WritingList: ClientTarget<_writing_list.WritingList>(
      'writing_list',
      params: __writing_listWritingList,
    ),
  },
  styles: () => [
    ..._theme.styles,
    ..._chrome.Banner.styles,
    ..._chrome.SiteFooter.styles,
    ..._chrome.SiteNav.styles,
    ..._link_list.LinkList.styles,
    ..._perfect_albums_link.PerfectAlbumsLink.styles,
    ..._timeline.Timeline.styles,
    ..._windmill.SunsetScene.styles,
    ..._windmill.TulipRow.styles,
    ..._writing_list.WritingList.styles,
    ..._home.HomePage.styles,
    ..._post.PostPage.styles,
    ..._writing.WritingPage.styles,
  ],
);

Map<String, Object?> __timelineTimeline(_timeline.Timeline c) => {
  'year': c.year,
  'month': c.month,
};
Map<String, Object?> __writing_listWritingList(_writing_list.WritingList c) => {
  'items': c.items.map((i) => i.toMap()).toList(),
};
