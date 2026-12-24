import 'dart:math';

/// All time is counted in ticks. An eighth note, the shortest value there is, lasts one.
const ticksPerBeat = 2;

enum NoteValue {
  whole(8, 'whole note'),
  dottedHalf(6, 'dotted half note'),
  half(4, 'half note'),
  dottedQuarter(3, 'dotted quarter note'),
  quarter(2, 'quarter note'),
  eighth(1, 'eighth note');

  const NoteValue(this.ticks, this.label);

  final int ticks;
  final String label;

  static NoteValue? ofLength(int ticks) => values.where((value) => value.ticks == ticks).firstOrNull;
}

enum Meter {
  fourFour(4),
  threeFour(3),
  twoFour(2);

  const Meter(this.beats);

  /// Quarter notes in a bar.
  final int beats;

  int get ticks => beats * ticksPerBeat;
}

/// A note at a place in time.
///
/// [step] counts lines and spaces up from the bottom line of the staff, so 0 is E4 and 8 is F5.
class Note {
  const Note({required this.id, required this.start, required this.value, required this.step});

  final int id;
  final int start;
  final NoteValue value;
  final int step;

  int get end => start + value.ticks;

  /// Such as "G4".
  String get name => pitchName(step);

  Note at(int start) => Note(id: id, start: start, value: value, step: step);

  @override
  bool operator ==(Object other) =>
      other is Note && other.id == id && other.start == start && other.value == value && other.step == step;

  @override
  int get hashCode => Object.hash(id, start, value, step);

  @override
  String toString() => '$id:$name@$start+${value.ticks}';
}

String pitchName(int step) {
  // The bottom line is E4, two steps above C4.
  final fromC4 = step + 2;
  return '${'CDEFGAB'[fromC4 % 7]}${4 + (fromC4 / 7).floor()}';
}

/// One line of music: notes in order that never overlap.
///
/// Nothing here knows about bars or rests. Those are worked out from where the notes are (see `Engraving`), so no
/// edit can leave them wrong.
class Score {
  Score({required this.meter, this.bars = 4, List<Note> notes = const []})
    : notes = List.unmodifiable([...notes]..sort((one, other) => one.start.compareTo(other.start)));

  final Meter meter;
  final int bars;
  final List<Note> notes;

  int get capacity => bars * meter.ticks;

  /// Where the last note ends.
  int get length => notes.isEmpty ? 0 : notes.last.end;

  bool get fits => length <= capacity;

  /// The notes that go past the last bar.
  Set<int> get overflowing => {
    for (final note in notes)
      if (note.end > capacity) note.id,
  };

  Note? note(int id) => notes.where((note) => note.id == id).firstOrNull;

  Score withNotes(Iterable<Note> notes) => Score(meter: meter, bars: bars, notes: [...notes]);

  Score withMeter(Meter meter) => Score(meter: meter, bars: bars, notes: notes);

  /// Takes a note out. Nothing else moves, so its time is left empty.
  Score remove(int id) => withNotes(notes.where((note) => note.id != id));

  /// Puts [added] at its start. When it needs more room than is empty there, everything after it moves later by the
  /// difference.
  ///
  /// With [usesRests], notes only move as far as they have to, so the rests after it shrink before the end of the
  /// music moves.
  Score insert(Note added, {bool usesRests = false}) {
    final later = notes.where((note) => note.start >= added.start);
    final push = later.isEmpty ? 0 : max(0, added.end - later.first.start);
    final result = [added];
    var free = added.end;
    for (final note in notes) {
      final start = switch (note.start) {
        final start when start < added.start => start,
        final start when usesRests => max(start, free),
        final start => start + push,
      };
      result.add(note.at(start));
      if (note.start >= added.start) free = start + note.value.ticks;
    }
    return withNotes(result);
  }

  /// Puts [added] where the note [id] starts, in its place.
  Score replace(int id, Note added, {bool usesRests = false}) =>
      remove(id).insert(added.at(note(id)!.start), usesRests: usesRests);

  /// Moves [moved] to the gap at [gap], and the notes it passes slide over to fill the space it left. Everything
  /// outside of that stretch stays put.
  Score reorder(Note moved, int gap) {
    final from = note(moved.id)!.start;
    final length = moved.value.ticks;
    return withNotes([
      for (final note in notes)
        if (note.id == moved.id)
          moved.at(gap > from ? gap - length : gap)
        else if (note.start > from && note.start < gap)
          note.at(note.start - length)
        else if (note.start >= gap && note.start < from)
          note.at(note.start + length)
        else
          note,
    ]);
  }

  /// How many ticks of each bar have a note sounding.
  List<int> get filled => [
    for (var bar = 0; bar < bars; bar++)
      notes.fold(0, (sum, note) {
        final start = note.start.clamp(bar * meter.ticks, (bar + 1) * meter.ticks);
        final end = note.end.clamp(bar * meter.ticks, (bar + 1) * meter.ticks);
        return sum + end - start;
      }),
  ];
}
