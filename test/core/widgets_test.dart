import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/theme/koru_colors.dart';
import 'package:koru/core/theme/koru_theme.dart';
import 'package:koru/core/widgets/widgets.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: buildKoruTheme(brightness),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

void main() {
  testWidgets('RatingGrid reports the tapped value and marks it selected',
      (tester) async {
    int? picked;
    await tester.pumpWidget(
      _wrap(RatingGrid(value: 3, onChanged: (v) => picked = v)),
    );
    expect(find.text('10'), findsOneWidget);
    await tester.tap(find.text('7'));
    expect(picked, 7);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Puan 3')),
      isSemantics(
        label: 'Puan 3',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Puan 7')),
      isSemantics(label: 'Puan 7', isSelected: false),
    );
  });

  testWidgets('KoruSegmented switches tabs', (tester) async {
    var selected = 'kitap';
    await tester.pumpWidget(_wrap(StatefulBuilder(
      builder: (context, setState) => KoruSegmented<String>(
        segments: const [
          KoruSegment('kitap', 'Kitap'),
          KoruSegment('bulusma', 'Buluşma'),
        ],
        selected: selected,
        onChanged: (v) => setState(() => selected = v),
      ),
    )));
    await tester.tap(find.text('Buluşma'));
    await tester.pump();
    expect(selected, 'bulusma');
  });

  testWidgets('outlined button shows the highlighter shadow only when enabled',
      (tester) async {
    Iterable<BoxDecoration> decorations(String label) => tester
        .widgetList<DecoratedBox>(find.ancestor(
            of: find.text(label), matching: find.byType(DecoratedBox)))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>();
    bool hasHighlightShadow(String label) => decorations(label).any((d) =>
        d.boxShadow?.any((s) => s.color == KoruColors.light.highlight) ??
        false);

    await tester.pumpWidget(_wrap(Column(
      children: [
        KoruOutlinedButton(label: 'Açık', onPressed: () {}),
        const KoruOutlinedButton(label: 'Kapalı', onPressed: null),
      ],
    )));
    expect(hasHighlightShadow('Açık'), isTrue);
    expect(hasHighlightShadow('Kapalı'), isFalse);
  });

  testWidgets('HighlightLabel upper-cases in Turkish', (tester) async {
    await tester.pumpWidget(_wrap(const HighlightLabel('Sıradaki buluşma')));
    expect(find.text('SIRADAKİ BULUŞMA'), findsOneWidget);
  });

  testWidgets('shared widgets build in dark mode', (tester) async {
    await tester.pumpWidget(_wrap(
      const Column(
        children: [
          BookCover(semanticLabel: 'Kapak'),
          KoruChip(label: 'Okuyorum', selected: true),
          KoruTextField(label: 'E-posta', hint: 'efe@ornek.com'),
        ],
      ),
      brightness: Brightness.dark,
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('Okuyorum'), findsOneWidget);
  });

  testWidgets('a drawn cover keeps its cloth colour and shows the title',
      (tester) async {
    expect(BookCover.clothFor('Dönüşüm'), BookCover.clothFor('Dönüşüm'));
    await tester.pumpWidget(_wrap(const Row(
      children: [
        BookThumb(title: 'Tutunamayanlar', width: 92, height: 136),
        BookThumb(title: 'Simyacı', width: 36, height: 52),
      ],
    )));
    expect(find.text('Tutunamayanlar', findRichText: true), findsOneWidget);
    // Too small to read: no title on it.
    expect(find.text('Simyacı', findRichText: true), findsNothing);
  });
}
