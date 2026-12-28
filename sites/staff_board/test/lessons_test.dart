import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_board/lessons/lesson.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/look/art.dart';
import 'package:staff_board/look/box.dart';
import 'package:staff_board/main.dart';
import 'package:staff_board/music/score.dart';
import 'package:staff_board/saved/saved.dart';
import 'package:staff_board/staff/controller.dart';
import 'package:staff_board/staff/painters.dart';
import 'package:staff_board/tutorial/vignette.dart';
import 'package:staff_board/staff/stage.dart';

import 'fake_sound.dart';

void main() {
  setUpAll(() => (FontLoader('Jersey 15')..addFont(rootBundle.load('fonts/Jersey15-Regular.woff2'))).load());

  // Read from the files themselves, so that there can be a test for each lesson.
  final lessons = [
    for (final id in ContentMap.parse('learn', File('content/learn.yaml').readAsStringSync()).texts('lessons'))
      readLesson(id, ContentMap.parse(id, File('content/lessons/$id.yaml').readAsStringSync())),
  ];

  late FakeSound sound;

  Future<void> open(WidgetTester tester, String route, {Size size = const Size(390, 664), Saved? saved}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final art = (await tester.runAsync(Art.load))!;
    final content = (await tester.runAsync(() => Content.load(rootBundle)))!;
    await tester.pumpWidget(
      MusicTheoryApp(
        content: content,
        art: art,
        sound: sound = FakeSound(),
        saved: saved ?? (Memory()..add('tutorial', Vignette.values.map((vignette) => vignette.name))),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder staff() => find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is MusicPainter);
  StaffController controller(WidgetTester tester) =>
      (tester.widget<CustomPaint>(staff()).painter! as MusicPainter).controller;

  Future<void> settle(WidgetTester tester) async {
    // The music follows the clock of the sound, which stands still here.
    controller(tester).stop();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.widgetWithText(PixelButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await settle(tester);
  }

  bool isEnabled(WidgetTester tester, String label) =>
      tester.widget<PixelButton>(find.widgetWithText(PixelButton, label)).onPressed != null;

  Future<void> dragTo(WidgetTester tester, int id, int step) async {
    final staffAt = tester.getTopLeft(staff());
    final layout = controller(tester).layout;
    final note = controller(tester).score.note(id)!;
    final from = staffAt + Offset(layout.x(note.start), layout.y(note.step, 0));
    final to = staffAt + Offset(layout.x(note.start) + 30, layout.y(step, 0));
    final gesture = await tester.startGesture(from, kind: .touch);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  test('every question can be answered, and its answer is right', () {
    for (final lesson in lessons) {
      for (final part in [...lesson.parts, lesson.ending]) {
        final reason = '${lesson.id}: ${part.text}';
        for (final step in part.notes) {
          expect(step, inInclusiveRange(-1, 9), reason: reason);
        }
        switch (part) {
          case Choose(:final choices, :final answer, :final asked, :final notes):
            expect(choices, contains(answer), reason: reason);
            expect(choices.toSet(), hasLength(choices.length), reason: reason);
            if (asked.isEmpty) continue;
            expect(answer.toUpperCase(), [for (final id in asked) pitchName(notes[id])[0]].join(), reason: reason);
          case Place(:final moved, :final notes):
            expect(part.accepts(notes[moved]), isFalse, reason: reason);
            expect([for (var step = -1; step <= 9; step++) step].any(part.accepts), isTrue, reason: reason);
          case Tell() || Explore():
        }
      }
    }
  });

  test('a note in the wrong place gets directions', () {
    const part = Place('', [4, 1], letter: 'C', praise: '');
    final words = ContentMap.parse('learn', File('content/learn.yaml').readAsStringSync()).words('words');
    expect(part.explain(4, words), 'That’s B. C is one place higher.');
    expect(part.explain(7, words), 'That’s E. C is 2 places lower.');
  });

  testWidgets('the first page leads to a lesson and back', (tester) async {
    await open(tester, '/');
    // What isn't built yet can't be opened.
    expect(find.text('Soon'), findsNWidgets(2));
    await tester.tap(find.text('Tuner'));
    await tester.tap(find.text('Learn Music Theory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes in the spaces'));
    await tester.pumpAndSettle();
    expect(find.textContaining('spell a word'), findsOneWidget);
    await tester.tap(find.byType(BackArrow));
    await tester.pumpAndSettle();
    expect(find.text('Notes in the spaces'), findsOneWidget);
    await tester.tap(find.byType(BackArrow));
    await tester.pumpAndSettle();
    expect(find.text('Staff Board'), findsOneWidget);
    await tester.tap(find.text('Free Play'));
    await tester.pumpAndSettle();
    expect(find.text('4/4'), findsOneWidget);
    await tester.tap(find.byType(BackArrow));
    await tester.pumpAndSettle();
    expect(find.text('Staff Board'), findsOneWidget);
  });

  testWidgets('finished lessons are remembered', (tester) async {
    await open(tester, '/learn', saved: Memory()..add('done', ['spaces']));
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('an address that doesn’t exist leads to the page above it', (tester) async {
    await open(tester, '/learn/nope');
    expect(find.text('Notes in the spaces'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/tuner');
    expect(find.text('Staff Board'), findsOneWidget);
  });

  testWidgets('wrong answers get a hint, and the right one goes on', (tester) async {
    await open(tester, '/learn/spaces');
    await tap(tester, 'Next');
    expect(isEnabled(tester, 'Next'), isFalse);
    expect(controller(tester).isNamed(0), isFalse);

    await tap(tester, 'A');
    expect(find.textContaining('Start at the bottom space'), findsOneWidget);
    expect((isEnabled(tester, 'A'), isEnabled(tester, 'F'), isEnabled(tester, 'Next')), (false, true, false));

    await tap(tester, 'F');
    expect(find.textContaining('Yes! F'), findsOneWidget);
    expect(controller(tester).isNamed(0), isTrue);
    expect(controller(tester).setup.labeled, {0});
    await tap(tester, 'Next');
    expect(find.text('And this one?'), findsOneWidget);
  });

  testWidgets('a question never gives its letter away', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/learn/spaces');
    await tap(tester, 'Next');
    expect(find.bySemanticsLabel('Note: in the first space'), findsOneWidget);
    expect(find.bySemanticsLabel('Note: F, in the first space'), findsNothing);
    await tap(tester, 'F');
    expect(find.bySemanticsLabel('Note: F, in the first space'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a note to place only goes up and down, and is checked', (tester) async {
    await open(tester, '/learn/up-and-down');
    for (final label in ['Next', 'Next', 'Next', 'Next', 'Next', 'D', 'Next', 'D', 'Next', 'A', 'Next']) {
      await tap(tester, label);
    }
    expect(find.textContaining('Drag the second one to C'), findsOneWidget);

    // The note that is given stays put, but can be heard.
    await dragTo(tester, 0, 7);
    expect(controller(tester).score.note(0)!.step, 4);
    expect(sound.notes.last, midiPitch(4));

    sound.notes.clear();
    await dragTo(tester, 1, 6);
    final note = controller(tester).score.note(1)!;
    expect((note.step, note.start), (6, 4));
    // Everything on the way sounds too.
    expect(sound.notes, containsAllInOrder([for (var step = 2; step <= 6; step++) midiPitch(step)]));
    await tap(tester, 'Check');
    expect(find.text('That’s D. C is one place lower.'), findsOneWidget);

    await tap(tester, 'Lower');
    expect(find.text('That’s D. C is one place lower.'), findsNothing);
    await tap(tester, 'Check');
    expect(find.text('Yes! C is one place up from B.'), findsOneWidget);
    expect(isEnabled(tester, 'Lower'), isFalse);
    await tap(tester, 'Next');
    expect(find.text('Next lesson'), findsOneWidget);

    await tap(tester, 'Next lesson');
    expect(find.textContaining('spell a word'), findsOneWidget);
    await tester.tap(find.byType(BackArrow));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('going back shows the parts before, with their answers', (tester) async {
    await open(tester, '/learn/spaces');
    await tap(tester, 'Next');
    await tap(tester, 'F');
    await tap(tester, 'Next');
    await tap(tester, 'Back');
    expect(find.textContaining('Yes! F'), findsOneWidget);
    expect(controller(tester).isNamed(0), isTrue);
    expect((isEnabled(tester, 'A'), isEnabled(tester, 'Next')), (false, true));
    // The next question still waits for its answer.
    await tap(tester, 'Next');
    expect(isEnabled(tester, 'Next'), isFalse);

    await tap(tester, 'C');
    await tap(tester, 'Next');
    await tap(tester, 'E');
    await tap(tester, 'Next');
    await dragTo(tester, 0, 3);
    await tap(tester, 'Check');
    await tap(tester, 'Next');
    await tap(tester, 'Back');
    expect(controller(tester).score.note(0)!.step, 3);
    expect(controller(tester).canMove(0), isFalse);

    for (var i = 0; i < 4; i++) {
      await tap(tester, 'Back');
    }
    await tap(tester, 'Prev lesson');
    expect(find.text('Up and down'), findsOneWidget);
    expect(isEnabled(tester, 'Prev lesson'), isFalse);
  });

  testWidgets('a lesson works with keys alone', (tester) async {
    await open(tester, '/learn/spaces', size: const Size(1200, 800));
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
      await settle(tester);
    }

    for (final answer in [LogicalKeyboardKey.keyF, LogicalKeyboardKey.keyC, LogicalKeyboardKey.keyE]) {
      await press(.enter);
      expect(isEnabled(tester, 'Next'), isFalse);
      await press(answer);
      expect(isEnabled(tester, 'Next'), isTrue);
    }
    await press(.enter);
    for (var i = 0; i < 8 && !controller(tester).showsSelection; i++) {
      await press(.tab);
    }
    expect(controller(tester).showsSelection, isTrue);
    for (var i = 0; i < 3; i++) {
      await press(.arrowDown);
    }
    expect(controller(tester).score.note(0)!.step, 3);
    // None of the other keys change the note.
    await press(.delete);
    await press(.digit1);
    expect(controller(tester).score.notes.single.value, NoteValue.quarter);
    await tap(tester, 'Check');
    expect(find.textContaining('Yes! A'), findsOneWidget);
  });

  for (final size in const [
    Size(320, 568),
    Size(375, 550),
    Size(390, 664),
    Size(568, 270),
    Size(844, 340),
    Size(768, 1024),
    Size(1280, 720),
  ]) {
    testWidgets('every part fits on ${size.width} by ${size.height}', (tester) async {
      for (final lesson in lessons) {
        await open(tester, lesson.route, size: size);
        for (final part in lesson.parts) {
          expect(find.text(part.text), findsOneWidget);
          expect(controller(tester).layout.width, lessThan(tester.getSize(find.byType(StaffView)).width + .1));
          expect(tester.getRect(staff()).right, lessThan(size.width - 13));
          switch (part) {
            case Choose(:final answer):
              await tap(tester, answer);
            case Place():
              final from = part.notes[part.moved];
              final to = [for (var step = -1; step <= 9; step++) step].firstWhere(part.accepts);
              await dragTo(tester, part.moved, to);
              expect(controller(tester).score.note(part.moved)!.step, to, reason: 'from $from');
              await tap(tester, 'Check');
            case Tell() || Explore():
          }
          await tap(tester, 'Next');
        }
        expect(find.text(lesson.ending.text), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
