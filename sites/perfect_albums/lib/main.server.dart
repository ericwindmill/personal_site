/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;

import 'package:jaspr/dom.dart';
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';

import 'app.dart';
import 'content/site.dart';
// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';
import 'theme.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    Document(
      title: siteName,
      lang: 'en',
      head: [
        // Runs before anything is drawn, so the star wipe can cover the page.
        script(src: '/arrive.js'),
        link(rel: 'icon', href: '/images/icon.svg', type: 'image/svg+xml'),
        link(rel: 'preconnect', href: 'https://fonts.googleapis.com'),
        link(rel: 'preconnect', href: 'https://fonts.gstatic.com', attributes: {'crossorigin': ''}),
        link(rel: 'stylesheet', href: fontsUrl),
      ],
      body: const App(),
    ),
  );
}
