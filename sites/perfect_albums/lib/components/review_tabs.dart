import 'dart:math';

import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import 'back_link.dart';
import 'side_tabs.dart';

/// The buttons at the side of the home page. Shuffle opens a random review.
@client
class ReviewTabs extends StatefulComponent {
  const ReviewTabs({required this.paths, super.key});

  /// Where shuffle can land.
  final List<String> paths;

  @override
  State<ReviewTabs> createState() => _ReviewTabsState();
}

class _ReviewTabsState extends State<ReviewTabs> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb) BackLink.remember('/');
  }

  @override
  Component build(BuildContext context) => SideTabs(
    onShuffle: () => web.window.location.href = component.paths[Random().nextInt(component.paths.length)],
  );
}
