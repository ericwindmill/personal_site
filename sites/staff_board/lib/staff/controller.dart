import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../content/words.dart';
import '../look/trail.dart';
import '../music/engraving.dart';
import '../music/landing.dart';
import '../music/score.dart';
import '../sound/sound.dart';
import 'layout.dart';
import 'setup.dart';

/// Where a [Piece] is on screen right now, on its way to where it belongs.
class Sprite {
  Sprite(this.at, this.tip);

  /// The middle of the note head.
  Offset at;

  /// Where the stem ends, from the head. Up is negative.
  double tip;

  Offset toAt = Offset.zero;
  double toTip = 0;
  Offset _speed = Offset.zero;
  double _tipSpeed = 0;

  void jump() {
    at = toAt;
    tip = toTip;
    _speed = Offset.zero;
    _tipSpeed = 0;
  }

  /// Springs towards the target. Returns whether it is still moving.
  bool step(double seconds) {
    const stiffness = 620.0;
    const damping = 42.0;
    // In small steps, so a slow frame can't make the spring fly off.
    for (var left = seconds; left > 0; left -= .004) {
      final dt = min(left, .004);
      _speed += ((toAt - at) * stiffness - _speed * damping) * dt;
      _tipSpeed += ((toTip - tip) * stiffness - _tipSpeed * damping) * dt;
      at += _speed * dt;
      tip += _tipSpeed * dt;
    }
    final isMoving = (toAt - at).distance > .1 || (toTip - tip).abs() > .1 || _speed.distance > 4;
    if (!isMoving) jump();
    return isMoving;
  }
}

/// A note in the hand.
class Drag {
  Drag._({
    required this.original,
    required this.note,
    required this.isNew,
    required this.at,
    required this.grab,
    required this.pieceOffset,
  }) : base = original.remove(note.id),
       _start = at - grab;

  /// The staff when the note was picked up, and that staff without it.
  final Score original;
  final Score base;
  final bool isNew;
  Note note;

  /// The middle of the held note's head, and how far that is from the pointer.
  Offset at;
  final Offset grab;
  final Offset _start;

  /// How far into the note the grabbed symbol was, when it was tied. Forgotten once the note leaves its place.
  int pieceOffset;

  /// False until the pointer has gone far enough to be sure this isn't a tap.
  bool hasMoved = false;

  /// Null while the note is off the staff.
  Landing? landing;

  /// The staff if the note was dropped now. Null when the drop would be refused.
  Score? result;
  Set<int> overflowing = const {};

  /// Seconds the note has been held still over another. Null when it isn't over one, or already replaces it.
  double? held;
  Offset _holdAt = Offset.zero;
  int? _replacing;

  /// How far the pointer is from where it went down.
  double get _way => (at - grab - _start).distance;

  bool get isRefused => landing != null && result == null;
}

/// The star, away from its own place. It follows the music while that plays.
class Flight {
  Flight(this.at) : _goal = at;

  Offset at;
  Offset _goal;
  Offset _speed = Offset.zero;

  void step(double seconds, Offset goal) {
    // Moving along with the goal, rather than chasing it, keeps the star right above the beat.
    final change = goal - _goal;
    final pace = change.distance < 60 && seconds > 0 ? change / seconds : Offset.zero;
    _goal = goal;
    for (var left = seconds; left > 0; left -= .004) {
      final dt = min(left, .004);
      _speed += ((goal - at) * 260 - (_speed - pace) * 31) * dt;
      at += _speed * dt;
    }
  }

  bool get hasArrived => (_goal - at).distance < 2 && _speed.distance < 40;
}

/// The music on the staff, what is in the hand, and where everything is on its way to.
///
/// Listeners hear about changes to the music and the drag. [frames] also ticks for every frame that something moves,
/// and is what the painters follow.
class StaffController extends ChangeNotifier {
  StaffController(TickerProvider vsync, this.sound, this.words, {StaffSetup? setup})
    : _setup = setup ?? StaffSetup.free(start) {
    _ticker = vsync.createTicker(_tick);
    sound.start();
  }

  final Sound sound;

  /// The words of the free staff.
  final Words words;

  static const beatsPerMinute = 90;
  static const _secondsPerTick = 60 / beatsPerMinute / ticksPerBeat;

  /// How long to hold a note over another to replace it, in seconds.
  static const holdTime = .5;

  /// How far a held note can wobble and still count as held still.
  static const _holdSlack = 7.0;

  static const _fadeTime = .2;

  /// How long a note that was thrown away streaks across the sky.
  static const _goneTime = .6;

  static final start = Score(
    meter: .fourFour,
    notes: [
      for (final (id, (start, value, step)) in const <(int, NoteValue, int)>[
        (0, .quarter, -2),
        (2, .quarter, 0),
        (4, .half, 2),
        (8, .eighth, 3),
        (9, .eighth, 2),
        (10, .quarter, 0),
        (14, .half, 5),
      ].indexed)
        Note(id: id, start: start, value: value, step: step),
    ],
  );

  final frames = _Frames();
  late final Ticker _ticker;
  Duration _lastTick = .zero;

  /// Skips the springs for people who ask for less motion.
  bool prefersStill = false;

  StaffSetup get setup => _setup;
  StaffSetup _setup;

  bool canMove(int id) => (_setup.movable?.contains(id) ?? true) || _setup.canAdd && _isAdded(id);

  /// Whether a note's letter is no secret.
  bool isNamed(int id) => !_setup.hidden.contains(id) && !(_setup.hidesAdded && _isAdded(id));

  /// Whether a note wasn't there from the start.
  bool _isAdded(int id) => _setup.score.note(id) == null;

  /// Puts another staff in place of this one.
  void show(StaffSetup setup) {
    _setup = setup;
    _selected = setup.movable?.firstOrNull ?? -1;
    _hasButtons = false;
    asked = const {};
    _sprites.clear();
    _reset(setup.score);
  }

  /// Gives away the letters that were a question. The notes stay where they are.
  void reveal() {
    _setup = _setup.revealed(_score);
    selectionShown.value = _hasButtons = false;
    _let = null;
    asked = const {};
    frames.tick();
    notifyListeners();
  }

  /// The notes that a question is at, when it goes through several. There are two when both hands play at once.
  Set<int> asked = const {};

  /// Gives away the letter of one note, and goes on to the [next] ones.
  void name(int id, {Set<int> next = const {}}) {
    _setup = _setup.naming(id);
    asked = next;
    frames.tick();
    notifyListeners();
  }

  Score get score => _score;
  late Score _score = _setup.score;

  Drag? get drag => _drag;
  Drag? _drag;
  int _nextId = 100;

  StaffLayout get layout => _layout!;
  StaffLayout? _layout;
  Size _room = .zero;

  Engraving get engraving => _engraving;
  late Engraving _engraving;

  Sprite sprite(Piece piece) => _sprites[piece.key]!;
  final Map<String, Sprite> _sprites = {};

  /// The last note that was let go off the staff. It turns into a shooting star, and this is how far along that is.
  ({NoteValue value, Offset at, double progress})? gone;

  /// The note to show the name of: the one in the hand, and for a moment the one that was just let go.
  ({Pitch pitch, Offset at, double opacity})? get named {
    if (!isNamed(_drag?.note.id ?? _let ?? -1)) return null;
    if (_drag case final drag?) {
      return drag.hasMoved && drag.landing == null || drag.isNew && !drag.hasMoved
          ? null
          : (pitch: drag.note.pitch, at: drag.at, opacity: 1);
    }
    final note = _score.note(_let ?? -1);
    if (note == null) return null;
    return (pitch: note.pitch, at: _sprites['${note.id}/0']!.at, opacity: min(1, _letTime / _fadeTime));
  }

  int? _let;
  double _letTime = 0;

  /// How visible each rest is, from 0 to 1. New ones fade in.
  double restFade(Rest rest) => _rests[_restKey(rest)] ?? 1;
  final Map<(int, NoteValue, Clef, bool), double> _rests = {};

  (int, NoteValue, Clef, bool) _restKey(Rest rest) => (rest.start, rest.value, rest.clef, rest.isWholeBar);

  /// Where the music is while it plays, in ticks. Null when it doesn't.
  double? get playhead => _playSeconds == null ? null : max(0, _playSeconds! / _secondsPerTick);
  double? _playSeconds;

  bool get isPlaying => _playSeconds != null;

  /// The star while it is away from its place. Null when it is there.
  Flight? flight;
  final flightTrail = Trail(1.7);
  final dragTrail = Trail(.4);

  /// The star's own place, from the top left of the staff.
  Offset Function()? home;

  /// The middle of the top of a note's piano key, for when there is a piano in place of the staff.
  Offset Function(Note note)? overKey;

  /// Where the star flies while the music plays: above the staff or the piano, hopping on every beat.
  Offset get _overMusic {
    final time = min(playhead!, _score.capacity - .01);
    final s = layout.space;
    final hop = prefersStill ? 0 : 5 * sin(time / ticksPerBeat % 1 * pi);
    if (overKey case final overKey? when !_setup.hasStaff) {
      final note = _score.notes.lastWhere((note) => note.start <= time, orElse: () => _score.notes.first);
      return overKey(note) - Offset(0, 30.0 + hop);
    }
    return Offset(layout.xAt(time), layout.y(8, layout.rowOf(time.floor())) - max(24, 2.8 * s) - hop);
  }

  @override
  void dispose() {
    sound.stop();
    _ticker.dispose();
    frames.dispose();
    selectionShown.dispose();
    super.dispose();
  }

  /// The staff to draw: a preview of the drop while there is something in the hand.
  Score get shown => switch (_drag) {
    Drag(hasMoved: true, :final landing, :final result, :final base, :final original) =>
      landing == null ? base : result ?? original,
    _ => _score,
  };

  bool isHeld(int id) => _drag != null && _drag!.hasMoved && _drag!.note.id == id;

  /// The lowest and the highest step that a note can move to.
  (int, int) stepsFor(Note note) => _score.stepsFor(note, hasLedger: _setup.hasLedger);

  /// Where a note is on the staff, and on which one when there are two.
  String placeOf(Note note) => [
    placeName(note.place),
    if (_score.isGrand) note.clef == .treble ? 'treble staff' : 'bass staff',
  ].join(', ');

  bool canUse(Meter meter) => _score.withMeter(meter).fits;

  /// The note that keys work on. Null when there is none to change.
  Note? get selected {
    final notes = _choices;
    return notes.where((note) => note.id == _selected).firstOrNull ?? notes.firstOrNull;
  }

  /// The notes that can be selected.
  List<Note> get _choices => [
    for (final note in _score.notes)
      if (canMove(note.id)) note,
  ];

  int _selected = -1;

  /// Whether the staff has, or is about to get, the keyboard's attention.
  bool hasFocus = false;

  /// Whether to mark the selected note. Only for people who use keys, because a hand shows where it is.
  final selectionShown = ValueNotifier(false);
  bool get showsSelection => selectionShown.value || hasButtons && _drag == null;

  /// Whether there are buttons for everything a drag does. They are for people who can't drag, such as with a screen
  /// reader on a phone.
  bool get hasButtons => _hasButtons;
  bool _hasButtons = false;

  /// Whether a tap on a box adds its note.
  bool get addsOnTap => _hasButtons || _setup.canAdd && !_setup.isFree;

  /// Why the note in the hand can't go there, or why the last key or button did nothing.
  String? get trouble {
    if (_drag case final drag?) {
      if (!drag.isRefused) return null;
      final count = drag.overflowing.length;
      return count == 1 ? words('one falls off') : words('many fall off', {'count': count});
    }
    return switch (_outcome) {
      (:final text, isTrouble: true) => text,
      _ => null,
    };
  }

  /// What came of the last key, when there is something to say about it.
  ({String text, bool isTrouble})? get outcome => _outcome;
  ({String text, bool isTrouble})? _outcome;

  /// Speaks to screen readers.
  void Function(String text)? announce;

  void setMeter(Meter meter) => _reset(_score.withMeter(meter));

  void startOver() => _reset(_setup.score);

  void _reset(Score score) {
    stop();
    _score = score;
    _drag = null;
    _let = null;
    _outcome = null;
    _relayout();
    notifyListeners();
  }

  /// Plays from the start to the end of the last bar with a note in it.
  void play() {
    if (_score.notes.isEmpty) return;
    Duration time(int ticks) => Duration(microseconds: (ticks * _secondsPerTick * 1e6).round());
    sound.playLine([
      for (final note in _score.notes) (midi: note.midi, at: time(note.start), length: time(note.ticks)),
    ]);
    _playSeconds = 0;
    _let = null;
    _wake();
    notifyListeners();
  }

  void stop() {
    if (!isPlaying) return;
    sound.stop();
    _playSeconds = null;
    _wake();
    notifyListeners();
  }

  /// Follows the audio clock. That one moves in small jumps, so this moves evenly and leans towards it.
  void _followSound(double seconds) {
    var now = _playSeconds! + seconds;
    if (sound.position case final position?) {
      final behind = position.inMicroseconds / Duration.microsecondsPerSecond - now;
      now += behind.abs() > .15 ? behind : behind * min(1, seconds * 5);
    }
    _playSeconds = now;
    final perBar = _score.meter.ticks;
    final end = (_score.length / perBar).ceil() * perBar;
    if (now >= end * _secondsPerTick) stop();
  }

  /// Fits the staff to the room there is for it. Safe to call while building.
  void resize(Size room) {
    if (room == _room) return;
    _room = room;
    _relayout();
  }

  void _relayout() {
    // Before the first size is known, there is nothing to fit.
    if (_room.isEmpty) return;
    final clefs = _score.clefs;
    _layout = _setup.isPlain
        ? .plain(
            _room.width,
            meter: _score.meter,
            bars: _score.bars,
            clefs: clefs,
            hasNames: _setup.names.isNotEmpty,
            hasSignature: _setup.hasSignature,
            hasLedger: _setup.hasLedger,
            keySigns: _score.key.count,
          )
        : !_setup.isFree
        ? .lesson(
            _room.width,
            meter: _score.meter,
            bars: _score.bars,
            clefs: clefs,
            hasLedger: _setup.hasLedger,
            keySigns: _score.key.count,
            hasSigns: _setup.hasSigns,
          )
        : .fit(_room.width, height: _room.height, meter: _score.meter, bars: _score.bars);
    _place();
    for (final sprite in _sprites.values) {
      sprite.jump();
    }
  }

  /// Tells every symbol where it belongs. The ticker moves them there.
  void _place() {
    final engraving = _engraving = Engraving(shown, hasBars: !_setup.isPlain);
    final s = layout.space;

    final tips = <String, double>{};
    for (final (first, second) in engraving.beams) {
      final (a, b) = (first.note.place, second.note.place);
      // The note furthest from the middle line decides which way both stems go.
      final sign = (a + b) / 2 < 4 ? -1 : 1;
      final (row, clef) = (layout.rowOf(first.start), first.note.clef);
      final (yA, yB) = (layout.y(a, row, clef), layout.y(b, row, clef));
      var (tipA, tipB) = (yA + sign * 3.3 * s, yB + sign * 3.3 * s);
      // Beams only lean a little. The shorter stem grows to make up for it.
      final lean = .6 * s;
      if ((tipA - tipB).abs() > lean) {
        if ((tipA - tipB) * sign > 0) {
          tipB = tipA - sign * lean;
        } else {
          tipA = tipB - sign * lean;
        }
      }
      tips[first.key] = tipA - yA;
      tips[second.key] = tipB - yB;
    }

    final stale = {..._sprites.keys};
    for (final piece in engraving.pieces) {
      stale.remove(piece.key);
      final at = Offset(layout.x(piece.start), layout.y(piece.note.place, layout.rowOf(piece.start), piece.note.clef));
      final tip = tips[piece.key] ?? stemTip(piece.note.place, s);
      final isNew = !_sprites.containsKey(piece.key);
      // A note that splits at a bar line grows its second half out of the first.
      final parent = piece.index == 0 ? null : _sprites['${piece.note.id}/${piece.index - 1}'];
      final sprite = _sprites[piece.key] ??= Sprite(parent?.at ?? at, parent?.tip ?? tip);
      sprite
        ..toAt = at
        ..toTip = tip;
      // The ghost shows the exact landing, so it never lags behind the hand.
      if (isHeld(piece.note.id) || (isNew && parent == null) || prefersStill) sprite.jump();
    }
    stale.forEach(_sprites.remove);

    final rests = {for (final rest in engraving.rests) _restKey(rest)};
    _rests.removeWhere((key, _) => !rests.contains(key));
    for (final key in rests) {
      _rests.putIfAbsent(key, () => prefersStill ? 1 : 0);
    }
    _wake();
  }

  void _wake() {
    frames.tick();
    if (_ticker.isActive) return;
    _lastTick = .zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    var isMoving = false;

    for (final sprite in _sprites.values) {
      if (sprite.step(min(seconds, .05))) isMoving = true;
    }
    for (final MapEntry(:key, :value) in _rests.entries) {
      if (value >= 1) continue;
      _rests[key] = min(1, value + seconds / _fadeTime);
      isMoving = true;
    }
    if (gone case final fading?) {
      final progress = fading.progress + seconds / _goneTime;
      gone = progress >= 1 ? null : (value: fading.value, at: fading.at, progress: progress);
      isMoving = true;
    }
    if (_let != null) {
      _letTime -= seconds;
      if (_letTime <= 0) _let = null;
      isMoving = true;
    }
    if (_drag case final drag? when drag.held != null) {
      isMoving = true;
      drag.held = drag.held! + seconds;
      if (drag.held! >= holdTime) {
        drag
          .._replacing = drag.landing?.over
          ..held = null;
        _aim(drag);
      }
    }

    if (isPlaying) {
      isMoving = true;
      _followSound(seconds);
    }
    if (_moveStar(seconds)) isMoving = true;
    dragTrail.step(seconds, (_drag?.hasMoved ?? false) && !prefersStill ? _drag!.at : null);
    if (!dragTrail.isEmpty) isMoving = true;

    if (!isMoving) _ticker.stop();
    frames.tick();
  }

  /// Returns whether the star or its tail is still moving.
  bool _moveStar(double seconds) {
    final home = this.home?.call();
    if (home == null) return false;
    if (isPlaying) {
      final flight = this.flight ??= Flight(home);
      prefersStill ? flight.at = _overMusic : flight.step(min(seconds, .05), _overMusic);
    } else if (flight case final flight?) {
      flight.step(min(seconds, .05), home);
      if (prefersStill || flight.hasArrived) this.flight = null;
    }
    flightTrail.step(seconds, prefersStill ? null : flight?.at);
    return flight != null || !flightTrail.isEmpty;
  }

  // Keys. They all work on the selected note.

  /// The focus went to a note, or to the empty staff.
  void focusOn(int id) {
    if (_drag == null && (!hasFocus || selected?.id != id)) selectionShown.value = true;
    hasFocus = true;
    if (_selected != id) _outcome = null;
    _selected = id;
    frames.tick();
    notifyListeners();
  }

  void loseFocus() {
    hasFocus = selectionShown.value = false;
    _outcome = null;
    frames.tick();
    notifyListeners();
  }

  void toggleButtons() {
    _hasButtons = !_hasButtons;
    _outcome = null;
    announce?.call(
      _hasButtons
          ? 'Buttons to move and remove notes are at the end of the page. ${_describeSelected()}'
          : 'Buttons hidden.',
    );
    frames.tick();
    notifyListeners();
  }

  /// Sets the pitch of a note from its slider. What comes next could be the buttons.
  void slide(int id, int steps) {
    _hasButtons = true;
    focusOn(id);
    changePitch(steps);
  }

  /// Does what a button says. The focus stays with the button, so it can be pressed again.
  void press(VoidCallback action) {
    _isPressed = true;
    action();
    _isPressed = false;
  }

  bool _isPressed = false;

  String _describeSelected() => switch (selected) {
    final note? => 'Selected: ${note.value.label}, ${_score.timeName(note.start)}, ${note.letter}, ${placeOf(note)}.',
    null => 'The staff is empty.',
  };

  /// Selects the note before or after this one.
  void selectNext({required bool later}) {
    final from = selected;
    if (from == null) return;
    final notes = _choices;
    final index = notes.indexOf(from) + (later ? 1 : -1);
    if (index < 0 || index >= notes.length) {
      return _finish(from, later ? words('last note') : words('first note'), isTrouble: true);
    }
    _finish(notes[index], null, isHeard: true);
    // Otherwise the focus moves to the note, and that reads it out.
    if (_isPressed) announce?.call(_describeSelected());
  }

  /// Moves the selected note up or down. It keeps its sharp or flat, unless there is another [alter].
  void changePitch(int steps, {int? alter}) {
    final from = selected;
    if (from == null || !canMove(from.id)) return;
    final step = from.step + steps;
    final (lowest, highest) = stepsFor(from);
    if (step < lowest || step > highest) {
      return _finish(from, steps > 0 ? words('as high as it goes') : words('as low as it goes'), isTrouble: true);
    }
    final note = _score.shift(from, step).on(step, alter: alter);
    // On the note itself, screen readers already read the new pitch, because it is the value of the slider.
    _change(
      _score.remove(from.id).insert(note),
      note,
      _isPressed ? words('now at', {'where': '${isNamed(note.id) ? '${note.letter}, ' : ''}${placeOf(note)}'}) : null,
    );
  }

  void moveInTime({required bool later}) {
    final from = selected;
    if (from == null) return;
    final score = _score.nudge(from.id, later: later);
    if (score == null) {
      return _finish(from, later ? words('end of staff') : words('start of staff'), isTrouble: true);
    }
    final note = score.note(from.id)!;
    final passed = _score.notes.where((other) => other.start != score.note(other.id)!.start && other.id != from.id);
    final when = score.timeName(note.start);
    _change(
      score,
      note,
      passed.isEmpty ? words('moved', {'when': when}) : words('traded', {'letter': passed.first.letter, 'when': when}),
    );
  }

  /// Gives the note another length, or adds the first note.
  void changeLength(NoteValue value) {
    final from = selected;
    if (from == null) return add(value);
    if (value == from.value) return _finish(from, words('already that long', {'length': value.withArticle}));
    final note = Note(id: from.id, start: from.start, value: value, step: from.step, clef: from.clef);
    _change(_score.remove(from.id).insert(note), note, words('new length', {'length': value.withArticle}));
  }

  /// Adds a note after the selected one, on the same line or space. In lessons, it takes the
  /// place of the first rest.
  void add([NoteValue? value]) {
    final empty = _score.firstEmpty;
    final from = _setup.isFree ? selected : _score.notes.where((note) => note.end == empty).firstOrNull;
    final note = Note(
      id: _nextId++,
      start: _setup.isFree ? from?.end ?? 0 : empty,
      value: value ?? from?.value ?? .quarter,
      step: from?.step ?? _score.clefs.first.bottom + 2,
      clef: from?.clef ?? _score.clefs.first,
    );
    _change(
      _score.insert(note),
      note,
      words('added', {'length': note.value.withArticle, 'when': _score.timeName(note.start)}),
    );
  }

  void removeSelected() {
    final from = selected;
    if (from == null) return;
    final index = _score.notes.indexOf(from);
    final score = _score.remove(from.id);
    if (!prefersStill) {
      final piece = _engraving.pieces.firstWhere((piece) => piece.note.id == from.id);
      gone = (value: from.value, at: sprite(piece).at, progress: 0);
    }
    final next = score.notes.isEmpty ? null : score.notes[max(0, index - 1)];
    stop();
    _score = score;
    _place();
    _finish(next, words('removed', {'letter': from.letter}));
  }

  void _change(Score score, Note note, String? text) {
    if (!score.fits) {
      return _finish(selected, words('no room'), isTrouble: true);
    }
    stop();
    _score = score;
    _place();
    _finish(note, text, isHeard: true);
  }

  void _finish(Note? note, String? text, {bool isTrouble = false, bool isHeard = false}) {
    stop();
    _selected = note?.id ?? -1;
    hasFocus = selectionShown.value = !_isPressed;
    _outcome = text == null ? null : (text: text, isTrouble: isTrouble);
    if (text != null) announce?.call(spoken(text));
    if (isHeard && note != null) sound.playNote(note.midi);
    frames.tick();
    notifyListeners();
  }

  // Dragging. Every point is measured from the top left of the staff.

  /// The symbol that pressing at [point] would take hold of.
  Piece? pieceAt(Offset point) {
    final reach = Size(max(layout.slot, 3 * layout.space), 6 * layout.space);
    Piece? nearest;
    // The areas overlap when notes are close together, so go by the nearest head.
    for (final piece in _engraving.pieces) {
      final from = sprite(piece).at - point;
      if (from.dx.abs() > reach.width / 2 || from.dy.abs() > reach.height / 2) continue;
      if (nearest == null || from.distance < (sprite(nearest).at - point).distance) nearest = piece;
    }
    return nearest;
  }

  /// Takes hold of a note on the staff. Returns whether there was one, and a free hand.
  bool pickUp(Offset point) {
    if (_drag != null) return false;
    final piece = pieceAt(point);
    if (piece == null) return false;
    if (!canMove(piece.note.id)) {
      // It stays put, but it can be heard.
      if (!isPlaying) sound.playNote(piece.note.midi);
      return false;
    }
    stop();
    _outcome = null;
    selectionShown.value = false;
    hasFocus = true;
    _selected = piece.note.id;
    frames.tick();
    final at = sprite(piece).at;
    _let = null;
    _drag = Drag._(
      original: _score,
      note: piece.note,
      isNew: false,
      at: at,
      grab: at - point,
      pieceOffset: piece.start - piece.note.start,
    );
    return true;
  }

  /// Takes hold of a new note.
  bool pickNew(NoteValue value, Offset point, {required bool isTouch}) {
    if (_drag != null || !_setup.canAdd) return false;
    stop();
    _outcome = null;
    selectionShown.value = false;
    _let = null;
    // Held above a finger, so it can be seen.
    final grab = isTouch ? const Offset(0, -46) : Offset.zero;
    _drag = Drag._(
      original: _score,
      note: Note(id: _nextId++, start: 0, value: value, step: _score.clefs.first.bottom, clef: _score.clefs.first),
      isNew: true,
      at: point + grab,
      grab: grab,
      pieceOffset: 0,
    );
    return true;
  }

  void moveTo(Offset point) {
    final drag = _drag;
    if (drag == null) return;
    drag.at = point + drag.grab;
    if (!_setup.canAdd) {
      // Only up and down, and never off the staff.
      final (lowest, highest) = stepsFor(drag.note);
      double y(int step) => layout.noteY(_score.shift(drag.note, step));
      drag.at = Offset(layout.x(drag.note.start), drag.at.dy.clamp(y(highest), y(lowest)));
    }
    if (!drag.hasMoved) {
      if ((point - drag._start).distance < 4) return;
      drag.hasMoved = true;
      gone = null;
    }
    _aim(drag);
  }

  /// Works out what dropping here would do.
  void _aim(Drag drag) {
    final spot = layout.locate(drag.at.dx, drag.at.dy, on: _score.isTogether ? drag.note.clef : null);
    final home = drag.isNew ? null : drag.note.start;
    if (spot == null) {
      drag
        ..landing = null
        ..result = null
        ..overflowing = const {};
    } else {
      if (home != null && (spot.at - drag.pieceOffset - home).abs() > .75) drag.pieceOffset = 0;
      final landing = Landing.find(
        drag.base,
        at: spot.at - drag.pieceOffset,
        value: drag.note.value,
        home: home,
        replacing: drag._replacing,
      );
      final heardStep = drag.note.step;
      final (lowest, highest) = _score.stepsOn(spot.clef, hasLedger: _setup.hasLedger);
      final step = (spot.place + spot.clef.bottom).clamp(lowest, highest);
      final note = drag.note = drag.note.on(step, clef: spot.clef, alter: _score.alterFor(drag.note, step));
      // Every line and space can be heard on the way, because the notes are what lessons are about.
      if (!_setup.canAdd && note.step != heardStep) sound.playNote(note.midi);
      final result = landing.apply(drag.original, note);
      drag
        ..landing = landing
        ..result = result.fits ? result : null
        ..overflowing = result.overflowing;
    }
    _watchHold(drag);
    _place();
    notifyListeners();
  }

  /// Holding still over a note turns an insert into a replace.
  void _watchHold(Drag drag) {
    final over = drag.landing?.over;
    if (over == null || !canMove(over)) {
      drag
        ..held = null
        .._replacing = null;
      return;
    }
    if (drag._replacing == over) return;
    drag._replacing = null;
    if (drag.held != null && (drag.at - drag._holdAt).distance <= _holdSlack) return;
    drag
      .._holdAt = drag.at
      ..held = 0;
  }

  void drop() {
    final drag = _drag;
    // For people who don't drag, a tap on a box is enough. A finger may slip a little.
    final isTap = drag != null && (!drag.hasMoved || drag.landing == null && drag._way < 12);
    if (drag != null && drag.isNew && isTap && addsOnTap) {
      _drag = null;
      return press(() => add(drag.note.value));
    }
    if (drag?.hasMoved ?? false) _score = shown;
    // Tapping a note plays it too. Before anything else, so the sound is as close to the hand as it can be.
    if (_score.note(drag?.note.id ?? -1) case final note?) {
      sound.playNote(note.midi);
      // Keys carry on from here.
      _selected = note.id;
      hasFocus = true;
      _let = note.id;
      _letTime = .8;
      _wake();
    }
    _letGo();
    notifyListeners();
  }

  /// Puts everything back.
  void cancel() => _letGo();

  void _letGo() {
    final drag = _drag;
    _drag = null;
    if (drag == null || !drag.hasMoved) return;
    if (_score.note(drag.note.id) == null && !prefersStill) {
      gone = (value: drag.note.value, at: drag.at, progress: 0);
    }
    _place();
    // It springs from the hand to its place.
    if (!prefersStill) _sprites['${drag.note.id}/0']?.at = drag.at;
    notifyListeners();
  }
}

class _Frames extends ChangeNotifier {
  void tick() => notifyListeners();
}

/// Where the stem of a note on its own ends, from its head. Up is negative.
double stemTip(int place, double space) {
  // Notes far off the staff have stems that reach its middle line.
  final length = max(3.5, (place - 4).abs() / 2) * space;
  return place < 4 ? -length : length;
}
