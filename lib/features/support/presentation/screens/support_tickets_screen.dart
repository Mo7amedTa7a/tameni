import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/support/presentation/providers/support_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Full Support Tickets list, creation dialog (with open-ticket guard), and conversation view.
class SupportTicketsScreen extends ConsumerWidget {
  const SupportTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final ticketsAsync = ref.watch(supportControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.supportScreenTitle),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => _showCreateDialog(context, ref, l10n),
            icon: const Icon(Icons.add_comment_rounded),
            label: Text(l10n.supportNewTicketButton),
          ),
        ],
      ),
      body: SafeArea(
        child: ticketsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (tickets) {
            if (tickets.isEmpty) {
              return Center(
                child: Padding(
                  padding: AppDimensions.caregiverScreenPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.support_agent_rounded,
                        size: AppDimensions.elderStatusIconSize,
                        color: semantics.safe,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      Text(
                        l10n.supportEmptyText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      ElevatedButton.icon(
                        onPressed: () => _showCreateDialog(context, ref, l10n),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.supportNewTicketButton),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(supportControllerProvider.notifier).refresh(),
              child: ListView.separated(
                padding: AppDimensions.caregiverScreenPadding,
                itemCount: tickets.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppDimensions.spaceSm),
                itemBuilder: (context, index) {
                  final ticket = tickets[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.confirmation_number_outlined,
                        color: ticket.status == 'resolved' ||
                                ticket.status == 'closed'
                            ? semantics.safe
                            : semantics.warning,
                      ),
                      title: Text(ticket.subject),
                      subtitle: Text(
                        '${_statusLabel(ticket.status, l10n)} • ${ticket.messages.length}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                _SupportTicketThreadScreen(ticket: ticket),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  String _statusLabel(String status, AppLocalizations l10n) {
    switch (status) {
      case 'in_progress':
        return l10n.supportStatusInProgress;
      case 'resolved':
        return l10n.supportStatusResolved;
      case 'closed':
        return l10n.supportStatusClosed;
      default:
        return l10n.supportStatusNew;
    }
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final subjectCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    var selectedType = 'alarm_issue';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.supportNewTicketButton),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  items: <DropdownMenuItem<String>>[
                    DropdownMenuItem(
                      value: 'alarm_issue',
                      child: Text(l10n.supportTypeAlarm),
                    ),
                    DropdownMenuItem(
                      value: 'sos_issue',
                      child: Text(l10n.supportTypeSos),
                    ),
                    DropdownMenuItem(
                      value: 'pairing_issue',
                      child: Text(l10n.supportTypePairing),
                    ),
                    DropdownMenuItem(
                      value: 'account_privacy',
                      child: Text(l10n.supportTypeAccount),
                    ),
                    DropdownMenuItem(
                      value: 'suggestion',
                      child: Text(l10n.supportTypeSuggestion),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                TextField(
                  controller: subjectCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.supportSubjectLabel,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.supportMessageLabel,
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.caregiverCancelButton),
            ),
            ElevatedButton(
              onPressed: () async {
                final code = await ref
                    .read(supportControllerProvider.notifier)
                    .createTicket(
                      typeCode: selectedType,
                      subject: subjectCtrl.text.trim(),
                      message: msgCtrl.text.trim(),
                    );
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!context.mounted) return;
                final msg = code == 201
                    ? l10n.supportCreatedSuccessMsg
                    : (code == 409
                        ? l10n.supportPendingOpenTicketError
                        : l10n.supportSubmitFailedMsg);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
              },
              child: Text(l10n.supportSendButton),
            ),
          ],
        ),
      ),
    );

    subjectCtrl.dispose();
    msgCtrl.dispose();
  }
}

class _SupportTicketThreadScreen extends ConsumerStatefulWidget {
  const _SupportTicketThreadScreen({required this.ticket});

  final SupportTicketItem ticket;

  @override
  ConsumerState<_SupportTicketThreadScreen> createState() =>
      _SupportTicketThreadScreenState();
}

class _SupportTicketThreadScreenState
    extends ConsumerState<_SupportTicketThreadScreen> {
  final _replyCtrl = TextEditingController();

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final tickets = ref.watch(supportControllerProvider).valueOrNull;
    final current = tickets
            ?.where((t) => t.ticketId == widget.ticket.ticketId)
            .firstOrNull ??
        widget.ticket;

    return Scaffold(
      appBar: AppBar(title: Text(current.subject)),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView.separated(
                padding: AppDimensions.caregiverScreenPadding,
                itemCount: current.messages.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppDimensions.spaceSm),
                itemBuilder: (context, index) {
                  final msg = current.messages[index];
                  final isSupport = msg.senderRole == 'support';
                  return Card(
                    color: isSupport
                        ? semantics.safeContainer
                        : theme.colorScheme.surfaceContainerLowest,
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(msg.body, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: AppDimensions.spaceXs),
                          Text(
                            msg.createdAt.toLocal().toIso8601String(),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (current.status != 'closed')
              Padding(
                padding: AppDimensions.caregiverScreenPadding,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _replyCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.supportReplyHint,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSm),
                    ElevatedButton(
                      onPressed: () async {
                        final text = _replyCtrl.text.trim();
                        if (text.isEmpty) return;
                        final ok = await ref
                            .read(supportControllerProvider.notifier)
                            .sendReply(
                              ticketId: current.ticketId,
                              message: text,
                            );
                        if (ok) _replyCtrl.clear();
                      },
                      child: Text(l10n.supportSendButton),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
