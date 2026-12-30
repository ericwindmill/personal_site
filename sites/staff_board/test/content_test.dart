import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/content/words.dart';
import 'package:staff_board/music/score.dart';

/// Checks the files in `content/`, so that a typo there never goes live.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Matcher failsWith(String text) =>
      throwsA(isA<FormatException>().having((error) => error.message, 'message', contains(text)));

  test('every file can be read, and every lesson is on the list', () async {
    final content = await Content.load(rootBundle);
    expect(content.lessons.map((lesson) => lesson.id).toSet(), {
      for (final file in Directory('content/lessons').listSync()) file.uri.pathSegments.last.replaceAll('.yaml', ''),
    });
    for (final id in ['learn', 'free-play']) {
      expect(content.entry(id).title, isNotEmpty);
    }
  });

  test('the code and the files have the same words', () async {
    final content = await Content.load(rootBundle);
    final code = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        (file.path, file.readAsStringSync()),
    ];
    void check(Words words, RegExp call, bool Function(String path) isIn) {
      final used = {
        for (final (path, text) in code)
          if (isIn(path))
            for (final match in call.allMatches(text)) match[1]!,
      };
      expect(words.names.toSet(), used);
    }

    check(content.app, RegExp(r"content\.app\(\s*'([^']+)'"), (_) => true);
    check(content.learn, RegExp(r"(?:\b_?words|content\.learn)\(\s*'([^']+)'"), (path) {
      return path.contains('lessons/') || path.endsWith('main.dart') || path.endsWith('move_buttons.dart');
    });
    check(content.freePlay, RegExp(r"\b_?words\(\s*'([^']+)'"), (path) => path.contains('lib/staff/'));
    check(
      content.tutorial,
      RegExp(r"\b(?:words|content\.tutorial)\(\s*'([^']+)'"),
      (path) => path.contains('tutorial/'),
    );
  });

  test('braces only have names that get filled in', () async {
    final content = await Content.load(rootBundle);
    const known = {
      'letter', 'goal', 'count', 'number', 'names', 'place', 'bar', 'where', 'when', 'length', 'meter', //
    };
    for (final words in [content.app, content.learn, content.freePlay, content.tutorial]) {
      for (final name in words.names) {
        // Keeps the braces whose names it doesn't know.
        expect(words(name, {for (final name in known) name: ''}), isNot(contains('{')), reason: name);
      }
    }
  });

  test('mistakes in a lesson say where they are', () {
    void read(String part) => readLesson(
      'test',
      ContentMap.parse('test.yaml', 'title: T\nabout: A\nparts: [{$part}]\nending: {tell: Bye, notes: [E4]}'),
    );
    read('tell: Hi, notes: [E4], light: spaces');
    expect(() => read('tell: Hi'), failsWith('test.yaml, parts 1: "notes" is missing'));
    expect(() => read('tell: Hi, notes: [E9]'), failsWith('there is no note "E9"'));
    expect(() => read('say: Hi, notes: [E4]'), failsWith('one of "tell"'));
    expect(() => read('tell: Hi, notes: [E4 long]'), failsWith('"long" is not a length'));
    expect(() => read('tell: Hi, notes: [E4 whole, E4], bars: 1'), failsWith('longer than the bars'));
    read('tell: Hi, notes: [E4 half + eighth], count: halves');
    expect(() => read('tell: Hi, notes: [E4 + quarter + quarter]'), failsWith('more than one tie'));
    expect(() => read('tell: Hi, notes: [E4], count: often'), failsWith('true, false or halves'));
    expect(() => read('swap: Hi, notes: [E4], praise: p'), failsWith('"bars" is missing'));
    expect(() => read('swap: Hi, notes: [E4 whole], bars: 1, praise: p'), failsWith('no rest to swap'));
    expect(() => read('swap: Hi, notes: [], bars: 1, goal: H, praise: p'), failsWith('a letter from A to G'));
    expect(
      () => read('choose: Hi, notes: [E4], choices: [A, B], answer: E, hint: h, praise: p'),
      failsWith('the answer "E" is not one of the choices'),
    );
    read('tell: Hi, notes: [C4], piano: [C4, C5], meter: 3/4, keys: all');
    expect(() => read('tell: Hi, notes: [E4], meter: 5/4'), failsWith('"meter" should be 4/4, 3/4, 2/4'));
    expect(() => read('press: Hi, notes: [E4], praise: p'), failsWith('"piano" is missing'));
    expect(() => read('tell: Hi, notes: [E5], piano: [C4, C5]'), failsWith('"piano" has no key for E5'));
    expect(() => read('tell: Hi, notes: [E4], piano: [C4, D4]'), failsWith('5 to 15 white keys'));
    expect(() => read('tell: Hi, notes: [E4], staff: false'), failsWith('there should be a piano'));
    expect(() => read('explore: Hi, notes: [E4], staff: false, piano: [C4, C5]'), failsWith('needs a staff'));
    expect(() => read('tell: Hi, notes: [C3]'), failsWith('C3 is too far from the staff'));
    read('tell: Hi, notes: [C2, E4], clef: bass');
    read('tell: Hi, notes: [E4], left: [C3], clef: both');
    expect(() => read('tell: Hi, notes: [E4], clef: alto'), failsWith('"clef" should be treble, bass or both'));
    expect(() => read('tell: Hi, notes: [C5], clef: bass'), failsWith('C5 is too far from the staff'));
    expect(() => read('tell: Hi, notes: [E4], left: [C3]'), failsWith('"left" needs "clef: both"'));
    expect(() => read('tell: Hi, notes: [B3], left: [C3], clef: both'), failsWith('B3 is too far from the staff'));
    expect(
      () => read('choose: Hi, notes: [E4], clef: both, secret: left, choices: [E], answer: E, hint: h, praise: p'),
      failsWith('both hands should play together'),
    );
    expect(() => read('swap: Hi, notes: [], bars: 1, clef: both, praise: p'), failsWith('needs just one staff'));
    final part = readLesson(
      'test',
      ContentMap.parse(
        'test.yaml',
        'title: T\nabout: A\nparts: [{tell: Hi, notes: [E4], light: [clef, G4]}]\nending: {tell: Bye, notes: [E4]}',
      ),
    ).parts.single;
    expect((part.music.lit.single, part.music.litClefs.single), (2, Clef.treble));
    read('tell: Hi, notes: [E4], clef: both, light: bass clef');
    expect(() => read('tell: Hi, notes: [E4], light: bass clef'), failsWith('there is no bass clef to light up'));
    expect(
      () => read('tell: Hi, notes: [E4], staff: false, piano: [C4, C5], light: clef'),
      failsWith('there is no clef to light up'),
    );
    read('tell: Hi, notes: [F#4, Gb4, F4], light: natural, piano: [C4, C5]');
    expect(() => read('tell: Hi, notes: [F#4], light: flat'), failsWith('there is no flat to light up'));
    expect(() => read('tell: Hi, notes: [C#5], piano: [C4, C5]'), failsWith('"piano" has no key for C#5'));
    expect(
      () => read('place: Hi, notes: [F4], goal: G#4, piano: [C4, C5], praise: p'),
      failsWith('the note to move is F'),
    );
    read('tell: Hi, notes: [F#4], key signature: D, light: key signature');
    expect(() => read('tell: Hi, notes: [F#4], key signature: H'), failsWith('should be a major key'));
    expect(() => read('tell: Hi, notes: [F#4], light: key signature'), failsWith('no key signature to light up'));
    expect(
      () => read('swap: Hi, notes: [], bars: 1, key signature: D, praise: p'),
      failsWith('can\'t have a key signature'),
    );
    expect(
      () => read('place: Hi, notes: [G4], goal: C5, key signature: D, praise: p'),
      failsWith('C5 is not in the key signature'),
    );
    expect(() => read('tell: Hi, notes: [E4, G4], steps: true'), failsWith('E4 and G4 are not a half or a whole step'));
    final file = ContentMap.parse('test.yaml', 'title: T\ntitel: T')..text('title');
    expect(file.finish, failsWith('nothing uses "titel"'));
  });
}
