import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../localization/app_localizations.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../extensions/admin_extensions.dart';
import '../notifiers/admin_submissions_notifier.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_shared_widgets.dart';

class SubmissionsSection extends ConsumerWidget {
  const SubmissionsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final notifier = ref.read(adminSubmissionsNotifierProvider.notifier);
    final state = ref.watch(adminSubmissionsNotifierProvider);

    final filtered = state.filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: AppSpacing.medium),
        AdminSectionHeader(
          title: loc.translate('adminRecentSubmissions'),
          subtitle: '${state.submissions.length} ${loc.translate('adminTotal')}',
          trailing: IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: loc.translate('refreshLabel'),
            onPressed: () => notifier.load(),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        _SearchBar(
          onChanged: notifier.setSearch,
          onExport: () => _exportCsv(context, loc, filtered),
          loc: loc,
        ),
        const SizedBox(height: AppSpacing.small),
        if (filtered.isNotEmpty) ...[
          _BulkActionBar(state: state, notifier: notifier, loc: loc),
          const SizedBox(height: AppSpacing.small),
        ],
        if (state.isLoading)
          const AdminLoadingRow()
        else if (filtered.isEmpty)
          AdminEmptyState(
            icon: Icons.inbox_outlined,
            title: loc.translate('adminNoSubmissions'),
            action: () => notifier.load(),
            actionLabel: loc.translate('refreshLabel'),
          )
        else
          _SubmissionList(
            submissions: filtered,
            state: state,
            notifier: notifier,
            loc: loc,
          ),
        if (state.highlightedSubmission != null)
          _SubmissionActionPanel(
            state: state,
            notifier: notifier,
            loc: loc,
            context: context,
          ),
      ],
    );
  }

  Future<void> _exportCsv(
    BuildContext context,
    AppLocalizations loc,
    List items,
  ) async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.translate('adminNothingToExport')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    String escape(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer()
      ..writeln('id,restaurant,city,category,status,phone,email,createdAt,reviewedBy,reviewNote');
    for (final s in items) {
      buf.writeln([
        escape(s.id),
        escape(s.restaurant),
        escape(s.city),
        escape(s.category),
        escape(s.status),
        escape(s.phone),
        escape(s.email),
        escape(s.createdAt.toIso8601String()),
        escape(s.reviewedBy),
        escape(s.reviewNote),
      ].join(','));
    }
    final csv = buf.toString();
    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (isMobile) {
      await Share.share(csv, subject: loc.translate('adminShareCsv'));
    } else {
      await Clipboard.setData(ClipboardData(text: csv));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loc.translate('adminCsvCopied')),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.onChanged,
    required this.onExport,
    required this.loc,
  });

  final ValueChanged<String> onChanged;
  final VoidCallback onExport;
  final AppLocalizations loc;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: onChanged,
            decoration: InputDecoration(
              labelText: loc.translate('adminSubmissionSearch'),
              hintText: loc.translate('adminSubmissionSearchHint'),
              prefixIcon: const Icon(Icons.search, size: 20),
            ),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: onExport,
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: Text(loc.translate('adminCsvExport')),
        ),
      ],
    );
  }
}

class _BulkActionBar extends StatelessWidget {
  const _BulkActionBar({
    required this.state,
    required this.notifier,
    required this.loc,
  });

  final AdminSubmissionsState state;
  final AdminSubmissionsNotifier notifier;
  final AppLocalizations loc;

  @override
  Widget build(BuildContext context) {
    final filtered = state.filtered;
    final allSelected = filtered.isNotEmpty &&
        filtered.every((s) => state.isSelected(s));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => notifier.toggleAllFiltered(),
          icon: Icon(
            allSelected ? Icons.deselect_outlined : Icons.select_all,
            size: 18,
          ),
          label: Text(
            allSelected
                ? loc.translate('adminDeselectAllFiltered')
                : loc.translate('adminSelectAllFiltered'),
          ),
        ),
        if (state.hasSelection) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () async {
                  try {
                    final n = await notifier.approveSelected();
                    if (context.mounted && n > 0) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(loc.translate('adminBulkApprovedCount',
                            args: {'count': '$n'})),
                        backgroundColor: Colors.green,
                      ));
                    }
                  } on AppException catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(e.message),
                        backgroundColor: Colors.red,
                      ));
                    }
                  }
                },
                child: Text(
                    '${loc.translate('adminBulkApprove')} (${state.selectedIds.length})'),
              ),
              OutlinedButton(
                onPressed: () async {
                  try {
                    final n = await notifier.rejectSelected();
                    if (context.mounted && n > 0) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(loc.translate('adminBulkRejectedCount',
                            args: {'count': '$n'})),
                        backgroundColor: Colors.red,
                      ));
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(e.toString()),
                        backgroundColor: Colors.red,
                      ));
                    }
                  }
                },
                child: Text(
                    '${loc.translate('adminBulkReject')} (${state.selectedIds.length})'),
              ),
              TextButton(
                onPressed: notifier.clearSelection,
                child: Text(loc.translate('adminClearSelection')),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SubmissionList extends StatelessWidget {
  const _SubmissionList({
    required this.submissions,
    required this.state,
    required this.notifier,
    required this.loc,
  });

  final List submissions;
  final AdminSubmissionsState state;
  final AdminSubmissionsNotifier notifier;
  final AppLocalizations loc;

  String _statusLabel(AppLocalizations loc, String status) =>
      switch (status.toLowerCase()) {
        'approved' => loc.translate('adminStatusApproved'),
        'rejected'  => loc.translate('adminStatusRejected'),
        _           => loc.translate('adminStatusPending'),
      };

  Color _statusColor(String status) => switch (status.toLowerCase()) {
    'approved' => Colors.greenAccent.shade400,
    'rejected'  => Colors.redAccent.shade200,
    _           => Colors.amber.shade300,
  };

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: submissions.length,
      separatorBuilder: (_, separatorIndex) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = submissions[i];
        final isHighlighted = state.highlightedSubmission == s;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          color: isHighlighted
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          child: ListTile(
            leading: Checkbox(
              value: state.isSelected(s),
              onChanged: (v) => notifier.toggleSelected(s, v ?? false),
            ),
            title: Text(
              s.restaurant,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${s.city} • ${s.category}',
              style: const TextStyle(color: AdminColors.textMuted, fontSize: 12),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  s.phone.isNotEmpty
                      ? s.phone
                      : (s.email.isNotEmpty
                          ? s.email
                          : loc.translate('adminNoContact')),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                StatusBadge(
                  label: _statusLabel(loc, s.status),
                  color: _statusColor(s.status),
                ),
              ],
            ),
            onTap: () => notifier.setHighlighted(s),
          ),
        );
      },
    );
  }
}

class _SubmissionActionPanel extends StatefulWidget {
  const _SubmissionActionPanel({
    required this.state,
    required this.notifier,
    required this.loc,
    required this.context,
  });

  final AdminSubmissionsState state;
  final AdminSubmissionsNotifier notifier;
  final AppLocalizations loc;
  final BuildContext context;

  @override
  State<_SubmissionActionPanel> createState() => _SubmissionActionPanelState();
}

class _SubmissionActionPanelState extends State<_SubmissionActionPanel> {
  bool _isApproving = false;
  bool _isRejecting = false;

  Future<void> _approve() async {
    final s = widget.state.highlightedSubmission;
    if (s == null || s.isApproved) return;
    setState(() => _isApproving = true);
    try {
      await widget.notifier.approve(s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.loc.translate('adminApprovedRestaurantCreated')),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isApproving = false);
    }
  }

  Future<void> _reject() async {
    final s = widget.state.highlightedSubmission;
    if (s == null || s.isRejected) return;
    final note = await _promptRejectionNote();
    if (note == null) return;
    setState(() => _isRejecting = true);
    try {
      await widget.notifier.reject(s, note: note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.loc.translate('adminSubmissionRejected')),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isRejecting = false);
    }
  }

  Future<String?> _promptRejectionNote() async {
    final loc = widget.loc;
    final ctrl = TextEditingController();
    try {
      final result = await showAdaptiveDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(loc.translate('adminRejectSubmissionTitle')),
          content: TextField(
            controller: ctrl,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: loc.translate('adminShortReason'),
              hintText: loc.translate('adminShortReasonHint'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(loc.translate('adminCancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(loc.translate('adminReject')),
            ),
          ],
        ),
      );
      if (result != true) return null;
      return ctrl.text.trim();
    } finally {
      ctrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = widget.loc;
    final s = widget.state.highlightedSubmission!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
      child: AdminPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.translate(
                'adminSelectedSubmission',
                args: {'restaurant': s.restaurant},
              ),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              loc.translate(
                'adminSubmissionStatusLine',
                args: {
                  'status': s.status,
                  'note': s.reviewNote.isEmpty
                      ? ''
                      : loc.translate(
                          'adminSubmissionNoteSuffix',
                          args: {'note': s.reviewNote},
                        ),
                },
              ),
              style: const TextStyle(color: AdminColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                Expanded(
                  child: AdminActionButton(
                    label: loc.translate('adminApprove'),
                    onPressed: s.isApproved ? null : _approve,
                    isLoading: _isApproving,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: OutlinedButton(
                    onPressed: (_isRejecting || s.isRejected) ? null : _reject,
                    child: _isRejecting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(loc.translate('adminReject')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
