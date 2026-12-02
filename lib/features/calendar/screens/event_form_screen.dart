import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/permissions/active_profile_provider.dart';
import '../../../core/permissions/family_permissions.dart';
import '../../../core/permissions/permission_ui.dart';
import '../../../core/theme/app_color_scheme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/enum_display.dart';
import '../../../core/utils/event_attachment_store.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/option_picker_sheet.dart';
import '../../../data/local/database.dart';
import '../../../data/local/tables/events_table.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../family/providers/family_providers.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({
    super.key,
    this.initialDate,
    this.existing,
    this.initialMemberId,
    this.initialTitle,
    this.initialStartAt,
    this.initialCategory,
  });

  final DateTime? initialDate;

  /// Pre-fill for a new event (from Smart add's "Edit details").
  final String? initialTitle;
  final DateTime? initialStartAt;
  final EventCategory? initialCategory;
  final Event? existing;
  final String? initialMemberId;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  late final _titleController =
      TextEditingController(text: widget.existing?.title ?? widget.initialTitle);
  late final _locationController =
      TextEditingController(text: widget.existing?.location);
  late final _descController =
      TextEditingController(text: widget.existing?.description);
  late DateTime _startAt;
  late EventCategory _category;
  Set<String> _memberIds = {};
  int? _colorValue;
  String? _attachmentPath;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _startAt = e.startAt;
      _category = e.category;
      _colorValue = e.colorValue;
      _attachmentPath = e.attachmentPath;
      // The member list lives in a separate join table now (an event can
      // have more than one person), so — unlike every other field, which
      // comes straight off the passed-in Event — this needs an async
      // fetch. A one-time read is enough: nothing else in this app edits
      // an event's members while this form is open.
      ref.read(eventRepositoryProvider).watchMembersForEvent(e.id).first.then((ids) {
        if (mounted) setState(() => _memberIds = ids.toSet());
      });
    } else {
      final base = widget.initialDate ?? DateTime.now();
      _startAt = widget.initialStartAt ?? DateTime(base.year, base.month, base.day, 9, 0);
      _category = widget.initialCategory ?? EventCategory.other;
      if (widget.initialMemberId != null) _memberIds = {widget.initialMemberId!};
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// Bottom sheets (unlike Material dialogs) can restore focus to whatever
  /// text field was focused before they opened once they close, popping the
  /// keyboard back up even though we unfocused before opening — so we
  /// unfocus both before AND after, using the app-wide primary focus rather
  /// than just this scope's, which is the only combination that reliably
  /// keeps the keyboard down across all of showDatePicker/showTimePicker/
  /// showModalBottomSheet.
  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickDateTime() async {
    _unfocus();
    final date = await showDatePicker(
      context: context,
      initialDate: _startAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    _unfocus();
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startAt),
    );
    _unfocus();
    if (time == null) return;
    setState(() {
      _startAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _pickCategory() async {
    _unfocus();
    final l10n = AppLocalizations.of(context)!;
    final category = await showOptionPickerSheet<EventCategory>(
      context: context,
      title: l10n.labelCategory,
      options: EventCategory.values,
      labelBuilder: (c) => c.label(l10n),
      iconBuilder: (c) => c.icon,
      selected: _category,
    );
    _unfocus();
    if (category != null) setState(() => _category = category);
  }

  Future<void> _pickColor() async {
    _unfocus();
    final l10n = AppLocalizations.of(context)!;
    final result = await showModalBottomSheet<int?>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.labelColor,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(sheetContext).pop(-1),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: _category.color.withValues(alpha: 0.15),
                      child: _colorValue == null
                          ? Icon(Icons.check, color: _category.color, size: 18)
                          : null,
                    ),
                  ),
                  for (final c in AppColors.eventPalette)
                    GestureDetector(
                      onTap: () => Navigator.of(sheetContext).pop(c.toARGB32()),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: c,
                        child: _colorValue == c.toARGB32()
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(l10n.eventFormColorDefaultHint,
                  style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
            ],
          ),
        ),
      ),
    );
    _unfocus();
    if (result != null) setState(() => _colorValue = result == -1 ? null : result);
  }

  Future<void> _pickAttachment() async {
    _unfocus();
    final path = await pickAndSaveEventAttachment(context);
    if (path != null) setState(() => _attachmentPath = path);
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    if (!checkPermission(context, ref, FamilyAction.manageCalendar)) return;
    if (widget.existing != null && !checkEventChange(context, ref, widget.existing!)) return;
    final location =
        _locationController.text.trim().isEmpty ? null : _locationController.text.trim();
    final description =
        _descController.text.trim().isEmpty ? null : _descController.text.trim();
    final actingRole = ref.read(activeRoleProvider);
    final repo = ref.read(eventRepositoryProvider);
    final memberIds = _memberIds.toList();
    if (widget.existing == null) {
      await repo.addEvent(
        id: const Uuid().v4(),
        title: title,
        description: description,
        startAt: _startAt,
        location: location,
        category: _category,
        memberIds: memberIds,
        colorValue: _colorValue,
        attachmentPath: _attachmentPath,
        actingRole: actingRole,
      );
    } else {
      await repo.updateEvent(
        widget.existing!.copyWith(
          title: title,
          description: Value(description),
          startAt: _startAt,
          location: Value(location),
          category: _category,
          colorValue: Value(_colorValue),
          attachmentPath: Value(_attachmentPath),
        ),
        memberIds: memberIds,
        actingRole: actingRole,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.eventFormDeleteTitle),
        content: Text(l10n.eventFormDeleteBody(widget.existing!.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.priorityHigh),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!checkPermission(context, ref, FamilyAction.manageCalendar)) return;
    if (!checkEventChange(context, ref, widget.existing!)) return;
    await ref.read(eventRepositoryProvider).deleteEvent(
          widget.existing!.id,
          actingRole: ref.read(activeRoleProvider),
        );
    if (mounted) Navigator.of(context).pop();
  }

  static const _fieldRadius = 14.0;

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: context.colors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_fieldRadius),
        borderSide: BorderSide(color: context.colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_fieldRadius),
        borderSide: BorderSide(color: context.colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_fieldRadius),
        borderSide: BorderSide(color: context.colors.accent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? l10n.eventFormEditTitle : l10n.eventFormNewTitle,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        titleSpacing: 0,
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
              tooltip: l10n.delete,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.event_outlined, color: context.colors.accent),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          // Anyone can open and read an event; only its creator or the
          // Owner can change or delete it.
          if (isEditing && !eventChangeAllowed(ref, widget.existing!)) ...[
            Row(
              key: const Key('eventLockedNote'),
              children: [
                Icon(Icons.lock_outline, size: 18, color: context.colors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l10n.eventChangeNotAllowed,
                      style: TextStyle(color: context.colors.textSecondary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text(
            isEditing ? l10n.eventFormSubtitleEdit : l10n.eventFormSubtitleNew,
            style: TextStyle(color: context.colors.textSecondary),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FieldRow(
                  icon: Icons.title_rounded,
                  label: l10n.labelTitle,
                  field: TextField(
                    controller: _titleController,
                    decoration: _fieldDecoration(l10n.eventFormTitleHint),
                    textCapitalization: TextCapitalization.sentences,
                    autofocus: !isEditing,
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.location_on_outlined,
                  label: l10n.eventFormLocationLabel,
                  field: TextField(
                    controller: _locationController,
                    decoration: _fieldDecoration(l10n.eventFormLocationHint),
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.calendar_today_outlined,
                  label: l10n.labelDateTime,
                  field: InkWell(
                    onTap: _pickDateTime,
                    borderRadius: BorderRadius.circular(_fieldRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.colors.border),
                        borderRadius: BorderRadius.circular(_fieldRadius),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 16, color: context.colors.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_startAt.month}/${_startAt.day}/${_startAt.year}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Container(
                              width: 1, height: 20, color: context.colors.border),
                          const SizedBox(width: 12),
                          Icon(Icons.access_time_rounded,
                              size: 16, color: context.colors.accent),
                          const SizedBox(width: 8),
                          Text(TimeOfDay.fromDateTime(_startAt).format(context),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.sell_outlined,
                  label: l10n.labelCategory,
                  field: InkWell(
                    onTap: _pickCategory,
                    borderRadius: BorderRadius.circular(_fieldRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.colors.border),
                        borderRadius: BorderRadius.circular(_fieldRadius),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: _category.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_category.label(l10n))),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.palette_outlined,
                  label: l10n.labelColor,
                  field: InkWell(
                    onTap: _pickColor,
                    borderRadius: BorderRadius.circular(_fieldRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.colors.border),
                        borderRadius: BorderRadius.circular(_fieldRadius),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: _colorValue != null ? Color(_colorValue!) : _category.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_colorValue != null
                                ? l10n.labelColor
                                : l10n.eventFormColorDefaultHint),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.attach_file_rounded,
                  label: l10n.eventFormAttachmentLabel,
                  field: _attachmentPath == null
                      ? OutlinedButton.icon(
                          onPressed: _pickAttachment,
                          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                          label: Text(l10n.eventFormAddAttachment),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: context.colors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(_fieldRadius),
                            ),
                          ),
                        )
                      : Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(_fieldRadius),
                              child: Image.file(
                                File(_attachmentPath!),
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: InkWell(
                                onTap: () => setState(() => _attachmentPath = null),
                                customBorder: const CircleBorder(),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.notes_rounded,
                  label: l10n.labelNotes,
                  field: TextField(
                    controller: _descController,
                    decoration: _fieldDecoration(l10n.eventFormDescriptionHint),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
                    minLines: 1,
                  ),
                ),
                const SizedBox(height: 20),
                _FieldRow(
                  icon: Icons.people_alt_outlined,
                  label: l10n.labelWho,
                  field: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _memberIds = {}),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: _memberIds.isEmpty
                                  ? context.colors.accent.withValues(alpha: 0.15)
                                  : context.colors.surfaceElevated,
                              child: const Icon(Icons.people_outline, size: 18),
                            ),
                          ),
                          ...members.map((m) {
                            final selected = _memberIds.contains(m.id);
                            return GestureDetector(
                              onTap: () => setState(() {
                                if (selected) {
                                  _memberIds = {..._memberIds}..remove(m.id);
                                } else {
                                  _memberIds = {..._memberIds, m.id};
                                }
                              }),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: selected
                                      ? Border.all(color: context.colors.accent, width: 2)
                                      : null,
                                ),
                                padding: const EdgeInsets.all(2),
                                child: MemberAvatar(member: m, radius: 18),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.eventFormWhoHint,
                        style: TextStyle(
                            fontSize: 12, color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.event_available_outlined),
            label: Text(isEditing ? l10n.eventFormSaveChangesButton : l10n.eventFormSaveButton),
          ),
        ],
      ),
    );
  }
}

/// Icon-in-rounded-square + label-above-field row, matching the "New Event"
/// design's layout (distinct from [PickerRow], which is icon-in-circle with
/// an inline label/value/chevron — this one stacks an editable field below
/// the label instead).
class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.icon, required this.label, required this.field});

  final IconData icon;
  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.colors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: context.colors.accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              field,
            ],
          ),
        ),
      ],
    );
  }
}
