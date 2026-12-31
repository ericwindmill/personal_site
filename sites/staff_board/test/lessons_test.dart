import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_board/lessons/lesson.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/look/art.dart';
import 'package:staff_board/look/box.dart';
import 'package:staff_board/main.dart';
import 'package:staff_board/music/engraving.dart';
import 'package:staff_board/music/score.dart';
import 'package:staff_board/piano/piano.dart';
import 'package:staff_board/saved/saved.dart';
import 'package:staff_board/staff/controller.dart';
import 'package:staff_board/staff/painters.dart';
import 'package:staff_board/staff/setup.dart';
import 'package:staff_board/tutorial/vignette.dart';
import 'package:staff_board/staff/stage.dart';

import 'fake_sound.dart';

void main() {
  setUpAll(() => (FontLoader('Jersey 15')..addFont(rootBundle.load('fonts/Jersey15-Regular.woff2'))).load());

  // Read from the files themselves, so that there can be a test for each lesson.
  final lessons = [
    for (final chapter in ContentMap.parse('learn', File('content/learn.yaml').readAsStringSync()).maps('chapters'))
      for (final id in chapter.texts('lessons'))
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
  // The star is there even when the staff isn't.
  StaffController controller(WidgetTester tester) =>
      (tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is AbovePainter),
                  )
                  .painter!
              as AbovePainter)
          .controller;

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
    await tester.ensureVisible(staff());
    await tester.pump();
    final staffAt = tester.getTopLeft(staff());
    final layout = controller(tester).layout;
    final note = controller(tester).score.note(id)!;
    final from = staffAt + Offset(layout.x(note.start), layout.noteY(note));
    final to = staffAt + Offset(layout.x(note.start) + 30, layout.noteY(controller(tester).score.shift(note, step)));
    final gesture = await tester.startGesture(from, kind: .touch);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> pressKey(WidgetTester tester, int step, {bool isBlack = false}) async {
    await tester.ensureVisible(find.byType(Piano));
    final layout = tester.widget<Piano>(find.byType(Piano)).layout;
    final key = isBlack ? layout.black(step) : layout.white(step);
    await tester.tapAt(tester.getTopLeft(find.byType(Piano)) + key.bottomCenter - const Offset(0, 8));
    await tester.pump();
    // The music after a right answer starts late.
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  }

  Future<void> pressKeyOf(WidgetTester tester, Note note) {
    final key = keyOf(note.pitch);
    return pressKey(tester, key.step, isBlack: key.isBlack);
  }

  /// Goes to a part with its address and answers.
  Future<void> goTo(WidgetTester tester, String id, bool Function(Part part) isThere, {Size? size}) async {
    await open(tester, '/learn/$id', size: size ?? const Size(390, 664));
    for (final part in lessons.firstWhere((lesson) => lesson.id == id).parts) {
      if (isThere(part)) return;
      switch (part) {
        case Choose(:final answer):
          await tap(tester, answer);
        case Press(:final music):
          for (final note in music.score.notes) {
            await pressKeyOf(tester, note);
          }
        case Place(:final moved, :final exactly?):
          await dragTo(tester, moved, exactly);
          await tap(tester, 'Check');
        case Tell() || Explore():
          break;
        case Place() || Swap():
          fail('Not needed yet');
      }
      await tap(tester, 'Next');
    }
    fail('There is no such part');
  }

  final words = ContentMap.parse('learn', File('content/learn.yaml').readAsStringSync()).words('words');

  /// The boxes to tap for a right answer, where every note lands on [step]. Null when there is no such answer.
  List<NoteValue>? solve(Swap part, Score score, int step, [List<NoteValue> taps = const []]) {
    if (part.problem(score, words) == null) return taps;
    if (taps.length == 4) return null;
    for (final value in part.values) {
      final next = score.insert(Note(id: 100 + taps.length, start: score.firstEmpty, value: value, step: step));
      if (!next.fits) continue;
      if (solve(part, next, step, [...taps, value]) case final answer?) return answer;
    }
    return null;
  }

  /// Any place that is right for the notes to add.
  int stepFor(Swap part) => [for (var step = -1; step <= 9; step++) step].firstWhere(
    (step) => part.letter == null || pitchName(step)[0] == part.letter,
  );

  test('every question can be answered, and its answer is right', () {
    for (final lesson in lessons) {
      for (final part in [...lesson.parts, lesson.ending]) {
        final reason = '${lesson.id}: ${part.text}';
        final Music(range: (lowest, highest), :piano, :hasStaff) = part.music;
        for (final step in part.notes) {
          if (hasStaff) expect(step, inInclusiveRange(lowest, highest), reason: reason);
        }
        for (final note in part.music.score.notes) {
          if (piano != null) expect(keysBetween(piano.from, piano.to), contains(keyOf(note.pitch)), reason: reason);
        }
        switch (part) {
          case Choose(:final choices, :final answer, :final asked, :final music):
            expect(choices, contains(answer), reason: reason);
            expect(choices.toSet(), hasLength(choices.length), reason: reason);
            if (asked.isEmpty) continue;
            expect(
              answer.length > 2 ? answer.toUpperCase() : answer,
              [for (final id in asked) music.score.note(id)!.letter].join(),
              reason: reason,
            );
          case Place(:final moved, :final notes):
            expect(part.accepts(notes[moved]), isFalse, reason: reason);
            expect([for (var step = lowest; step <= highest; step++) step].any(part.accepts), isTrue, reason: reason);
          case Press(:final music):
            final found = <int>{};
            for (final note in music.score.notes) {
              expect(part.match(keyOf(note.pitch), found), note.id, reason: reason);
              found.add(note.id);
            }
          case Swap():
            expect(part.problem(part.music.score, words), isNotNull, reason: reason);
            expect(solve(part, part.music.score, stepFor(part)), isNotNull, reason: reason);
          case Tell() || Explore():
        }
      }
    }
  });

  test('counted questions have the right number', () {
    for (final lesson in lessons) {
      for (final part in lesson.parts.whereType<Choose>()) {
        final asksBeats =
            part.text.contains('How many beats') || part.text == 'And this one?' || part.text == 'And in this one?';
        if (!part.music.isCounted || !asksBeats || double.tryParse(part.answer) == null) continue;
        if (part.text.contains('in each bar')) {
          expect(int.parse(part.answer), part.music.score.meter.beats, reason: '${lesson.id}: ${part.text}');
          continue;
        }
        final ticks = part.music.score.notes.fold(0, (sum, note) => sum + note.ticks);
        expect(double.parse(part.answer) * ticksPerBeat, ticks, reason: '${lesson.id}: ${part.text}');
      }
    }
  });

  test('a missing time signature is the one that the answer says, and the bars are full', () {
    final asked = [
      for (final lesson in lessons) ...lesson.parts.whereType<Choose>().where((part) => part.hidesMeter),
    ];
    expect(asked, isNotEmpty);
    for (final part in asked) {
      expect((part.answer, part.music.score.isFull), (part.music.score.meter.label, true), reason: part.text);
    }
  });

  test('rests that are left are counted', () {
    Swap swap(List<(NoteValue, int?)> notes, {int bars = 1, int? count, String? letter}) => Swap(
      '',
      Music(Music.lineUp(notes, bars: bars), hasBars: true),
      praise: '',
      count: count,
      letter: letter,
    );
    final two = swap([(.whole, 2), (.half, 2)], bars: 2);
    expect(two.problem(two.music.score, words), 'Bar 2 still has 2 beats of rest.');
    final one = swap([(.half, 2)], count: 1, letter: 'G');
    Score add(List<(NoteValue, int)> notes) => notes.indexed.fold(one.music.score, (score, note) {
      final (index, (value, step)) = note;
      return score.insert(Note(id: 100 + index, start: score.firstEmpty, value: value, step: step));
    });
    expect(one.problem(add([(.quarter, 2)]), words), 'Bar 1 still has 1 beat of rest.');
    expect(one.problem(add([(.quarter, 2), (.quarter, 2)]), words), contains('you used 2. Try it with exactly 1.'));
    expect(one.problem(add([(.half, 3)]), words), 'That’s A. G is one place lower.');
    expect(one.problem(add([(.half, 2)]), words), isNull);
  });

  test('notes keep their length without bars', () {
    final score = Music.lineUp([(.quarter, 2), (.whole, 2), (.half, 2)]);
    expect(Engraving(score, hasBars: false).pieces.map((piece) => piece.value), [
      NoteValue.quarter,
      NoteValue.whole,
      NoteValue.half,
    ]);
  });

  test('half beats that are left are counted', () {
    Swap swap(NoteValue value) => Swap('', Music(Music.lineUp([(value, 2)], bars: 1), hasBars: true), praise: '');
    String? explain(Swap part, List<NoteValue> added) {
      var score = part.music.score;
      for (final (index, value) in added.indexed) {
        score = score.insert(Note(id: 100 + index, start: score.firstEmpty, value: value, step: 2));
      }
      return part.problem(score, words);
    }

    expect(explain(swap(.half), [.eighth]), 'Bar 1 still has 1.5 beats of rest.');
    expect(explain(swap(.half), [.dottedQuarter]), 'Bar 1 still has half a beat of rest.');
    expect(explain(swap(.half), [.dottedQuarter, .eighth]), isNull);
  });

  test('a tie joins two notes into one', () {
    final notes = Music.lineUp([(.half, 2), (.quarter, 3)], bars: 2, ties: {0: .quarter}).notes;
    expect([for (final note in notes) (note.start, note.end)], [(0, 6), (6, 8)]);
    // With or without bars, it is written as two.
    for (final hasBars in [true, false]) {
      final pieces = Engraving(
        Score(meter: .fourFour, bars: 2, notes: notes),
        hasBars: hasBars,
      ).pieces;
      expect(
        [for (final piece in pieces) (piece.start, piece.value, piece.isLast)],
        [
          (0, NoteValue.half, false),
          (4, NoteValue.quarter, true),
          (6, NoteValue.quarter, true),
        ],
      );
    }
    expect(notes.first.on(5).tiedTo, NoteValue.quarter);
    expect(notes.first.label, 'half note tied to a quarter note');
  });

  testWidgets('tied notes play as one', (tester) async {
    await open(tester, '/learn/ties');
    await tester.tap(find.widgetWithText(PixelButton, 'Play'));
    await tester.pump();
    final tone = sound.line!.single;
    // 3 beats at 90 a minute.
    expect((tone.midi, tone.length), (midiPitch(2), const Duration(seconds: 2)));
    await settle(tester);
  });

  test('a note in the wrong place gets directions', () {
    final part = Place('', Music(Music.lineUp([(.quarter, 4), (.quarter, 1)])), letter: 'C', praise: '');
    String? explain(int step) => part.problem(
      Score(
        meter: .twoFour,
        notes: [Note(id: 1, start: 0, value: .quarter, step: step)],
      ),
      words,
    );
    expect(explain(4), 'That’s B. C is one place higher.');
    expect(explain(7), 'That’s E. C is 2 places lower.');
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

  testWidgets('chapters open and close, and the one with the next lesson starts open', (tester) async {
    final semantics = tester.ensureSemantics();
    final saved = Memory()..add('done', ['up-and-down', 'spaces']);
    await open(tester, '/learn', saved: saved);
    expect(find.text('2 of 3 done'), findsOneWidget);
    expect(find.text('Notes on the lines'), findsOneWidget);
    expect(find.text('Middle C and ledger lines'), findsNothing);
    expect(
      tester.getSemantics(find.widgetWithText(PixelButton, 'The staff')),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
    );

    Future<void> press(String chapter) async {
      final button = find.widgetWithText(PixelButton, chapter);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await press('The piano');
    expect(find.text('Middle C and ledger lines'), findsOneWidget);
    expect(find.text('Notes on the lines'), findsOneWidget);
    await press('The staff');
    expect(find.text('Notes on the lines'), findsNothing);

    // With the last lesson of a chapter done, the next chapter takes its place.
    saved.add('done', ['lines']);
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/learn', saved: saved);
    expect(find.text('Notes on the lines'), findsNothing);
    expect(find.text(lessons[3].title), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('finishing a chapter opens the next one', (tester) async {
    final saved = Memory()
      ..add('done', ['spaces', 'lines'])
      ..add('tutorial', Vignette.values.map((vignette) => vignette.name));
    await open(tester, '/learn', saved: saved);
    await tester.tap(find.text('Up and down'));
    await tester.pumpAndSettle();
    // Straight to the end.
    for (final part in lessons.first.parts) {
      switch (part) {
        case Choose(:final answer):
          await tap(tester, answer);
        case Place(:final moved):
          await dragTo(tester, moved, [for (var step = 0; step <= 8; step++) step].firstWhere(part.accepts));
          await tap(tester, 'Check');
        default:
      }
      await tap(tester, 'Next');
    }
    await tester.tap(find.byType(BackArrow));
    await tester.pumpAndSettle();
    expect(find.text('Up and down'), findsNothing);
    expect(find.text(lessons[3].title), findsOneWidget);
  });

  testWidgets('what the star says can be copied, and Enter still goes on', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester, '/learn/spaces', size: const Size(1200, 800));
    final box = tester.getRect(find.text(lessons[1].parts.first.text));
    final gesture = await tester.startGesture(box.topLeft + const Offset(1, 2), kind: .mouse);
    await gesture.moveTo(box.bottomRight - const Offset(1, 2));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.sendKeyDownEvent(.controlLeft);
    await tester.sendKeyEvent(.keyC);
    await tester.sendKeyUpEvent(.controlLeft);
    await tester.pump();
    expect(copied, lessons[1].parts.first.text);
    await tester.sendKeyEvent(.enter);
    await tester.pump();
    await settle(tester);
    final next = find.text(lessons[1].parts[1].text);
    expect(next, findsOneWidget);
    // Nothing of it is selected yet.
    copied = null;
    await tester.sendKeyDownEvent(.controlLeft);
    await tester.sendKeyEvent(.keyC);
    await tester.sendKeyUpEvent(.controlLeft);
    await tester.pump();
    expect(copied, isNull);
  }, variant: TargetPlatformVariant.only(.linux));

  testWidgets('a clef lights up while the star talks about it', (tester) async {
    Set<Clef> lit() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((widget) => widget.painter)
        .whereType<EmptyStaffPainter>()
        .single
        .lit;
    await open(tester, '/learn/bass-spaces');
    expect(lit(), {Clef.bass});
    await tap(tester, 'Next');
    expect(lit(), isEmpty);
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

  testWidgets('a rest is swapped by dragging, and only notes that were added can go', (tester) async {
    await open(tester, '/learn/rests-to-notes');
    await tap(tester, 'Check');
    expect(find.text('Bar 1 still has 1 beat of rest.'), findsOneWidget);

    Offset place(int tick, int step) {
      final layout = controller(tester).layout;
      return tester.getTopLeft(staff()) + Offset(layout.x(tick), layout.y(step, 0));
    }

    Future<TestGesture> drag(Offset from, Offset to) async {
      final gesture = await tester.startGesture(from);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      return gesture;
    }

    Offset box(NoteValue value) => tester.getCenter(find.byKey(ValueKey(value)));
    List<int> starts() => [for (final note in controller(tester).score.notes) note.start];

    // Too long for what is left.
    var gesture = await drag(box(.half), place(6, 3));
    expect(find.textContaining('No room!'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), [0, 2, 4]);
    expect(find.textContaining('No room!'), findsNothing);

    gesture = await drag(box(.quarter), place(6, 3));
    // Holding still never replaces a note that was there.
    await gesture.moveTo(place(2, 3));
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller(tester).drag!.held, isNull);
    await gesture.moveTo(place(6, 3));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), [0, 2, 4, 6]);

    // The notes from the start stay.
    gesture = await drag(place(0, 2), box(.half));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), [0, 2, 4, 6]);
    gesture = await drag(place(6, 3), box(.half));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), [0, 2, 4]);

    // A tap is enough, even when the finger slips.
    gesture = await tester.startGesture(box(.quarter));
    await gesture.moveBy(const Offset(6, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), [0, 2, 4, 6]);
    await tap(tester, 'Start over');
    expect(starts(), [0, 2, 4]);
    expect(isEnabled(tester, 'Start over'), isFalse);

    await tester.tap(find.byKey(const ValueKey(NoteValue.quarter)));
    await tap(tester, 'Check');
    expect(find.textContaining('so does a quarter note'), findsOneWidget);
    // Nothing changes after that.
    await tester.tap(find.byKey(const ValueKey(NoteValue.quarter)));
    await settle(tester);
    expect(starts(), [0, 2, 4, 6]);
    await tap(tester, 'Next');
    await tap(tester, 'Back');
    expect(starts(), [0, 2, 4, 6]);
  });

  testWidgets('a rest can be swapped with keys', (tester) async {
    await open(tester, '/learn/rests-to-notes', size: const Size(1200, 800));
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
      await settle(tester);
    }

    Future<void> tabTo(bool Function() isThere) async {
      for (var i = 0; i < 12 && !isThere(); i++) {
        await press(.tab);
      }
      expect(isThere(), isTrue);
    }

    bool isOn(NoteValue value) =>
        Focus.of(tester.element(find.descendant(of: find.byKey(ValueKey(value)), matching: find.byType(Stack)).first))
            .hasPrimaryFocus;

    await tabTo(() => isOn(.quarter));
    await press(.enter);
    expect(controller(tester).score.notes, hasLength(4));
    await tabTo(() => controller(tester).showsSelection);
    await press(.arrowUp);
    expect(controller(tester).score.notes.last.step, 5);
    // Lengths come from the boxes.
    await press(.digit1);
    expect(controller(tester).score.notes.last.value, NoteValue.quarter);
    await press(.delete);
    expect(controller(tester).score.notes, hasLength(3));
  });

  testWidgets('beats aren’t counted before the answer, and a length has a description', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/learn/note-lengths');
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'Next');
    }
    expect(controller(tester).setup.count, Count.secret);
    expect(find.bySemanticsLabel('Note: open, with a stem, C, in the third space'), findsOneWidget);
    await tap(tester, '2');
    expect(controller(tester).setup.count, Count.shown);
    expect(find.bySemanticsLabel('Note: half note, C, in the third space'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a lesson can show a time signature without bars', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/learn/note-lengths');
    expect((controller(tester).layout.hasSignature, controller(tester).layout.isPlain), (true, true));
    expect(controller(tester).layout.meter, Meter.fourFour);
    expect(controller(tester).engraving.pieces, hasLength(3));
    expect(find.bySemanticsLabel('Note: open, without a stem, G, on the second line'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/learn/spaces');
    expect(controller(tester).layout.hasSignature, isFalse);
    semantics.dispose();
  });

  testWidgets('screen readers hear about rests, but not how long they are when that is the question', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/learn/bars');
    for (var i = 0; i < 6; i++) {
      await tap(tester, 'Next');
    }
    expect(find.bySemanticsLabel('Rest, bar 1, beat 4'), findsOneWidget);
    await tap(tester, '3');
    expect(find.bySemanticsLabel('Rest: quarter, bar 1, beat 4'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a missing time signature shows once it is found', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'three-or-two', (part) => part is Choose && part.hidesMeter);
    expect(controller(tester).setup.hidesMeter, isTrue);
    expect(find.bySemanticsLabel(RegExp('The time signature is ./4')), findsNothing);
    await tap(tester, '4/4');
    expect(controller(tester).setup.hidesMeter, isTrue);
    await tap(tester, '3/4');
    expect(controller(tester).setup.hidesMeter, isFalse);
    expect(find.bySemanticsLabel(RegExp('The time signature is 3/4')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('keys are pressed in order, and wrong ones get directions', (tester) async {
    await goTo(tester, 'piano-keyboard', (part) => part is Press && part.notes.length == 4);
    Set<int> marked() => tester.widget<Piano>(find.byType(Piano)).marks().keys.map((key) => key.step).toSet();

    expect(controller(tester).asked, {0});
    // Play doesn't show where the keys are.
    await tester.tap(find.widgetWithText(PixelButton, 'Play'));
    await tester.pump();
    expect(controller(tester).isPlaying, isTrue);
    expect(tester.widget<Piano>(find.byType(Piano)).sounding(), isEmpty);
    await settle(tester);
    expect(marked(), isEmpty);
    await pressKey(tester, 3);
    expect(sound.notes.last, midiPitch(3));
    expect(find.text('That’s A. Go one white key to the right.'), findsOneWidget);
    await pressKey(tester, 1);
    expect(find.text('That’s F. Go 3 white keys to the right.'), findsOneWidget);
    await pressKey(tester, 3, isBlack: true);
    expect(sound.notes.last, midiPitch(3) + 1);
    expect(find.textContaining('That’s a black key'), findsOneWidget);
    expect(isEnabled(tester, 'Next'), isFalse);

    await pressKey(tester, 4);
    expect(find.text('Yes, that’s B! Now note 2 of 4.'), findsOneWidget);
    expect(controller(tester).asked, {1});
    expect(marked(), {4});
    expect((controller(tester).isNamed(0), controller(tester).isNamed(1)), (true, false));
    // Letters work too.
    for (final key in [LogicalKeyboardKey.keyA, LogicalKeyboardKey.keyG, LogicalKeyboardKey.keyA]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
      await settle(tester);
    }
    expect(find.textContaining('Mary Had a Little Lamb'), findsOneWidget);
    expect((controller(tester).asked, isEnabled(tester, 'Next')), (const <int>{}, true));
    await tap(tester, 'Next');
    await tap(tester, 'Back');
    expect(marked(), {2, 3, 4});
    expect(isEnabled(tester, 'Next'), isTrue);
  });

  testWidgets('the last key finishes sounding before the music plays', (tester) async {
    await goTo(tester, 'piano-keyboard', (part) => part is Press);
    final layout = tester.widget<Piano>(find.byType(Piano)).layout;
    await tester.tapAt(tester.getTopLeft(find.byType(Piano)) + layout.white(5).bottomCenter - const Offset(0, 8));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.textContaining('Yes!'), findsOneWidget);
    expect(isEnabled(tester, 'Next'), isTrue);
    expect((controller(tester).isPlaying, sound.line), (false, null));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller(tester).isPlaying, isTrue);
    await settle(tester);
  });

  testWidgets('music that is about to play doesn’t follow to the next part', (tester) async {
    await goTo(tester, 'piano-keyboard', (part) => part is Press);
    final layout = tester.widget<Piano>(find.byType(Piano)).layout;
    await tester.tapAt(tester.getTopLeft(find.byType(Piano)) + layout.white(5).bottomCenter - const Offset(0, 8));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.widgetWithText(PixelButton, 'Next'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('One place up on the staff'), findsOneWidget);
    expect(controller(tester).isPlaying, isFalse);
  });

  testWidgets('without a staff, any key with the right letter will do', (tester) async {
    final part = Press(
      '',
      Music(
        Music.lineUp([(.quarter, -2)]),
        hasStaff: false,
        piano: (from: -2, to: 11, named: const {}),
      ),
      praise: '',
    );
    expect(part.match((step: 5, isBlack: false), const {}), 0);
    expect(part.match((step: 4, isBlack: false), const {}), isNull);
    expect(part.problem((step: 4, isBlack: false), const {}, words), 'That’s B. Go one white key to the right.');
  });

  testWidgets('a note and its key move together', (tester) async {
    await goTo(tester, 'why-piano', (part) => part is Explore);
    Set<int> marked() => tester.widget<Piano>(find.byType(Piano)).marks().keys.map((key) => key.step).toSet();
    expect(marked(), {3});
    await dragTo(tester, 0, 6);
    expect(marked(), {6});
    await pressKey(tester, 1);
    expect(controller(tester).score.notes.single.step, 1);
    expect(marked(), {1});
  });

  testWidgets('the letter of a key is no giveaway', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'piano-keyboard', (part) => part is Choose);
    expect(find.bySemanticsLabel('Marked, white key between two black keys'), findsOneWidget);
    await tap(tester, 'D');
    expect(find.bySemanticsLabel('Marked, D, white key between two black keys'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a note can be placed on a ledger line, and only on the right one', (tester) async {
    await goTo(tester, 'middle-c', (part) => part is Place);
    await dragTo(tester, 0, 5);
    await tap(tester, 'Check');
    expect(find.text('That’s another C. The one to find is 7 places lower.'), findsOneWidget);
    await dragTo(tester, 0, -4);
    expect(controller(tester).score.notes.single.step, -4);
    await tap(tester, 'Check');
    expect(find.text('That’s A. C is 2 places higher.'), findsOneWidget);
    await dragTo(tester, 0, -2);
    await tap(tester, 'Check');
    expect(find.textContaining('Yes! Middle C'), findsOneWidget);
  });

  testWidgets('a key works with the arrows and Enter', (tester) async {
    await goTo(tester, 'middle-c', (part) => part is Press, size: const Size(1200, 800));
    for (
      var i = 0;
      i < 12 &&
          !Focus.of(tester.element(find.descendant(of: find.byType(Piano), matching: find.byType(MouseRegion)).first))
              .hasPrimaryFocus;
      i++
    ) {
      await tester.sendKeyEvent(.tab);
      await tester.pump();
    }
    // From F, past three black keys.
    for (var i = 0; i < 7; i++) {
      await tester.sendKeyEvent(.arrowRight);
    }
    await tester.sendKeyEvent(.enter);
    await tester.pump();
    await settle(tester);
    expect(find.textContaining('That’s middle C'), findsOneWidget);
  });

  test('each staff has its own rests, and notes on both can start together', () {
    final score = Music.lineUp(
      [(.quarter, null), (.quarter, 0), (.half, 2)],
      bars: 1,
      clefs: const [.treble, .bass],
      left: [(.half, -9), (.half, -7)],
    );
    expect(
      [for (final note in score.notes) (note.id, note.start, note.clef)],
      [(0, 0, Clef.bass), (1, 2, Clef.treble), (2, 4, Clef.treble), (3, 4, Clef.bass)],
    );
    expect((score.isTogether, score.length), (true, 8));
    final rest = Engraving(score).rests.single;
    expect((rest.start, rest.value, rest.clef), (0, NoteValue.quarter, Clef.treble));
    // Changing one hand leaves the other alone.
    final moved = score.shift(score.note(3)!, -5);
    expect(score.remove(3).insert(moved).note(2), score.note(2));
  });

  testWidgets('one note can go from staff to staff, past middle C', (tester) async {
    await goTo(tester, 'grand-staff', (part) => part is Place);
    final semantics = tester.ensureSemantics();
    Note note() => controller(tester).score.notes.single;
    await dragTo(tester, 0, -5);
    expect((note().step, note().clef), (-5, Clef.bass));
    await tap(tester, 'Check');
    expect(find.text('That’s G. C is 3 places higher.'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'Higher');
    }
    expect((note().step, note().clef), (-1, Clef.treble));
    await tap(tester, 'Lower');
    expect((note().step, note().clef), (middleC, Clef.treble));
    await tap(tester, 'Check');
    expect(find.textContaining('That’s middle C'), findsOneWidget);
    expect(find.bySemanticsLabel('Note: C, below the staff, treble staff'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('keys for two hands go in any order, one pair at a time', (tester) async {
    await goTo(tester, 'two-staves', (part) => part is Press && part.notes.length == 4);
    expect(controller(tester).asked, {0, 1});
    // This one is for the second pair.
    await pressKey(tester, -5);
    expect(find.text('That’s G. Go 4 white keys to the left.'), findsOneWidget);
    await pressKey(tester, -9);
    expect(controller(tester).asked, {0});
    await pressKey(tester, 0);
    expect(controller(tester).asked, {2, 3});
    await pressKey(tester, -5);
    await pressKey(tester, -1);
    expect(find.textContaining('the bottom one went up'), findsOneWidget);
    await tester.tap(find.widgetWithText(PixelButton, 'Play'));
    await tester.pump();
    final [right, left, ...] = sound.line!;
    expect((right.midi, left.midi, left.at), (midiPitch(0), midiPitch(-9), right.at));
    // The music starts on beat 2 of a short staff.
    sound.position = right.at + const Duration(milliseconds: 100);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.widget<Piano>(find.byType(Piano)).sounding().map((key) => key.step), {0, -9});
    await settle(tester);
  });

  testWidgets('a hand stays on its own staff while both play', (tester) async {
    await goTo(tester, 'two-staves', (part) => part is Place);
    await dragTo(tester, 1, middleC);
    expect(controller(tester).score.note(1)!.clef, Clef.bass);
    expect(isEnabled(tester, 'Higher'), isTrue);
    await tap(tester, 'Higher');
    expect(controller(tester).score.note(1)!.step, middleC);
    expect(controller(tester).score.note(0)!.start, controller(tester).score.note(1)!.start);
  });

  List<String> signs(
    List<(NoteValue, int?)> notes,
    Map<int, int> alters, {
    int? bars,
    Map<int, NoteValue> ties = const {},
  }) {
    final score = Music.lineUp(notes, alters: alters, bars: bars, ties: ties);
    final signs = Engraving(score, hasBars: bars != null).signs;
    return [for (final note in score.notes) signs[note.id]?.name ?? ''];
  }

  test('a sharp or a flat lasts until the end of its bar', () {
    // The same line, twice sharp, and then not.
    expect(signs([(.quarter, 1), (.quarter, 1), (.quarter, 1), (.quarter, 1)], {0: 1, 1: 1}, bars: 1), [
      'sharp',
      '',
      'natural',
      '',
    ]);
    expect(signs([(.half, 1), (.half, 2), (.half, 1), (.half, 2)], {0: -1}, bars: 2), ['flat', '', '', '']);
    expect(signs([(.half, 1), (.half, 2), (.half, 1), (.half, 2)], {0: -1, 2: -1}, bars: 2), ['flat', '', 'flat', '']);
    // Another octave has its own.
    expect(signs([(.half, 1), (.half, 8)], {0: 1, 1: 1}, bars: 1), ['sharp', 'sharp']);
    // A note that is tied over a bar line has one sign, and the note after it starts anew.
    expect(signs([(.half, 2), (.whole, 1), (.half, 1)], {1: 1, 2: 1}, bars: 2), ['', 'sharp', 'sharp']);
    // Without bars, each has its own.
    expect(signs([(.quarter, 1), (.quarter, 1), (.quarter, 1)], {0: 1, 1: 1}), ['sharp', 'sharp', 'natural']);
  });

  test('sharps and flats have a key and a sound', () {
    PianoKey key(int step, int alter) => keyOf((step: step, alter: alter));
    // F sharp and G flat, then E sharp and F, then C flat and B.
    expect(key(1, 1), (step: 1, isBlack: true));
    expect(key(2, -1), key(1, 1));
    expect(key(0, 1), key(1, 0));
    expect(key(5, -1), key(4, 0));
    for (var step = -16; step <= 19; step++) {
      for (final alter in [-1, 0, 1]) {
        final note = Note(id: 0, start: 0, value: .quarter, step: step, alter: alter);
        expect(keyPitch(keyOf(note.pitch)), note.midi, reason: '$note');
      }
    }
    expect(spoken('Yes! C# and Bb, but not A flat, Bbb or B.'), startsWith('Yes! C sharp and B flat, but not A flat'));
  });

  testWidgets('directions to a black key are in half steps', (tester) async {
    await goTo(tester, 'sharps-and-flats', (part) => part is Press);
    await pressKey(tester, 1);
    expect(find.text('Not quite. Go one half step to the right.'), findsOneWidget);
    await pressKey(tester, 2, isBlack: true);
    expect(find.textContaining('Go 2 half steps to the left.'), findsOneWidget);
    await pressKey(tester, 1, isBlack: true);
    expect(sound.notes.last, midiPitch(1) + 1);
    expect(find.textContaining('Yes! F sharp'), findsOneWidget);
  });

  testWidgets('a black key can be explored, with a sharp', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'sharps-and-flats', (part) => part is Explore);
    Pitch pitch() => controller(tester).score.notes.single.pitch;
    await pressKey(tester, 5, isBlack: true);
    expect(pitch(), (step: 5, alter: 1));
    expect(sound.notes.last, midiPitch(5) + 1);
    expect(find.bySemanticsLabel('Marked, C sharp, black key, first of two'), findsOneWidget);
    await pressKey(tester, 5);
    expect(pitch(), (step: 5, alter: 0));
    expect(controller(tester).engraving.signs, isEmpty);
    // It keeps its sharp when it moves.
    await pressKey(tester, 5, isBlack: true);
    await dragTo(tester, 0, 2);
    expect(pitch(), (step: 2, alter: 1));
    semantics.dispose();
  });

  testWidgets('a note with a sharp is placed by its key', (tester) async {
    await goTo(tester, 'sharps-and-flats', (part) => part is Place);
    await dragTo(tester, 0, 3);
    await tap(tester, 'Check');
    expect(find.text('That’s A#. G# is one place lower.'), findsOneWidget);
    await dragTo(tester, 0, 2);
    await tap(tester, 'Check');
    expect(find.textContaining('it’s G sharp'), findsOneWidget);
  });

  testWidgets('a sharp that still counts doesn’t give itself away', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'naturals', (part) => part is Choose && part.answer == 'C#');
    expect(find.bySemanticsLabel(RegExp('^Note: .*bar 1, beat 4, in the third space\$')), findsOneWidget);
    await tap(tester, 'C#');
    expect(find.bySemanticsLabel(RegExp('^Note: .*bar 1, beat 4, C sharp, in the third space\$')), findsOneWidget);
    semantics.dispose();
  });

  test('a key signature goes for every note with its letters', () {
    final d = KeySignature.ofMajor('D')!;
    expect(d.letters, ['F', 'C']);
    expect(d.placesOn(.treble), [8, 5]);
    expect(d.placesOn(.bass), [6, 3]);
    final flat = KeySignature.ofMajor('Bb')!;
    expect((flat.letters.join(), flat.alterOf(4), flat.alterOf(-3), flat.alterOf(1)), ('BE', -1, -1, 0));
    expect(KeySignature.ofMajor('H'), isNull);
    // Each sign is on a line or space with its own letter, in both clefs.
    for (var fifths = -7; fifths <= 7; fifths++) {
      final key = KeySignature(fifths);
      for (final clef in Clef.values) {
        expect([for (final place in key.placesOn(clef)) letterOf(place + clef.bottom)], key.letters);
      }
    }
  });

  test('a major scale in its own key needs no signs, and the pattern fits', () {
    for (final (index, name) in KeySignature.majorKeys.indexed) {
      final key = KeySignature(index - 7);
      final home = [for (var step = -2; step <= 4; step++) step].firstWhere((step) => letterOf(step) == name[0]);
      final score = Music.lineUp(
        [for (var step = home; step <= home + 7; step++) (.quarter, step)],
        alters: {for (var i = 0; i <= 7; i++) i: key.alterOf(home + i)},
        key: key,
      );
      expect(score.notes.first.letter, name);
      expect([for (var i = 1; i < 8; i++) score.notes[i].midi - score.notes[i - 1].midi], [2, 2, 1, 2, 2, 2, 1]);
      expect(Engraving(score, hasBars: false).signs, isEmpty, reason: name);
    }
  });

  test('a natural cancels a key signature until the end of the bar', () {
    // F sharp, F, F, and then F sharp in the next bar.
    final score = Music.lineUp(
      [(.half, 1), (.quarter, 1), (.quarter, 1), (.whole, 1)],
      alters: {0: 1, 3: 1},
      bars: 2,
      key: .ofMajor('G')!,
    );
    expect(Engraving(score).signs, {1: Sign.natural});
    expect(score.remove(0).withMeter(.threeFour).key.fifths, 1);
  });

  testWidgets('a note takes the sharps of the key signature on its way', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'key-signatures', (part) => part is Explore);
    Pitch pitch() => controller(tester).score.notes.single.pitch;
    expect(find.bySemanticsLabel(RegExp('In the key signature: F sharp, C sharp')), findsOneWidget);
    await dragTo(tester, 0, 1);
    expect(pitch(), (step: 1, alter: 1));
    expect(controller(tester).engraving.signs, isEmpty);
    await dragTo(tester, 0, 2);
    expect(pitch(), (step: 2, alter: 0));
    // The white key next to it takes a natural.
    await pressKey(tester, 1);
    expect(pitch(), (step: 1, alter: 0));
    expect(controller(tester).engraving.signs.values, [Sign.natural]);
    await pressKey(tester, 1, isBlack: true);
    expect(controller(tester).engraving.signs, isEmpty);
    semantics.dispose();
  });

  testWidgets('a key signature doesn’t give an answer away, and directions follow it', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'key-signatures', (part) => part is Choose);
    expect(find.bySemanticsLabel('Note: in the first space'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await goTo(tester, 'key-signatures', (part) => part is Place);
    await dragTo(tester, 0, 4);
    await tap(tester, 'Check');
    expect(find.text('That’s B. C# is one place higher.'), findsOneWidget);
    await dragTo(tester, 0, 5);
    await tap(tester, 'Check');
    expect(find.textContaining('C is always C sharp'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('screen readers hear whole and half steps', (tester) async {
    final semantics = tester.ensureSemantics();
    await goTo(tester, 'major-scale', (part) => part.music.showsSteps);
    expect(find.bySemanticsLabel(RegExp(r'^Note: F, .*a half step from the last one$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Note: G, .*a whole step from the last one$')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('keys without a name keep it to themselves', (tester) async {
    await goTo(tester, 'half-steps', (part) => part is Press && part.notes.length == 5);
    await pressKey(tester, -2);
    await pressKey(tester, -2, isBlack: true);
    expect(find.text('Yes! Now note 3 of 5.'), findsOneWidget);
    final piano = tester.widget<Piano>(find.byType(Piano));
    final marks = piano.marks();
    expect(marks.keys, [(step: -2, isBlack: false), (step: -2, isBlack: true)]);
    expect(marks.values.expand((mark) => mark.names), isEmpty);
    // These are given.
    expect(piano.named.values, [
      ['C'],
      ['E'],
    ]);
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
          if (part.music.hasStaff) {
            expect(controller(tester).layout.width, lessThan(tester.getSize(find.byType(StaffView)).width + .1));
          }
          if (part.music.hasStaff) expect(tester.getRect(staff()).right, lessThan(size.width - 13));
          if (part.music.piano != null) {
            expect(tester.getRect(find.byType(Piano)).right, lessThan(size.width - 13));
            // Wide enough for a finger.
            expect(tester.widget<Piano>(find.byType(Piano)).layout.keyWidth, greaterThanOrEqualTo(18));
          }
          switch (part) {
            case Choose(:final answer):
              await tap(tester, answer);
            case Place():
              final from = part.notes[part.moved];
              final (lowest, highest) = part.music.range;
              final to = [for (var step = lowest; step <= highest; step++) step].firstWhere(part.accepts);
              await dragTo(tester, part.moved, to);
              expect(controller(tester).score.note(part.moved)!.step, to, reason: 'from $from');
              await tap(tester, 'Check');
            case Press():
              for (final note in part.music.score.notes) {
                await pressKeyOf(tester, note);
              }
              expect(find.text(part.praise), findsOneWidget);
            case Swap():
              final step = stepFor(part);
              for (final value in solve(part, part.music.score, step)!) {
                await tester.ensureVisible(find.byKey(ValueKey(value)));
                await tester.tap(find.byKey(ValueKey(value)));
                await settle(tester);
              }
              if (part.letter != null) await dragTo(tester, controller(tester).selected!.id, step);
              await tap(tester, 'Check');
              expect(find.text(part.praise), findsOneWidget);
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
