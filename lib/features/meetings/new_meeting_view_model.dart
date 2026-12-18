import 'package:flutter/material.dart';

import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../../data/remote/book_catalog.dart';
import '../books/book_picker_view_model.dart';

/// Yeni buluşma: an owner or admin picks a book (from the plan or by
/// searching), a day, a time and a place. The book leaves the plan and the
/// person who creates the meeting is coming to it.
class NewMeetingViewModel extends SyncedViewModel {
  NewMeetingViewModel({
    required LocalStore store,
    required super.sync,
    required BookCatalog catalog,
    required this.uid,
    required this.groupId,
    String? planId,
    DateTime Function()? clock,
  })  : _store = store,
        _clock = clock ?? DateTime.now,
        _planId = planId,
        picker = BookPickerViewModel(catalog: catalog, clock: clock);

  final LocalStore _store;
  final DateTime Function() _clock;
  final String uid;
  final String groupId;

  /// Search for a book that is not on the plan.
  final BookPickerViewModel picker;
  final locationController = TextEditingController();
  final chaptersController = TextEditingController();

  List<PlanItem> _plans = const [];
  bool _canManage = false;
  String? _planId;
  bool _searching = false;
  DateTime? _day;
  TimeOfDay _time = const TimeOfDay(hour: 19, minute: 0);
  bool _saving = false;
  List<String> _problems = const [];

  List<PlanItem> get plans => _plans;
  bool get canManage => _canManage;
  bool get searching => _searching;
  DateTime? get day => _day;
  TimeOfDay get time => _time;
  bool get saving => _saving;
  List<String> get problems => _problems;

  DateTime get today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  /// The chosen plan row, null while searching or if none is chosen.
  PlanItem? get plan {
    if (_searching) return null;
    for (final p in _plans) {
      if (p.id == _planId) return p;
    }
    return null;
  }

  @override
  Future<void> fetch() async {
    // The page closes after saving; do not redraw the plan without the
    // chosen book on the way out.
    if (_saving) return;
    final plans = await _store.plans(uid, groupId);
    final groups = await _store.groupsOf(uid);
    _plans = plans;
    _canManage = groups.any((m) => m.group.id == groupId && m.canManage);
    if (plans.isEmpty) _searching = true;
  }

  void choosePlan(PlanItem item) {
    _planId = item.id;
    _searching = false;
    notifyIfAlive();
  }

  void setSearching(bool value) {
    _searching = value;
    notifyIfAlive();
  }

  void setDay(DateTime value) {
    _day = DateTime(value.year, value.month, value.day);
    notifyIfAlive();
  }

  void setTime(TimeOfDay value) {
    _time = value;
    notifyIfAlive();
  }

  /// Creates the meeting. Returns its id, or null (see [problems]).
  Future<String?> save() async {
    if (_saving || !_canManage) return null;
    final chosen = plan;
    final book = _searching ? picker.buildBook() : chosen?.book;
    final day = _day;
    final now = _clock();
    final date = day == null
        ? null
        : DateTime(day.year, day.month, day.day, _time.hour, _time.minute);
    final location = locationController.text.trim();
    final chapters = chaptersController.text.trim();
    _problems = [
      if (!_searching && book == null) 'Bir kitap seç.',
      if (date == null)
        'Buluşma gününü seç.'
      else if (!date.isAfter(now))
        'Buluşma zamanı geçmişte kalmış.',
      if (location.isEmpty) 'Nerede buluşacağınızı yaz.',
    ];
    if (_problems.isNotEmpty || book == null || date == null) {
      notifyIfAlive();
      return null;
    }
    _saving = true;
    notifyIfAlive();
    try {
      final id = 'm-${now.microsecondsSinceEpoch}';
      await _store.createMeeting(
        uid,
        Meeting(
          id: id,
          groupId: groupId,
          bookId: book.id,
          date: date,
          location: location,
          chapterRange: chapters.isEmpty ? null : chapters,
        ),
        book,
      );
      sync.changed();
      return id;
    } catch (_) {
      _problems = const ['Kaydedilemedi. Tekrar dener misin?'];
      return null;
    } finally {
      _saving = false;
      notifyIfAlive();
    }
  }

  @override
  void dispose() {
    picker.dispose();
    locationController.dispose();
    chaptersController.dispose();
    super.dispose();
  }
}
