import 'dart:math';

import 'package:jaspr/jaspr.dart';

import '../music/engraving.dart';
import '../music/score.dart';
import 'layout.dart';

/// An SVG element. Jaspr has no components for groups and text.
Component shape(
  String tag,
  Map<String, Object> attributes, {
  List<Component> children = const [],
  String? classes,
  Key? key,
}) => Component.element(
  key: key,
  tag: tag,
  classes: classes,
  attributes: {
    for (final MapEntry(:key, :value) in attributes.entries) key: value is double ? value.toStringAsFixed(2) : '$value',
  },
  children: children,
);

String move(double x, double y) => 'translate(${x.toStringAsFixed(2)} ${y.toStringAsFixed(2)})';

/// From the middle of a note head to the side its stem is on, in spaces.
const stemSide = .58;

/// Where the stem of a note on its own ends, from its head. Up is negative.
double stemTip(int step, double space) {
  // Notes far off the staff have stems that reach its middle line.
  final length = max(3.5, (step - 4).abs() / 2) * space;
  return step < 4 ? -length : length;
}

/// A note, with the middle of its head at 0, 0.
List<Component> noteShape(
  NoteValue value, {
  required double space,
  required double tip,
  bool flag = true,
  int step = 1,
}) {
  final s = space;
  final isUp = tip < 0;
  final stemX = isUp ? stemSide * s : -stemSide * s;
  final isHollow = value.ticks >= NoteValue.half.ticks;
  final isDotted = value == .dottedHalf || value == .dottedQuarter;
  return [
    if (value == .whole)
      shape('path', {
        'd':
            'M${-.82 * s} 0a${.82 * s} ${.5 * s} 0 1 0 ${1.64 * s} 0a${.82 * s} ${.5 * s} 0 1 0 ${-1.64 * s} 0z'
            'M${-.3 * s} ${-.2 * s}a${.3 * s} ${.42 * s} -35 1 1 ${.6 * s} ${.4 * s}a${.3 * s} ${.42 * s} -35 1 1 ${-.6 * s} ${-.4 * s}z',
        'fill-rule': 'evenodd',
      })
    else ...[
      shape('line', {
        'x1': stemX,
        'x2': stemX,
        'y1': isUp ? -.15 * s : .15 * s,
        'y2': tip,
        'stroke': 'currentColor',
        'stroke-width': .13 * s,
      }),
      if (isHollow)
        shape('ellipse', {
          'rx': .56 * s,
          'ry': .34 * s,
          'transform': 'rotate(-24)',
          'fill': 'none',
          'stroke': 'currentColor',
          'stroke-width': .2 * s,
        })
      else
        shape('ellipse', {'rx': .66 * s, 'ry': .46 * s, 'transform': 'rotate(-22)'}),
      if (value == .eighth && flag)
        shape('path', {
          'transform': '${move(stemX - .06 * s, tip)} scale($s ${isUp ? s : -s})',
          'd': 'M0 0C.1 .95 1.25 1.2 .8 2.9C.95 1.9 .4 1.5 0 1.3z',
        }),
    ],
    // Dots sit in a space, never on a line.
    if (isDotted) shape('circle', {'cx': 1.15 * s, 'cy': step.isEven ? -.5 * s : 0, 'r': .2 * s}),
  ];
}

/// A rest, at the left end of a bar's middle line when it fills the bar.
Component restShape(Rest rest, StaffLayout layout) {
  final s = layout.space;
  final row = layout.rowOf(rest.start);
  final middle = layout.y(4, row);
  final x = rest.isWholeBar
      ? layout.barLeft(rest.start ~/ layout.meter.ticks) + layout.barWidth / 2
      : layout.x(rest.start);
  return shape(
    'g',
    {'transform': move(x, middle)},
    key: ValueKey('rest ${rest.start} ${rest.value} ${rest.isWholeBar}'),
    children: [
      shape(
        'g',
        {},
        classes: 'rest',
        children: [
          switch (rest.value) {
            .whole => shape('rect', {'x': -.65 * s, 'y': -s, 'width': 1.3 * s, 'height': .55 * s}),
            .half => shape('rect', {'x': -.65 * s, 'y': -.55 * s, 'width': 1.3 * s, 'height': .55 * s}),
            .quarter => shape('path', {
              'transform': 'scale($s)',
              'd':
                  'M-.3 -1.5L.4 -.6C.05 -.2 .05 0 .5 .65C-.1 .4 -.35 .75 .1 1.4C-.75 .95 -.65 .2 0 .3L-.45 -.35'
                  'C0 -.7 0 -1 -.3 -1.5z',
            }),
            _ => shape('path', {
              'transform': 'scale($s)',
              'd': 'M-.12 -.55a.25 .25 0 1 0 -.1 .23C.1 -.2 .3 -.35 .42 -.55L0 1L.16 1L.68 -.85L.56 -.85C.4 -.6 .1 -.4 -.12 -.55z',
            }),
          },
        ],
      ),
    ],
  );
}

/// The lines, clefs, bar lines and time signature: everything that never moves.
class EmptyStaff extends StatelessComponent {
  const EmptyStaff(this.layout, {super.key});

  final StaffLayout layout;

  static const _clef =
      'M.12 .45C-.45 .4 -.42 -.5 .15 -.52C.95 -.5 1.05 .95 .08 1C-1.35 1 -1.5 -.75 -.5 -1.65'
      'C.3 -2.4 .72 -2.9 .62 -3.75C.55 -4.4 .22 -4.35 .02 -3.85C-.22 -3.2 .02 -2.2 .15 -1.4L.55 1.55C.65 2.45 -.3 2.55 -.45 2';

  @override
  Component build(BuildContext context) {
    final s = layout.space;
    return shape(
      'g',
      {},
      classes: 'empty-staff',
      children: [
        for (var row = 0; row < layout.rows; row++) ...[
          for (var step = 0; step <= 8; step += 2)
            shape('line', {
              'x1': 0,
              'x2': layout.lead + layout.barsIn(row) * layout.barWidth,
              'stroke-width': 1.2,
              'y1': layout.y(step, row),
              'y2': layout.y(step, row),
            }),
          for (var bar = 0; bar <= layout.barsIn(row); bar++)
            if (bar > 0)
              shape('line', {
                'x1': layout.lead + bar * layout.barWidth,
                'x2': layout.lead + bar * layout.barWidth,
                'y1': layout.y(8, row),
                'y2': layout.y(0, row),
                'stroke-width': row == layout.rows - 1 && bar == layout.barsIn(row) ? 4 : 1.5,
              }),
          shape(
            'g',
            {'transform': '${move(1.9 * s, layout.y(2, row))} scale($s)'},
            classes: 'clef',
            children: [
              shape('path', {'d': _clef}),
              shape('circle', {'cx': -.27, 'cy': 1.95, 'r': .22}),
            ],
          ),
          if (row == 0)
            for (final (step, number) in [(4, layout.meter.beats), (0, 4)])
              shape(
                'text',
                {'x': 4.6 * s, 'y': layout.y(step, 0) - .08 * s, 'font-size': 2.75 * s},
                children: [.text('$number')],
              ),
        ],
      ],
    );
  }
}
