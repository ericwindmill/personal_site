import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/roast_box.dart';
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
      css('.trap').styles(raw: {'position': 'absolute', 'left': '-9999px'}),
      css('.pill:disabled').styles(raw: {'opacity': '.5'}),
    ]),
  ];
}

enum _Status { writing, sending, sent, failed }

class _RoastState extends State<Roast> {
  _Status _status = .writing;
  String _text = '';

  /// What's in the field that people can't see. Only a spam bot fills it in.
  String _trap = '';

  Future<void> _send(web.Event event) async {
    event.preventDefault();
    final text = _text.trim();
    if (_status == .sending || text.isEmpty) return;
    setState(() => _status = .sending);
    final isSent = _trap.isNotEmpty || await sendRoast(text);
    if (!mounted) return;
    setState(() {
      _status = isSent ? .sent : .failed;
      if (isSent) _text = '';
    });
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
        if (_status == .sent) ...[
          p(attributes: {'role': 'status'}, [.text('Ouch. Got it.')]),
          form([
            button(
              type: .button,
              classes: 'pill',
              onClick: () => setState(() => _status = .writing),
              [.text('Go again')],
            ),
          ]),
        ] else ...[
          p([.text('What should be on this list? What’s on it that you think is terrible? Let me have it.')]),
          form(
            events: {'submit': _send},
            [
              textarea(
                const [],
                rows: 4,
                required: true,
                onInput: (value) => _text = value,
                attributes: {
                  'aria-label': 'Your roast',
                  'placeholder': 'How is there no…',
                  'maxlength': '$maxRoastLength',
                  'autofocus': '',
                },
              ),
              input<String>(
                type: .text,
                name: 'website',
                classes: 'trap',
                onInput: (value) => _trap = value,
                attributes: {'aria-hidden': 'true', 'tabindex': '-1', 'autocomplete': 'off'},
              ),
              button(
                type: .submit,
                classes: 'pill',
                disabled: _status == .sending,
                [.text(_status == .sending ? 'Sending' : 'Send')],
              ),
              if (_status == .failed)
                p(attributes: {'role': 'alert'}, [.text('That didn’t go through. Give it another try in a minute.')]),
            ],
          ),
        ],
      ]),
    ]);
  }
}
