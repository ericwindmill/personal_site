import 'dart:math';

import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import 'swell.dart';

/// "Play me something", on album pages.
@client
class RandomLink extends StatelessComponent {
  const RandomLink({required this.paths, super.key});

  /// Where it can land.
  final List<String> paths;

  @override
  Component build(BuildContext context) {
    return SwellButton(
      'Play me something',
      onClick: () => web.window.location.href = paths[Random().nextInt(paths.length)],
    );
  }
}
