import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';

/// The star that means "Perfect", as tall as the text around it.
class Star extends StatelessComponent {
  const Star({super.key});

  @override
  Component build(BuildContext context) => const RawText(
    '<svg class="star" aria-hidden="true" viewBox="0 0 100 100">'
    '<polygon points="$starPoints" fill="$perfectYellow"/></svg>',
  );

  @css
  static List<StyleRule> get styles => [
    css('.star').styles(raw: {'width': '.95em', 'height': '.95em', 'vertical-align': '-.12em'}),
  ];
}

/// An album's tier in words. Perfect ones get the star.
class TierName extends StatelessComponent {
  const TierName(this.tier, {super.key});

  final Tier tier;

  @override
  Component build(BuildContext context) {
    return span(classes: 'tier-name', [
      if (tier == .perfect) const Star(),
      .text(tier.label),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.tier-name', [
      css('&').styles(raw: {'white-space': 'nowrap'}),
      css('.star').styles(raw: {'margin-right': '.25em'}),
    ]),
  ];
}
