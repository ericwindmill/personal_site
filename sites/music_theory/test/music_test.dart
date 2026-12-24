import 'dart:math';

import 'package:music_theory/music/engraving.dart';
import 'package:music_theory/music/landing.dart';
import 'package:music_theory/music/score.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notes one after another. A null leaves a quarter rest.
Score line(List<NoteValue?> values, {Meter meter = .fourFour, int bars = 4}) {
  final notes = <Note>[];
  var at = 0;
  for (final (i, value) in values.indexed) {
    if (value != null) notes.add(Note(id: i, start: at, value: value, step: 2));
    at += value?.ticks ?? 2;
  }
  return Score(meter: meter, bars: bars, notes: notes);
}

Map<int, int> starts(Score score) => {for (final note in score.notes) note.id: note.start};
Note added(NoteValue value, [int start = 0]) => Note(id: 99, start: start, value: value, step: 4);

void main() {
  const q = NoteValue.quarter;

  test('names pitches', () {
    expect([-4, -2, 0, 2, 4, 5, 8, 12].map(pitchName), ['A3', 'C4', 'E4', 'G4', 'B4', 'C5', 'F5', 'C6']);
  });

  test('numbers pitches', () {
    expect([-4, -2, 0, 1, 2, 5, 12].map(midiPitch), [57, 60, 64, 65, 67, 72, 84]);
  });

  group('editing', () {
    test('an insert pushes the notes after it later', () {
      expect(starts(line([q, q, q]).insert(added(.half, 2))), {0: 0, 99: 2, 1: 6, 2: 8});
    });

    test('a longer note in a rest pushes by only what is missing', () {
      expect(starts(line([q, null, q]).insert(added(.half, 2))), {0: 0, 99: 2, 2: 6});
      expect(starts(line([q, null, q]).insert(added(.eighth, 2))), {0: 0, 99: 2, 2: 4});
    });

    test('removing leaves a rest', () {
      final score = line([q, q, q]).remove(1);
      expect(starts(score), {0: 0, 2: 4});
      expect(Engraving(score).rests.first.start, 2);
    });

    test('replacing with a shorter or longer note', () {
      expect(starts(line([q, q, q]).replace(1, added(.eighth))), {0: 0, 99: 2, 2: 4});
      expect(starts(line([q, q, q]).replace(1, added(.half))), {0: 0, 99: 2, 2: 6});
    });

    test('rests get used up by a push', () {
      final score = line([q, null, q, q, null, q]);
      expect(starts(score.insert(added(.half, 4))), {0: 0, 99: 4, 2: 8, 3: 10, 5: 12});
      expect(starts(score.insert(added(q, 4))), {0: 0, 99: 4, 2: 6, 3: 8, 5: 10});
    });

    test('going past the last bar is noticed', () {
      final score = line([q, q, q, q], bars: 1).insert(added(q));
      expect(score.fits, isFalse);
      expect(score.overflowing, {3});
    });

    test('reordering only touches the notes that were passed', () {
      final score = line([q, q, q, q]);
      expect(starts(score.reorder(score.notes[1], 6)), {0: 0, 2: 2, 1: 4, 3: 6});
      expect(starts(score.reorder(score.notes[3], 2)), {0: 0, 3: 2, 1: 4, 2: 6});
      expect(starts(score.reorder(score.notes[1], 4)), starts(score));
    });
  });

  test('a moved note trades places with notes, and leaves a rest when it goes into one', () {
    final score = line([q, q, q, null, null]);
    Map<int, int> drop(double at) =>
        starts(Landing.find(score.remove(0), at: at, value: q, home: 0).apply(score, score.notes[0]));
    expect(drop(3), {1: 0, 0: 2, 2: 4});
    expect(drop(8), {1: 2, 2: 4, 0: 8});
  });

  group('engraving', () {
    test('a note over a bar line is split and tied', () {
      final pieces = Engraving(line([q, q, q, .half])).pieces.where((piece) => piece.note.id == 3).toList();
      expect([for (final piece in pieces) (piece.start, piece.value, piece.isLast)], [(6, q, false), (8, q, true)]);
    });

    test('empty bars get one whole rest', () {
      final rests = Engraving(line([], meter: .threeFour)).rests;
      expect(rests, hasLength(4));
      expect(rests.every((rest) => rest.isWholeBar), isTrue);
    });

    test('eighths are beamed inside a beat only', () {
      const e = NoteValue.eighth;
      List<(int, int)> beams(List<NoteValue?> values) => [
        for (final (a, b) in Engraving(line(values)).beams) (a.start, b.start),
      ];
      expect(beams([e, e, e, e]), [(0, 1), (2, 3)]);
      expect(beams([e, q, e]), isEmpty);
    });
  });

  group('landing', () {
    Landing find(Score base, double at, {NoteValue value = q, int? home, int? replacing}) =>
        Landing.find(base, at: at, value: value, home: home, replacing: replacing);

    test('on a note goes before it, and replaces it once held', () {
      final base = line([q, q, q]);
      final landing = find(base, 2.2);
      expect((landing.kind, landing.start, landing.over), (LandingKind.insert, 2, 1));
      expect(find(base, 2.2, replacing: 1).kind, LandingKind.replace);
      expect(find(base, 2.2, replacing: 2).kind, LandingKind.insert);
    });

    test('between notes', () {
      final landing = find(line([q, q, q]), 3);
      expect((landing.kind, landing.start, landing.over), (LandingKind.insert, 4, null));
    });

    test('in a rest, on the nearest beat', () {
      expect(find(line([]), 5.2).start, 6);
      expect(find(line([]), 5.2, value: .eighth).start, 5);
      expect(find(line([.eighth]), 1.2).start, 1);
    });

    test('near where it came from', () {
      expect(find(line([q, null, q]), 2.7, home: 2).kind, LandingKind.home);
    });
  });

  test('no series of drops breaks a bar', () {
    final random = Random(7);
    for (final meter in Meter.values) {
      var score = Score(meter: meter);
      for (var id = 0; id < 3000; id++) {
        final moved = score.notes.isNotEmpty && random.nextBool()
            ? score.notes[random.nextInt(score.notes.length)]
            : null;
        final value = moved?.value ?? NoteValue.values[random.nextInt(NoteValue.values.length)];
        final note = Note(id: moved?.id ?? id, start: 0, value: value, step: random.nextInt(17) - 4);
        final base = score.remove(note.id);
        final at = random.nextDouble() * score.capacity;
        var landing = Landing.find(base, at: at, value: value, home: moved?.start);
        if (random.nextInt(3) == 0) {
          landing = Landing.find(base, at: at, value: value, home: moved?.start, replacing: landing.over);
        }
        final next = landing.apply(score, note);

        for (var i = 1; i < next.notes.length; i++) {
          expect(next.notes[i].start, greaterThanOrEqualTo(next.notes[i - 1].end), reason: '$next');
        }
        final replaced = landing.kind == .replace ? 1 : 0;
        expect(next.notes.length, base.notes.length + 1 - replaced);
        if (!next.fits) {
          if (random.nextBool()) score = base;
          continue;
        }
        score = next;

        // Every bar adds up, and nothing crosses a bar line.
        final engraving = Engraving(score);
        final perBar = List.filled(score.bars, 0);
        for (final (start, ticks) in [
          for (final piece in engraving.pieces) (piece.start, piece.value.ticks),
          for (final rest in engraving.rests) (rest.start, rest.isWholeBar ? meter.ticks : rest.value.ticks),
        ]) {
          expect(start ~/ meter.ticks, (start + ticks - 1) ~/ meter.ticks);
          perBar[start ~/ meter.ticks] += ticks;
        }
        expect(perBar, everyElement(meter.ticks));
      }
    }
  });
}
