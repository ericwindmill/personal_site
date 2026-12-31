import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_router/jaspr_router.dart';

import 'content/catalog.dart';
import 'content/site.dart';
import 'pages/album.dart';
import 'pages/not_found.dart';
import 'pages/reviews.dart';
import 'pages/wall.dart';

/// Every page of the site. Each route is pre-rendered to a file by `jaspr build`.
class App extends StatelessComponent {
  const App({super.key});

  @override
  Component build(BuildContext context) {
    final catalog = Catalog.load();
    final paths = [for (final album in catalog.reviews) album.path];

    return Router(
      routes: [
        Route(
          path: '/',
          builder: (_, _) => _Page(
            path: '/',
            title: siteName,
            child: ReviewsPage([for (final album in catalog.reviews) catalog.entry(album, withOthers: true)]),
          ),
        ),
        Route(
          path: '/wall',
          builder: (_, _) => _Page(
            path: '/wall',
            title: 'All albums | $siteName',
            child: WallPage([for (final album in catalog.albums) catalog.entry(album)]),
          ),
        ),
        for (final album in catalog.reviews)
          Route(
            path: album.path,
            builder: (_, _) => _Page(
              path: album.path,
              title: '${album.title} by ${catalog.artistNames(album)} | $siteName',
              description: 'A perfect album from ${album.year}.',
              cover: album.cover,
              child: AlbumPage(
                catalog.entry(album, withOthers: true),
                otherPaths: [
                  for (final path in paths)
                    if (path != album.path) path,
                ],
              ),
            ),
          ),
        // Firebase Hosting serves this file for unknown paths.
        Route(
          path: '/404.html',
          builder: (_, _) => _Page(
            path: '/404',
            title: 'Not found | $siteName',
            child: NotFoundPage(paths: paths),
          ),
        ),
      ],
    );
  }
}

/// Adds the title and link preview tags to a page.
class _Page extends StatelessComponent {
  const _Page({
    required this.path,
    required this.title,
    required this.child,
    this.description = siteDescription,
    this.cover,
  });

  final String path;
  final String title;
  final String description;

  /// Shown in link previews. Pages without one get the picture of the site's name.
  final String? cover;
  final Component child;

  @override
  Component build(BuildContext context) {
    final properties = {
      'og:title': title,
      'og:description': description,
      'og:type': 'website',
      'og:url': '$siteUrl$path',
      'og:site_name': siteName,
      'og:image': '$siteUrl${cover ?? '/images/preview.png'}',
      'og:image:alt': cover == null ? siteName : 'The album’s cover',
    };
    return .fragment([
      Document.head(
        title: title,
        meta: {'description': description, 'twitter:card': cover == null ? 'summary_large_image' : 'summary'},
        children: [
          link(rel: 'canonical', href: '$siteUrl$path'),
          link(rel: 'alternate', type: 'application/rss+xml', href: '/feed.xml', attributes: {'title': siteName}),
          for (final MapEntry(:key, :value) in properties.entries) meta(attributes: {'property': key}, content: value),
        ],
      ),
      child,
    ]);
  }
}
