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
        'Built mobile apps in Flutter before its 1.0 release, along with web apps in AngularDart '
        'and backend services in Go.',
    color: sky,
  ),
  (
    company: 'Greenbits',
    role: 'Software Engineer',
    from: 2018,
    about:
        'Led the ground-up rewrite of a retail point-of-sale app for iOS in Flutter. Also built and open-sourced '
        '[Brick](https://github.com/GetDutchie/brick), an offline-first data library for Dart and Flutter.',
    color: rose,
  ),
  (
    company: 'Discovery Inc',
    role: 'Software Development Engineer II',
    from: 2020,
    about:
        'Built backend services for the streaming infrastructure behind Discovery+, and the internal web tools '
        'that engineering teams used to run them.',
    color: apricot,
  ),
  (
    company: 'Google',
    role: 'Senior Developer Relations Engineer, Dart and Flutter',
    from: 2022,
    about:
        'I build [Flutter Bench](https://flutter.dev/flutterbench) and the '
        '[open source evals](https://github.com/flutter/evals) that came before it. I also defined Flutter’s '
        '[app architecture guidance](https://docs.flutter.dev/app-architecture), look after its sample apps, '
        'and build parts of its website in Jaspr.',
    color: orange,
  ),
];

/// The year after [jobs]`[index]` ended, or null if it's the current one.
int? endOf(int index) => index + 1 < jobs.length ? jobs[index + 1].from : null;
