import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';

/// An album's tier in words. Perfect ones get the star.
class TierName extends StatelessComponent {
  const TierName(this.tier, {super.key});

  final Tier tier;

  @override
  Component build(BuildContext context) {
    return span(classes: 'tier-name', [
      if (tier == .perfect)
        const RawText(
          '<svg aria-hidden="true" viewBox="0 0 100 100"><polygon points="$starPoints" fill="$perfectYellow"/></svg>',
        ),
      .text(tier.label),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.tier-name', [
      css('&').styles(raw: {'white-space': 'nowrap'}),
      css('svg')
          .styles(raw: {'width': '.95em', 'height': '.95em', 'margin-right': '.25em', 'vertical-align': '-.12em'}),
    ]),
  ];
}
