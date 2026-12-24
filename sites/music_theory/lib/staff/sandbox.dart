import 'dart:async';
import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../music/engraving.dart';
import '../music/landing.dart';
import '../music/score.dart';
import 'glyphs.dart';
import 'layout.dart';

/// Where a [Piece] is on screen right now, on its way to where it belongs.
class _Sprite {
  _Sprite(this.x, this.y, this.tip);

  double x, y, tip;
  double toX = 0, toY = 0, toTip = 0;
  double _vx = 0, _vy = 0, _vTip = 0;

  void jump() {
    x = toX;
    y = toY;
    tip = toTip;
    _vx = _vy = _vTip = 0;
  }

  /// Springs towards the target. Returns whether it is still moving.
  bool step(double seconds) {
    const stiffness = 620.0;
    const damping = 42.0;
    // In small steps, so a slow frame can't make the spring fly off.
    for (var left = seconds; left > 0; left -= .004) {
      final dt = min(left, .004);
      _vx += ((toX - x) * stiffness - _vx * damping) * dt;
      _vy += ((toY - y) * stiffness - _vy * damping) * dt;
      _vTip += ((toTip - tip) * stiffness - _vTip * damping) * dt;
      x += _vx * dt;
      y += _vy * dt;
      tip += _vTip * dt;
    }
    final isMoving = [toX - x, toY - y, toTip - tip].any((gap) => gap.abs() > .1) || _vx.abs() + _vy.abs() > 4;
    if (!isMoving) jump();
    return isMoving;
  }
}

/// A note in the hand.
class _Drag {
  _Drag({
    required this.pointerId,
    required this.original,
    required this.note,
    required this.isNew,
    required this.x,
    required this.y,
    required this.grabX,
    required this.grabY,
    required this.pieceOffset,
  }) : base = original.remove(note.id),
       startX = x,
       startY = y;

  final int pointerId;

  /// The staff when the note was picked up, and that staff without it.
  final Score original;
  final Score base;
  final bool isNew;
  Note note;

  /// The middle of the held note's head, and how far that is from the pointer.
  double x, y;
  final double grabX, grabY;
  final double startX, startY;

  /// How far into the note the grabbed symbol was, when it was tied. Forgotten once the note leaves its place.
  int pieceOffset;

  bool hasMoved = false;
  Landing? landing;

  /// The staff if the note was dropped now. Null when the drop would be refused.
  Score? result;
  Set<int> overflowing = const {};

  Timer? hold;
  int holdCount = 0;
  double holdX = 0, holdY = 0;
  int? replacing;
}

/// A staff to play with: drag notes on, off and around.
@client
class Sandbox extends StatefulComponent {
  const Sandbox({super.key});

  @override
  State<Sandbox> createState() => _SandboxState();

  static const _ink = '#1b1b1b';
  static const _accent = '#1f5eff';
  static const _bad = '#d42a2a';

  @css
  static List<StyleRule> get styles => [
    css('*').styles(raw: {'box-sizing': 'border-box'}),
    css('body').styles(
      raw: {
        'margin': '0',
        'color': _ink,
        'background': '#fff',
        'color-scheme': 'light',
        'font': '16px/1.4 system-ui, sans-serif',
      },
    ),
    css('.sandbox', [
      css('&').styles(
        raw: {
          'max-width': '1240px',
          'margin': '0 auto',
          'padding': '16px 16px 32px',
          '-webkit-user-select': 'none',
          'user-select': 'none',
          '-webkit-touch-callout': 'none',
          '-webkit-tap-highlight-color': 'transparent',
        },
      ),
      css('&.dragging, &.dragging *').styles(raw: {'cursor': 'grabbing !important'}),
      css('.options').styles(
        raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '10px 24px', 'align-items': 'center', 'font-size': '14px'},
      ),
      css('.choice').styles(raw: {'display': 'flex', 'align-items': 'center', 'gap': '6px'}),
      css('button', [
        css('&').styles(
          raw: {
            'min-height': '36px',
            'padding': '0 12px',
            'border': '1px solid #bbb',
            'border-radius': '6px',
            'background': '#fff',
            'color': 'inherit',
            'font': 'inherit',
            'cursor': 'pointer',
          },
        ),
        css('&[aria-pressed=true]').styles(raw: {'background': _ink, 'border-color': _ink, 'color': '#fff'}),
        css('&:disabled').styles(raw: {'opacity': '.35', 'cursor': 'default'}),
      ]),
      css('.readout', [
        css('&').styles(
          raw: {
            'height': '2.8em',
            'margin': '16px 0 0',
            'display': 'flex',
            'align-items': 'end',
            'font-variant-numeric': 'tabular-nums',
          },
        ),
        css('&.refused').styles(raw: {'color': _bad, 'font-weight': '600'}),
      ]),
      css('.staff').styles(raw: {'position': 'relative', 'z-index': '1', 'min-height': '180px'}),
      css('.staff svg').styles(raw: {'display': 'block', 'overflow': 'visible', 'fill': 'currentColor'}),

      css('.empty-staff', [
        css('line').styles(raw: {'stroke': '#8a8a8a'}),
        css('.clef path').styles(
          raw: {'fill': 'none', 'stroke': _ink, 'stroke-width': '.2', 'stroke-linecap': 'round'},
        ),
        css('text').styles(raw: {'font-family': 'Georgia, serif', 'font-weight': '700', 'text-anchor': 'middle'}),
      ]),
      css('.rest').styles(raw: {'color': '#777', 'fill': '#777', 'animation': 'appear .2s'}),
      css('.count').styles(
        raw: {
          'font-size': '13px',
          'text-anchor': 'middle',
          'fill': '#666',
          'opacity': '0',
          'transition': 'opacity .15s',
        },
      ),
      css('.count.full').styles(raw: {'fill': _ink, 'font-weight': '700'}),
      css('&.dragging .count').styles(raw: {'opacity': '1'}),

      css('.note').styles(raw: {'color': _ink}),
      css('.note.ghost').styles(raw: {'color': _accent, 'opacity': '.45'}),
      css('.note.falling').styles(raw: {'color': _bad}),
      css('.grip').styles(raw: {'position': 'absolute', 'cursor': 'grab', 'touch-action': 'none'}),
      css('.tie')
          .styles(raw: {'fill': 'none', 'stroke': 'currentColor', 'stroke-width': '1.8', 'stroke-linecap': 'round'}),
      css('.caret').styles(raw: {'stroke': _accent, 'stroke-width': '2', 'stroke-dasharray': '4 4'}),
      css('.target').styles(raw: {'fill': _accent, 'opacity': '.13'}),
      css('.caret.refused').styles(raw: {'stroke': _bad}),
      css('.target.refused').styles(raw: {'fill': _bad}),
      css('.held').styles(raw: {'pointer-events': 'none', 'filter': 'drop-shadow(0 5px 4px rgb(0 0 0 / .3))'}),
      css('.held.off').styles(raw: {'opacity': '.5'}),
      css('.ring').styles(
        raw: {
          'fill': 'none',
          'stroke': _accent,
          'stroke-width': '3',
          'stroke-dasharray': '1',
          'stroke-dashoffset': '1',
          'animation': 'hold ${_holdTime - 120}ms linear 120ms forwards',
        },
      ),
      css('.gone > g').styles(raw: {'pointer-events': 'none', 'animation': 'vanish .18s ease-in forwards'}),

      css('.palette', [
        css('&').styles(
          raw: {
            'position': 'relative',
            'display': 'grid',
            'grid-template-columns': 'repeat(6, minmax(0, 104px))',
            'gap': '6px',
            'margin-top': '12px',
          },
        ),
        css('.source').styles(
          raw: {
            'display': 'flex',
            'flex-direction': 'column',
            'align-items': 'center',
            'justify-content': 'space-between',
            'padding': '6px 2px',
            'border': '1px solid #ddd',
            'border-radius': '8px',
            'cursor': 'grab',
            'touch-action': 'none',
            'text-align': 'center',
            'font-size': '12px',
            'line-height': '1.15',
          },
        ),
        css('.source svg').styles(raw: {'fill': 'currentColor', 'pointer-events': 'none'}),
        css('.remove').styles(
          raw: {
            'position': 'absolute',
            'inset': '0',
            'display': 'grid',
            'place-items': 'center',
            'border': '2px dashed #999',
            'border-radius': '8px',
            'background': 'rgb(255 255 255 / .93)',
          },
        ),
        css('.remove.on').styles(raw: {'border-color': _bad, 'color': _bad}),
      ]),
      css.media(const .all(maxWidth: .pixels(600)), [
        css('&').styles(raw: {'padding': '10px 10px 24px'}),
        css('.readout').styles(raw: {'margin-top': '6px', 'font-size': '14px'}),
        css('.source').styles(raw: {'font-size': '10px !important'}),
      ]),
    ]),
    css.keyframes('appear', {
      'from': const Styles(raw: {'opacity': '0'}),
    }),
    css.keyframes('hold', {
      'to': const Styles(raw: {'stroke-dashoffset': '0'}),
    }),
    css.keyframes('vanish', {
      'to': const Styles(raw: {'opacity': '0', 'transform': 'scale(.3)'}),
    }),
    css.media(const .raw('(prefers-reduced-motion: reduce)'), [
      css('.rest, .gone > g').styles(raw: {'animation-duration': '1ms !important'}),
    ]),
  ];
}

/// How long to hold a note over another to replace it, in milliseconds.
const _holdTime = 500;

/// How far a held note can wobble and still count as held still.
const _holdSlack = 7.0;

class _SandboxState extends State<Sandbox> {
  final _staff = GlobalNodeKey<web.Element>();

  Score _score = _start;
  bool _usesRests = false;
  int _nextId = 100;

  StaffLayout? _layout;
  late Component _emptyStaff;

  late Engraving _engraving;
  final Map<String, _Sprite> _sprites = {};
  _Drag? _drag;

  /// The last note that was let go off the staff, while it fades.
  (int, NoteValue, double, double)? _gone;

  bool _isLooping = false;
  double _lastFrame = 0;
  JSFunction? _onResize;

  static final _start = Score(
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

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    _onResize = ((web.Event _) => _measure()).toJS;
    web.window.addEventListener('resize', _onResize);
    context.binding.addPostFrameCallback(_measure);
  }

  @override
  void dispose() {
    if (_onResize case final listener?) web.window.removeEventListener('resize', listener);
    _drag?.hold?.cancel();
    super.dispose();
  }

  // What is on the staff

  /// The staff to draw: a preview of the drop while there is something in the hand.
  Score get _shown => switch (_drag) {
    _Drag(hasMoved: true, :final landing, :final result, :final base, :final original) =>
      landing == null ? base : result ?? original,
    _ => _score,
  };

  void _measure() {
    final width = _staff.currentNode?.clientWidth;
    if (!mounted || width == null) return;
    setState(() {
      final layout = _layout = StaffLayout.fit(width.toDouble(), meter: _score.meter, bars: _score.bars);
      _emptyStaff = EmptyStaff(layout);
      _place();
      for (final sprite in _sprites.values) {
        sprite.jump();
      }
    });
  }

  /// Tells every symbol where it belongs. The frame loop moves them there.
  void _place() {
    final layout = _layout!;
    final engraving = _engraving = Engraving(_shown);
    final s = layout.space;

    final tips = <String, double>{};
    for (final (first, second) in engraving.beams) {
      final (a, b) = (first.note.step, second.note.step);
      // The note furthest from the middle line decides which way both stems go.
      final isUp = (a + b) / 2 < 4;
      final sign = isUp ? -1 : 1;
      final row = layout.rowOf(first.start);
      final (yA, yB) = (layout.y(a, row), layout.y(b, row));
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
      final x = layout.x(piece.start);
      final y = layout.y(piece.note.step, layout.rowOf(piece.start));
      final tip = tips[piece.key] ?? stemTip(piece.note.step, s);
      final isNew = !_sprites.containsKey(piece.key);
      // A note that splits at a bar line grows its second half out of the first.
      final parent = piece.index == 0 ? null : _sprites['${piece.note.id}/${piece.index - 1}'];
      final sprite = _sprites[piece.key] ??= _Sprite(parent?.x ?? x, parent?.y ?? y, parent?.tip ?? tip);
      sprite
        ..toX = x
        ..toY = y
        ..toTip = tip;
      // The ghost shows the exact landing, so it never lags behind the hand.
      if (_isHeld(piece.note.id) || (isNew && parent == null) || _prefersStill) sprite.jump();
    }
    stale.forEach(_sprites.remove);
    _startLoop();
  }

  bool _isHeld(int id) => _drag != null && _drag!.hasMoved && _drag!.note.id == id;

  bool get _prefersStill => web.window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  void _startLoop() {
    if (_isLooping) return;
    _isLooping = true;
    _lastFrame = web.window.performance.now();
    web.window.requestAnimationFrame(_frame.toJS);
  }

  void _frame(num _) {
    if (!mounted) return;
    final now = web.window.performance.now();
    final seconds = min((now - _lastFrame) / 1000, .05);
    _lastFrame = now;
    var isMoving = false;
    setState(() {
      for (final sprite in _sprites.values) {
        if (sprite.step(seconds)) isMoving = true;
      }
    });
    if (isMoving) {
      web.window.requestAnimationFrame(_frame.toJS);
    } else {
      _isLooping = false;
    }
  }

  // Dragging

  ({double x, double y}) _pointerOnStaff(web.PointerEvent event) {
    final box = _staff.currentNode!.getBoundingClientRect();
    return (x: event.x - box.left, y: event.y - box.top);
  }

  void _pickUp(web.Event event, _Drag Function(web.PointerEvent, double x, double y) start) {
    final pointer = event as web.PointerEvent;
    if (pointer.button != 0 || _drag != null || _layout == null) return;
    final (:x, :y) = _pointerOnStaff(pointer);
    // The whole sandbox gets the rest of the drag, because the element under the pointer may be redrawn.
    (pointer.currentTarget as web.Element).closest('.sandbox')?.setPointerCapture(pointer.pointerId);
    _drag = start(pointer, x, y);
  }

  void _pickFromStaff(web.Event event) => _pickUp(event, (pointer, x, y) {
    double distance(Piece piece) {
      final sprite = _sprites[piece.key]!;
      return pow(sprite.x - x, 2) + pow(sprite.y - y, 2).toDouble();
    }

    // Grips overlap when notes are close together, so go by the nearest head.
    final piece = _engraving.pieces.reduce((best, piece) => distance(piece) < distance(best) ? piece : best);
    final sprite = _sprites[piece.key]!;
    return _Drag(
      pointerId: pointer.pointerId,
      original: _score,
      note: piece.note,
      isNew: false,
      x: sprite.x,
      y: sprite.y,
      grabX: sprite.x - x,
      grabY: sprite.y - y,
      pieceOffset: piece.start - piece.note.start,
    );
  });

  void _pickFromPalette(web.Event event, NoteValue value) => _pickUp(event, (pointer, x, y) {
    // Held above a finger, so it can be seen.
    final lift = pointer.pointerType == 'touch' ? -46.0 : 0.0;
    return _Drag(
      pointerId: pointer.pointerId,
      original: _score,
      note: Note(id: _nextId++, start: 0, value: value, step: 0),
      isNew: true,
      x: x,
      y: y,
      grabX: 0,
      grabY: lift,
      pieceOffset: 0,
    );
  });

  void _pointerMoved(web.Event event) {
    final drag = _drag;
    final pointer = event as web.PointerEvent;
    if (drag == null || pointer.pointerId != drag.pointerId) return;
    final (:x, :y) = _pointerOnStaff(pointer);
    drag
      ..x = x + drag.grabX
      ..y = y + drag.grabY;
    if (!drag.hasMoved) {
      final fromStart = Point(drag.x - drag.grabX, drag.y - drag.grabY).distanceTo(
        drag.isNew ? Point(drag.startX, drag.startY) : Point(drag.startX - drag.grabX, drag.startY - drag.grabY),
      );
      if (fromStart < 4) return;
      drag.hasMoved = true;
      _gone = null;
    }
    _aim(drag);
  }

  /// Works out what dropping here would do.
  void _aim(_Drag drag) {
    final spot = _layout!.locate(drag.x, drag.y);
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
        replacing: drag.replacing,
      );
      final note = drag.note = Note(
        id: drag.note.id,
        start: drag.note.start,
        value: drag.note.value,
        step: spot.step,
      );
      final result = landing.apply(drag.original, note, usesRests: _usesRests);
      drag
        ..landing = landing
        ..result = result.fits ? result : null
        ..overflowing = result.overflowing;
    }
    _watchHold(drag);
    _place();
  }

  /// Holding still over a note turns an insert into a replace.
  void _watchHold(_Drag drag) {
    final over = drag.landing?.over;
    if (over == null) {
      drag.hold?.cancel();
      drag
        ..hold = null
        ..replacing = null;
      return;
    }
    if (drag.replacing == over) return;
    drag.replacing = null;
    final hasWobbled = Point(drag.x, drag.y).distanceTo(Point(drag.holdX, drag.holdY)) > _holdSlack;
    if (drag.hold != null && !hasWobbled) return;
    drag.hold?.cancel();
    drag
      ..holdX = drag.x
      ..holdY = drag.y
      ..holdCount += 1
      ..hold = Timer(const Duration(milliseconds: _holdTime), () {
        if (!mounted || _drag != drag) return;
        drag
          ..replacing = drag.landing?.over
          ..hold = null;
        _aim(drag);
      });
  }

  void _drop(web.Event event) {
    final drag = _drag;
    if (drag == null || (event as web.PointerEvent).pointerId != drag.pointerId) return;
    if (drag.hasMoved) _score = _shown;
    _letGo(drag);
  }

  void _cancel(web.Event event) {
    final drag = _drag;
    if (drag == null || (event as web.PointerEvent).pointerId != drag.pointerId) return;
    _letGo(drag);
  }

  void _letGo(_Drag drag) {
    drag.hold?.cancel();
    setState(() {
      _drag = null;
      if (!drag.hasMoved) return;
      if (_score.note(drag.note.id) == null) _gone = (drag.note.id, drag.note.value, drag.x, drag.y);
      _place();
      // It springs from the hand to its place.
      if (_sprites['${drag.note.id}/0'] case final sprite? when !_prefersStill) {
        sprite
          ..x = drag.x
          ..y = drag.y;
      }
    });
  }

  // Words

  String _beats(int ticks) => switch ((ticks ~/ 2, ticks.isOdd)) {
    (0, true) => '½',
    (final whole, true) => '$whole½',
    (final whole, false) => '$whole',
  };

  String get _readout {
    final drag = _drag;
    if (drag == null || !drag.hasMoved) return 'Drag a note onto the staff, or move the ones that are there.';
    final landing = drag.landing;
    if (landing == null) return drag.isNew ? 'Let go to put it back.' : 'Let go to remove it. A rest takes its place.';
    if (drag.result == null) {
      final count = drag.overflowing.length;
      return 'No room: ${count == 1 ? '1 note' : '$count notes'} would fall off the end.';
    }
    final landed = drag.result!.note(drag.note.id)!;
    final meter = _score.meter;
    final beat = _beats(landed.start % meter.ticks + ticksPerBeat);
    final what = switch (landing.kind) {
      .replace => 'replaces ${drag.base.note(landing.over!)!.name}',
      .insert when landing.over != null => 'goes before the next note. Hold still to replace it',
      .insert => 'goes in between',
      .fill => 'fills the rest',
      .home => 'same place in time',
    };
    return '${landed.name} ${landed.value.label}, bar ${landed.start ~/ meter.ticks + 1}, beat $beat: $what.';
  }

  // Drawing

  @override
  Component build(BuildContext context) {
    final drag = _drag;
    final isDragging = drag != null && drag.hasMoved;
    final isRefused = isDragging && drag.landing != null && drag.result == null;

    return div(
      classes: 'sandbox${isDragging ? ' dragging' : ''}',
      events: {
        'pointermove': _pointerMoved,
        'pointerup': _drop,
        'pointercancel': _cancel,
        // Long presses are for replacing notes.
        'contextmenu': (event) {
          if (_drag != null) event.preventDefault();
        },
      },
      [
        _options(),
        p(classes: 'readout${isRefused ? ' refused' : ''}', [.text(_readout)]),
        div(key: _staff, classes: 'staff', [
          if (_layout case final layout?) ...[_drawStaff(layout), ..._grips(layout)],
        ]),
        div(classes: 'palette', [
          for (final value in NoteValue.values)
            div(
              classes: 'source',
              events: {'pointerdown': (event) => _pickFromPalette(event, value)},
              [
                svg(viewBox: '-18 -40 36 50', width: 36.px, height: 50.px, [
                  shape('g', {}, children: noteShape(value, space: 10, tip: -35)),
                ]),
                span([.text(value.label)]),
              ],
            ),
          if (isDragging && !drag.isNew)
            div(classes: 'remove${drag.landing == null ? ' on' : ''}', const [.text('Drop here to remove')]),
        ]),
      ],
    );
  }

  Component _options() {
    Component choice(String label, bool isOn, void Function() choose, {bool isPossible = true}) => button(
      attributes: {'aria-pressed': '$isOn', if (!isPossible) 'title': 'There are too many notes for this one'},
      disabled: !isPossible,
      onClick: () {
        choose();
        _measure();
      },
      [.text(label)],
    );

    return div(classes: 'options', [
      div(classes: 'choice', [
        for (final meter in Meter.values)
          choice(
            '${meter.beats}/4',
            _score.meter == meter,
            () => _score = _score.withMeter(meter),
            isPossible: _score.withMeter(meter).fits,
          ),
      ]),
      div(classes: 'choice', [
        const span([.text('Rests')]),
        choice('stay put', !_usesRests, () => _usesRests = false),
        choice('get used up', _usesRests, () => _usesRests = true),
      ]),
      button(
        onClick: () {
          _score = _start;
          _sprites.clear();
          _measure();
        },
        const [.text('Start over')],
      ),
    ]);
  }

  Component _drawStaff(StaffLayout layout) {
    final s = layout.space;
    final drag = _drag;
    final isDragging = drag != null && drag.hasMoved;
    final landing = isDragging ? drag.landing : null;
    final beamed = {
      for (final (a, b) in _engraving.beams) ...[a.key, b.key],
    };
    final filled = _shown.filled;

    String look(int id) =>
        'note${isDragging && drag.overflowing.contains(id) ? ' falling' : ''}'
        '${_isHeld(id) ? ' ghost' : ''}';

    // By id, so moving a note past another never reorders the page.
    final pieces = [..._engraving.pieces]..sort((one, other) => one.key.compareTo(other.key));

    return svg(
      width: layout.width.px,
      height: layout.height.px,
      attributes: {'role': 'img', 'aria-label': 'A staff with ${_score.notes.length} notes'},
      [
        _emptyStaff,
        shape(
          'g',
          {},
          children: [
            for (final (bar, ticks) in filled.indexed)
              shape(
                'text',
                {
                  'x': layout.barLeft(bar) + layout.barWidth / 2,
                  'y': (bar ~/ layout.barsPerRow + 1) * layout.rowHeight - .7 * s,
                },
                classes: 'count${ticks == layout.meter.ticks ? ' full' : ''}',
                children: [.text('${_beats(ticks)} of ${layout.meter.beats}')],
              ),
          ],
        ),
        shape('g', {}, children: [for (final rest in _engraving.rests) restShape(rest, layout)]),
        shape('g', {}, children: [if (landing != null) _drawLanding(layout, landing, isRefused: drag!.result == null)]),
        shape(
          'g',
          {},
          children: [
            for (final (a, b) in _engraving.beams)
              _drawBeam(_sprites[a.key]!, _sprites[b.key]!, s, key: a.key, classes: look(a.note.id)),
            for (final piece in pieces)
              if (!piece.isLast)
                ..._drawTie(
                  _sprites[piece.key]!,
                  _sprites['${piece.note.id}/${piece.index + 1}']!,
                  layout,
                  key: piece.key,
                  classes: look(piece.note.id),
                ),
          ],
        ),
        shape(
          'g',
          {},
          children: [
            for (final piece in pieces)
              _drawPiece(
                piece,
                _sprites[piece.key]!,
                layout,
                classes: look(piece.note.id),
                isBeamed: beamed.contains(piece.key),
              ),
          ],
        ),
        shape(
          'g',
          {},
          children: [
            if (_gone case (final id, final value, final x, final y))
              shape(
                'g',
                {'transform': move(x, y)},
                key: ValueKey('gone $id'),
                classes: 'gone',
                children: [
                  shape(
                    'g',
                    {},
                    children: noteShape(value, space: s, tip: -3.5 * s),
                  ),
                ],
              ),
            if (isDragging)
              shape(
                'g',
                {'transform': '${move(drag.x, drag.y)} scale(1.15)'},
                key: const ValueKey('held'),
                classes: 'held${landing == null ? ' off' : ''}',
                children: [
                  shape(
                    'g',
                    {},
                    children: noteShape(drag.note.value, space: s, tip: stemTip(drag.note.step, s).sign * 3.5 * s),
                  ),
                  if (drag.hold != null)
                    shape(
                      'circle',
                      {'r': 2 * s, 'pathLength': 1, 'transform': 'rotate(-90)'},
                      key: ValueKey(drag.holdCount),
                      classes: 'ring',
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  /// What you can take hold of on the staff.
  ///
  /// These follow the staff as it was when a drag started, so nothing under the finger changes until it lets go. They
  /// aren't part of the drawing because Safari only lets HTML elements turn off scrolling for a touch.
  List<Component> _grips(StaffLayout layout) {
    final width = max(layout.slot, 3 * layout.space);
    final height = 6 * layout.space;
    return [
      for (final piece in Engraving(_score).pieces)
        div(
          key: ValueKey(piece.key),
          classes: 'grip',
          attributes: {'data-note': '${piece.note.id}'},
          styles: Styles(
            raw: {
              'left': '${layout.x(piece.start) - width / 2}px',
              'top': '${layout.y(piece.note.step, layout.rowOf(piece.start)) - height / 2}px',
              'width': '${width}px',
              'height': '${height}px',
            },
          ),
          events: {'pointerdown': _pickFromStaff},
          const [],
        ),
    ];
  }

  /// A dashed line for an insert, and a tint over what gets filled or replaced.
  Component _drawLanding(StaffLayout layout, Landing landing, {required bool isRefused}) {
    if (landing.kind == .home || landing.start >= _score.capacity) return const .empty();
    final s = layout.space;
    final row = layout.rowOf(landing.start);
    final (top, bottom) = (layout.y(9, row), layout.y(-1, row));
    final x = layout.x(landing.start);
    final classes = isRefused ? ' refused' : '';
    if (landing.kind == .insert) {
      final at = x - 1.15 * s;
      return shape('line', {'x1': at, 'x2': at, 'y1': top, 'y2': bottom}, classes: 'caret$classes');
    }
    final perBar = layout.meter.ticks;
    final length = min(_drag!.note.value.ticks, perBar - landing.start % perBar);
    return shape('rect', {
      'x': x - 1.1 * s,
      'y': top,
      'width': (length - 1) * layout.slot + 2.2 * s,
      'height': bottom - top,
      'rx': 5,
    }, classes: 'target$classes');
  }

  // Beams and ties are drawn between wherever their notes are in this frame, so they never come loose.

  Component _drawBeam(_Sprite a, _Sprite b, double s, {required String key, required String classes}) {
    double side(_Sprite sprite) => sprite.x + (sprite.tip < 0 ? stemSide : -stemSide) * s;
    final thickness = (a.tip < 0 ? .5 : -.5) * s;
    final (x1, y1, x2, y2) = (side(a) - .06 * s, a.y + a.tip, side(b) + .06 * s, b.y + b.tip);
    return shape(
      'path',
      {'d': 'M$x1 ${y1}L$x2 ${y2}L$x2 ${y2 + thickness}L$x1 ${y1 + thickness}z', 'fill': 'currentColor'},
      key: ValueKey('beam $key'),
      classes: classes,
    );
  }

  List<Component> _drawTie(
    _Sprite a,
    _Sprite b,
    StaffLayout layout, {
    required String key,
    required String classes,
  }) {
    final s = layout.space;
    // On the other side of the head from the stem.
    final side = a.toTip < 0 ? 1 : -1;
    Component arc(String part, double x1, double y1, double x2, double y2) {
      final bend = side * (.6 * s + min((x2 - x1).abs() * .06, .7 * s));
      return shape(
        'path',
        {
          'd':
              'M$x1 ${y1 + side * .75 * s}C${x1 + (x2 - x1) * .25} ${y1 + side * .75 * s + bend} '
              '${x1 + (x2 - x1) * .75} ${y2 + side * .75 * s + bend} $x2 ${y2 + side * .75 * s}',
        },
        key: ValueKey('tie $key $part'),
        classes: '$classes tie',
      );
    }

    if ((a.toY - b.toY).abs() < 1) return [arc('whole', a.x + .3 * s, a.y, b.x - .3 * s, b.y)];
    return [
      arc('out', a.x + .3 * s, a.y, layout.width + .6 * s, a.y),
      arc('in', layout.lead - .4 * s, b.y, b.x - .3 * s, b.y),
    ];
  }

  Component _drawPiece(
    Piece piece,
    _Sprite sprite,
    StaffLayout layout, {
    required String classes,
    required bool isBeamed,
  }) {
    final s = layout.space;
    final step = piece.note.step;
    return shape(
      'g',
      {'transform': move(sprite.x, sprite.y), 'fill': 'currentColor'},
      key: ValueKey(piece.key),
      classes: classes,
      children: [
        // Ledger lines, measured from the head.
        for (
          var line = step < 0 ? -2 : 10;
          line >= step && line < 0 || line <= step && line > 8;
          line += step < 0 ? -2 : 2
        )
          shape('line', {
            'x1': -1.1 * s,
            'x2': 1.1 * s,
            'y1': (step - line) / 2 * s,
            'y2': (step - line) / 2 * s,
            'stroke': 'currentColor',
            'stroke-width': 1.3,
          }),
        shape(
          'g',
          {},
          children: noteShape(piece.value, space: s, tip: sprite.tip, flag: !isBeamed, step: step),
        ),
      ],
    );
  }
}
