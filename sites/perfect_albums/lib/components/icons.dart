import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';

/// Small drawings for buttons. They take the color of the text around them, and the button needs its own label.
abstract final class Icons {
  static const grid = _Icon(
    '<path fill="currentColor" stroke="none" d="M2 2h5v5H2zM9.5 2h5v5h-5zM17 2h5v5h-5zM2 9.5h5v5H2zM9.5 9.5h5v5h-5z'
    'M17 9.5h5v5h-5zM2 17h5v5H2zM9.5 17h5v5h-5zM17 17h5v5h-5z"/>',
  );
  static const list = _Icon('<path d="M3 5h18M3 12h18M3 19h18"/>');
  static const back = _Icon('<path d="M21 12H4M11 4.5 3.5 12l7.5 7.5"/>');
  static const shuffle = _Icon(
    '<path d="M2 6h3.5c5.5 0 7 12 12.5 12h3M2 18h3.5c1.8 0 3.2-1.3 4.3-3M13.7 9c1.1-1.7 2.5-3 4.3-3h3'
    'M18 2.5 21.5 6 18 9.5M18 14.5l3.5 3.5-3.5 3.5"/>',
  );

  /// An arrow each way. Buttons light up the one in use.
  static const upDown = _Icon(
    '<path class="up" d="M7 20V4M2.5 8.5 7 4l4.5 4.5"/><path class="down" d="M17 4v16M12.5 15.5 17 20l4.5-4.5"/>',
  );
}

class _Icon extends StatelessComponent {
  const _Icon(this.shapes);

  final String shapes;

  @override
  Component build(BuildContext context) => RawText(
    '<svg class="icon" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
    'stroke-width="2.5">$shapes</svg>',
  );
}

@css
List<StyleRule> get iconStyles => [
  css('.icon').styles(raw: {'display': 'block', 'flex': 'none', 'width': '1.15em', 'height': '1.15em'}),
  // A shuffle or other icon in a white circle.
  css('.round', [
    css('&').styles(
      raw: {
        'display': 'grid',
        'place-items': 'center',
        'width': '44px',
        'height': '44px',
        'border-radius': '50%',
        'background': white,
        'color': black,
      },
    ),
    css('.icon').styles(raw: {'width': '22px', 'height': '22px', 'transition': 'transform .25s'}),
    css('&:hover .icon').styles(raw: {'transform': 'scale(1.2)'}),
  ]),
];
