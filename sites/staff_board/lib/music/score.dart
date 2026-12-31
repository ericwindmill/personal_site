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

/// The lowest and the highest place on a staff without ledger lines, and with them. See [Note.place].
const staffRange = (-1, 9);
const ledgerRange = (-4, 12);

/// Says which notes the lines and spaces of a staff are.
enum Clef {
  treble(0),
  bass(-12);

  const Clef(this.bottom);

  /// The step of the bottom line.
  final int bottom;
}

/// What raises or lowers a note by a half step, or takes that back.
enum Sign {
  flat(-1, 'b'),
  natural(0, ''),
  sharp(1, '#');

  const Sign(this.alter, this.suffix);

  /// How many half steps it adds.
  final int alter;

  /// What comes after a letter, such as in "F#".
  final String suffix;

  static Sign of(int alter) => values.firstWhere((sign) => sign.alter == alter);
}

/// The sharps or flats at the start of a staff, which go for every note with their letter.
class KeySignature {
  const KeySignature(this.fifths) : assert(fifths >= -7 && fifths <= 7);

  /// The one of a major key, such as "D" or "Bb". Null when there is no such key.
  static KeySignature? ofMajor(String name) {
    final index = majorKeys.indexOf(name);
    return index < 0 ? null : KeySignature(index - 7);
  }

  /// From seven flats to seven sharps.
  static const majorKeys = ['Cb', 'Gb', 'Db', 'Ab', 'Eb', 'Bb', 'F', 'C', 'G', 'D', 'A', 'E', 'B', 'F#', 'C#'];

  static const none = KeySignature(0);

  /// How many sharps there are, or flats when it is below zero.
  final int fifths;

  bool get isEmpty => fifths == 0;
  int get count => fifths.abs();
  Sign get sign => Sign.of(fifths.sign);

  /// The letters with a sharp or a flat, in the order that they are written.
  List<String> get letters => (fifths > 0 ? 'FCGDAEB' : 'BEADGCF').split('').take(count).toList();

  /// What it adds to a line or space.
  int alterOf(int step) => letters.contains(letterOf(step)) ? fifths.sign : 0;

  /// The [Note.place] of each sign, from left to right. A bass clef has them one line lower.
  List<int> placesOn(Clef clef) => [
    for (final place in (fifths > 0 ? const [8, 5, 9, 6, 3, 7, 4] : const [4, 7, 3, 6, 2, 5, 1]).take(count))
      clef == .bass ? place - 2 : place,
  ];
}

/// A line or space, and how many half steps a sharp or flat adds to it: 1, -1, or 0 without one.
typedef Pitch = ({int step, int alter});

/// Middle C, which is between the two staves of a piano.
const middleC = -2;

/// A note at a place in time.
///
/// [step] is its pitch, counted in letters up from E4, the bottom line of a staff with a treble clef. So F5, the top
/// line, is 8.
class Note {
  const Note({
    required this.id,
    required this.start,
    required this.value,
    required this.step,
    this.alter = 0,
    this.tiedTo,
    this.clef = .treble,
  });

  final int id;
  final int start;
  final NoteValue value;
  final int step;

  /// How many half steps higher than its line or space it sounds: 1 for a sharp, and -1 for a flat. Whether that takes a
  /// sign depends on the notes before it, so `Engraving` works that out.
  final int alter;

  /// What a tie adds, for a note that is written as two. Ties at a bar line aren't here, because `Engraving` adds those
  /// by itself.
  final NoteValue? tiedTo;

  /// The staff that it is on.
  final Clef clef;

  /// Counts lines and spaces up from the bottom line of its staff, so 0 to 8 are on the staff, and even ones on lines.
  int get place => step - clef.bottom;

  int get ticks => value.ticks + (tiedTo?.ticks ?? 0);
  int get end => start + ticks;

  bool overlaps(Note other) => start < other.end && other.start < end;

  /// Such as "half note" or "half note tied to a quarter note".
  String get label => '${value.label}${tiedTo == null ? '' : ' tied to ${tiedTo!.withArticle}'}';

  /// What it looks like, for people who can't see it when its length is the question.
  String get look => '${value.look}${tiedTo == null ? '' : ', tied to one that is ${tiedTo!.look}'}';

  Pitch get pitch => (step: step, alter: alter);

  int get midi => midiPitch(step) + alter;

  /// Such as "G4" or "F#4".
  String get name => pitchName(step, alter);

  /// Such as "G" or "F#".
  String get letter => letterOf(step, alter);

  Note at(int start) => _copy(start: start);

  /// The same note on another line or space. It keeps its sharp or flat, unless there is another [alter].
  Note on(int step, {Clef? clef, int? alter}) => _copy(step: step, clef: clef, alter: alter);
  Note withId(int id) => _copy(id: id);

  Note _copy({int? id, int? start, int? step, int? alter, Clef? clef}) => Note(
    id: id ?? this.id,
    start: start ?? this.start,
    value: value,
    step: step ?? this.step,
    alter: alter ?? this.alter,
    tiedTo: tiedTo,
    clef: clef ?? this.clef,
  );

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.start == start &&
      other.value == value &&
      other.step == step &&
      other.alter == alter &&
      other.tiedTo == tiedTo &&
      other.clef == clef;

  @override
  int get hashCode => Object.hash(id, start, value, step, alter, tiedTo, clef);

  @override
  String toString() => '$id:$name@$start+$ticks';
}

/// The number of a step's pitch in MIDI, where middle C is 60 and every half step is one.
int midiPitch(int step) {
  final fromC4 = step + 2;
  return 60 + 12 * (fromC4 / 7).floor() + const [0, 2, 4, 5, 7, 9, 11][fromC4 % 7];
}

/// Such as "G4", or "F#4" with a sharp.
String pitchName(int step, [int alter = 0]) {
  // The bottom line is E4, two steps above C4.
  final fromC4 = step + 2;
  return '${'CDEFGAB'[fromC4 % 7]}${Sign.of(alter).suffix}${4 + (fromC4 / 7).floor()}';
}

/// Such as "G", or "F#" with a sharp.
String letterOf(int step, [int alter = 0]) => '${pitchName(step)[0]}${Sign.of(alter).suffix}';

/// Writes out sharps and flats in full, for screen readers: "F sharp" for "F#".
String spoken(String text) => text.replaceAllMapped(
  RegExp(r'\b([A-G])(#|b\b)'),
  (match) => '${match[1]} ${match[2] == '#' ? 'sharp' : 'flat'}',
);

/// Where a [Note.place] is on the staff, such as "on the middle line".
String placeName(int place) {
  const names = ['bottom', 'second', 'middle', 'fourth', 'top'];
  if (place < -1) return 'below the staff';
  if (place == -1) return 'just below the staff';
  if (place > 9) return 'above the staff';
  if (place == 9) return 'just above the staff';
  return place.isEven
      ? 'on the ${names[place ~/ 2]} line'
      : 'in the ${const ['first', 'second', 'third', 'top'][place ~/ 2]} space';
}

/// One line of music: notes in order that never overlap. With two staves, that goes for each of them, because a hand
/// plays each.
///
/// Nothing here knows about bars or rests. Those are worked out from where the notes are (see `Engraving`), so no
/// edit can leave them wrong.
class Score {
  Score({
    required this.meter,
    this.bars = 4,
    List<Note> notes = const [],
    this.clefs = const [.treble],
    this.key = .none,
  }) : notes = List.unmodifiable(<Note>[...notes]..sort(_compare));

  /// Notes that start together go from the top staff to the bottom one.
  static int _compare(Note one, Note other) =>
      one.start == other.start ? one.clef.index - other.clef.index : one.start.compareTo(other.start);

  final Meter meter;
  final int bars;
  final List<Note> notes;

  /// The clef of each staff, from the top. There are two for a piano.
  final List<Clef> clefs;

  final KeySignature key;

  /// The sharp or flat of a note that moves to [step]. A key signature decides, and without one, the note keeps its own.
  int alterFor(Note note, int step) => key.isEmpty ? note.alter : key.alterOf(step);

  bool get isGrand => clefs.length > 1;

  /// Whether any notes sound at the same time, one in each hand.
  late final bool isTogether =
      isGrand && notes.any((one) => notes.any((other) => one.clef != other.clef && one.overlaps(other)));

  /// The lowest and the highest step on one of the staves. In between two staves, neither goes past middle C.
  (int, int) stepsOn(Clef clef, {required bool hasLedger}) {
    final (lowest, highest) = hasLedger ? ledgerRange : staffRange;
    return (
      isGrand && clef == .treble ? middleC : clef.bottom + lowest,
      isGrand && clef == .bass ? middleC : clef.bottom + highest,
    );
  }

  /// The lowest and the highest step that [note] can move to. It can go to the other staff, unless both hands play.
  (int, int) stepsFor(Note note, {required bool hasLedger}) => isTogether
      ? stepsOn(note.clef, hasLedger: hasLedger)
      : (stepsOn(clefs.last, hasLedger: hasLedger).$1, stepsOn(clefs.first, hasLedger: hasLedger).$2);

  /// Gives a note another pitch. It goes to the other staff when there is no room for that on its own.
  Note shift(Note note, int step) => note.on(
    step,
    alter: step == note.step ? null : alterFor(note, step),
    clef: !isGrand || step == middleC
        ? note.clef
        : step > middleC
        ? .treble
        : .bass,
  );

  int get capacity => bars * meter.ticks;

  /// Where the last note ends.
  int get length => notes.fold(0, (length, note) => max(length, note.end));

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

  Score withNotes(Iterable<Note> notes) => Score(meter: meter, bars: bars, notes: [...notes], clefs: clefs, key: key);

  Score withMeter(Meter meter) => Score(meter: meter, bars: bars, notes: notes, clefs: clefs, key: key);

  /// Takes a note out. Nothing else moves, so its time is left empty.
  Score remove(int id) => withNotes(notes.where((note) => note.id != id));

  /// Puts [added] at its start. When it needs more room than is empty there, the notes after it move later, but only
  /// as far as they have to. The rests between them get used up before the end of the music moves. The other staff stays
  /// as it is.
  Score insert(Note added) {
    final result = [added];
    var free = added.end;
    for (final note in notes) {
      if (note.start < added.start || note.clef != added.clef) {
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
