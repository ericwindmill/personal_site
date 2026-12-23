import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// A little pixel art fire that dances. It holds still for people who ask for less motion.
class PixelFire extends StatelessComponent {
  const PixelFire({super.key});

  static const _colors = {'r': '#E5321B', 'o': '#FF8A1F', 'y': '#FFD23F', 'w': '#FFF6D6'};

  static const _drawings = [
    [
      '......r.......',
      '......rr......',
      '.....rrr......',
      '..r..rorr.....',
      '..rr.roorr.r..',
      '.rrrrroorr.rr.',
      '.roorooorrrrr.',
      '.rooooooorror.',
      'rroooyooooooor',
      'rooooyyoooooor',
      'rooyyyyoyyooor',
      'rooyywyyyyooor',
      '.rooywwwyyoor.',
      '.rooywwwwyoor.',
      '..rooywwyoor..',
      '...rroooorr...',
    ],
    [
      '.........r....',
      '...r....rr....',
      '...rr..rrr....',
      '....r.rror....',
      '.r...rroorr...',
      '.rr.rrooorr...',
      '.rorroooorr.r.',
      'rroorooooorrr.',
      'rooooooyoooorr',
      'rooooyyyyoooor',
      'roooyyyyyyooor',
      '.rooyywwyyyoor',
      '.rooywwwwyyor.',
      '.rrooywwwyoor.',
      '..rrooywyoor..',
      '....rrooorr...',
    ],
  ];

  /// Both drawings, then both again facing the other way, so it sways from side to side.
  static final _frames = [
    ..._drawings,
    for (final drawing in _drawings) [for (final row in drawing) row.split('').reversed.join()],
  ];

  static const _frameTime = 160;

  @override
  Component build(BuildContext context) {
    return svg(
      classes: 'pixel-fire',
      viewBox: '0 0 14 16',
      attributes: {'aria-hidden': 'true', 'shape-rendering': 'crispEdges'},
      [
        for (final (i, frame) in _frames.indexed)
          Component.element(
            tag: 'g',
            // Started in the past, so each frame's turn follows the one before it.
            styles: Styles(raw: {'animation-delay': '${(i - _frames.length) * _frameTime}ms'}),
            children: [
              for (final MapEntry(key: letter, value: color) in _colors.entries)
                Component.element(tag: 'path', attributes: {'fill': color, 'd': _pixels(frame, letter)}),
            ],
          ),
      ],
    );
  }

  static String _pixels(List<String> frame, String letter) => [
    for (final (y, row) in frame.indexed)
      for (var x = 0; x < row.length; x++)
        if (row[x] == letter) 'M$x ${y}h1v1h-1z',
  ].join();

  @css
  static List<StyleRule> get styles => [
    css('.pixel-fire', [
      css('&').styles(raw: {'display': 'block', 'width': '100%', 'overflow': 'visible'}),
      css('g').styles(
        raw: {
          'visibility': 'hidden',
          'animation': 'fire-frame ${_frameTime * _frames.length}ms step-end infinite',
        },
      ),
      css('g:first-child').styles(raw: {'visibility': 'visible'}),
    ]),
    css.keyframes('fire-frame', {
      '0%': const Styles(raw: {'visibility': 'visible'}),
      '${100 / _frames.length}%, 100%': const Styles(raw: {'visibility': 'hidden'}),
    }),
  ];
}
