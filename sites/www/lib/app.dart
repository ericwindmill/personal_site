import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_router/jaspr_router.dart';

import 'content/feed.dart';
import 'content/links.dart';
import 'content/posts.dart';
import 'content/site.dart';
import 'pages/home.dart';
import 'pages/not_found.dart';
import 'pages/post.dart';
import 'pages/writing.dart';

/// Every page of the site. Each route is pre-rendered to a file by `jaspr build`.
class App extends StatelessComponent {
  const App({super.key});

  @override
  Component build(BuildContext context) {
    final posts = loadPosts();
    final dated = [for (final post in posts) post.item, ...publishedElsewhere]
      ..sort((left, right) => right.date!.compareTo(left.date!));
    final writing = [...pinnedWriting, ...dated];

    return Router(
      routes: [
        Route(
          path: '/',
          builder: (_, _) => _Page(
            path: '/',
            title: siteName,
            child: HomePage(writing: writing),
          ),
        ),
        Route(
          path: '/writing',
          builder: (_, _) => _Page(
            path: '/writing',
            title: '$writingTitle | $siteName',
            child: WritingPage(writing: writing),
          ),
        ),
        for (final post in posts)
          Route(
            path: post.path,
            builder: (_, _) => _Page(
              path: post.path,
              title: '${post.title} | $siteName',
              description: post.summary,
              isPost: true,
              child: PostPage(post),
            ),
          ),
        // Firebase Hosting serves this file for unknown paths.
        Route(
          path: '/404.html',
          builder: (_, _) => const _Page(path: '/404', title: 'Not found | $siteName', child: NotFoundPage()),
        ),
        Route(
          path: '/feed.xml',
          builder: (context, _) {
            context.setHeader('content-type', 'application/atom+xml; charset=utf-8');
            context.setStatusCode(200, responseBody: atomFeed(posts, builtAt: DateTime.now()));
            return const Component.empty();
          },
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
    this.isPost = false,
  });

  final String path;
  final String title;
  final String description;
  final bool isPost;
  final Component child;

  @override
  Component build(BuildContext context) {
    final properties = {
      'og:title': title,
      'og:description': description,
      'og:type': isPost ? 'article' : 'website',
      'og:url': '$siteUrl$path',
      'og:site_name': siteName,
      'og:image': '$siteUrl/images/preview.png',
      'og:image:width': '1200',
      'og:image:height': '630',
      'og:image:alt': 'A windmill over a field of tulips at sunset',
    };
    return .fragment([
      Document.head(
        title: title,
        meta: {'description': description, 'twitter:card': 'summary_large_image'},
        children: [
          link(rel: 'canonical', href: '$siteUrl$path'),
          for (final MapEntry(:key, :value) in properties.entries) meta(attributes: {'property': key}, content: value),
        ],
      ),
      child,
    ]);
  }
}
