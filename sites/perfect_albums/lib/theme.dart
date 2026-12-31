import 'package:jaspr/dom.dart';

const black = '#161616';
const white = '#FFFFFF';

/// Placeholder covers and quiet text.
const gray = '#D9D9D9';
const dim = '#8F8F8F';

/// The only color outside the covers and the fire. It always means "Perfect".
const perfectYellow = '#FFD60A';

/// The page's left and right margin.
const gutter = 'clamp(18px, 4vw, 56px)';

/// How wide a review gets, so wide screens leave room beside it.
const contentWidth = '1080px';

// Variable in weight, and in how far the ends of strokes flare out (FLAR) and swell (VOLM).
const fontsUrl =
    'https://fonts.googleapis.com/css2'
    '?family=Commissioner:wght,FLAR,VOLM@100..900,0..100,0..100'
    '&display=swap';

/// Below this width everything stacks.
const narrow = MediaQuery.all(maxWidth: Unit.pixels(820));

/// Phones and tablets, where there is nothing to hover with.
const touch = MediaQuery.raw('(hover: none)');
const reducedMotion = MediaQuery.raw('(prefers-reduced-motion: reduce)');

/// A five-pointed star centered in a 100 by 100 box. The same one as the link on ericwindmill.com.
const starPoints = '50,2 67.6,25.7 95.7,35.2 78.5,59.3 78.2,88.8 50,80 21.8,88.8 21.5,59.3 4.3,35.2 32.4,25.7';

/// Site-wide styles. Everything else sits next to the component it styles.
@css
List<StyleRule> get styles => [
  css('*, *::before, *::after').styles(raw: {'box-sizing': 'border-box', 'min-width': '0'}),
  css('html').styles(raw: {'-webkit-text-size-adjust': '100%', 'color-scheme': 'dark', 'scrollbar-width': 'none'}),
  // For Safari before 18.2.
  css('html::-webkit-scrollbar').styles(raw: {'display': 'none'}),
  css('body').styles(
    raw: {
      'margin': '0',
      'overflow-x': 'clip',
      'background': black,
      'color': white,
      'font': '300 20px/1.5 Commissioner, Arial, sans-serif',
      'font-variation-settings': "'FLAR' 0, 'VOLM' 0",
    },
  ),
  css('h1, h2, h3, p, ul, ol').styles(raw: {'margin': '0'}),
  css('h1, h2, h3, .heavy, .medium').styles(raw: {'line-height': '.95', 'letter-spacing': '-.035em'}),
  // Only titles and the filters get the heaviest weight.
  css('h2, h3, .medium').styles(raw: {'font-weight': '500'}),
  css('h1, .title, .heavy').styles(raw: {'font-weight': '900'}),
  css('ul').styles(raw: {'padding': '0', 'list-style': 'none'}),
  css('button, input').styles(
    raw: {
      'padding': '0',
      'border': '0',
      'border-radius': '0',
      'background': 'none',
      'color': 'inherit',
      'font': 'inherit',
      'font-variation-settings': 'inherit',
      'letter-spacing': 'inherit',
    },
  ),
  css('button').styles(raw: {'cursor': 'pointer'}),
  css('a').styles(raw: {'color': 'inherit', 'text-underline-offset': '.2em', 'text-decoration-thickness': '1px'}),
  css('a:focus-visible, button:focus-visible, input:focus-visible').styles(
    raw: {'outline': '3px solid $white', 'outline-offset': '4px'},
  ),
  css('.gutter').styles(raw: {'padding-left': gutter, 'padding-right': gutter}),

  css('.pill', [
    css('&').styles(
      raw: {
        'justify-self': 'start',
        'min-height': '44px',
        'padding': '0 22px',
        'border-radius': '22px',
        'background': white,
        'color': black,
        'font-weight': '500',
        'letter-spacing': '-.03em',
        'white-space': 'nowrap',
        'transition': 'letter-spacing .25s, padding .25s',
      },
    ),
    css('&:hover').styles(raw: {'letter-spacing': '.01em', 'padding': '0 18px'}),
  ]),

  // Links and buttons that put on weight when touched. The hidden copy holds the
  // heaviest width, so nothing around them moves.
  css('.swell', [
    css('&').styles(raw: {'display': 'inline-grid', 'justify-items': 'start', 'text-decoration': 'none'}),
    css('& > span, &::after').styles(raw: {'grid-area': '1 / 1'}),
    css('& > span').styles(raw: {'font-weight': '300', 'transition': 'font-weight .25s'}),
    css('&::after').styles(
      raw: {'content': 'attr(data-text) / ""', 'font-weight': '900', 'visibility': 'hidden', 'height': '0'},
    ),
    css('&:hover > span, &:focus-visible > span, &[aria-pressed=true] > span, &[aria-current] > span')
        .styles(raw: {'font-weight': '900'}),
  ]),

  // Covers glide between the wall and their own page, and around the wall as it is filtered.
  css('@view-transition').styles(raw: {'navigation': 'auto'}),
  css('::view-transition').styles(raw: {'pointer-events': 'none'}),
  css('::view-transition-group(*)').styles(raw: {'animation-duration': '.4s'}),
  css.media(reducedMotion, [
    css('*, *::before, *::after').styles(raw: {'transition': 'none !important', 'animation': 'none !important'}),
    css('::view-transition-group(*), ::view-transition-old(*), ::view-transition-new(*)').styles(
      raw: {'animation': 'none !important'},
    ),
  ]),
];
