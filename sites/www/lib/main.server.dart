/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;

import 'package:jaspr/dom.dart';
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';

import 'app.dart';
import 'content/highlight.dart';
import 'content/site.dart';
// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';
import 'theme.dart';

Future<void> main() async {
  Jaspr.initializeApp(options: defaultServerOptions);
  await initializeHighlighting();

  runApp(
    Document(
      title: siteName,
      lang: 'en',
      head: [
        link(rel: 'icon', href: '/images/icon.svg', type: 'image/svg+xml'),
        link(rel: 'alternate', href: '/feed.xml', type: 'application/atom+xml', attributes: {'title': siteName}),
        link(rel: 'preconnect', href: 'https://fonts.googleapis.com'),
        link(rel: 'preconnect', href: 'https://fonts.gstatic.com', attributes: {'crossorigin': ''}),
        link(rel: 'stylesheet', href: fontsUrl),
      ],
      body: const App(),
    ),
  );
}
