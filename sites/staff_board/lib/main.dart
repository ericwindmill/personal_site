import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'lessons/lesson_page.dart';
import 'lessons/lessons.dart';
import 'lessons/start_page.dart';
import 'look/art.dart';
import 'look/colors.dart';
import 'sound/sound.dart';
import 'staff/sandbox.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter leaves screen readers with only a hidden button to turn this on, which also catches the first Tab.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(MusicTheoryApp(art: await Art.load(), sound: Sound()));
}

class MusicTheoryApp extends StatefulWidget {
  const MusicTheoryApp({required this.art, required this.sound, super.key});

  final Art art;
  final Sound sound;

  @override
  State<MusicTheoryApp> createState() => _MusicTheoryAppState();
}

class _MusicTheoryAppState extends State<MusicTheoryApp> {
  /// The lessons that were finished. Forgotten when the app closes.
  final _done = ValueNotifier(const <String>{});

  @override
  void dispose() {
    _done.dispose();
    super.dispose();
  }

  Widget? _page(String? route) {
    final MusicTheoryApp(:art, :sound) = widget;
    if (route == '/staff') return Sandbox(art: art, sound: sound);
    final lesson = lessons.where((lesson) => lesson.route == route).firstOrNull;
    if (lesson == null) return null;
    return LessonPage(lesson, art: art, sound: sound, onDone: () => _done.value = {..._done.value, lesson.id});
  }

  /// Addresses that don't exist lead to the start page.
  Route<void> _open(RouteSettings settings) {
    final page = _page(settings.name);
    return PageRouteBuilder(
      settings: page == null ? const RouteSettings(name: '/') : settings,
      transitionDuration: const Duration(milliseconds: 150),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, _, _) => Scaffold(
        backgroundColor: sky,
        body:
            page ??
            ValueListenableBuilder(
              valueListenable: _done,
              builder: (_, done, _) => StartPage(art: widget.art, done: done),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Staff Board',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: .dark,
        fontFamily: 'Jersey 15',
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: .dark, surface: sky),
        splashFactory: NoSplash.splashFactory,
      ),
      onGenerateRoute: _open,
      // Without the start page underneath, there would be nothing to go back to.
      onGenerateInitialRoutes: (route) => [
        _open(const RouteSettings(name: '/')),
        if (_page(route) != null) _open(RouteSettings(name: route)),
      ],
    );
  }
}
