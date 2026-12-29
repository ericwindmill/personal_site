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

  String get withArticle => this == eighth ? 'an $label' : 'a $label';

  /// Such as "dotted half".
  String get kind => label.replaceFirst(' note', '');

  /// What it looks like, for people who can't see it when its name is the question.
  String get look => switch (this) {
    whole => 'open, without a stem',
    dottedHalf => 'open, with a stem and a dot',
    half => 'open, with a stem',
    dottedQuarter => 'filled in, with a stem and a dot',
    quarter => 'filled in, with a stem',
    eighth => 'filled in, with a stem and a flag',
  };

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

  /// Such as "3/4".
  String get label => '$beats/4';
}

/// A note at a place in time.
///
/// [step] counts lines and spaces up from the bottom line of the staff, so 0 is E4 and 8 is F5.
class Note {
  const Note({required this.id, required this.start, required this.value, required this.step, this.tiedTo});

  final int id;
  final int start;
  final NoteValue value;
  final int step;

  /// What a tie adds, for a note that is written as two. Ties at a bar line aren't here, because `Engraving` adds those
  /// by itself.
  final NoteValue? tiedTo;

  int get ticks => value.ticks + (tiedTo?.ticks ?? 0);
  int get end => start + ticks;

  /// Such as "half note" or "half note tied to a quarter note".
  String get label => '${value.label}${tiedTo == null ? '' : ' tied to ${tiedTo!.withArticle}'}';

  /// What it looks like, for people who can't see it when its length is the question.
  String get look => '${value.look}${tiedTo == null ? '' : ', tied to one that is ${tiedTo!.look}'}';

  /// Such as "G4".
  String get name => pitchName(step);

  /// Such as "G".
  String get letter => name[0];

  Note at(int start) => Note(id: id, start: start, value: value, step: step, tiedTo: tiedTo);
  Note on(int step) => Note(id: id, start: start, value: value, step: step, tiedTo: tiedTo);

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.start == start &&
      other.value == value &&
      other.step == step &&
      other.tiedTo == tiedTo;

  @override
  int get hashCode => Object.hash(id, start, value, step, tiedTo);

  @override
  String toString() => '$id:$name@$start+$ticks';
}

/// The number of a step's pitch in MIDI, where middle C is 60 and every half step is one.
int midiPitch(int step) {
  final fromC4 = step + 2;
  return 60 + 12 * (fromC4 / 7).floor() + const [0, 2, 4, 5, 7, 9, 11][fromC4 % 7];
}

String pitchName(int step) {
  // The bottom line is E4, two steps above C4.
  final fromC4 = step + 2;
  return '${'CDEFGAB'[fromC4 % 7]}${4 + (fromC4 / 7).floor()}';
}

/// Where a step is on the staff, such as "on the middle line".
String placeName(int step) {
  const names = ['bottom', 'second', 'middle', 'fourth', 'top'];
  if (step < -1) return 'below the staff';
  if (step == -1) return 'just below the staff';
  if (step > 9) return 'above the staff';
  if (step == 9) return 'just above the staff';
  return step.isEven
      ? 'on the ${names[step ~/ 2]} line'
      : 'in the ${const ['first', 'second', 'third', 'top'][step ~/ 2]} space';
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

  /// The start of the first empty stretch. The end of the staff when it is full.
  int get firstEmpty {
    var at = 0;
    for (final note in notes) {
      if (note.start > at) break;
      at = note.end;
    }
    return at;
  }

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

  /// Puts [added] at its start. When it needs more room than is empty there, the notes after it move later, but only
  /// as far as they have to. The rests between them get used up before the end of the music moves.
  Score insert(Note added) {
    final result = [added];
    var free = added.end;
    for (final note in notes) {
      if (note.start < added.start) {
        result.add(note);
      } else {
        final pushed = note.at(max(note.start, free));
        result.add(pushed);
        free = pushed.end;
      }
    }
    return withNotes(result);
  }

  /// Puts [added] where the note [id] starts, in its place.
  Score replace(int id, Note added) => remove(id).insert(added.at(note(id)!.start));

  /// Moves [moved] to the gap at [gap], and the notes it passes slide over to fill the space it left. Everything
  /// outside of that stretch stays put.
  Score reorder(Note moved, int gap) {
    final from = note(moved.id)!.start;
    final length = moved.ticks;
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

  /// Moves a note one place earlier or later: along an empty stretch, or past the note next to it. Null when there is
  /// nowhere left to go.
  Score? nudge(int id, {required bool later}) {
    final moved = note(id)!;
    final index = notes.indexOf(moved);
    // Only eighths can start between two beats.
    final isShort = moved.value == .eighth;
    if (later) {
      final next = index + 1 < notes.length ? notes[index + 1] : null;
      final wall = next?.start ?? capacity;
      if (moved.end >= wall) return next == null ? null : reorder(moved, next.end);
      final spot = moved.start + (isShort || moved.start.isOdd ? 1 : ticksPerBeat);
      return remove(id).insert(moved.at(min(spot, wall - moved.ticks)));
    }
    final previous = index > 0 ? notes[index - 1] : null;
    final wall = previous?.end ?? 0;
    if (moved.start <= wall) return previous == null ? null : reorder(moved, previous.start);
    final spot = moved.start - (isShort || moved.start.isOdd ? 1 : ticksPerBeat);
    return remove(id).insert(moved.at(max(spot, wall)));
  }

  /// Such as "bar 2, beat 1".
  String timeName(int start) {
    final inBar = start % meter.ticks;
    return 'bar ${start ~/ meter.ticks + 1}, ${start.isOdd ? 'just after ' : ''}beat ${inBar ~/ ticksPerBeat + 1}';
  }

  bool get isFull => filled.every((ticks) => ticks == meter.ticks);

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
