import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/support/presentation/screens/support_tickets_screen.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Displayed when the backend suspends or blocks an account (`403 ACCOUNT_BLOCKED`).
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({
    super.key,
    required this.reason,
    required this.onLogout,
  });

  final String reason;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.blockedScreenTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppDimensions.elderScreenPadding,
            child: Card(
              color: semantics.emergencyContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                side: BorderSide(
                  color: semantics.emergencyBorder,
                  width: AppDimensions.borderEmphasis,
                ),
              ),
              child: Padding(
                padding: AppDimensions.cardContentPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.block_rounded,
                      size: AppDimensions.elderStatusIconSize,
                      color: semantics.emergency,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    Text(
                      l10n.blockedScreenHeading,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: semantics.emergencyTextDark,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    Text(
                      reason.trim().isNotEmpty
                          ? reason.trim()
                          : l10n.blockedScreenDefaultReason,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: semantics.emergencyTextDark,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(
                          double.infinity,
                          AppDimensions.elderMinTouchTarget,
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick().ignore();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SupportTicketsScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: Text(l10n.caregiverOpenSupportButton),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          double.infinity,
                          AppDimensions.elderMinTouchTarget,
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact().ignore();
                        onLogout();
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(l10n.accountLogoutButton),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
