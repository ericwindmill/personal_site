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

/// One screen of a lesson: something the star says, and a staff that goes with it.
sealed class Part {
  const Part(this.text, this.notes, {this.lit = const {}, this.names = const {}});

  final String text;

  /// The notes on the staff, as steps up from its bottom line. A note's id is its place in this list.
  final List<int> notes;

  /// The lines and spaces that light up.
  final Set<int> lit;

  /// The lines and spaces with their letter at the end of the staff.
  final Set<int> names;

  Set<int> get _all => {for (var i = 0; i < notes.length; i++) i};

  StaffSetup get setup;

  /// Quarter notes, one after another, as near the middle of the staff as they can be.
  Score get _score {
    final bars = notes.length < 3 ? 2 : (notes.length / 2).ceil();
    final start = notes.length < 3 ? 2 : 0;
    return Score(
      meter: .twoFour,
      bars: bars,
      notes: [
        for (final (id, step) in notes.indexed) Note(id: id, start: start + 2 * id, value: .quarter, step: step),
      ],
    );
  }
}

/// Explains something. The notes can be heard, but not changed.
class Tell extends Part {
  const Tell(super.text, super.notes, {super.lit, super.names, this.hasLetters = true});

  final bool hasLetters;

  @override
  StaffSetup get setup => .plain(_score, labeled: hasLetters ? _all : const {}, lit: lit, names: names);
}

/// A note to move up and down, with no wrong answers.
class Explore extends Part {
  const Explore(super.text, super.notes, {super.lit, super.names});

  @override
  StaffSetup get setup => .plain(_score, movable: _all, lit: lit, names: names);
}

/// A part that has to be answered before the lesson goes on.
sealed class Question extends Part {
  const Question(super.text, super.notes, {super.lit, super.names, required this.praise});

  /// What the star says about the right answer.
  final String praise;
}

/// A question with a few answers to choose from.
class Choose extends Question {
  const Choose(
    super.text,
    super.notes, {
    super.lit,
    super.names,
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

  /// The notes the question is about.
  final Set<int> asked;

  /// Whether the other notes have their letters.
  final bool hasLetters;

  @override
  StaffSetup get setup => .plain(
    _score,
    hidden: asked,
    labeled: hasLetters ? _all.difference(asked) : const {},
    lit: lit,
    names: names,
  );
}

/// Asks to put the last note on a letter.
class Place extends Question {
  const Place(super.text, super.notes, {super.lit, super.names, required super.praise, required this.letter});

  final String letter;

  int get moved => notes.length - 1;

  @override
  StaffSetup get setup => .plain(
    _score,
    movable: {moved},
    hidden: {moved},
    labeled: _all.difference({moved}),
    lit: lit,
    names: names,
  );

  /// Every line and space with that letter counts.
  bool accepts(int step) => pitchName(step)[0] == letter;

  /// What the star says about a note in the wrong place: where it is, and which way to go.
  String explain(int step, Words words) {
    // The nearest right place. Lessons stay on the staff.
    final target = [for (var at = -1; at <= 9; at++) at]
        .where(accepts)
        .reduce((best, at) => (at - step).abs() < (best - step).abs() ? at : best);
    final far = (target - step).abs();
    final values = {'letter': pitchName(step)[0], 'goal': letter, 'count': far};
    if (far == 1) return target > step ? words('one place higher', values) : words('one place lower', values);
    return target > step ? words('places higher', values) : words('places lower', values);
  }
}
