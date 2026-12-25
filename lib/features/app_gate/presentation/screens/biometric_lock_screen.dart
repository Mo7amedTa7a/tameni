import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Biometric challenge protecting Caregiver Mode schedules and emergency contacts.
class BiometricLockScreen extends StatefulWidget {
  const BiometricLockScreen({
    super.key,
    required this.onAuthenticate,
    required this.onReturnToElderMode,
  });

  final Future<bool> Function(String localizedReason) onAuthenticate;
  final VoidCallback onReturnToElderMode;

  @override
  State<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends State<BiometricLockScreen> {
  bool _isAuthenticating = false;
  bool _failedLastAttempt = false;

  Future<void> _triggerUnlock(AppLocalizations l10n) async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _failedLastAttempt = false;
    });
    HapticFeedback.heavyImpact();

    final unlocked = await widget.onAuthenticate(l10n.appGateBiometricReason);
    if (!mounted) return;
    setState(() {
      _isAuthenticating = false;
      _failedLastAttempt = !unlocked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppDimensions.caregiverScreenPadding,
            child: Card(
              child: Padding(
                padding: AppDimensions.cardContentPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.fingerprint_rounded,
                      size: AppDimensions.elderWakeHeroIconSize,
                      color: semantics.safe,
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                    Text(
                      l10n.appGateBiometricTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    Text(
                      l10n.appGateBiometricBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (_failedLastAttempt) ...<Widget>[
                      const SizedBox(height: AppDimensions.spaceMd),
                      Text(
                        l10n.appGateBiometricFailedMsg,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantics.emergency,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDimensions.spaceLg),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimensions.caregiverMinTouchTarget,
                      ),
                      child: ElevatedButton.icon(
                        key: const Key('app_gate_biometric_unlock_button'),
                        onPressed:
                            _isAuthenticating ? null : () => _triggerUnlock(l10n),
                        icon: const Icon(Icons.verified_user_rounded),
                        label: Text(l10n.appGateBiometricUnlockButton),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.minInteractiveSpacing),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimensions.caregiverMinTouchTarget,
                      ),
                      child: OutlinedButton.icon(
                        key: const Key('app_gate_biometric_return_elder_button'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.onReturnToElderMode();
                        },
                        icon: const Icon(Icons.elderly_rounded),
                        label: Text(l10n.modeSwitchToElder),
                      ),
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
