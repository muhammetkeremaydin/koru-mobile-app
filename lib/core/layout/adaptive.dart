import 'package:flutter/material.dart';

/// How wide reading content may grow. In landscape (or on a tablet) the
/// screen is much wider than a line of text should be, so screens keep
/// their content in a centred column of at most this width.
const double kReadableWidth = 720;

/// Landscape screens wide enough to put two panes side by side.
const double kTwoPaneWidth = 640;

extension KoruLayout on BuildContext {
  /// True when the phone is held sideways.
  bool get isLandscape =>
      MediaQuery.orientationOf(this) == Orientation.landscape;

  /// True when a screen of [width] should show two columns.
  bool showsTwoPanes(double width) => isLandscape && width >= kTwoPaneWidth;
}

/// A bottom sheet that still fits when the phone is sideways: it may grow
/// to the full height (a normal sheet stops at 9/16 of the screen, about
/// 220 points on a landscape phone) and scrolls if its content is taller.
Future<T?> showKoruSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool showDragHandle = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    showDragHandle: showDragHandle,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(child: builder(context)),
  );
}

/// Two widgets next to each other in landscape and one under the other in
/// portrait. [start] is the narrower, fixed part (a cover, a summary card),
/// [end] the rest of the screen.
class TwoPane extends StatelessWidget {
  const TwoPane({
    super.key,
    required this.start,
    required this.end,
    this.startFlex = 5,
    this.endFlex = 6,
    this.gap = 24,
  });

  final Widget start;
  final Widget end;
  final int startFlex;
  final int endFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (!context.showsTwoPanes(box.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [start, end],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: startFlex, child: start),
            SizedBox(width: gap),
            Expanded(flex: endFlex, child: end),
          ],
        );
      },
    );
  }
}

/// Two lists side by side, each scrolling on its own: a short summary on
/// the left stays in view while the long list on the right moves.
/// Only used in landscape; upright screens keep their single list.
class TwoPaneLists extends StatelessWidget {
  const TwoPaneLists({
    super.key,
    required this.start,
    required this.end,
    this.padding = const EdgeInsets.fromLTRB(28, 24, 20, 32),
    this.startFlex = 5,
    this.endFlex = 6,
    this.gap = 24,
  });

  final List<Widget> start;
  final List<Widget> end;
  final EdgeInsets padding;
  final int startFlex;
  final int endFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: startFlex,
          child: ListView(
            padding: padding.copyWith(right: gap / 2),
            children: start,
          ),
        ),
        Expanded(
          flex: endFlex,
          child: ListView(
            padding: padding.copyWith(left: gap / 2),
            children: end,
          ),
        ),
      ],
    );
  }
}
