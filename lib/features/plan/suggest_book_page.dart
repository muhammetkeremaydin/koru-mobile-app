import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/remote/book_catalog.dart';
import '../books/book_picker_view_model.dart';
import '../books/widgets/book_search_panel.dart';

/// 08 · Kitap öner, full screen over the tabs. Finds the book on Open
/// Library (or takes it by hand), puts it on the club's plan and returns
/// it to Plan with `context.pop(book)`.
class SuggestBookPage extends StatelessWidget {
  const SuggestBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          BookPickerViewModel(catalog: context.read<BookCatalog>()),
      child: Scaffold(
        appBar: const KoruAppBar(
          title: 'Kitap öner',
          showThemeToggle: false,
          leading: CloseButton(),
        ),
        body: const _SuggestBody(),
      ),
    );
  }
}

class _SuggestBody extends StatelessWidget {
  const _SuggestBody();

  Future<void> _submit(BuildContext context, BookPickerViewModel vm) async {
    final book = vm.buildBook();
    if (book == null) return;
    final session = context.read<SessionController>();
    final uid = session.uid;
    final groupId = session.groupId;
    if (uid == null || groupId == null) return;
    final sync = context.read<DataSync>();
    final added =
        await context.read<LocalStore>().addPlan(uid, groupId, book);
    if (!context.mounted) return;
    if (added) {
      sync.changed();
      context.pop(book);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('«${book.title}» zaten planda.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookPickerViewModel>();
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return NotebookPaper(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              // Already upper case: trUpper would turn the i of a brand name into İ.
              child: HighlightLabel('OPEN LIBRARY'),
            ),
            const SizedBox(height: 10),
            Text(
              'Başlık veya ISBN ile ara; bulamazsan elle gir.',
              style: text.bodyLarge?.copyWith(color: c.muted),
            ),
            const SizedBox(height: 16),
            BookSearchPanel(viewModel: vm),
            const SizedBox(height: 28),
            KoruPrimaryButton(
              label: 'Plana ekle',
              onPressed: () => _submit(context, vm),
            ),
          ],
        ),
      ),
    );
  }
}
