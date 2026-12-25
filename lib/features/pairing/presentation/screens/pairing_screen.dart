import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/account/presentation/screens/national_id_auth_screen.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/features/pairing/presentation/widgets/qr_code_box.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Cryptographic 10-minute OTP/QR/National-ID two-phone pairing screen & Elder/Caregiver mode switcher.
class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key});

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _elderNidController = TextEditingController();
  final TextEditingController _qrPasteController = TextEditingController();
  String? _errorMessage;
  bool _isGenerating = false;
  bool _isVerifying = false;
  bool _showAdvancedOptions = false;

  @override
  void dispose() {
    _nameController.dispose();
    _otpController.dispose();
    _elderNidController.dispose();
    _qrPasteController.dispose();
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
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      color: semantics.safe,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (state.pairedElderName != null &&
                                state.pairedElderName!.isNotEmpty) ...<Widget>[
                              const SizedBox(height: AppDimensions.spaceXs),
                              Text(
                                l10n.pairingMonitoringElderLabel(
                                  state.pairedElderName!,
                                ),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                            if (state.pairedElderNationalIdMasked != null &&
                                state.pairedElderNationalIdMasked!
                                    .isNotEmpty) ...<Widget>[
                              const SizedBox(height: AppDimensions.spaceXs),
                              Text(
                                '${l10n.nationalIdCurrentRegisteredLabel}: ${state.pairedElderNationalIdMasked}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: AppDimensions.spaceMd),
                            Wrap(
                              spacing: AppDimensions.spaceSm,
                              runSpacing: AppDimensions.spaceSm,
                              children: <Widget>[
                                if (state.appMode != AppMode.caregiver)
                                  FilledButton.icon(
                                    onPressed: () async {
                                      HapticFeedback.selectionClick().ignore();
                                      await controller
                                          .switchMode(AppMode.caregiver);
                                      if (context.mounted) {
                                        Navigator.of(context).pop();
                                      }
                                    },
                                    icon: const Icon(Icons.dashboard_rounded),
                                    label: Text(l10n.modeSwitchToCaregiver),
                                  ),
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
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                  ],

                  // Linked family caregivers seen from Elder phone
                  if (state.linkedCaregiverNames.isNotEmpty) ...<Widget>[
                    Card(
                      child: Padding(
                        padding: AppDimensions.caregiverCardPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.people_alt_rounded,
                                  color: semantics.safe,
                                ),
                                const SizedBox(width: AppDimensions.spaceSm),
                                Expanded(
                                  child: Text(
                                    l10n.pairingLinkedFamilyTitle,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.spaceXs),
                            Wrap(
                              spacing: AppDimensions.spaceSm,
                              runSpacing: AppDimensions.spaceXs,
                              children: state.linkedCaregiverNames
                                  .map(
                                    (name) => Chip(
                                      avatar: Icon(
                                        Icons.verified_rounded,
                                        color: semantics.safe,
                                      ),
                                      label: Text(name),
                                    ),
                                  )
                                  .toList(growable: false),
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
                          if (activeToken != null &&
                              !activeToken.isUsed) ...<Widget>[
                            if (!state.isTokenSyncedRemotely) ...<Widget>[
                              Container(
                                padding: const EdgeInsetsDirectional.all(
                                  AppDimensions.spaceSm,
                                ),
                                decoration: BoxDecoration(
                                  color: semantics.warningContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppDimensions.statusBadgeRadius,
                                  ),
                                  border: Border.all(
                                    color: semantics.warningBorder,
                                  ),
                                ),
                                child: Text(
                                  l10n.pairingOfflineTokenWarning,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: semantics.warningTextDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.spaceMd),
                            ],
                            Center(
                              child: QrCodeBox(data: activeToken.qrPayload),
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                            SelectableText(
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
                            const SizedBox(height: AppDimensions.spaceSm),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: AppDimensions.spaceSm,
                              runSpacing: AppDimensions.spaceSm,
                              children: <Widget>[
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: activeToken.otpCode),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.pairingOtpCopiedMsg),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded),
                                  label: Text(l10n.pairingCopyOtpButton),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: activeToken.qrPayload,
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.pairingQrCopiedMsg),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.link_rounded),
                                  label: Text(l10n.pairingCopyQrLinkButton),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                          ],
                          ElevatedButton.icon(
                            key: const Key('pairing_generate_code_button'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                AppDimensions.elderMinTouchTarget,
                              ),
                            ),
                            onPressed: _isGenerating
                                ? null
                                : () async {
                                    HapticFeedback.heavyImpact().ignore();
                                    setState(() {
                                      _errorMessage = null;
                                      _isGenerating = true;
                                    });
                                    try {
                                      await controller.generateNewToken();
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isGenerating = false);
                                      }
                                    }
                                  },
                            icon: _isGenerating
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.qr_code_2_rounded),
                            label: Text(l10n.pairingGenerateCodeButton),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick().ignore();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const NationalIdAuthScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.badge_outlined),
                            label: Text(l10n.nationalIdOpenScreenButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),

                  // Caregiver Two-Phone Verification Form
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
                          const SizedBox(height: AppDimensions.spaceXs),
                          Text(
                            l10n.pairingTwoPhoneHint,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          TextField(
                            key: const Key('pairing_caregiver_name_field'),
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: l10n.pairingCaregiverNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          TextField(
                            key: const Key('pairing_otp_input_field'),
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: AlarmConstants.pairingOtpLength,
                            decoration: InputDecoration(
                              labelText: l10n.pairingOtpInputLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => setState(
                                () => _showAdvancedOptions =
                                    !_showAdvancedOptions,
                              ),
                              icon: Icon(
                                _showAdvancedOptions
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                              ),
                              label: Text(l10n.pairingAdvancedOptionsToggle),
                            ),
                          ),
                          if (_showAdvancedOptions) ...<Widget>[
                            TextField(
                              key: const Key('pairing_elder_nid_field'),
                              controller: _elderNidController,
                              keyboardType: TextInputType.number,
                              maxLength: 14,
                              decoration: InputDecoration(
                                labelText: l10n.pairingOptionalElderNidLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceSm),
                            TextField(
                              key: const Key('pairing_qr_paste_field'),
                              controller: _qrPasteController,
                              decoration: InputDecoration(
                                labelText: l10n.pairingOptionalQrPasteLabel,
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  tooltip: l10n.pairingPasteClipboardTooltip,
                                  onPressed: () async {
                                    final clip = await Clipboard.getData(
                                      Clipboard.kTextPlain,
                                    );
                                    if (clip?.text != null) {
                                      _qrPasteController.text =
                                          clip!.text!.trim();
                                    }
                                  },
                                  icon: const Icon(Icons.paste_rounded),
                                ),
                              ),
                            ),
                          ],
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
                            key: const Key('pairing_verify_submit_button'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                AppDimensions.elderMinTouchTarget,
                              ),
                            ),
                            onPressed:
                                _isVerifying ? null : () => _handleVerifyOtp(l10n),
                            icon: _isVerifying
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.verified_rounded),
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

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      await ref.read(pairingControllerProvider.notifier).verifyOtp(
            otpCode: _otpController.text.trim(),
            caregiverName: name,
            elderNationalId: _elderNidController.text.trim(),
            qrPayload: _qrPasteController.text.trim(),
          );
      if (!mounted) return;
      _otpController.clear();
      setState(() => _errorMessage = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.pairingSuccessMessage)),
      );
    } on PairingCodeExpiredException {
      setState(() => _errorMessage = l10n.pairingErrorExpiredOtp);
    } on PairingCodeAlreadyUsedException {
      setState(() => _errorMessage = l10n.pairingErrorUsedOtp);
    } on PairingNetworkException {
      setState(() => _errorMessage = l10n.pairingErrorNetwork);
    } on PairingException {
      setState(() => _errorMessage = l10n.pairingErrorInvalidOtp);
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  String _formatLocalTime(DateTime utcTime) {
    final local = utcTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
