import 'package:flutter/material.dart';

import '../../core/theme/koru_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/widgets.dart';

enum _Tab { book, meeting }

enum _Status { reading, finished, abandoned }

/// Shows the theme and the shared widgets in light and dark mode
/// (Profil > Stil rehberi).
class StyleGuidePage extends StatefulWidget {
  const StyleGuidePage({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  State<StyleGuidePage> createState() => _StyleGuidePageState();
}

class _StyleGuidePageState extends State<StyleGuidePage> {
  _Tab _tab = _Tab.book;
  _Status _status = _Status.finished;
  int? _rating = 9;
  bool _favorite = true;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 28, bottom: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: HighlightLabel(title),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        title: Text('Koru', style: text.titleLarge),
        actions: [
          IconButton(
            tooltip: isDark ? 'Açık tema' : 'Koyu tema',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => widget.themeController
                .setMode(isDark ? ThemeMode.light : ThemeMode.dark),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(2),
          child: InkRule(),
        ),
      ),
      body: NotebookPaper(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 20, 20, 40),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Stil rehberi'),
            ),
            const SizedBox(height: 12),
            Text('Kitap kulübünün defteri', style: text.displayMedium),
            const SizedBox(height: 8),
            Text(
              'Başlıklar Bricolage Grotesque, metin Literata. '
              'Mavi bir şey yap demek, sarı buradasın demek.',
              style: text.bodyLarge,
            ),
            section('Renkler'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Swatch('Kağıt', c.paper, c.text),
                _Swatch('Yüzey', c.surface, c.text),
                _Swatch('Birincil', c.primary, c.onPrimary),
                _Swatch('Fosforlu', c.highlight, c.onHighlight),
                _Swatch('Mürekkep', c.ink, c.paper),
                _Swatch('Mercan', c.accentText, c.paper),
              ],
            ),
            section('Butonlar'),
            KoruPrimaryButton(
              label: 'Geliyorum',
              icon: Icons.check,
              onPressed: () {},
            ),
            const SizedBox(height: 12),
            KoruOutlinedButton(
              label: 'Takvime ekle',
              icon: Icons.event_outlined,
              onPressed: () {},
            ),
            const SizedBox(height: 12),
            const KoruPrimaryButton(label: 'Kaydet (pasif)', onPressed: null),
            section('Seçimler'),
            KoruSegmented<_Tab>(
              segments: const [
                KoruSegment(_Tab.book, 'Kitap'),
                KoruSegment(_Tab.meeting, 'Buluşma'),
              ],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 12),
            KoruSegmented<_Status>(
              segments: const [
                KoruSegment(_Status.reading, 'Okuyorum'),
                KoruSegment(_Status.finished, 'Bitirdim'),
                KoruSegment(_Status.abandoned, 'Bıraktım'),
              ],
              selected: _status,
              onChanged: (v) => setState(() => _status = v),
            ),
            const SizedBox(height: 16),
            Text('Kitap puanı (1–10)', style: text.labelMedium?.copyWith(color: c.muted)),
            const SizedBox(height: 8),
            RatingGrid(
              value: _rating,
              onChanged: (v) => setState(() => _rating = v),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                KoruChip(
                  label: 'Favorilerime ekle',
                  icon: _favorite ? Icons.star : Icons.star_border,
                  selected: _favorite,
                  onTap: () => setState(() => _favorite = !_favorite),
                ),
                const KoruChip(label: 'Moda Okurları'),
              ],
            ),
            section('Alanlar'),
            const KoruTextField(
              label: 'E-posta',
              hint: 'efe@ornek.com',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
            ),
            section('Kitap'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BookCover(semanticLabel: 'Kürk Mantolu Madonna kapağı'),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kürk Mantolu Madonna', style: text.titleLarge),
                      const SizedBox(height: 4),
                      Text('Sabahattin Ali · 160 sayfa', style: text.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        '★ 9',
                        style: text.labelLarge?.copyWith(color: c.accentText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const InkRule(),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color, this.onColor);

  final String name;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return Container(
      width: 104,
      height: 56,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: c.border),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      alignment: Alignment.bottomLeft,
      child: Text(
        name,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: onColor),
      ),
    );
  }
}
