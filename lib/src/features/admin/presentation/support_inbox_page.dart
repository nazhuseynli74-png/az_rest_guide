import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/support_ticket.dart';
import '../../../theme/app_design_system.dart';

class SupportInboxPage extends ConsumerWidget {
  const SupportInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final roleAsync = ref.watch(currentUserRoleProvider);
    final ticketsAsync = ref.watch(supportInboxProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(title: const Text('Support Inbox')),
      body: roleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Role melumatini yuklemek olmadi.'),
        ),
        data: (role) {
          if (role != AppUserRole.admin && role != AppUserRole.owner) {
            return const _InboxStateCard(
              icon: Icons.lock_outline,
              title: 'Bu bolme yalniz owner ve admin ucundur.',
              subtitle:
                  'Support ticketleri yalniz selahiyyetli hesablar gore biler.',
            );
          }
          return ticketsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _InboxStateCard(
              icon: Icons.error_outline,
              title: loc.translate('supportInboxLoadFailed'),
              subtitle: 'Baglantini ve Firestore icazelerini yeniden yoxlayin.',
            ),
            data: (tickets) {
              final roleLabel =
                  role == AppUserRole.admin ? 'Admin view' : 'Owner view';
              if (tickets.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InboxSummaryCard(count: 0, roleLabel: roleLabel),
                      const SizedBox(height: 12),
                      const Expanded(
                        child: _InboxStateCard(
                          icon: Icons.inbox_outlined,
                          title: 'Aktiv support ticket yoxdur.',
                          subtitle: 'Yeni sorgular gelende burada gorunecek.',
                        ),
                      ),
                    ],
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: tickets.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _InboxSummaryCard(
                      count: tickets.length,
                      roleLabel: roleLabel,
                    );
                  }
                  final ticket = tickets[index - 1];
                  return _InboxCard(ticket: ticket);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final isIssue = ticket.type == 'issue';
    final conversationCount = ticket.conversation.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isIssue ? Icons.report_problem_outlined : Icons.support_agent_outlined,
                color: isIssue ? Colors.orangeAccent : AppDesignSystem.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ticket.orderTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  ticket.status,
                  style: const TextStyle(
                    color: AppDesignSystem.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            ticket.message,
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
          if (conversationCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Mesaj sayi: $conversationCount',
              style: const TextStyle(
                color: AppDesignSystem.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Restaurant: ${ticket.restaurantId.isEmpty ? '-' : ticket.restaurantId}',
            style: const TextStyle(color: AppDesignSystem.primary),
          ),
          const SizedBox(height: 4),
          Text(
            (ticket.lastUpdatedAt ?? ticket.createdAt)
                .toLocal()
                .toString()
                .split('.')
                .first,
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
        ],
      ),
    );
  }
}

class _InboxSummaryCard extends StatelessWidget {
  const _InboxSummaryCard({
    required this.count,
    required this.roleLabel,
  });

  final int count;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.support_agent_outlined,
              color: AppDesignSystem.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: const TextStyle(
                    color: AppDesignSystem.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count support ticket',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InboxStateCard extends StatelessWidget {
  const _InboxStateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppDesignSystem.borderSoft),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 34, color: AppDesignSystem.primary),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppDesignSystem.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
