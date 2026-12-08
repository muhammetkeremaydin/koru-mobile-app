import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../../data/remote/book_catalog.dart';
import '../books/book_picker_view_model.dart';
import '../books/widgets/book_search_panel.dart';
import 'add_book_view_model.dart';

/// 10 · Okuduğum kitabı ekle, full screen over the tabs. Returns the saved
/// book to Profil with `context.pop(book)`; the shelf itself is drawn in
/// step 5.
class AddBookPage extends StatelessWidget {
  const AddBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<SessionController>().uid;
    return Scaffold(
      appBar: const KoruAppBar(
        title: 'Okuduğum kitabı ekle',
        showThemeToggle: false,
        leading: CloseButton(),
      ),
      body: uid == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              key: ValueKey(uid),
              create: (context) => AddBookViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                catalog: context.read<BookCatalog>(),
                uid: uid,
              ),
              child: const _AddBookBody(),
            ),
    );
  }
}

class _AddBookBody extends StatelessWidget {
  const _AddBookBody();

  Future<void> _save(BuildContext context, AddBookViewModel vm) async {
    final book = await vm.save();
    if (book != null && context.mounted) context.pop(book);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddBookViewModel>();
    return ChangeNotifierProvider<BookPickerViewModel>.value(
      value: vm.picker,
      child: Consumer<BookPickerViewModel>(
        builder: (context, picker, _) => _form(context, vm, picker),
      ),
    );
  }

  Widget _form(
    BuildContext context,
    AddBookViewModel vm,
    BookPickerViewModel picker,
  ) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final finished = vm.status == ReadingStatus.finished;
    Widget label(String s) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(s, style: text.labelMedium?.copyWith(color: c.muted)),
        );
    return NotebookPaper(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Kulüp dışı okuma'),
            ),
            const SizedBox(height: 10),
            Text(
              'Kulüpte okumadığın bir kitabı da puanla.',
              style: text.bodyLarge?.copyWith(color: c.muted),
            ),
            const SizedBox(height: 16),
            BookSearchPanel(
              viewModel: picker,
              editSelection: false,
              onSelect: vm.choose,
            ),
            if (vm.alreadyOnShelf) ...[
              const SizedBox(height: 4),
              Text(
                'Bu kitap zaten rafında; kaydedince güncellenir.',
                style: text.bodySmall?.copyWith(color: c.muted),
              ),
            ],
            const SizedBox(height: 20),
            label('Okuma durumu'),
            KoruSegmented<ReadingStatus>(
              segments: const [
                KoruSegment(ReadingStatus.reading, 'Okuyorum'),
                KoruSegment(ReadingStatus.finished, 'Bitirdim'),
                KoruSegment(ReadingStatus.abandoned, 'Bıraktım'),
              ],
              selected: vm.status,
              onChanged: vm.setStatus,
            ),
            if (vm.status == ReadingStatus.reading) ...[
              const SizedBox(height: 16),
              KoruTextField(
                label: 'Kaçıncı sayfadasın? (isteğe bağlı)',
                controller: vm.currentPageController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ],
            const SizedBox(height: 20),
            label(finished
                ? 'Kitap puanı (1–10)'
                : 'Kitap puanı (1–10, isteğe bağlı)'),
            RatingGrid(value: vm.rating, onChanged: vm.setRating),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (finished) ...[
                  Expanded(
                    child: MonthPickerField(
                      label: 'Bitirdiğin tarih',
                      value: vm.finishedMonth,
                      last: vm.lastMonth,
                      onChanged: vm.setFinishedMonth,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KoruChip(
                    label: 'Favorilerime ekle',
                    icon: vm.favorite ? Icons.star : Icons.star_border,
                    selected: vm.favorite,
                    onTap: vm.toggleFavorite,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            KoruTextField(
              label: 'Yorum (isteğe bağlı)',
              controller: vm.commentController,
              hint: 'Kısaca ne düşündün?',
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            if (vm.problems.isNotEmpty) ...[
              const SizedBox(height: 16),
              for (final p in vm.problems)
                Text(p, style: text.bodyMedium?.copyWith(color: c.danger)),
            ],
            const SizedBox(height: 28),
            KoruPrimaryButton(
              label: vm.alreadyOnShelf ? 'Rafımda güncelle' : 'Okuduklarıma ekle',
              onPressed: vm.saving ? null : () => _save(context, vm),
            ),
          ],
        ),
      ),
    );
  }
}
