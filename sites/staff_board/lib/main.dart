import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'content/content.dart';
import 'lessons/lesson_page.dart';
import 'look/art.dart';
import 'look/box.dart';
import 'look/colors.dart';
import 'look/menu_page.dart';
import 'saved/saved.dart';
import 'sound/sound.dart';
import 'staff/sandbox.dart';
import 'tutorial/tutorial.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter leaves screen readers with only a hidden button to turn this on, which also catches the first Tab.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final (content, art) = await (Content.load(rootBundle), Art.load()).wait;
  runApp(MusicTheoryApp(content: content, art: art, sound: Sound(), saved: Saved()));
}

class MusicTheoryApp extends StatefulWidget {
  const MusicTheoryApp({required this.content, required this.art, required this.sound, required this.saved, super.key});

  final Content content;
  final Art art;
  final Sound sound;
  final Saved saved;

  @override
  State<MusicTheoryApp> createState() => _MusicTheoryAppState();
}

class _MusicTheoryAppState extends State<MusicTheoryApp> {
  /// The lessons that were finished on this device.
  late final _done = ValueNotifier(widget.saved.read('done'));

  late final _tutorial = Tutorial(content: widget.content, art: widget.art, saved: widget.saved);

  /// The pages behind the entries of the menu, by their id in `content/app.yaml`. Entries without one say "Soon".
  late final _tools = <String, WidgetBuilder>{
    'learn': _learn,
    'free-play': (_) => Sandbox(content: widget.content, art: widget.art, sound: widget.sound, tutorial: _tutorial),
  };

  @override
  void dispose() {
    _done.dispose();
    super.dispose();
  }

  Widget _start(BuildContext context) {
    final MusicTheoryApp(:content, :art) = widget;
    return MenuPage(
      art: art,
      title: content.title,
      items: [
        for (final (index, (:id, :title, :about)) in content.menu.indexed)
          (
            title: title,
            about: about,
            mark: null,
            isNext: index == 0,
            note: _tools.containsKey(id) ? null : content.app('soon'),
            onPressed: _tools.containsKey(id) ? () => Navigator.of(context).pushNamed('/$id') : null,
          ),
      ],
    );
  }

  Widget _learn(BuildContext context) {
    final MusicTheoryApp(:content, :art) = widget;
    return ValueListenableBuilder(
      valueListenable: _done,
      builder: (_, done, _) {
        // The first lesson that is left stands out.
        final lessons = content.lessons;
        final next = lessons.where((lesson) => !done.contains(lesson.id)).firstOrNull;
        return MenuPage(
          art: art,
          title: content.entry('learn').title,
          back: BackArrow(content.app('back')),
          chapters: [
            for (final chapter in content.chapters)
              (
                title: chapter.title,
                note: switch (chapter.lessons.where((lesson) => done.contains(lesson.id)).length) {
                  final number when number == chapter.lessons.length => content.learn('done'),
                  final number => content.learn('chapter', {'number': number, 'count': chapter.lessons.length}),
                },
                items: [
                  for (final lesson in chapter.lessons)
                    (
                      title: lesson.title,
                      about: lesson.about,
                      mark: '${lessons.indexOf(lesson) + 1}',
                      isNext: lesson == next,
                      note: done.contains(lesson.id) ? content.learn('done') : null,
                      onPressed: () => Navigator.of(context).pushNamed(lesson.route),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  WidgetBuilder? _page(String route) {
    if (route == '/') return _start;
    final MusicTheoryApp(:content, :art, :sound) = widget;
    if (content.lessons.where((lesson) => lesson.route == route).firstOrNull case final lesson?) {
      return (_) => LessonPage(
        lesson,
        content: content,
        art: art,
        sound: sound,
        tutorial: _tutorial,
        onDone: () {
          widget.saved.add('done', [lesson.id]);
          _done.value = {..._done.value, lesson.id};
        },
      );
    }
    return _tools[route.substring(1)];
  }

  /// Addresses that don't exist lead to the page above them.
  Route<void> _open(RouteSettings settings) {
    final page = _page(settings.name ?? '/');
    return PageRouteBuilder(
      settings: page == null ? const RouteSettings(name: '/') : settings,
      transitionDuration: const Duration(milliseconds: 150),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, _) => Scaffold(backgroundColor: sky, body: (page ?? _start)(context)),
    );
  }

  /// The page at [route] with the ones above it underneath. Without those, there would be nothing to go back to.
  List<Route<void>> _openFirst(String route) {
    final names = Uri.parse(route).pathSegments;
    return [
      _open(const RouteSettings(name: '/')),
      for (var i = 1; i <= names.length; i++)
        if ('/${names.take(i).join('/')}' case final name when _page(name) != null) _open(RouteSettings(name: name)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: widget.content.title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: .dark,
        fontFamily: 'Jersey 15',
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: .dark, surface: sky),
        splashFactory: NoSplash.splashFactory,
      ),
      onGenerateRoute: _open,
      onGenerateInitialRoutes: _openFirst,
    );
  }
}
