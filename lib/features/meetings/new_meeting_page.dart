import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/format/dates.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../../data/remote/book_catalog.dart';
import '../books/widgets/book_search_panel.dart';
import '../common/load_state_view.dart';
import 'new_meeting_view_model.dart';

/// Opens "Yeni buluşma" and, when a meeting was created, shows it.
Future<void> openNewMeeting(BuildContext context, {String? planId}) async {
  final id = await context.push<String>(Routes.newMeeting(planId: planId));
  if (id == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Buluşma oluşturuldu.')),
  );
  context.go(Routes.meeting(id));
}

/// Yeni buluşma, full screen over the tabs, for owners and admins.
/// Returns the new meeting's id with `context.pop(id)`.
class NewMeetingPage extends StatelessWidget {
  const NewMeetingPage({super.key, this.planId});

  /// Suggested book to start with (from the Plan screen).
  final String? planId;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final uid = session.uid;
    final groupId = session.groupId;
    return Scaffold(
      appBar: const KoruAppBar(
        title: 'Yeni buluşma',
        showThemeToggle: false,
        leading: CloseButton(),
      ),
      body: uid == null || groupId == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              key: ValueKey('$uid/$groupId'),
              create: (context) => NewMeetingViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                catalog: context.read<BookCatalog>(),
                uid: uid,
                groupId: groupId,
                planId: planId,
              )..load(),
              child: const _NewMeetingBody(),
            ),
    );
  }
}

class _NewMeetingBody extends StatelessWidget {
  const _NewMeetingBody();

  Future<void> _pickDay(BuildContext context, NewMeetingViewModel vm) async {
    final today = vm.today;
    final day = await showDatePicker(
      context: context,
      initialDate: vm.day ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (day != null && context.mounted) vm.setDay(day);
  }

  Future<void> _pickTime(BuildContext context, NewMeetingViewModel vm) async {
    final time = await showTimePicker(
      context: context,
      initialTime: vm.time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null && context.mounted) vm.setTime(time);
  }

  Future<void> _save(BuildContext context, NewMeetingViewModel vm) async {
    final id = await vm.save();
    if (id == null || !context.mounted) return;
    // Opened from a link there is nothing to go back to.
    context.canPop() ? context.pop(id) : context.go(Routes.meeting(id));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NewMeetingViewModel>();
    return LoadStateView(
      viewModel: vm,
      builder: (context) => vm.canManage
          ? _form(context, vm)
          : const ScreenPlaceholder(
              label: 'Yeni buluşma',
              title: 'Bunu yöneticiler yapabilir',
              description: 'Buluşmayı grubun kurucusu ya da bir yönetici '
                  'oluşturur. Sen Plan sekmesinden kitap önerebilirsin.',
            ),
    );
  }

  Widget _form(BuildContext context, NewMeetingViewModel vm) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final day = vm.day;
    final time = vm.time;
    return NotebookPaper(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('1 · Kitap'),
            ),
            const SizedBox(height: 12),
            if (vm.plans.isNotEmpty) ...[
              KoruSegmented<bool>(
                segments: const [
                  KoruSegment(false, 'Plandan seç'),
                  KoruSegment(true, 'Başka kitap'),
                ],
                selected: vm.searching,
                onChanged: vm.setSearching,
              ),
              const SizedBox(height: 12),
            ],
            if (vm.searching)
              ListenableBuilder(
                listenable: vm.picker,
                builder: (context, _) => BookSearchPanel(
                  viewModel: vm.picker,
                  editSelection: false,
                ),
              )
            else
              for (final item in vm.plans)
                _PlanOption(
                  item: item,
                  selected: item.id == vm.plan?.id,
                  onTap: () => vm.choosePlan(item),
                ),
            const SizedBox(height: 24),
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('2 · Zaman ve yer'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _PickField(
                    label: 'Gün',
                    value: day == null
                        ? 'Gün seç'
                        : '${day.day} ${formatShortMonth(day)} '
                            '${kWeekdays[day.weekday - 1]}',
                    icon: Icons.event_outlined,
                    onTap: () => _pickDay(context, vm),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: _PickField(
                    label: 'Saat',
                    value: formatTime(
                      DateTime(2000, 1, 1, time.hour, time.minute),
                    ),
                    icon: Icons.schedule,
                    onTap: () => _pickTime(context, vm),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            KoruTextField(
              label: 'Yer',
              hint: 'Moda Sahili, çay bahçesi',
              icon: Icons.place_outlined,
              controller: vm.locationController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            KoruTextField(
              label: 'Hangi bölümler? (isteğe bağlı)',
              hint: '1-4. bölüm',
              icon: Icons.bookmark_outline,
              controller: vm.chaptersController,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 20),
            for (final p in vm.problems)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  p,
                  style: text.bodyMedium?.copyWith(color: c.danger),
                ),
              ),
            KoruPrimaryButton(
              label: 'Buluşmayı oluştur',
              onPressed: vm.saving ? null : () => _save(context, vm),
            ),
          ],
        ),
      ),
    );
  }
}

/// A suggested book as a radio row.
class _PlanOption extends StatelessWidget {
  const _PlanOption({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final PlanItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? c.surface : Colors.transparent,
        shape: Border(bottom: BorderSide(color: c.border)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? c.primary : c.muted,
                ),
                const SizedBox(width: 12),
                BookThumb(
                  url: item.book.coverUrl,
                  title: item.book.title,
                  width: 30,
                  height: 44,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.book.title,
                        style: text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(item.book.author, style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text('${item.votes} oy', style: text.labelMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Looks like a text field, opens a picker.
class _PickField extends StatelessWidget {
  const _PickField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelMedium?.copyWith(color: c.muted)),
          const SizedBox(height: 6),
          Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              side: BorderSide(color: c.ink, width: 1.2),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: c.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        value,
                        style: text.bodyLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
