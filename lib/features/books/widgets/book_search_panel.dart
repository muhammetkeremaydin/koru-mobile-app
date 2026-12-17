import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import '../../../core/theme/koru_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/remote/book_catalog.dart';
import '../book_picker_view_model.dart';

/// Search row, Open Library results and the manual entry fields, shared by
/// screens 08 and 10.
///
/// - [editSelection] true (08): the list stays open and the title, author
///   and page fields show the chosen book so it can be corrected.
/// - false (10): the list folds into the chosen book; the fields appear
///   only for manual entry.
class BookSearchPanel extends StatelessWidget {
  const BookSearchPanel({
    super.key,
    required this.viewModel,
    this.editSelection = true,
    this.onSelect,
  });

  final BookPickerViewModel viewModel;
  final bool editSelection;

  /// Called instead of [BookPickerViewModel.select] when set (screen 10
  /// also loads what is already on the shelf).
  final ValueChanged<BookSearchResult>? onSelect;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final chosen = vm.selected;
    final pickError = vm.pickError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchRow(vm: vm),
        const SizedBox(height: 16),
        if (chosen != null && !editSelection)
          _ResultCard(
            results: [chosen],
            selectedId: chosen.bookId,
            onTap: (_) => vm.clearSelection(),
            trailingHint: 'Değiştir',
          )
        else if (vm.results != null)
          _ResultsView(
            vm: vm,
            onSelect: onSelect ?? vm.select,
          ),
        if (!vm.manual)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: vm.enterManually,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                foregroundColor: c.primary,
              ),
              child: const Text('Bulamadın mı? Elle gir →'),
            ),
          ),
        if (pickError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              pickError,
              style: text.bodyMedium?.copyWith(color: c.danger),
            ),
          ),
        if (vm.manual || (editSelection && chosen != null)) ...[
          const SizedBox(height: 8),
          _BookFields(vm: vm),
        ],
      ],
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.vm});

  final BookPickerViewModel vm;

  void _go(BuildContext context) {
    FocusScope.of(context).unfocus();
    vm.search();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: KoruTextField(
            controller: vm.queryController,
            hint: 'Başlık, yazar ya da ISBN',
            icon: Icons.search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _go(context),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 50,
          child: KoruPrimaryButton(
            label: 'Ara',
            expand: false,
            onPressed: () => _go(context),
          ),
        ),
      ],
    );
  }
}

/// The search as a FutureBuilder: spinner, error, empty or the list.
class _ResultsView extends StatelessWidget {
  const _ResultsView({required this.vm, required this.onSelect});

  final BookPickerViewModel vm;
  final ValueChanged<BookSearchResult> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: c.muted);
    return FutureBuilder<List<BookSearchResult>>(
      future: vm.results,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 12),
                Text('Open Library\'de aranıyor…', style: muted),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is BookCatalogException
              ? error.message
              : 'Arama yapılamadı.';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: text.bodyMedium?.copyWith(color: c.danger)),
                const SizedBox(height: 10),
                KoruOutlinedButton(
                  label: 'Tekrar dene',
                  icon: Icons.refresh,
                  expand: false,
                  onPressed: vm.search,
                ),
              ],
            ),
          );
        }
        final results = snapshot.data ?? const [];
        if (results.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '"${vm.searchedFor}" için sonuç yok. Türkçe baskıların bir '
              'kısmı Open Library\'de eksik; kitabı elle girebilirsin.',
              style: muted,
            ),
          );
        }
        return _ResultCard(
          results: results,
          selectedId: vm.selected?.bookId,
          onTap: onSelect,
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.results,
    required this.selectedId,
    required this.onTap,
    this.trailingHint,
  });

  final List<BookSearchResult> results;
  final String? selectedId;
  final ValueChanged<BookSearchResult> onTap;
  final String? trailingHint;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: selectedId != null && results.length == 1
            ? c.ink
            : c.border),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        child: Column(
          children: [
            for (var i = 0; i < results.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: c.border),
              _ResultTile(
                key: ValueKey('result-${results[i].bookId}'),
                result: results[i],
                selected: results[i].bookId == selectedId,
                onTap: () => onTap(results[i]),
                trailingHint: trailingHint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    super.key,
    required this.result,
    required this.selected,
    required this.onTap,
    this.trailingHint,
  });

  final BookSearchResult result;
  final bool selected;
  final VoidCallback onTap;
  final String? trailingHint;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final hint = trailingHint;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.alt : c.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
            child: Row(
              children: [
                BookThumb(
                  url: result.coverUrl,
                  title: result.title,
                  width: 40,
                  height: 58,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.title,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        result.summary,
                        style: text.bodySmall?.copyWith(color: c.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  if (hint != null)
                    Text(hint,
                        style: text.labelMedium?.copyWith(color: c.primary))
                  else
                    Icon(Icons.check, color: c.primary, semanticLabel: 'Seçili'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookFields extends StatelessWidget {
  const _BookFields({required this.vm});

  final BookPickerViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KoruTextField(
          label: 'Başlık',
          controller: vm.titleController,
          errorText: vm.titleError,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: KoruTextField(
                label: 'Yazar',
                controller: vm.authorController,
                errorText: vm.authorError,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KoruTextField(
                label: 'Sayfa',
                controller: vm.pagesController,
                errorText: vm.pagesError,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
