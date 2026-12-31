import 'package:flutter/services.dart';
import 'package:yaml/yaml.dart';

import '../lessons/lesson.dart';
import '../music/engraving.dart';
import '../music/piano_key.dart';
import '../music/score.dart';
import 'words.dart';

/// Something the app can do, as it is listed on the first page.
typedef MenuEntry = ({String id, String title, String about});

/// A few lessons that belong together.
typedef Chapter = ({String title, List<Lesson> lessons});

/// Every text in the app, and the lessons. It all comes from the files in `content/`.
class Content {
  const Content({
    required this.title,
    required this.menu,
    required this.chapters,
    required this.app,
    required this.learn,
    required this.freePlay,
    required this.tutorial,
  });

  final String title;
  final List<MenuEntry> menu;
  final List<Chapter> chapters;

  /// The words of the whole app, of the lessons, of the free staff, and of the animations that explain it.
  final Words app;
  final Words learn;
  final Words freePlay;
  final Words tutorial;

  /// All of them, in order.
  List<Lesson> get lessons => [for (final chapter in chapters) ...chapter.lessons];

  MenuEntry entry(String id) => menu.firstWhere((entry) => entry.id == id);

  static Future<Content> load(AssetBundle bundle) async {
    Future<ContentMap> open(String name) async => ContentMap.parse(name, await bundle.loadString('content/$name'));

    final files = await [
      for (final name in ['app', 'learn', 'free-play', 'tutorial']) open('$name.yaml'),
    ].wait;
    final [app, learn, freePlay, tutorial] = files;
    final chapters = [
      for (final chapter in learn.maps('chapters')) (title: chapter.text('title'), ids: chapter.texts('lessons')),
    ];
    final lessons = await [
      for (final (title: _, :ids) in chapters)
        for (final id in ids) open('lessons/$id.yaml').then((file) => (id, file)),
    ].wait;
    final byId = Map.fromEntries(lessons.map((lesson) => MapEntry(lesson.$1, readLesson(lesson.$1, lesson.$2))));
    final content = Content(
      title: app.text('title'),
      menu: [
        for (final entry in app.maps('menu'))
          (id: entry.text('id'), title: entry.text('title'), about: entry.text('about')),
      ],
      chapters: [
        for (final (:title, :ids) in chapters) (title: title, lessons: [for (final id in ids) byId[id]!]),
      ],
      app: app.words('words'),
      learn: learn.words('words'),
      freePlay: freePlay.words('words'),
      tutorial: tutorial.words('words'),
    );
    for (final file in [...files, for (final (_, file) in lessons) file]) {
      file.finish();
    }
    return content;
  }
}

/// A part of a content file. It says where the problem is when something is missing, misspelled, or not what it
/// should be.
class ContentMap {
  ContentMap._(this._where, this._values);

  factory ContentMap.parse(String file, String text) => ContentMap._of(file, loadYaml(text));

  factory ContentMap._of(String where, Object? value) => value is Map
      ? ContentMap._(where, value.cast<Object?, Object?>())
      : throw FormatException('$where: expected names with values');

  final String _where;
  final Map<Object?, Object?> _values;
  final _used = <Object?>{};
  final _inside = <ContentMap>[];

  Never fail(String problem) => throw FormatException('$_where: $problem');

  bool has(String name) => _values.containsKey(name);

  Object? _take(String name) {
    _used.add(name);
    return _values[name] ?? fail('"$name" is missing');
  }

  static String _tidy(Object text) => '$text'.trim().replaceAll("'", '’');

  String _text(String name, Object? value) =>
      value is Map || value is List || value == null ? fail('"$name" should be text') : _tidy(value);

  String text(String name) => _text(name, _take(name));

  bool flag(String name, {required bool or}) {
    if (!has(name)) return or;
    final value = _take(name);
    return value is bool ? value : fail('"$name" should be true or false');
  }

  int number(String name) {
    final value = _take(name);
    return value is int ? value : fail('"$name" should be a whole number');
  }

  List<Object?> _list(String name) {
    final value = _take(name);
    return value is List ? value : fail('"$name" should be a list');
  }

  List<String> texts(String name) => [for (final value in _list(name)) _text(name, value)];

  bool isList(String name) => _values[name] is List;
  bool isText(String name) => _values[name] is String;

  ContentMap map(String name) => _open('$_where, $name', _take(name));

  List<ContentMap> maps(String name) => [
    for (final (index, value) in _list(name).indexed) _open('$_where, $name ${index + 1}', value),
  ];

  ContentMap _open(String where, Object? value) {
    final map = ContentMap._of(where, value);
    _inside.add(map);
    return map;
  }

  Words words(String name) {
    final map = this.map(name);
    return Words({for (final name in map._values.keys) '$name': map.text('$name')});
  }

  /// Fails when there is anything that nothing asked for, because that is likely a typo.
  void finish() {
    final unknown = _values.keys.where((name) => !_used.contains(name));
    if (unknown.isNotEmpty) fail('nothing uses "${unknown.first}"');
    for (final map in _inside) {
      map.finish();
    }
  }
}

const _lines = {0, 2, 4, 6, 8};
const _spaces = {1, 3, 5, 7};

Lesson readLesson(String id, ContentMap file) {
  final hasSignature = file.flag('signature', or: false);
  final clefs = _readClefs(file) ?? const [.treble];
  final parts = [for (final part in file.maps('parts')) _readPart(part, hasSignature: hasSignature, clefs: clefs)];
  final ending = file.map('ending');
  return Lesson(
    id: id,
    title: file.text('title'),
    about: file.text('about'),
    parts: parts,
    ending: switch (_readPart(ending, hasSignature: hasSignature, clefs: clefs)) {
      final Tell tell => tell,
      _ => ending.fail('the ending should be a "tell"'),
    },
  );
}

/// The staves of a part, or of a whole lesson. Null when it doesn't say.
List<Clef>? _readClefs(ContentMap file) => !file.has('clef')
    ? null
    : switch (file.text('clef')) {
        'treble' => const [.treble],
        'bass' => const [.bass],
        'both' => const [.treble, .bass],
        _ => file.fail('"clef" should be treble, bass or both'),
      };

Part _readPart(ContentMap part, {required bool hasSignature, required List<Clef> clefs}) {
  final kinds = ['tell', 'explore', 'choose', 'press', 'place', 'swap'].where(part.has).toList();
  if (kinds.length != 1) part.fail('there should be one of "tell", "explore", "choose", "press", "place" and "swap"');
  final kind = kinds.single;
  final text = part.text(kind);
  final music = _readMusic(part, hasSignature: hasSignature, clefs: _readClefs(part) ?? clefs);
  final notes = music.score.notes;
  // A bar can be all rest.
  if (notes.isEmpty && kind != 'swap' && !(kind == 'choose' && music.hasBars)) part.fail('there should be a note');
  if (!music.hasStaff && !['tell', 'choose', 'press'].contains(kind)) part.fail('a "$kind" needs a staff');
  // Numbers take the place of the letters.
  bool hasLetters() => !music.isCounted && part.flag('letters', or: true);
  switch (kind) {
    case 'tell':
      return Tell(text, music, hasLetters: hasLetters());
    case 'explore':
      return Explore(text, music);
    case 'press':
      if (music.piano == null) part.fail('"piano" is missing');
      return Press(text, music, praise: part.text('praise'));
    case 'place':
      final (letter, exactly) = _goal(part, music);
      return Place(text, music, letter: letter, exactly: exactly, praise: part.text('praise'));
    case 'swap':
      if (!music.hasBars) part.fail('"bars" is missing');
      if (!music.score.key.isEmpty) part.fail('a "swap" can\'t have a key signature');
      if (music.score.isGrand) part.fail('a "swap" needs just one staff');
      if (music.score.isFull) part.fail('there is no rest to swap');
      return Swap(
        text,
        music,
        letter: part.has('goal') ? _letter(part) : null,
        count: part.has('use') ? part.number('use') : null,
        values: part.has('boxes') ? [for (final box in part.texts('boxes')) _length(part, box)] : Swap.usual,
        praise: part.text('praise'),
      );
    default:
      final secret = part.has('secret')
          ? part.text('secret')
          : music.isCounted
          ? 'none'
          : 'all';
      final choices = part.texts('choices');
      final answer = part.text('answer');
      if (!choices.contains(answer)) part.fail('the answer "$answer" is not one of the choices');
      return Choose(
        text,
        music,
        choices: choices,
        answer: answer,
        hint: part.text('hint'),
        praise: part.text('praise'),
        hasLetters: hasLetters(),
        hidesMeter: secret == 'meter',
        asked: switch (secret) {
          'all' => {for (final note in notes) note.id},
          'last' => {notes.last.id},
          'none' => const {},
          'left' || 'right' when music.score.isTogether => {
            for (final note in notes)
              if (note.clef == (secret == 'left' ? Clef.bass : Clef.treble)) note.id,
          },
          'left' || 'right' => part.fail('both hands should play together for "$secret"'),
          'meter' when music.hasBars => const {},
          'meter' => part.fail('"bars" is missing'),
          _ => part.fail('"secret" should be all, last, none, left, right or meter'),
        },
      );
  }
}

String _letter(ContentMap part) {
  final letter = part.text('goal');
  return RegExp(r'^[A-G]$').hasMatch(letter) ? letter : part.fail('"goal" should be a letter from A to G');
}

/// A goal such as "C4". Null when it is only a letter.
int? _exactGoal(ContentMap part) =>
    part.has('goal') && part.text('goal').length > 1 ? _pitch(part, part.text('goal')).step : null;

/// Where a note should go: any place with a letter, or just one of them, such as "C4".
(String, int?) _goal(ContentMap part, Music music) {
  final goal = part.text('goal');
  if (goal.length == 1 && music.piano == null) return (_letter(part), null);
  final pitch = _pitch(part, goal, range: music.range);
  final moved = music.score.notes.last;
  if (!music.score.key.isEmpty) {
    if (pitch.alter != music.score.key.alterOf(pitch.step)) part.fail('$goal is not in the key signature');
  } else if (pitch.alter != moved.alter) {
    part.fail('the note to move is ${moved.letter}, and it can\'t become $goal');
  }
  _checkKeys(part, music.piano, [pitch]);
  return (goal[0], pitch.step);
}

/// The first and the last key of a piano, such as [C4, C5].
Keys? _readPiano(ContentMap part) {
  if (!part.has('piano')) return null;
  final ends = part.texts('piano');
  if (ends.length != 2) part.fail('"piano" should be its first and its last white key, such as [C4, C5]');
  final [from, to] = [for (final end in ends) _step(part, end, range: _pianoRange)];
  if (to - from < 4 || to - from > 14) part.fail('"piano" should have 5 to 15 white keys');
  final piano = (
    from: from,
    to: to,
    named: !part.has('keys')
        ? const <Pitch>{}
        : part.isList('keys')
        ? {for (final key in part.texts('keys')) _pitch(part, key)}
        : part.text('keys') == 'all'
        ? {for (var step = from; step <= to; step++) (step: step, alter: 0)}
        : part.fail('"keys" should be all, or a list of notes'),
  );
  _checkKeys(part, piano, piano.named);
  return piano;
}

void _checkKeys(ContentMap part, Keys? piano, Iterable<Pitch> pitches) {
  if (piano == null) return;
  final keys = keysBetween(piano.from, piano.to);
  for (final pitch in pitches) {
    if (!keys.contains(keyOf(pitch))) {
      part.fail('"piano" has no key for ${pitchName(pitch.step, pitch.alter)}');
    }
  }
}

Meter _meter(ContentMap part) =>
    Meter.values.where((meter) => meter.label == part.text('meter')).firstOrNull ??
    part.fail('"meter" should be ${Meter.values.map((meter) => meter.label).join(', ')}');

/// The signature of a major key, such as "D".
KeySignature _keySignature(ContentMap part) =>
    KeySignature.ofMajor(part.text(_keyName)) ??
    part.fail('"key signature" should be a major key: ${KeySignature.majorKeys.join(', ')}');

Music _readMusic(ContentMap part, {required bool hasSignature, required List<Clef> clefs}) {
  final bars = part.has('bars') ? part.number('bars') : null;
  // More would be too small on a phone.
  if (bars != null && (bars < 1 || bars > 2)) part.fail('"bars" should be 1 or 2');
  final notes = [for (final note in part.texts('notes')) _note(part, note)];
  final left = part.has('left') ? [for (final note in part.texts('left')) _note(part, note)] : const <_WrittenNote>[];
  if (left.isNotEmpty && clefs.length == 1) part.fail('"left" needs "clef: both"');
  final piano = _readPiano(part);
  final hasStaff = part.flag('staff', or: true);
  if (!hasStaff && (piano == null || bars != null)) part.fail('without a staff, there should be a piano and no bars');
  final meter = part.has('meter') ? _meter(part) : null;
  final key = part.has(_keyName) ? _keySignature(part) : KeySignature.none;
  final (lit, litClefs, litSigns, litKey) = _readLight(part, clefs);
  if (!hasStaff && !key.isEmpty) part.fail('without a staff, there is no key signature');
  if (litKey && key.isEmpty) part.fail('there is no key signature to light up');
  if (litClefs.isNotEmpty && !hasStaff) part.fail('without a staff, there is no clef to light up');
  final score = Music.lineUp(
    [for (final (value, pitch, _) in notes) (value, pitch?.step)],
    bars: bars,
    hasSignature: hasSignature,
    meter: meter,
    ties: {for (final (index, (_, _, tiedTo)) in notes.indexed) index: ?tiedTo},
    alters: {for (final (index, (_, pitch, _)) in notes.indexed) index: ?pitch?.alter},
    clefs: clefs,
    left: [for (final (value, pitch, _) in left) (value, pitch?.step)],
    leftTies: {for (final (index, (_, _, tiedTo)) in left.indexed) index: ?tiedTo},
    leftAlters: {for (final (index, (_, pitch, _)) in left.indexed) index: ?pitch?.alter},
    key: key,
  );
  if (!score.fits) part.fail('the notes are longer than the bars');
  // Signs that aren't there can't light up.
  final signs = Engraving(score, hasBars: bars != null).signs.values;
  if (litSigns.isNotEmpty && (!hasStaff || !signs.toSet().containsAll(litSigns))) {
    part.fail('there is no ${litSigns.map((sign) => sign.name).join(' or ')} to light up');
  }
  final showsSteps = part.flag('steps', or: false);
  if (showsSteps) {
    if (!hasStaff || score.isGrand) part.fail('"steps" needs just one staff');
    for (var i = 1; i < score.notes.length; i++) {
      final (from, to) = (score.notes[i - 1], score.notes[i]);
      if (!const [1, 2].contains((to.midi - from.midi).abs())) {
        part.fail('${from.name} and ${to.name} are not a half or a whole step apart');
      }
    }
  }
  final steps = [for (final note in score.notes) note.step];
  _checkKeys(part, piano, [for (final note in score.notes) note.pitch]);
  // Middle C has its ledger line between two staves, where there is always room for it.
  bool isBeyond(int step, {required bool hasLedger}) =>
      step < score.stepsOn(clefs.last, hasLedger: hasLedger).$1 ||
      step > score.stepsOn(clefs.first, hasLedger: hasLedger).$2;
  final hasLedger =
      hasStaff &&
      (part.flag('ledger', or: false) || [...steps, ?_exactGoal(part)].any((step) => isBeyond(step, hasLedger: false)));
  if (hasStaff) {
    for (final note in score.notes) {
      final (lowest, highest) = score.stepsOn(note.clef, hasLedger: true);
      if (note.step < lowest || note.step > highest) part.fail('${note.name} is too far from the staff');
    }
  }
  // The "and" between the beats is only worth counting once there are eighths.
  final countsHalves = part.has('count') && part.isText('count');
  if (countsHalves && part.text('count') != 'halves') part.fail('"count" should be true, false or halves');
  return Music(
    score,
    hasBars: bars != null,
    hasSignature: hasSignature || meter != null,
    hasLedger: hasLedger,
    hasStaff: hasStaff,
    piano: piano,
    namesKeys: piano == null || part.flag('letters', or: true),
    lit: lit,
    litClefs: litClefs,
    litSigns: litSigns,
    litKey: litKey,
    showsSteps: showsSteps,
    names: _places(part, 'label', clefs),
    isCounted: countsHalves || part.flag('count', or: false),
    countsHalves: countsHalves,
  );
}

/// What a lesson calls the key signature, both to set it and to light it up.
const _keyName = 'key signature';

typedef _WrittenNote = (NoteValue, Pitch?, NoteValue?);

/// A note such as "G4", "F#4", "Bb4", "G4 half" or "rest half", and what is tied on to it, as in "G4 half + quarter". It is a quarter
/// note when there is no length.
_WrittenNote _note(ContentMap part, String text) {
  final [first, ...ties] = text.split(' + ');
  if (ties.length > 1) part.fail('"$text" has more than one tie');
  final [name, ...rest] = first.split(' ');
  if (name == 'rest' && ties.isNotEmpty) part.fail('a rest has no ties');
  return (
    rest.isEmpty ? .quarter : _length(part, rest.join(' ')),
    name == 'rest' ? null : _pitch(part, name),
    ties.isEmpty ? null : _length(part, ties.single),
  );
}

/// A length such as "half" or "dotted half".
NoteValue _length(ContentMap part, String name) =>
    NoteValue.values.where((value) => value.kind == name).firstOrNull ??
    part.fail('"$name" is not a length. There are ${NoteValue.values.map((value) => value.kind).join(', ')}');

/// What lights up: clefs, signs and the key signature by their name, along with lines and spaces.
(Set<int>, Set<Clef>, Set<Sign>, bool) _readLight(ContentMap part, List<Clef> clefs) {
  if (!part.has('light')) return (const {}, const {}, const {}, false);
  Set<Clef>? clefsOf(String name) => switch (name) {
    'clef' => {...clefs},
    'treble clef' || 'bass clef' => {
      clefs.where((clef) => '${clef.name} clef' == name).firstOrNull ?? part.fail('there is no $name to light up'),
    },
    _ => null,
  };
  Sign? signOf(String name) => Sign.values.where((sign) => sign.name == name).firstOrNull;
  if (!part.isList('light')) {
    final name = part.text('light');
    if (name == _keyName) return (const {}, const {}, const {}, true);
    if (signOf(name) case final sign?) return (const {}, const {}, {sign}, false);
    final lit = clefsOf(name);
    return lit == null ? (_places(part, 'light', clefs), const {}, const {}, false) : (const {}, lit, const {}, false);
  }
  final names = part.texts('light');
  return (
    {
      for (final name in names)
        if (name != _keyName && clefsOf(name) == null && signOf(name) == null) _step(part, name),
    },
    {for (final name in names) ...?clefsOf(name)},
    {for (final name in names) ?signOf(name)},
    names.contains(_keyName),
  );
}

/// Lines and spaces: all of them, only the ones or the others, or a list of notes that are on them.
Set<int> _places(ContentMap part, String name, List<Clef> clefs) {
  if (!part.has(name)) return const {};
  if (part.isList(name)) return {for (final note in part.texts(name)) _step(part, note)};
  final places = switch (part.text(name)) {
    'lines' => _lines,
    'spaces' => _spaces,
    'all' => {..._lines, ..._spaces},
    _ => part.fail('"$name" should be lines, spaces, all, or a list of notes'),
  };
  return {
    for (final clef in clefs)
      for (final place in places) clef.bottom + place,
  };
}

/// From C2 to C7, which is more than there ever is on the screen.
const _pianoRange = (-16, 19);

/// The step of a note such as "G4".
int _step(ContentMap part, String name, {(int, int) range = _pianoRange}) {
  final (lowest, highest) = range;
  return [for (var step = lowest; step <= highest; step++) step].where((step) => pitchName(step) == name).firstOrNull ??
      part.fail('there is no note "$name". They go from ${pitchName(lowest)} to ${pitchName(highest)}');
}

/// A note with or without a sharp or a flat, such as "F#4", "Bb4" or "G4".
Pitch _pitch(ContentMap part, String name, {(int, int) range = _pianoRange}) {
  final sign = RegExp(r'^[A-G]([#b])-?\d$').firstMatch(name)?[1];
  return (
    step: _step(part, sign == null ? name : name.replaceFirst(sign, '', 1), range: range),
    alter: switch (sign) {
      '#' => 1,
      'b' => -1,
      _ => 0,
    },
  );
}
