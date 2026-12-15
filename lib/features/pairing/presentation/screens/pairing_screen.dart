import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/features/pairing/presentation/widgets/qr_code_box.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Cryptographic 10-minute OTP/QR pairing screen & Elder/Caregiver mode switcher.
class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key});

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final pairingAsync = ref.watch(pairingControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.pairingScreenTitle),
        leadingWidth: AppDimensions.elderMinTouchTarget,
      ),
      body: SafeArea(
        child: pairingAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: AppDimensions.caregiverScreenPadding,
              child: Text(error.toString(), style: theme.textTheme.bodyMedium),
            ),
          ),
          data: (state) {
            final controller = ref.read(pairingControllerProvider.notifier);
            final activeToken = state.activeToken;
            final session = state.pairedSession;

            return SingleChildScrollView(
              padding: AppDimensions.caregiverScreenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (session != null && session.isVerified) ...<Widget>[
                    Card(
                      color: semantics.safeContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMd),
                        side: BorderSide(color: semantics.safeBorder),
                      ),
                      child: Padding(
                        padding: AppDimensions.caregiverCardPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.verified_user_rounded,
                                  color: semantics.safe,
                                ),
                                const SizedBox(width: AppDimensions.spaceSm),
                                Expanded(
                                  child: Text(
                                    l10n.pairingActiveSessionBadge(
                                      session.caregiverName,
                                    ),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: semantics.safe,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                            OutlinedButton.icon(
                              onPressed: () async {
                                HapticFeedback.heavyImpact().ignore();
                                await controller.unpair();
                              },
                              icon: const Icon(Icons.link_off_rounded),
                              label: Text(l10n.pairingUnpairButton),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                  ],

                  // Elder OTP/QR Generation Card
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.pairingElderCardTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceXs),
                          Text(
                            l10n.pairingSingleUseNotice,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          if (activeToken != null && !activeToken.isUsed) ...<Widget>[
                            Center(
                              child: QrCodeBox(data: activeToken.qrPayload),
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                            Text(
                              '${l10n.pairingOtpLabel}: ${activeToken.otpCode}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: semantics.safe,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceXs),
                            Text(
                              l10n.pairingExpiresAt(
                                _formatLocalTime(activeToken.expiresAt),
                              ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                          ],
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                AppDimensions.elderMinTouchTarget,
                              ),
                            ),
                            onPressed: () async {
                              HapticFeedback.heavyImpact().ignore();
                              setState(() => _errorMessage = null);
                              await controller.generateNewToken();
                            },
                            icon: const Icon(Icons.qr_code_2_rounded),
                            label: Text(l10n.pairingGenerateCodeButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),

                  // Caregiver Verification Form
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.pairingCaregiverVerifyTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          TextField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: l10n.pairingCaregiverNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          TextField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: AlarmConstants.pairingOtpLength,
                            decoration: InputDecoration(
                              labelText: l10n.pairingOtpInputLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          if (_errorMessage != null) ...<Widget>[
                            const SizedBox(height: AppDimensions.spaceSm),
                            Text(
                              _errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: semantics.emergency,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.spaceMd),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                AppDimensions.elderMinTouchTarget,
                              ),
                            ),
                            onPressed: () => _handleVerifyOtp(l10n),
                            icon: const Icon(Icons.verified_rounded),
                            label: Text(l10n.pairingVerifyButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),

                  // Mode Switch Section
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.modeSwitchSectionTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          if (state.appMode == AppMode.elder)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(
                                  double.infinity,
                                  AppDimensions.elderMinTouchTarget,
                                ),
                              ),
                              onPressed: () async {
                                HapticFeedback.selectionClick().ignore();
                                await controller.switchMode(AppMode.caregiver);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              icon: const Icon(Icons.dashboard_rounded),
                              label: Text(l10n.modeSwitchToCaregiver),
                            )
                          else
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(
                                  double.infinity,
                                  AppDimensions.elderMinTouchTarget,
                                ),
                              ),
                              onPressed: () async {
                                HapticFeedback.selectionClick().ignore();
                                await controller.switchMode(AppMode.elder);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              icon: const Icon(Icons.elderly_rounded),
                              label: Text(l10n.modeSwitchToElder),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleVerifyOtp(AppLocalizations l10n) async {
    HapticFeedback.heavyImpact().ignore();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = l10n.pairingErrorNameRequired);
      return;
    }

    try {
      await ref.read(pairingControllerProvider.notifier).verifyOtp(
            otpCode: _otpController.text.trim(),
            caregiverName: name,
          );
      if (!mounted) return;
      setState(() => _errorMessage = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.pairingSuccessMessage)),
      );
    } on PairingCodeExpiredException {
      setState(() => _errorMessage = l10n.pairingErrorExpiredOtp);
    } on PairingCodeAlreadyUsedException {
      setState(() => _errorMessage = l10n.pairingErrorUsedOtp);
    } on PairingException {
      setState(() => _errorMessage = l10n.pairingErrorInvalidOtp);
    }
  }

  String _formatLocalTime(DateTime utcTime) {
    final local = utcTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
