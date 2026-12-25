import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/extras/presentation/providers/extras_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Displays in-app emergency, battery, and SOS notifications log with mark-all-read action.
class NotificationsLogScreen extends ConsumerWidget {
  const NotificationsLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final notifAsync = ref.watch(notificationsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsScreenTitle),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              ref.read(notificationsControllerProvider.notifier).markAllRead();
            },
            child: Text(l10n.notificationsMarkAllReadButton),
          ),
        ],
      ),
      body: SafeArea(
        child: notifAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: AppDimensions.caregiverScreenPadding,
              child: Text(err.toString(), style: theme.textTheme.bodyMedium),
            ),
          ),
          data: (state) {
            if (state.items.isEmpty) {
              return Center(
                child: Padding(
                  padding: AppDimensions.caregiverScreenPadding,
                  child: Text(
                    l10n.notificationsEmptyText,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () => ref
                  .read(notificationsControllerProvider.notifier)
                  .refresh(),
              child: ListView.separated(
                padding: AppDimensions.caregiverScreenPadding,
                itemCount: state.items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppDimensions.spaceSm),
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  final isUrgent = item.type.contains('EMERGENCY') ||
                      item.type.contains('SOS');
                  return Card(
                    color: item.isRead
                        ? theme.colorScheme.surfaceContainerLowest
                        : (isUrgent
                            ? semantics.emergencyContainer
                            : semantics.safeContainer),
                    child: ListTile(
                      leading: Icon(
                        isUrgent
                            ? Icons.warning_amber_rounded
                            : Icons.notifications_rounded,
                        color: isUrgent ? semantics.emergency : semantics.safe,
                      ),
                      title: Text(item.message),
                      subtitle: Text(item.createdAt.toLocal().toIso8601String()),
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
}
