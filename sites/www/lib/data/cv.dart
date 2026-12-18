/// All of the content for the CV lives here, so updating the site is
/// mostly a matter of editing this file.
///
/// Strings in [Highlight.bullets], [summary], and [Entry] notes support a tiny
/// bit of inline markup: `[label](url)` for links and `` `code` `` for code.
library;

const name = 'Eric Windmill';

const tagline = 'Senior Developer Relations Engineer at Google, working on Dart and Flutter.';

const location = 'San Francisco, CA';

/// Swap this for a real photo (any format) in `web/images/`.
const photo = (src: 'images/portrait-placeholder.svg', alt: 'Portrait of Eric Windmill');

const summary =
    'Engineer specializing in AI evaluation infrastructure, developer tooling, '
    'and client/UI systems. I build and ship end-to-end agent benchmarking '
    'platforms, CLI tools, and production web pipelines — most recently '
    '[Flutter Bench](https://flutter.dev/flutterbench), launched across '
    'flutter.dev and Kaggle with over 1,500 graded runs across 22 agent/model '
    'configurations. I work with teams across Google, including Google DeepMind '
    'and Google Cloud, to turn real-world developer workflows into verifiable '
    'automated evaluations and scalable SDK tooling.';

typedef ProfileLink = ({String label, String url});

const links = <ProfileLink>[
  (label: 'GitHub', url: 'https://github.com/ericwindmill'),
  (label: 'Flutter', url: 'https://docs.flutter.dev'),
  (label: 'Dart', url: 'https://dart.dev'),
];

typedef Highlight = ({String heading, List<String> bullets});

typedef Job = ({
  String role,
  String company,
  String? companyUrl,
  String dates,
  String? note,
  List<Highlight> highlights,
});

const work = <Job>[
  (
    role: 'Senior Developer Relations Engineer, Dart & Flutter',
    company: 'Google',
    companyUrl: 'https://flutter.dev',
    dates: '2026 – Present',
    note: null,
    highlights: [
      (
        heading: 'AI benchmark web platform & data pipeline',
        bullets: [
          'Engineered the frontend, JSON data schema, and statistical pipeline for '
              '[flutter.dev/flutterbench](https://flutter.dev/flutterbench), keeping '
              'public benchmark data in sync with the '
              '[Kaggle Flutter Bench leaderboard](https://www.kaggle.com/benchmarks/flutter-dev/flutter-bench/leaderboard) '
              'across 1,500+ evaluation runs, 14 real-world tasks, and 22 agent/model configurations.',
          'Built responsive UI components, provider iconography, and primary/secondary '
              'sorting by `Pass@5` and `Pass^5`.',
          'Extended the scoring pipeline and schema '
              '([flutter/website#14212](https://github.com/flutter/website/pull/14212)) '
              'to compute and surface 95% confidence intervals matching Kaggle\'s aggregations.',
        ],
      ),
      (
        heading: 'Agent evaluation harness & scoring',
        bullets: [
          'Designed and built the initial Inspect AI evaluation tooling, a local evaluation '
              'CLI, and a pure-Dart Genkit evaluation prototype.',
          'Open-sourced the core evaluation framework as '
              '[flutter/evals](https://github.com/flutter/evals).',
          'Co-designed a multi-tiered scoring rubric (65% outcome / 35% quality) combining '
              'containerized Harbor execution, `dart analyze` and Dart Code Metrics static '
              'analysis, and binary LLM-as-a-judge rubrics.',
          'Established the v1 benchmark suite of 14 real-world developer tasks (5 trials each), '
              'quantifying model reliability gaps — e.g. 96% pass rate on state management vs. '
              '0–14% on Firebase, Cloud Run/Genkit, and platform adaptation — to guide SDK and '
              'MCP tooling investments.',
        ],
      ),
      (
        heading: 'Agentic ecosystem tooling & launches',
        bullets: [
          'Wrote the technical specs and author guidance for federated agent-skill plugins '
              'built on `package:skills`.',
          'Owned the launch plans for Flutter Bench and Skills CLI 1.0, recruiting package '
              'maintainers to publish early agent skills and coordinating launches with Kaggle '
              'and external partners.',
          'Co-authored [Introducing Flutter Bench](https://flutter.dev/blog/introducing-flutter-bench), '
              'defining a canonical set of Flutter/Dart developer journeys now used across '
              'product and DevRel teams.',
        ],
      ),
      (
        heading: 'Developer onboarding & advocacy',
        bullets: [
          'Built the modernized Getting Started tutorial and launch blog for Flutter 3.41.',
          'Co-authored and presented the Google I/O 2026 session on Flutter code quality, and '
              'delivered the FlutterConf LATAM 2026 opening keynote.',
          'Scripted and hosted technical deep-dive videos, including '
              '*Technique Week: Sealed Classes* and *AI Development Tools Evals*.',
        ],
      ),
    ],
  ),
  (
    role: 'Developer Relations Engineer, Dart & Flutter',
    company: 'Google',
    companyUrl: 'https://dart.dev',
    dates: '2021 – 2026',
    note: null,
    highlights: [],
  ),
  (
    role: 'Software Engineer',
    company: 'Discovery Inc',
    companyUrl: null,
    dates: '2020 – 2021',
    note: null,
    highlights: [],
  ),
  (
    role: 'Software Engineer',
    company: 'Greenbits',
    companyUrl: 'https://business.dutchie.com/greenbits',
    dates: '2018 – 2020',
    note: 'Now Greenbits by Dutchie',
    highlights: [],
  ),
  (
    role: 'Software Engineer',
    company: 'AppTree',
    companyUrl: null,
    dates: '2017 – 2018',
    note: null,
    highlights: [],
  ),
];

typedef Project = ({String title, String? url, String description});

const projects = <Project>[
  (
    title: 'Flutter Bench',
    url: 'https://flutter.dev/flutterbench',
    description:
        'Public leaderboard measuring how well AI coding agents build real Flutter apps. '
        'Also on [Kaggle](https://www.kaggle.com/benchmarks/flutter-dev/flutter-bench/leaderboard).',
  ),
  (
    title: 'flutter/evals',
    url: 'https://github.com/flutter/evals',
    description:
        'Open-source evaluation harness with Inspect AI integrations and multi-tiered '
        'static analysis + LLM-judge scoring.',
  ),
];

typedef Publication = ({String title, String publisher, String? url, String year});

const writingAndTalks = <Publication>[
  (
    title: 'Introducing Flutter Bench',
    publisher: 'Flutter blog',
    url: 'https://flutter.dev/blog/introducing-flutter-bench',
    year: '2026',
  ),
  (
    title: 'Flutter code quality',
    publisher: 'Google I/O',
    url: null,
    year: '2026',
  ),
  (
    title: 'Opening keynote',
    publisher: 'FlutterConf LATAM',
    url: null,
    year: '2026',
  ),
  (
    title: 'Flutter in Action',
    publisher: 'Manning',
    url: 'https://www.oreilly.com/library/view/flutter-in-action/9781617296147/',
    year: '2019',
  ),
];

typedef SkillGroup = ({String category, List<String> items});

const skills = <SkillGroup>[
  (
    category: 'AI & agent evaluation',
    items: [
      'Harbor',
      'Inspect AI',
      'Genkit',
      'LLM-as-a-judge',
      'MCP servers',
      'Agent skills',
      'Multi-model benchmarking (Gemini, Claude, GPT)',
      'Agent harnesses (Antigravity CLI, Claude Code, Codex)',
    ],
  ),
  (
    category: 'Languages & frameworks',
    items: ['Dart', 'Flutter', 'TypeScript / JavaScript', 'JSON Schema', 'Web frontend'],
  ),
  (
    category: 'Tooling & infrastructure',
    items: [
      'dart analyze',
      'Dart Code Metrics',
      'Docker',
      'GitHub CI',
      'Statistical aggregation (Pass@k, confidence intervals)',
    ],
  ),
];
