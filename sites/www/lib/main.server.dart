/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;

import 'package:jaspr/dom.dart';
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';

import 'app.dart';
import 'data/cv.dart' as cv;
// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';

const _fonts =
    'https://fonts.googleapis.com/css2'
    '?family=Google+Sans:wght@400;500;700'
    '&family=Google+Sans+Display:wght@400'
    '&family=Google+Sans+Text:wght@400;500;700'
    '&family=Google+Sans+Mono:wght@400'
    '&display=swap';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    Document(
      title: cv.name,
      lang: 'en',
      meta: {'description': '${cv.name} – ${cv.tagline}'},
      head: [
        link(rel: 'preconnect', href: 'https://fonts.googleapis.com'),
        link(rel: 'preconnect', href: 'https://fonts.gstatic.com', attributes: {'crossorigin': ''}),
        link(rel: 'stylesheet', href: _fonts),
      ],
      body: const App(),
    ),
  );
}
