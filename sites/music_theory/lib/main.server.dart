/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;

import 'package:jaspr/dom.dart';
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';

// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';
import 'staff/sandbox.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    Document(
      title: 'Playable staff',
      lang: 'en',
      meta: {'viewport': 'width=device-width, initial-scale=1', 'robots': 'noindex'},
      head: [link(rel: 'icon', href: 'images/icon.svg', type: 'image/svg+xml')],
      body: const Sandbox(),
    ),
  );
}
