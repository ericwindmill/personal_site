import 'site.dart';
import 'writing_item.dart';

const perfectAlbumsUrl = 'https://perfect-albums.ericwindmill.com';

/// Always at the top of the writing lists, in this order.
const pinnedWriting = <WritingItem>[
  WritingItem(
    kind: .post,
    title: 'Perfect Albums',
    url: perfectAlbumsUrl,
    label: 'Blog about my favorite albums',
    date: null,
    pinned: true,
  ),
  WritingItem(
    kind: .book,
    title: 'Flutter in Action',
    url: bookUrl,
    label: 'Book',
    date: '2020-01-01',
    pinned: true,
  ),
];

/// Things published somewhere other than this site. Order doesn't matter,
/// lists are sorted by date. Blog posts are added from the `posts` folder.
const publishedElsewhere = <WritingItem>[
  WritingItem(
    kind: .article,
    title: 'Introducing Flutter Bench',
    url: 'https://flutter.dev/blog/introducing-flutter-bench',
    label: 'Article on the Flutter blog',
    date: '2026-12-10',
  ),
  WritingItem(
    kind: .video,
    title: 'The future of Flutter’s dev experience',
    url: 'https://www.youtube.com/watch?v=TW4uJT3hESM',
    label: 'Video on YouTube',
    date: '2026-11-11',
  ),
  WritingItem(
    kind: .video,
    title: 'Technique of the Week: Sealed classes',
    url: 'https://www.youtube.com/watch?v=panArZuRR0I',
    label: 'Video on YouTube',
    date: '2026-11-03',
  ),
  WritingItem(
    kind: .video,
    title: 'How to write really good Flutter code',
    url: 'https://www.youtube.com/watch?v=O0UjId1VoRU',
    label: 'Talk at Google I/O',
    date: '2026-05-21',
  ),
  WritingItem(
    kind: .article,
    title: 'Our new Dart and Flutter getting started experience',
    url: 'https://flutter.dev/blog/announcing-our-new-dart-and-flutter-getting-started-experience',
    label: 'Article on the Flutter blog',
    date: '2026-02-03',
  ),
  WritingItem(
    kind: .video,
    title: 'Flutter team Q&A',
    url: 'https://www.youtube.com/watch?v=zf5XDe-xqI0',
    label: 'Panel at Fluttercon USA',
    date: '2025-07-28',
  ),
  WritingItem(
    kind: .video,
    title: 'Technique of the Week: List.generate',
    url: 'https://www.youtube.com/watch?v=izr7uBuiacE',
    label: 'Video on YouTube',
    date: '2024-06-18',
  ),
];

typedef Project = ({String title, String url, String about});

const projects = <Project>[
  (
    title: 'Flutter Bench',
    url: 'https://flutter.dev/flutterbench',
    about: 'Agent evals for Flutter and Dart',
  ),
  (
    title: 'Staff Board',
    url: 'https://staff-board.ericwindmill.com',
    about: 'Write a tune with this cozy music staff',
  ),
  (
    title: 'Howdy CLI framework',
    url: 'https://github.com/ericwindmill/howdy',
    about: 'A pleasant CLI framework for Dart',
  ),
];
