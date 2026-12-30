import 'dart:math';

import '../content/words.dart';
import '../music/piano_key.dart';
import '../music/score.dart';
import '../staff/setup.dart';

/// A few short parts that teach one thing, and check it along the way.
class Lesson {
  const Lesson({required this.id, required this.title, required this.about, required this.parts, required this.ending});

  /// For its address.
  final String id;
  final String title;
  final String about;
  final List<Part> parts;

  /// What the star says once every part is done.
  final Tell ending;

  String get route => '/learn/$id';
}

/// The keys of a piano, from one white key to another, and the pitches to write on them. White keys have the same steps as
/// the lines and spaces of a staff.
typedef Keys = ({int from, int to, Set<Pitch> named});

/// The staff of a part, before anything is done with it.
class Music {
  const Music(
    this.score, {
    this.hasBars = false,
    this.lit = const {},
    this.litClefs = const {},
    this.litSigns = const {},
    this.litKey = false,
    this.showsSteps = false,
    this.names = const {},
    this.isCounted = false,
    this.countsHalves = false,
    this.hasSignature = false,
    this.hasLedger = false,
    this.hasStaff = true,
    this.piano,
    this.namesKeys = true,
  });

  /// A note's id is its place among the others.
  final Score score;

  /// Whether there are bars and rests. Those always come with a time signature.
  final bool hasBars;

  /// Whether to show a time signature without them.
  final bool hasSignature;

  /// The lines and spaces that light up.
  final Set<int> lit;

  /// The clefs that light up.
  final Set<Clef> litClefs;

  /// The kinds of signs in front of notes that light up.
  final Set<Sign> litSigns;

  /// Whether the key signature lights up.
  final bool litKey;

  /// Whether it says between the notes if they are a whole or a half step apart.
  final bool showsSteps;

  /// The lines and spaces with their letter at the end of the staff.
  final Set<int> names;

  /// Whether beats are counted below the staff, rather than letters written there.
  final bool isCounted;

  /// Whether that goes for the "and" between two beats, too.
  final bool countsHalves;

  /// Whether notes can go further above and below the staff than right next to it.
  final bool hasLedger;

  /// Whether there is a staff. Without one, the notes are only on the piano.
  final bool hasStaff;

  /// The piano below the staff. Null when there is none.
  final Keys? piano;

  /// Whether the keys of the notes have their names on them.
  final bool namesKeys;

  /// Whether any of the notes has a sharp or a flat, or could get one from the key signature.
  bool get hasAltered => !score.key.isEmpty || score.notes.any((note) => note.alter != 0);

  /// The lowest and the highest step for a note.
  (int, int) get range => (
    score.stepsOn(score.clefs.last, hasLedger: hasLedger).$1,
    score.stepsOn(score.clefs.first, hasLedger: hasLedger).$2,
  );

  /// Puts notes one after another. Null is a rest instead of a step. The lengths in [ties] are tied on to the note at
  /// that place in the list, and [alters] has the sharps and flats in the same way.
  ///
  /// With two staves, the notes go on the one for their pitch. When there is something for the [left] hand to play at the
  /// same time, the others are all for the right one.
  ///
  /// Without [bars], they go as near the middle of the staff as they can.
  static Score lineUp(
    List<(NoteValue, int?)> notes, {
    int? bars,
    bool hasSignature = false,
    Meter? meter,
    Map<int, NoteValue> ties = const {},
    Map<int, int> alters = const {},
    List<Clef> clefs = const [.treble],
    List<(NoteValue, int?)> left = const [],
    Map<int, NoteValue> leftTies = const {},
    Map<int, int> leftAlters = const {},
    KeySignature key = .none,
  }) {
    int lengthOf(List<(NoteValue, int?)> notes, Map<int, NoteValue> ties) =>
        [...notes.map((note) => note.$1), ...ties.values].fold(0, (sum, value) => sum + value.ticks);
    final length = max(lengthOf(notes, ties), lengthOf(left, leftTies));
    final isShort = bars == null && length <= 4;
    final placed = <Note>[];
    void place(
      List<(NoteValue, int?)> notes,
      Map<int, NoteValue> ties,
      Map<int, int> alters,
      Clef Function(int step) clefOf,
    ) {
      var at = isShort ? 2 : 0;
      for (final (index, (value, step)) in notes.indexed) {
        final tiedTo = ties[index];
        if (step != null) {
          placed.add(
            Note(
              id: placed.length,
              start: at,
              value: value,
              step: step,
              alter: alters[index] ?? 0,
              tiedTo: tiedTo,
              clef: clefOf(step),
            ),
          );
        }
        at += value.ticks + (tiedTo?.ticks ?? 0);
      }
    }

    place(notes, ties, alters, (step) => left.isEmpty && step < middleC ? clefs.last : clefs.first);
    place(left, leftTies, leftAlters, (_) => clefs.last);
    // Where nothing shows the bars, shorter ones leave less room over at the end.
    final Meter shown = meter ?? (bars == null && !hasSignature ? .twoFour : .fourFour);
    final score = Score(
      meter: shown,
      bars: bars ?? ((isShort ? 8 : length) / shown.ticks).ceil(),
      notes: placed,
      clefs: clefs,
      key: key,
    );
    // Ids go in the order of the music, also from one hand to the other.
    return score.withNotes([
      for (final (id, note) in score.notes.indexed) note.withId(id),
    ]);
  }
}

/// One screen of a lesson: something the star says, and a staff that goes with it.
sealed class Part {
  const Part(this.text, this.music);

  final String text;
  final Music music;

  /// The steps of the notes, by their id.
  List<int> get notes => [for (final note in music.score.notes) note.step];

  Set<int> get _all => {for (var i = 0; i < notes.length; i++) i};

  StaffSetup get setup;

  StaffSetup _setup({
    Set<int> movable = const {},
    bool canAdd = false,
    Set<int> labeled = const {},
    Set<int> hidden = const {},
    bool hidesAdded = false,
    Count count = .shown,
    bool hidesMeter = false,
  }) => .lesson(
    music.score,
    hasBars: music.hasBars,
    hasSignature: music.hasSignature,
    movable: movable,
    canAdd: canAdd,
    labeled: labeled,
    hidden: hidden,
    hidesAdded: hidesAdded,
    lit: music.lit,
    litClefs: music.litClefs,
    litSigns: music.litSigns,
    litKey: music.litKey,
    showsSteps: music.showsSteps,
    names: music.names,
    count: music.isCounted ? count : .off,
    countsHalves: music.countsHalves,
    hasStaff: music.hasStaff,
    hasLedger: music.hasLedger,
    hidesMeter: hidesMeter,
  );
}

/// Explains something. The notes can be heard, but not changed.
class Tell extends Part {
  const Tell(super.text, super.music, {this.hasLetters = true});

  final bool hasLetters;

  @override
  StaffSetup get setup => _setup(labeled: hasLetters ? _all : const {});
}

/// A note to move up and down, with no wrong answers.
class Explore extends Part {
  const Explore(super.text, super.music);

  @override
  StaffSetup get setup => _setup(movable: _all);
}

/// A part that has to be answered before the lesson goes on.
sealed class Question extends Part {
  const Question(super.text, super.music, {required this.praise});

  /// What the star says about the right answer.
  final String praise;
}

/// A question with a few answers to choose from.
class Choose extends Question {
  const Choose(
    super.text,
    super.music, {
    required super.praise,
    required this.choices,
    required this.answer,
    required this.hint,
    this.asked = const {0},
    this.hasLetters = true,
    this.hidesMeter = false,
  });

  final List<String> choices;
  final String answer;

  /// Helps after a wrong answer.
  final String hint;

  /// The notes whose letters the question is about.
  final Set<int> asked;

  /// Whether the other notes have their letters.
  final bool hasLetters;

  /// Whether the question is about the time signature.
  final bool hidesMeter;

  @override
  StaffSetup get setup => _setup(
    hidden: asked,
    labeled: hasLetters ? _all.difference(asked) : const {},
    count: .secret,
    hidesMeter: hidesMeter,
  );
}

/// Asks to press the piano keys of all the notes, in order. For notes that start together, any order will do.
class Press extends Question {
  const Press(super.text, super.music, {required super.praise});

  @override
  StaffSetup get setup => _setup(hidden: _all);

  /// Without a staff, there is nothing to say which of the keys with the same letter it should be.
  bool _accepts(PianoKey key, Note goal) =>
      music.hasStaff ? keyPitch(key) == goal.midi : keyPitch(key) % 12 == goal.midi % 12;

  /// The notes to press a key for, once some were [found]. There are two when both hands play at once.
  Set<int> next(Set<int> found) {
    final left = music.score.notes.where((note) => !found.contains(note.id));
    return {
      for (final note in left)
        if (note.start == left.first.start) note.id,
    };
  }

  /// The note that a key is right for.
  int? match(PianoKey key, Set<int> found) =>
      next(found).where((id) => _accepts(key, music.score.note(id)!)).firstOrNull;

  /// What the star says about a key that isn't right for any of the notes that are next.
  String problem(PianoKey key, Set<int> found, Words words) {
    final goals = [for (final id in next(found)) music.score.note(id)!];
    final piano = music.piano!;
    int from(PianoKey other) => (keyPitch(other) - keyPitch(key)).abs();
    final goal = keysBetween(piano.from, piano.to)
        .where((key) => goals.any((goal) => _accepts(key, goal)))
        .reduce((best, key) => from(key) < from(best) ? key : best);
    final goesRight = keyPitch(goal) > keyPitch(key);
    // Where black keys count too, the way there is in half steps.
    if (goal.isBlack || key.isBlack && music.hasAltered) {
      final values = {'count': from(goal)};
      if (from(goal) == 1) return goesRight ? words('half step right', values) : words('half step left', values);
      return goesRight ? words('half steps right', values) : words('half steps left', values);
    }
    if (key.isBlack) return words('black key');
    final far = (goal.step - key.step).abs();
    final values = {'letter': letterOf(key.step), 'count': far};
    if (far == 1) return goesRight ? words('one key right', values) : words('one key left', values);
    return goesRight ? words('keys right', values) : words('keys left', values);
  }
}

/// A question that is answered on the staff.
sealed class Task extends Question {
  const Task(super.text, super.music, {required super.praise});

  /// What the star says about a wrong answer. Null when it is right.
  String? problem(Score score, Words words);
}

/// What the star says about a note in the wrong place: where it is, and which way to go to the [goal], which is a letter.
/// The note keeps its sharp or flat on the way, if it has one, unless there is a key signature to follow.
String _explainPlace(
  Pitch pitch,
  String goal,
  Words words, {
  required (int, int) range,
  required KeySignature key,
  int? exactly,
}) {
  final (:step, :alter) = pitch;
  final (lowest, highest) = range;
  // The nearest right place, unless only one is.
  final target =
      exactly ??
      [for (var at = lowest; at <= highest; at++) at]
          .where((at) => pitchName(at)[0] == goal)
          .reduce((best, at) => (at - step).abs() < (best - step).abs() ? at : best);
  final far = (target - step).abs();
  final values = {
    'letter': letterOf(step, alter),
    'goal': letterOf(target, key.isEmpty ? alter : key.alterOf(target)),
    'count': far,
  };
  if (pitchName(step)[0] == goal) {
    return target > step ? words('other one higher', values) : words('other one lower', values);
  }
  if (far == 1) return target > step ? words('one place higher', values) : words('one place lower', values);
  return target > step ? words('places higher', values) : words('places lower', values);
}

/// Asks to put the last note on a letter. It keeps its sharp or flat.
class Place extends Task {
  const Place(super.text, super.music, {required super.praise, required this.letter, this.exactly});

  final String letter;

  /// The one line or space that is right. Null when all of them with that letter are.
  final int? exactly;

  int get moved => notes.length - 1;

  @override
  StaffSetup get setup => _setup(movable: {moved}, hidden: {moved}, labeled: _all.difference({moved}));

  bool accepts(int step) => exactly == null ? pitchName(step)[0] == letter : step == exactly;

  @override
  String? problem(Score score, Words words) {
    final note = score.note(moved)!;
    final range = score.stepsFor(note, hasLedger: music.hasLedger);
    return accepts(note.step)
        ? null
        : _explainPlace(note.pitch, letter, words, range: range, key: score.key, exactly: exactly);
  }
}

/// Asks to swap rests for notes, until there are only notes.
class Swap extends Task {
  const Swap(super.text, super.music, {required super.praise, this.letter, this.count, this.values = usual});

  /// Where the added notes should go. Null when any line or space will do.
  final String? letter;

  /// How many notes to add. Null when that doesn't matter.
  final int? count;

  /// The notes to choose from.
  final List<NoteValue> values;

  static const usual = <NoteValue>[.whole, .half, .quarter];

  @override
  StaffSetup get setup => _setup(canAdd: true, hidesAdded: letter != null);

  @override
  String? problem(Score score, Words words) {
    for (final (bar, ticks) in score.filled.indexed) {
      final left = score.meter.ticks - ticks;
      if (left == 0) continue;
      final beats = left ~/ ticksPerBeat;
      final values = {'bar': bar + 1, 'count': left.isOdd ? '$beats.5' : beats};
      return switch (left) {
        1 => words('half a beat of rest', values),
        ticksPerBeat => words('one beat of rest', values),
        _ => words('beats of rest', values),
      };
    }
    final added = score.notes.where((note) => music.score.note(note.id) == null);
    if (count case final count? when added.length != count) {
      return words('other number of notes', {'number': added.length, 'goal': count});
    }
    if (letter case final letter?) {
      final wrong = added.where((note) => note.letter != letter).firstOrNull;
      if (wrong != null) return _explainPlace(wrong.pitch, letter, words, range: music.range, key: score.key);
    }
    return null;
  }
}
