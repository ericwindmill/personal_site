import '../theme.dart';

typedef Job = ({
  String company,
  String role,

  /// First calendar year in the role. A job runs until the next one starts.
  int from,

  /// Rich text, see `rich_text.dart`.
  String about,
  String color,
});

/// Oldest first, the way the timeline reads.
const jobs = <Job>[
  (
    company: 'AppTree',
    role: 'Software Engineer',
    from: 2016,
    about:
        'Built a low-code app generator in Flutter (before its 1.0 release) '
        'along with web apps in AngularDart and backend services in Go.',
    color: sky,
  ),
  (
    company: 'Greenbits',
    role: 'Software Engineer',
    from: 2018,
    about: 'Led the ground-up rewrite of a retail point-of-sale app for iOS in Flutter.',
    color: rose,
  ),
  (
    company: 'Discovery Inc',
    role: 'Software Engineer',
    from: 2020,
    about:
        'Built backend services for the streaming infrastructure behind Discovery+ (now HBO Max) '
        'and worked on the internal web tools that product teams used to run them.',
    color: apricot,
  ),
  (
    company: 'Google',
    role: 'Senior Developer Relations Engineer, Dart and Flutter',
    from: 2022,
    about:
        'Recently, I worked on [Flutter Bench](https://flutter.dev/flutterbench) and the '
        '[open source evals](https://github.com/flutter/evals) that came before it. '
        'I defined Flutter’s recommended '
        '[app architecture](https://docs.flutter.dev/app-architecture), '
        'and built the [Getting Started experience](https://docs.flutter.dev/get-started) '
        'for Dart and Flutter.',
    color: orange,
  ),
];

/// The year after [jobs]`[index]` ended, or null if it's the current one.
int? endOf(int index) => index + 1 < jobs.length ? jobs[index + 1].from : null;
