import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/look/art.dart';
import 'package:staff_board/look/box.dart';
import 'package:staff_board/main.dart';
import 'package:staff_board/music/score.dart';
import 'package:staff_board/saved/saved.dart';
import 'package:staff_board/staff/controller.dart';
import 'package:staff_board/staff/painters.dart';
import 'package:staff_board/tutorial/vignette.dart';

import 'fake_sound.dart';

void main() {
  setUpAll(() => (FontLoader('Jersey 15')..addFont(rootBundle.load('fonts/Jersey15-Regular.woff2'))).load());

  late FakeSound sound;

  Future<void> open(WidgetTester tester, String route, Saved saved, {Size size = const Size(390, 664)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final art = (await tester.runAsync(Art.load))!;
    final content = (await tester.runAsync(() => Content.load(rootBundle)))!;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MusicTheoryApp(content: content, art: art, sound: sound = FakeSound(), saved: saved));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  // The animations never stop, so nothing here can wait for them to settle.
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(PixelButton, label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  final view = find.byType(VignetteView);
  StaffController demo(WidgetTester tester) {
    final staff = find.descendant(
      of: view,
      matching: find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is MusicPainter),
    );
    return (tester.widget<CustomPaint>(staff).painter! as MusicPainter).controller;
  }

  /// Everything the demo's staff goes through in ten seconds.
  Future<Set<String>> watch(WidgetTester tester) async {
    final seen = <String>{};
    for (var i = 0; i < 600; i++) {
      await tester.pump(const Duration(microseconds: 16667));
      seen.add(demo(tester).score.notes.map((note) => '${note.start}:${pitchName(note.step)[0]}').join(' '));
    }
    return seen;
  }

  testWidgets('the free staff explains itself once', (tester) async {
    final saved = Memory();
    await open(tester, '/free-play', saved);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(await watch(tester), {'0:G 2:B 4:F', '0:G 2:A 4:F'});
    await tap(tester, 'Next');
    expect(await watch(tester), {'0:G 2:B', '0:G 2:B 4:D'});
    await tap(tester, 'Next');
    expect(find.text('Skip'), findsNothing);
    expect(await watch(tester), {'0:D 2:F 4:G 6:A', '0:F 2:D 4:G 6:A'});
    await tap(tester, 'Got it');
    expect(view, findsNothing);
    expect(sound.notes, isEmpty);

    await open(tester, '/free-play', saved);
    expect(view, findsNothing);
  });

  testWidgets('skipping counts, and closing halfway goes on from there', (tester) async {
    final saved = Memory();
    await open(tester, '/free-play', saved);
    await tap(tester, 'Next');
    await open(tester, '/free-play', saved);
    expect(find.text('1 of 2'), findsOneWidget);
    await tap(tester, 'Skip');
    expect(view, findsNothing);
    expect(saved.read('tutorial'), {'pitch', 'add', 'move'});
  });

  testWidgets('a lesson explains how to move a note when there is one', (tester) async {
    final saved = Memory();
    await open(tester, '/learn/up-and-down', saved);
    await tap(tester, 'Next');
    expect(view, findsNothing);
    await tap(tester, 'Next');
    expect(find.textContaining('press Higher and Lower'), findsOneWidget);
    // Down to A by dragging, three up and three down with the buttons.
    expect(await watch(tester), {'2:A', '2:B', '2:C', '2:D'});
    await tester.sendKeyEvent(.enter);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(view, findsNothing);
    expect(saved.read('tutorial'), {'pitch'});
  });

  testWidgets('a lesson explains how to swap a rest for a note', (tester) async {
    final saved = Memory()..add('tutorial', ['pitch', 'add', 'move']);
    await open(tester, '/learn/rests-to-notes', saved);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(await watch(tester), {'0:G 2:B 4:F', '0:G 2:B 4:F 6:A', '0:G 2:B 4:F 6:F'});
    await tap(tester, 'Next');
    expect(await watch(tester), {'0:G 2:B 4:F 6:C', '0:G 2:B 4:F'});
    await tap(tester, 'Got it');
    expect(view, findsNothing);
    expect(sound.notes, isEmpty);
    expect(saved.read('tutorial'), containsAll(['swap', 'takeOff']));
  });

  for (final size in const [Size(320, 568), Size(568, 270), Size(844, 340), Size(1280, 720)]) {
    testWidgets('fits on ${size.width} by ${size.height}', (tester) async {
      await open(tester, '/free-play', Memory(), size: size);
      for (final label in ['Next', 'Next', 'Got it']) {
        final button = find.widgetWithText(PixelButton, label).last;
        // The font doesn't load on Linux, and the one used instead is so wide that the smallest screen has to scroll.
        await tester.ensureVisible(button);
        await tester.pump();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height));
        await tap(tester, label);
      }
      await open(tester, '/learn/up-and-down', Memory(), size: size);
    });
  }
}
