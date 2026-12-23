import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../theme.dart';
import 'panel.dart';
import 'pixel_fire.dart';

/// The tab with the fire in it, and the "Roast me!" box it opens.
class Roast extends StatefulComponent {
  const Roast({super.key});

  @override
  State<Roast> createState() => _RoastState();

  @css
  static List<StyleRule> get styles => [
    css('.fire', [
      css('.pixel-fire').styles(
        raw: {
          'width': '28px',
          'transform-origin': '50% 100%',
          // Mostly it stands and flickers. Every few seconds it hops.
          'animation': 'fire-hop 4s steps(3) infinite',
        },
      ),
      css('&:hover .pixel-fire, &:focus-visible .pixel-fire').styles(raw: {'animation-duration': '1s'}),
    ]),
    css.keyframes('fire-hop', {
      '0%, 70%, 80%, 90%, 100%': const Styles(raw: {'transform': 'none'}),
      '75%': const Styles(raw: {'transform': 'translateY(-4px) rotate(-10deg)'}),
      '85%': const Styles(raw: {'transform': 'translateY(-4px) rotate(10deg)'}),
      '95%': const Styles(raw: {'transform': 'translateY(-2px)'}),
    }),
    css('.roast', [
      css('&').styles(raw: {'width': 'min(520px, calc(100vw - 32px))'}),
      css('h2').styles(raw: {'padding-right': '44px', 'font-size': 'clamp(44px, 11vw, 64px)'}),
      css('p').styles(raw: {'margin-top': '14px'}),
      css('form').styles(raw: {'display': 'grid', 'gap': '16px', 'margin-top': '20px'}),
      css('textarea').styles(
        raw: {
          'width': '100%',
          'padding': '12px 14px',
          'border': '1px solid $white',
          'border-radius': '0',
          'background': 'none',
          'color': 'inherit',
          'font': 'inherit',
          'resize': 'vertical',
        },
      ),
      css('textarea::placeholder').styles(raw: {'color': dim, 'opacity': '1'}),
      css('textarea:focus-visible').styles(raw: {'outline': '2px solid $white'}),
    ]),
  ];
}

class _RoastState extends State<Roast> {
  bool _isSent = false;

  /// Nothing is listening yet, so this only says so.
  void _send(web.Event event) {
    event.preventDefault();
    setState(() => _isSent = true);
  }

  @override
  Component build(BuildContext context) {
    return .fragment([
      button(
        type: .button,
        classes: 'side-tab fire',
        attributes: {'popovertarget': 'roast', 'aria-label': 'Roast me!', 'title': 'Roast me!'},
        const [PixelFire()],
      ),
      Panel(id: 'roast', label: 'Roast me!', classes: 'roast', [
        h2([.text('Roast me!')]),
        if (_isSent)
          p(
            attributes: {'role': 'status'},
            [.text('Ouch. Lucky for me, this box isn’t hooked up yet, so nobody will ever read that.')],
          )
        else ...[
          p([.text('What should be on this list? What’s on it that you think is terrible? Let me have it.')]),
          form(
            events: {'submit': _send},
            [
              textarea(
                const [],
                rows: 4,
                required: true,
                attributes: {'aria-label': 'Your roast', 'placeholder': 'How is there no…', 'autofocus': ''},
              ),
              button(type: .submit, classes: 'pill', [.text('Send')]),
            ],
          ),
        ],
      ]),
    ]);
  }
}
