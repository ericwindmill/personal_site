import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';
import 'icons.dart';

/// Picks a way of sorting, or turns it around if it's already picked. Goes in a `.sorts` group.
class SortButton extends StatelessComponent {
  const SortButton(
    this.label, {
    required this.order,
    required this.isDescending,
    required this.onClick,
    this.nextOrder,
    super.key,
  });

  final String label;

  /// What the order is now, such as "Newest first", or null while something else is picked.
  final String? order;

  /// Which arrow lights up while this is picked.
  final bool isDescending;

  /// What the order will be once this is picked.
  final String? nextOrder;
  final VoidCallback onClick;

  @override
  Component build(BuildContext context) {
    final isOn = order != null;
    return button(
      type: .button,
      classes: !isOn ? null : (isDescending ? 'descending' : 'ascending'),
      attributes: {
        'aria-pressed': '$isOn',
        'aria-label': isOn ? '$label: $order' : label,
        'title': ?(order ?? nextOrder),
      },
      onClick: onClick,
      [
        Icons.upDown,
        span([.text(label)]),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.sorts', [
      css('&').styles(raw: {'display': 'flex', 'gap': '24px'}),
      css('button').styles(
        raw: {
          'display': 'flex',
          'align-items': 'center',
          'gap': '5px',
          'min-height': '44px',
          'transition': 'color .2s',
        },
      ),
      css('button:hover, button[aria-pressed=true]').styles(raw: {'color': white}),
      css('button[aria-pressed=true]').styles(raw: {'font-weight': '600'}),
      css('path').styles(raw: {'transition': 'opacity .2s, stroke-width .2s'}),
      css('.ascending .down, .descending .up').styles(raw: {'opacity': '.35', 'stroke-width': '1.5'}),
      css('.ascending .up, .descending .down').styles(raw: {'stroke-width': '3.5'}),
    ]),
  ];
}
