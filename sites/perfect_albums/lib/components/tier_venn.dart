import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/album.dart';
import '../theme.dart';

/// The tier filter: a ring inside a ring, with a star in the middle.
class TierVenn extends StatelessComponent {
  const TierVenn({required this.picked, required this.onPick, super.key});

  final Tier picked;
  final ValueChanged<Tier> onPick;

  @override
  Component build(BuildContext context) {
    return svg(
      classes: 'venn on-${picked.name}',
      viewBox: '0 0 372 300',
      attributes: {'role': 'group', 'aria-label': 'Tier'},
      [
        _region(.ten, x: 150, y: 38, [_ellipse(cx: 186, cy: 150, rx: 184, ry: 148)]),
        _region(.masterpiece, x: 199, y: 84, [_ellipse(cx: 199, cy: 166, rx: 160, ry: 116)]),
        _region(.perfect, x: 192, y: 197, [
          const Component.element(
            tag: 'svg',
            attributes: {'x': '100', 'y': '94', 'width': '184', 'height': '184', 'viewBox': '0 0 100 100'},
            children: [
              Component.element(
                tag: 'polygon',
                // The star wipe from ericwindmill.com lands here. See web/arrive.js.
                id: 'perfect-star',
                attributes: {'points': starPoints, 'vector-effect': 'non-scaling-stroke'},
              ),
            ],
          ),
        ]),
      ],
    );
  }

  Component _ellipse({required int cx, required int cy, required int rx, required int ry}) {
    return Component.element(tag: 'ellipse', attributes: {'cx': '$cx', 'cy': '$cy', 'rx': '$rx', 'ry': '$ry'});
  }

  Component _region(Tier tier, List<Component> shape, {required int x, required int y}) {
    return Component.element(
      tag: 'g',
      classes: 'region ${tier.name}${tier.includes(picked) ? '' : ' inside'}',
      attributes: {
        'role': 'button',
        'tabindex': '0',
        'aria-pressed': '${tier == picked}',
        'aria-label': tier.plural,
      },
      events: {
        'click': (_) => onPick(tier),
        'keydown': (event) {
          if ((event as web.KeyboardEvent).key case 'Enter' || ' ') {
            event.preventDefault();
            onPick(tier);
          }
        },
      },
      children: [
        ...shape,
        Component.element(tag: 'text', attributes: {'x': '$x', 'y': '$y'}, children: [.text(tier.plural)]),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.venn', [
      css('&').styles(raw: {'display': 'block', 'width': '100%', 'overflow': 'visible'}),
      css('.region')
          .styles(raw: {'cursor': 'pointer', 'outline': 'none', '-webkit-tap-highlight-color': 'transparent'}),
      css('ellipse, polygon').styles(
        raw: {
          'fill': black,
          'stroke': white,
          'stroke-width': '1.25px',
          'stroke-linejoin': 'round',
          'transition': 'fill .25s, stroke .25s, stroke-width .25s',
        },
      ),
      css('polygon').styles(raw: {'transform-origin': '50px 50px'}),
      css('text').styles(
        raw: {
          'fill': white,
          'font-size': '25px',
          'font-weight': '700',
          'letter-spacing': '-.03em',
          'text-anchor': 'middle',
          'pointer-events': 'none',
          'transition': 'fill .25s, font-weight .25s',
        },
      ),
      css('.region:hover, .region:focus-visible', [
        css('ellipse, polygon').styles(raw: {'stroke-width': '5px'}),
        css('text').styles(raw: {'font-weight': '1000'}),
        css('polygon').styles(raw: {'animation': 'turn 14s linear infinite'}),
      ]),
      css('[aria-pressed=true] text').styles(raw: {'font-weight': '1000'}),

      // Picking a tier fills it in, along with everything inside it.
      css('&.on-masterpiece .masterpiece ellipse').styles(raw: {'fill': white}),
      css('&.on-masterpiece polygon').styles(raw: {'fill': white, 'stroke': black}),
      css('&.on-masterpiece .masterpiece text, &.on-masterpiece .perfect text').styles(raw: {'fill': black}),
      css('&.on-perfect polygon').styles(raw: {'fill': perfectYellow, 'stroke': perfectYellow}),
      css('&.on-perfect .perfect text').styles(raw: {'fill': black}),
    ]),
    css.keyframes('turn', {
      'to': const Styles(raw: {'transform': 'rotate(360deg)'}),
    }),
  ];
}
