import '../content/words.dart';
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

/// The staff of a part, before anything is done with it.
class Music {
  const Music(
    this.score, {
    this.hasBars = false,
    this.lit = const {},
    this.names = const {},
    this.isCounted = false,
    this.hasSignature = false,
  });

  /// A note's id is its place among the others.
  final Score score;

  /// Whether there are bars and rests. Those always come with a time signature.
  final bool hasBars;

  /// Whether to show a time signature without them.
  final bool hasSignature;

  /// The lines and spaces that light up.
  final Set<int> lit;

  /// The lines and spaces with their letter at the end of the staff.
  final Set<int> names;

  /// Whether beats are counted below the staff, rather than letters written there.
  final bool isCounted;

  /// Puts notes one after another. A step is how far a note is above the bottom line, and null is a rest.
  ///
  /// Without [bars], they go as near the middle of the staff as they can.
  static Score lineUp(List<(NoteValue, int?)> notes, {int? bars, bool hasSignature = false}) {
    final length = notes.fold(0, (sum, note) => sum + note.$1.ticks);
    final isShort = bars == null && length <= 4;
    var at = isShort ? 2 : 0;
    var id = 0;
    final placed = <Note>[];
    for (final (value, step) in notes) {
      if (step != null) placed.add(Note(id: id++, start: at, value: value, step: step));
      at += value.ticks;
    }
    // Where nothing shows the bars, shorter ones leave less room over at the end.
    final Meter meter = bars == null && !hasSignature ? .twoFour : .fourFour;
    return Score(meter: meter, bars: bars ?? ((isShort ? 8 : length) / meter.ticks).ceil(), notes: placed);
  }
}

/// One screen of a lesson: something the star says, and a staff that goes with it.
sealed class Part {
  const Part(this.text, this.music);

  final String text;
  final Music music;

  /// The notes on the staff, as steps up from its bottom line.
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
    names: music.names,
    count: music.isCounted ? count : .off,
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
  });

  final List<String> choices;
  final String answer;

  /// Helps after a wrong answer.
  final String hint;

  /// The notes whose letters the question is about.
  final Set<int> asked;

  /// Whether the other notes have their letters.
  final bool hasLetters;

  @override
  StaffSetup get setup =>
      _setup(hidden: asked, labeled: hasLetters ? _all.difference(asked) : const {}, count: .secret);
}

/// A question that is answered on the staff.
sealed class Task extends Question {
  const Task(super.text, super.music, {required super.praise});

  /// What the star says about a wrong answer. Null when it is right.
  String? problem(Score score, Words words);
}

/// What the star says about a note in the wrong place: where it is, and which way to go to the [goal].
String _explainPlace(int step, String goal, Words words) {
  // The nearest right place. Lessons stay on the staff.
  final target = [for (var at = -1; at <= 9; at++) at]
      .where((at) => pitchName(at)[0] == goal)
      .reduce((best, at) => (at - step).abs() < (best - step).abs() ? at : best);
  final far = (target - step).abs();
  final values = {'letter': pitchName(step)[0], 'goal': goal, 'count': far};
  if (far == 1) return target > step ? words('one place higher', values) : words('one place lower', values);
  return target > step ? words('places higher', values) : words('places lower', values);
}

/// Asks to put the last note on a letter.
class Place extends Task {
  const Place(super.text, super.music, {required super.praise, required this.letter});

  final String letter;

  int get moved => notes.length - 1;

  @override
  StaffSetup get setup => _setup(movable: {moved}, hidden: {moved}, labeled: _all.difference({moved}));

  /// Every line and space with that letter counts.
  bool accepts(int step) => pitchName(step)[0] == letter;

  @override
  String? problem(Score score, Words words) {
    final step = score.note(moved)!.step;
    return accepts(step) ? null : _explainPlace(step, letter, words);
  }
}

/// Asks to swap rests for notes, until there are only notes.
class Swap extends Task {
  const Swap(super.text, super.music, {required super.praise, this.letter, this.count});

  /// Where the added notes should go. Null when any line or space will do.
  final String? letter;

  /// How many notes to add. Null when that doesn't matter.
  final int? count;

  /// The notes to choose from.
  static const values = <NoteValue>[.whole, .half, .quarter];

  @override
  StaffSetup get setup => _setup(canAdd: true, hidesAdded: letter != null);

  @override
  String? problem(Score score, Words words) {
    for (final (bar, ticks) in score.filled.indexed) {
      final left = score.meter.beats - ticks ~/ ticksPerBeat;
      if (left == 0) continue;
      final values = {'bar': bar + 1, 'count': left};
      return left == 1 ? words('one beat of rest', values) : words('beats of rest', values);
    }
    final added = score.notes.where((note) => music.score.note(note.id) == null);
    if (count case final count? when added.length != count) {
      return words('other number of notes', {'number': added.length, 'goal': count});
    }
    if (letter case final letter?) {
      final wrong = added.where((note) => note.letter != letter).firstOrNull;
      if (wrong != null) return _explainPlace(wrong.step, letter, words);
    }
    return null;
  }
}
