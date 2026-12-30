import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import 'icons.dart';

/// Opens a random album, from pages other than the home page and the wall.
@client
class RandomLink extends StatelessComponent {
  const RandomLink({required this.paths, super.key});

  /// Where it can land.
  final List<String> paths;

  @override
  Component build(BuildContext context) {
    return button(
      type: .button,
      classes: 'round',
      attributes: {'aria-label': 'Random review', 'title': 'Random review'},
      onClick: () => web.window.location.href = paths[Random().nextInt(paths.length)],
      const [Icons.shuffle],
    );
  }
}
