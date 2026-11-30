import 'package:flutter/material.dart';

import '../../app/view_model.dart';
import '../../core/widgets/widgets.dart';

/// Spinner while loading, a retry message on error, [builder] when ready.
class LoadStateView extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.viewModel,
    required this.builder,
  });

  final SyncedViewModel viewModel;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    switch (viewModel.state) {
      case LoadState.loading:
        return const NotebookPaper(
          child: Center(child: CircularProgressIndicator()),
        );
      case LoadState.error:
        return ScreenPlaceholder(
          label: 'Hata',
          title: 'Veriler okunamadı',
          description: 'Telefondaki veritabanına ulaşılamadı. '
              'Tekrar denemek ister misin?',
          actions: [
            KoruPrimaryButton(label: 'Tekrar dene', onPressed: viewModel.load),
          ],
        );
      case LoadState.ready:
        return builder(context);
    }
  }
}
