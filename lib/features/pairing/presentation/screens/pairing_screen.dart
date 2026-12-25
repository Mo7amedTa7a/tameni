import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/widgets/tameni_ui_components.dart';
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
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: <Color>[semantics.safe, semantics.safeDark],
                        ),
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusLg),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: semantics.safeShadow,
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsetsDirectional.all(
                                  AppDimensions.spaceSm,
                                ),
                                decoration: BoxDecoration(
                                  color: semantics.onSafe.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.verified_user_rounded,
                                  color: semantics.onSafe,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMd),
                              Expanded(
                                child: Text(
                                  l10n.pairingActiveSessionBadge(
                                    session.caregiverName,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: semantics.onSafe,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (state.pairedElderName != null &&
                              state.pairedElderName!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppDimensions.spaceSm),
                            Text(
                              l10n.pairingMonitoringElderLabel(
                                state.pairedElderName!,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: semantics.onSafe.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                          if (state.pairedElderNationalIdMasked != null &&
                              state.pairedElderNationalIdMasked!
                                  .isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppDimensions.spaceXs),
                            Text(
                              '${l10n.nationalIdCurrentRegisteredLabel}: ${state.pairedElderNationalIdMasked}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantics.onSafe.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.spaceMd),
                          Wrap(
                            spacing: AppDimensions.spaceSm,
                            runSpacing: AppDimensions.spaceSm,
                            children: <Widget>[
                              if (state.appMode != AppMode.caregiver)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        theme.colorScheme.surfaceContainerLowest,
                                    foregroundColor: semantics.safe,
                                  ),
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
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: semantics.onSafe,
                                  side: BorderSide(
                                    color: semantics.onSafe
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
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
                            TameniSectionHeader(
                              icon: Icons.people_alt_rounded,
                              title: l10n.pairingLinkedFamilyTitle,
                            ),
                            const SizedBox(height: AppDimensions.spaceSm),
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

                  // Card 1: Elder OTP/QR Generation Card
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TameniSectionHeader(
                            icon: Icons.elderly_rounded,
                            title: l10n.pairingElderCardTitle,
                            subtitle: l10n.pairingSingleUseNotice,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          if (activeToken != null &&
                              !activeToken.isUsed) ...<Widget>[
                            if (!state.isTokenSyncedRemotely) ...<Widget>[
                              Container(
                                padding: const EdgeInsetsDirectional.all(
                                  AppDimensions.spaceMd,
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
                            Container(
                              padding: const EdgeInsetsDirectional.all(
                                AppDimensions.spaceMd,
                              ),
                              decoration: BoxDecoration(
                                color: semantics.warmInset,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusMd,
                                ),
                                border: Border.all(color: semantics.cardBorder),
                              ),
                              child: Column(
                                children: <Widget>[
                                  Center(
                                    child: QrCodeBox(data: activeToken.qrPayload),
                                  ),
                                  const SizedBox(height: AppDimensions.spaceMd),
                                  Text(
                                    l10n.pairingOtpLabel,
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: AppDimensions.spaceSm),
                                  // Giant spaced 6-digit OTP boxes (LTR so digits read cleanly in order)
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: AppDimensions.spaceSm,
                                      runSpacing: AppDimensions.spaceSm,
                                      children: activeToken.otpCode
                                          .split('')
                                          .map(
                                            (digit) => Container(
                                              width: 44,
                                              height: 54,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: theme.colorScheme
                                                    .surfaceContainerLowest,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  AppDimensions.radiusSm,
                                                ),
                                                border: Border.all(
                                                  color: semantics.safeBorder,
                                                  width: AppDimensions
                                                      .borderEmphasis,
                                                ),
                                              ),
                                              child: Text(
                                                digit,
                                                style: theme
                                                    .textTheme.headlineMedium
                                                    ?.copyWith(
                                                  color: semantics.safe,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(growable: false),
                                    ),
                                  ),
                                  const SizedBox(height: AppDimensions.spaceSm),
                                  Text(
                                    l10n.pairingExpiresAt(
                                      _formatLocalTime(activeToken.expiresAt),
                                    ),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: AppDimensions.spaceMd),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: AppDimensions.spaceSm,
                                    runSpacing: AppDimensions.spaceSm,
                                    children: <Widget>[
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text: activeToken.otpCode,
                                            ),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content:
                                                  Text(l10n.pairingOtpCopiedMsg),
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
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content:
                                                  Text(l10n.pairingQrCopiedMsg),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.link_rounded),
                                        label:
                                            Text(l10n.pairingCopyQrLinkButton),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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

                  // Card 2: Caregiver Two-Phone Verification Form
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TameniSectionHeader(
                            icon: Icons.family_restroom_rounded,
                            title: l10n.pairingCaregiverVerifyTitle,
                            subtitle: l10n.pairingTwoPhoneHint,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          TextField(
                            key: const Key('pairing_caregiver_name_field'),
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: l10n.pairingCaregiverNameLabel,
                              prefixIcon: const Icon(Icons.person_outline_rounded),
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
                              prefixIcon: const Icon(Icons.pin_outlined),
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
                                prefixIcon: const Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceSm),
                            TextField(
                              key: const Key('pairing_qr_paste_field'),
                              controller: _qrPasteController,
                              decoration: InputDecoration(
                                labelText: l10n.pairingOptionalQrPasteLabel,
                                prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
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
                            Container(
                              padding: const EdgeInsetsDirectional.all(
                                AppDimensions.spaceSm,
                              ),
                              decoration: BoxDecoration(
                                color: semantics.emergencyContainer,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.statusBadgeRadius,
                                ),
                                border: Border.all(
                                  color: semantics.emergencyBorder,
                                ),
                              ),
                              child: Text(
                                _errorMessage!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: semantics.emergencyTextDark,
                                ),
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
                            onPressed: _isVerifying
                                ? null
                                : () => _handleVerifyOtp(l10n),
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

                  // Card 3: Mode Switch Section
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TameniSectionHeader(
                            icon: Icons.swap_horiz_rounded,
                            title: l10n.modeSwitchSectionTitle,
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
