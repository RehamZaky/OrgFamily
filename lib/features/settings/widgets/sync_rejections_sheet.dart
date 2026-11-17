import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/active_profile_provider.dart';
import '../../../core/permissions/permission_ui.dart';
import '../../../core/permissions/family_permissions.dart';
import '../../../core/theme/app_color_scheme.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_rejections.dart';
import '../../../l10n/app_localizations.dart';
import '../../family/providers/family_providers.dart';
import 'package:uuid/uuid.dart';

/// Changes the family's cloud refused (SyncEngine._recoverRejected): what
/// happened, the values the person entered, and safe ways forward — save a
/// refused task again as their own, or dismiss it. Nothing here writes
/// over the family's version.
Future<void> showSyncRejectionsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _SyncRejectionsSheet(),
  );
}

class _SyncRejectionsSheet extends ConsumerWidget {
  const _SyncRejectionsSheet();

  Future<void> _saveAsTask(BuildContext context, WidgetRef ref, RejectedChange change) async {
    if (!checkPermission(context, ref, FamilyAction.createTask)) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final draft = RejectedTaskDraft.from(change.fields);
    final members = ref.read(familyMembersProvider).valueOrNull ?? [];
    await ref.read(taskRepositoryProvider).addTask(
          id: const Uuid().v4(),
          title: draft.title,
          description: draft.description,
          dueDate: draft.dueDate,
          dueTimeMinutes: draft.dueTimeMinutes,
          priority: draft.priority,
          category: draft.category,
          // Only someone still in the family.
          assigneeId: members.any((m) => m.id == draft.assigneeId) ? draft.assigneeId : null,
          recurrence: draft.recurrence,
          reminderType: draft.reminderType,
          reminderOffsetMinutes: draft.reminderOffsetMinutes,
          reminderAt: draft.reminderAt,
          actingRole: ref.read(activeRoleProvider),
          actingMemberId: ref.read(actingMemberIdProvider),
        );
    await ref.read(syncRejectionsRepositoryProvider).resolve(change.id);
    messenger.showSnackBar(SnackBar(content: Text(l10n.syncRejectedSaved)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final changes = ref.watch(openSyncRejectionsProvider).valueOrNull ?? const [];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(l10n.syncRejectedTitle,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(l10n.syncRejectedIntro, style: TextStyle(color: context.colors.textSecondary)),
            const SizedBox(height: 12),
            if (changes.isEmpty) Text(l10n.syncRejectedNone),
            for (final c in changes)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.label ?? l10n.syncRejectedItem,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        c.row.cloudRestored ? l10n.syncRejectedRestored : l10n.syncRejectedNotAdded,
                        style: TextStyle(color: context.colors.textSecondary, fontSize: 13),
                      ),
                      if ((c.fields['description'] as String?)?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 4),
                        Text(c.fields['description'] as String, style: const TextStyle(fontSize: 13)),
                      ],
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  ref.read(syncRejectionsRepositoryProvider).resolve(c.id),
                              child: Text(l10n.syncRejectedDismiss),
                            ),
                            if (c.canSaveAsTask)
                              FilledButton.tonal(
                                onPressed: () => _saveAsTask(context, ref, c),
                                child: Text(l10n.syncRejectedSaveAsTask),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
