import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';

/// How the windmill's sails move.
enum Sails {
  /// Turning slowly and steadily.
  wind,

  /// Turning as the reader scrolls, in browsers with scroll-driven animations.
  scroll,
}

String _windmill(Sails sails) {
  const sail =
      '<path d="M4-14H22V-72H4z" fill="#fff"/>'
      '<path d="M4-14H22V-72H4zM4-28.5H22M4-43H22M4-57.5H22M13-14V-72" fill="none" stroke="$navy" stroke-width="1.6"/>'
      '<path d="M0 0V-76" stroke="$navy" stroke-width="3.6" stroke-linecap="round"/>';
  return '<path d="M-17 12H17L32 126H-32z" fill="#fff"/>'
      '<path d="M4 12H17L32 126H10z" fill="#D5D9EE"/>'
      '<path d="M-20 13C-20-14-8-20 0-20C8-20 20-14 20 13z" fill="#F2683C"/>'
      '<path d="M4-19.5C12-18 20-10 20 13H8C9 0 8-10 4-19.5z" fill="#C94A25"/>'
      '<path d="M-28 84H28L29.5 92H-29.5z" fill="$navy"/>'
      '<rect x="-7" y="36" width="11" height="15" fill="$navy"/>'
      '<path d="M-8 126V108a8 8 0 0 1 16 0v18z" fill="$navy"/>'
      '<g transform="rotate(24)"><g class="sails-${sails.name}">'
      '${[
        for (final angle in [0, 90, 180, 270]) '<g transform="rotate($angle)">$sail</g>',
      ].join()}'
      '<circle r="6" fill="#F2683C" stroke="$navy" stroke-width="2.5"/>'
      '</g></g>';
}

const _tulipColors = [sky, '#FF8A1F', '#FFFFFF'];

String _tulip(num x, num y, double scale, int color) =>
    '<g transform="translate($x ${y.round()}) scale($scale)">'
    '<path d="M0 0V-16" stroke="#8FA0E8" stroke-width="2.5"/>'
    '<path d="M-6-27L-3-22L0-28L3-22L6-27C8-18 5-14 0-14C-5-14-8-18-6-27z" fill="${_tulipColors[color % 3]}"/></g>';

/// Height of the tulip field's edge, every 40 units from the left of the scene.
const _field = [
  556, 553, 550, 547, 544, 542, 540, 538, 536, 535, 533, //
  533, 532, 532, 532, 533, 533, 535, 536, 538, 540, 542,
  544, 547, 550, 553, 556, 559, 563, 566, 569, 573, 576,
];

double _fieldAt(num x) {
  final i = (x ~/ 40).clamp(0, _field.length - 2);
  return _field[i] + (_field[i + 1] - _field[i]) * (x / 40 - i);
}

/// The home page's hero: a windmill over a field of tulips at sunset.
class SunsetScene extends StatelessComponent {
  const SunsetScene({super.key});

  @override
  Component build(BuildContext context) => RawText(
    '<svg class="scene" viewBox="0 0 1280 640" preserveAspectRatio="xMaxYMax slice" role="img" '
    'aria-label="A windmill turning over a field of tulips at sunset">'
    '<circle cx="850" cy="372" r="122" fill="$orange"/>'
    '<path d="M0 470C160 410 330 420 520 456S900 400 1280 440V640H0z" fill="#F0A0B0"/>'
    '<path d="M0 540C260 470 520 500 760 520S1120 470 1280 486V640H0z" fill="#E4637F"/>'
    '<g transform="translate(1078 338) scale(1.95)">${_windmill(.wind)}</g>'
    '<path d="M0 640V${_field.first}${[for (final (i, y) in _field.indexed) 'L${i * 40} $y'].join()}V640z" fill="$navy"/>'
    '${[for (var i = 0; i < 30; i++) _tulip(10 + 44 * i, _fieldAt(10 + 44 * i) + 44, .8, i)].join()}'
    '${[for (var i = 0; i < 22; i++) _tulip(30 + 58 * i, _fieldAt(30 + 58 * i) + 78, 1.15, i + 1)].join()}'
    '</svg>',
  );

  @css
  static List<StyleRule> get styles => [
    css('.scene').styles(raw: {'position': 'absolute', 'inset': '0', 'width': '100%', 'height': '100%'}),
    css('.sails-wind').styles(raw: {'animation': 'mill 26s linear infinite'}),
    css.supports('(animation-timeline: scroll())', [
      css('.sails-scroll').styles(raw: {'animation': 'mill linear both', 'animation-timeline': 'scroll(root)'}),
    ]),
    css.keyframes('mill', {
      'to': const Styles(raw: {'transform': 'rotate(360deg)'}),
    }),
  ];
}

/// The windmill on its own, for the banner of inner pages.
class SmallWindmill extends StatelessComponent {
  const SmallWindmill({super.key});

  @override
  Component build(BuildContext context) =>
      RawText('<svg viewBox="-82 -82 164 200" aria-hidden="true">${_windmill(.scroll)}</svg>');
}

/// A row of tulips along the top of the footer.
class TulipRow extends StatelessComponent {
  const TulipRow({super.key});

  @override
  Component build(BuildContext context) => RawText(
    '<svg class="tulips" viewBox="0 0 1280 84" preserveAspectRatio="xMinYMax slice" aria-hidden="true">'
    '${[for (var i = 0; i < 42; i++) _tulip(30 + 62 * i, 78, 1.25, i)].join()}</svg>',
  );

  @css
  static List<StyleRule> get styles => [
    css('.tulips').styles(raw: {'display': 'block', 'width': '100%', 'height': '84px'}),
  ];
}
