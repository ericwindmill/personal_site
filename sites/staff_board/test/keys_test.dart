import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/look/art.dart';
import 'package:staff_board/main.dart';
import 'package:staff_board/music/score.dart';
import 'package:staff_board/saved/saved.dart';
import 'package:staff_board/staff/controller.dart';
import 'package:staff_board/staff/painters.dart';
import 'package:staff_board/tutorial/vignette.dart';

import 'fake_sound.dart';

void main() {
  setUpAll(() => (FontLoader('Jersey 15')..addFont(rootBundle.load('fonts/Jersey15-Regular.woff2'))).load());

  late StaffController controller;
  late FakeSound sound;

  Future<void> open(WidgetTester tester, {Size size = const Size(1200, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = '/free-play';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final art = (await tester.runAsync(Art.load))!;
    final content = (await tester.runAsync(() => Content.load(rootBundle)))!;
    await tester.pumpWidget(
      MusicTheoryApp(
        content: content,
        art: art,
        sound: sound = FakeSound(),
        saved: Memory()..add('tutorial', Vignette.values.map((vignette) => vignette.name)),
      ),
    );
    await tester.pumpAndSettle();
    final staff = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is MusicPainter);
    controller = (tester.widget<CustomPaint>(staff).painter! as MusicPainter).controller;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key, {bool shift = false, int times = 1}) async {
    for (var i = 0; i < times; i++) {
      if (shift) await tester.sendKeyDownEvent(.shiftLeft);
      await tester.sendKeyEvent(key);
      if (shift) await tester.sendKeyUpEvent(.shiftLeft);
      await tester.pumpAndSettle();
    }
  }

  /// Goes to the staff the way people do.
  Future<void> tabToStaff(WidgetTester tester) async {
    for (var i = 0; i < 10 && !controller.showsSelection; i++) {
      await press(tester, .tab);
    }
    expect(controller.showsSelection, isTrue);
  }

  Note? note(int id) => controller.score.note(id);

  testWidgets('Tab stops at the staff once, on the selected note', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    expect(controller.selected!.id, 0);
    expect(find.text('That’s C, just below the staff. Bar 1, beat 1.'), findsNothing);
    expect(find.text('That’s C, below the staff. Bar 1, beat 1.'), findsOneWidget);
    await press(tester, .arrowRight, times: 2);
    expect(controller.selected!.id, 2);
    await press(tester, .tab);
    expect(controller.showsSelection, isFalse);
    await press(tester, .tab, shift: true);
    expect(controller.selected!.id, 2);
    expect(controller.showsSelection, isTrue);
  });

  testWidgets('keys change pitch, place and length', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    await press(tester, .arrowUp);
    expect(note(0)!.name, 'D4');
    expect(sound.notes.last, 62);

    // Trades places with the next note, and back.
    await press(tester, .arrowRight, shift: true);
    expect((note(0)!.start, note(1)!.start), (2, 0));
    await press(tester, .arrowLeft, shift: true);
    expect((note(0)!.start, note(1)!.start), (0, 2));

    await press(tester, .digit3);
    expect(note(0)!.value, NoteValue.half);
    expect(note(1)!.start, 4);
    expect(find.text('Now a half note.'), findsOneWidget);
  });

  testWidgets('a note at the edge stays, and the star says why', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    await press(tester, .arrowLeft, shift: true);
    expect(note(0)!.start, 0);
    expect(find.text('That’s the start of the staff.'), findsOneWidget);
    await press(tester, .arrowDown, times: 5);
    expect(note(0)!.step, -4);
    expect(find.text('That’s as low as it goes.'), findsOneWidget);
  });

  testWidgets('a note walks through empty bars to the end', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    await press(tester, .arrowRight, times: 6);
    await press(tester, .arrowRight, shift: true, times: 20);
    expect(note(6)!.start, 28);
    expect(find.text('That’s the end of the staff.'), findsOneWidget);
    await press(tester, .enter);
    expect(controller.score.notes, hasLength(7));
    expect(find.textContaining('No room!'), findsOneWidget);
  });

  testWidgets('Enter adds, Delete removes, and the staff can be emptied and filled again', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    await press(tester, .enter);
    expect(controller.score.notes, hasLength(8));
    expect(controller.selected!.start, 2);
    await press(tester, .delete, times: 8);
    expect(controller.score.notes, isEmpty);
    expect(controller.showsSelection, isTrue);
    await press(tester, .digit6);
    expect(controller.score.notes.single.value, NoteValue.eighth);
    // The new note has the focus.
    await press(tester, .arrowUp);
    expect(controller.score.notes.single.name, 'A4');
  });

  testWidgets('the boxes add a note, which then takes the keys', (tester) async {
    await open(tester);
    Focus.of(tester.element(find.text('Half'))).requestFocus();
    await tester.pumpAndSettle();
    await press(tester, .space);
    expect(controller.selected!.value, NoteValue.half);
    expect(controller.score.notes, hasLength(8));
    await press(tester, .arrowUp);
    expect(controller.selected!.name, 'D4');
  });

  testWidgets('Space plays and stops', (tester) async {
    await open(tester);
    await tabToStaff(tester);
    await tester.sendKeyEvent(.space);
    await tester.pump();
    expect(controller.isPlaying, isTrue);
    await press(tester, .space);
    expect(controller.isPlaying, isFalse);
  });

  testWidgets('keys carry on from a note that was clicked, and Escape lets go of one', (tester) async {
    await open(tester);
    final staff = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is MusicPainter);
    final piece = controller.engraving.pieces.firstWhere((piece) => piece.note.id == 3);
    final at = tester.getTopLeft(staff) + controller.sprite(piece).toAt;
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(controller.showsSelection, isFalse);
    await press(tester, .arrowUp);
    expect(note(3)!.name, 'B4');
    expect(controller.showsSelection, isTrue);

    final before = controller.score;
    final gesture = await tester.startGesture(at);
    await gesture.moveBy(const Offset(200, 30));
    await tester.pump();
    await press(tester, .escape);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.score.notes, before.notes);
  });

  testWidgets('screen readers hear every note and what happened', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final messages = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(SystemChannels.accessibility, (message) async {
      final event = message! as Map<Object?, Object?>;
      if (event['type'] == 'announce') messages.add((event['data']! as Map<Object?, Object?>)['message']! as String);
      return null;
    });

    expect(find.semantics.byLabel(RegExp('^Staff in 4/4 with 7 notes')), findsOne);
    final first = find.semantics.byLabel('quarter note, bar 1, beat 1');
    expect(first, findsOne);
    expect(first.evaluate().single.value, 'C, below the staff');
    expect(find.semantics.byLabel('half note, bar 2, beat 4, tied into the next bar'), findsOne);

    tester.semantics.performAction(first, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(note(0)!.name, 'D4');

    await press(tester, .arrowRight, shift: true);
    expect(messages, ['Traded places with E. Now at bar 1, beat 2.']);

    tester.semantics.performAction(find.semantics.byLabel('Add an eighth note'), SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(messages.last, 'Added an eighth note at bar 1, beat 3.');
    semantics.dispose();
  });

  testWidgets('on a phone, a screen reader can do everything with buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, size: const Size(390, 664));
    final messages = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(SystemChannels.accessibility, (message) async {
      final event = message! as Map<Object?, Object?>;
      if (event['type'] == 'announce') messages.add((event['data']! as Map<Object?, Object?>)['message']! as String);
      return null;
    });
    Future<void> activate(String label) async {
      tester.semantics.performAction(find.semantics.byLabel(label), SemanticsAction.tap);
      await tester.pumpAndSettle();
    }

    expect(find.semantics.byLabel('Move later'), findsNothing);
    await activate('Show buttons to move and remove notes');
    expect(messages.last, contains('Selected: quarter note, bar 1, beat 1, C, below the staff.'));
    expect(tester.getRect(find.text('Lower')).bottom, lessThan(664));

    await activate('Next note');
    expect(messages.last, 'Selected: quarter note, bar 1, beat 2, E, on the bottom line.');
    await activate('Move earlier');
    expect((note(0)!.start, note(1)!.start), (2, 0));
    await activate('Move later');
    expect((note(0)!.start, note(1)!.start), (0, 2));
    // The focus stays with the button.
    expect(controller.hasFocus, isFalse);
    await activate('Move higher');
    expect(note(1)!.name, 'F4');
    expect(messages.last, 'Now F, in the first space.');
    await activate('Remove note');
    expect(note(1), isNull);
    expect(messages.last, 'Removed F.');
    await activate('Add a half note');
    expect(controller.score.notes, hasLength(7));

    await activate('Hide buttons to move and remove notes');
    expect(find.semantics.byLabel('Move later'), findsNothing);
    semantics.dispose();
  });

  testWidgets('sliding a note picks it for the buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, size: const Size(390, 664));
    tester.semantics.performAction(find.semantics.byLabel('half note, bar 1, beat 3'), SemanticsAction.increase);
    await tester.pumpAndSettle();
    tester.semantics.performAction(find.semantics.byLabel('Remove note'), SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(note(2), isNull);
    semantics.dispose();
  });

  testWidgets('a tap on a box adds a note only while the buttons show', (tester) async {
    await open(tester);
    await tester.tap(find.text('Half'));
    await tester.pumpAndSettle();
    expect(controller.score.notes, hasLength(7));
    controller.toggleButtons();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Half'));
    await tester.pumpAndSettle();
    expect(controller.score.notes, hasLength(8));
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(controller.score.notes, hasLength(7));
  });
}
