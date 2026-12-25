import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/egyptian_national_id_validator.dart';
import 'package:tameni/core/widgets/tameni_ui_components.dart';
import 'package:tameni/features/account/presentation/providers/account_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

enum _AuthTab { register, login }

/// Egyptian 14-digit National ID registration & sign-in screen (SHA-256 hashed on backend).
class NationalIdAuthScreen extends ConsumerStatefulWidget {
  const NationalIdAuthScreen({super.key});

  @override
  ConsumerState<NationalIdAuthScreen> createState() =>
      _NationalIdAuthScreenState();
}

class _NationalIdAuthScreenState extends ConsumerState<NationalIdAuthScreen> {
  _AuthTab _tab = _AuthTab.register;
  final TextEditingController _fullNameCtrl = TextEditingController();
  final TextEditingController _nationalIdCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  bool _obscurePin = true;
  bool _isSubmitting = false;
  String? _errorText;
  EgyptianNationalIdResult? _livePreview;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _nationalIdCtrl.dispose();
    _pinCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _onNationalIdChanged(String value) {
    final normalized = EgyptianNationalIdValidator.normalizeArabicDigits(value);
    if (normalized.length == 14) {
      setState(() {
        _livePreview = EgyptianNationalIdValidator.validate(normalized);
        _errorText = null;
      });
    } else if (_livePreview != null) {
      setState(() => _livePreview = null);
    }
  }

  Future<void> _submit(AppLocalizations l10n) async {
    if (_isSubmitting) return;
    HapticFeedback.heavyImpact().ignore();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final controller = ref.read(accountControllerProvider.notifier);
    final outcome = _tab == _AuthTab.register
        ? await controller.registerWithNationalId(
            fullName: _fullNameCtrl.text,
            nationalId: _nationalIdCtrl.text,
            pin: _pinCtrl.text,
            rawPhone: _phoneCtrl.text,
          )
        : await controller.loginWithNationalId(
            nationalId: _nationalIdCtrl.text,
            pin: _pinCtrl.text,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (outcome) {
      case NationalIdAuthOutcome.success:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tab == _AuthTab.register
                  ? l10n.nationalIdRegisterSuccessMsg
                  : l10n.nationalIdLoginSuccessMsg,
            ),
          ),
        );
        Navigator.of(context).pop(true);
        return;
      case NationalIdAuthOutcome.invalidName:
        setState(() => _errorText = l10n.nationalIdErrorNameRequired);
      case NationalIdAuthOutcome.invalidNationalId:
        setState(() => _errorText = l10n.nationalIdErrorInvalidId);
      case NationalIdAuthOutcome.invalidPin:
        setState(() => _errorText = l10n.nationalIdErrorInvalidPin);
      case NationalIdAuthOutcome.invalidPhone:
        setState(() => _errorText = l10n.caregiverInvalidPhoneError);
      case NationalIdAuthOutcome.alreadyRegistered:
        setState(() {
          _errorText = l10n.nationalIdErrorAlreadyRegistered;
          _tab = _AuthTab.login;
        });
      case NationalIdAuthOutcome.invalidCredentials:
        setState(() => _errorText = l10n.nationalIdErrorInvalidCredentials);
      case NationalIdAuthOutcome.accountBlocked:
        Navigator.of(context).pop(false);
      case NationalIdAuthOutcome.networkError:
        setState(() => _errorText = l10n.nationalIdErrorNetwork);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final currentProfile = ref.watch(accountControllerProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nationalIdScreenTitle),
        leadingWidth: AppDimensions.elderMinTouchTarget,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.caregiverScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Branded Privacy Hero Banner
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: <Color>[semantics.safe, semantics.safeDark],
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                ),
                padding: AppDimensions.caregiverCardPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    TameniIconMedallion(
                      icon: Icons.verified_user_rounded,
                      iconColor: semantics.onSafe,
                      backgroundColor: semantics.onSafe.withValues(alpha: 0.18),
                      iconSize: AppDimensions.elderButtonIconSize,
                      innerPadding: AppDimensions.spaceSm,
                    ),
                    const SizedBox(width: AppDimensions.spaceMd),
                    Expanded(
                      child: Text(
                        l10n.nationalIdPrivacyNotice,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: semantics.onSafe,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (currentProfile != null &&
                  currentProfile.hasNationalId) ...<Widget>[
                const SizedBox(height: AppDimensions.spaceSm),
                Card(
                  color: semantics.safeContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMd),
                    side: BorderSide(color: semantics.safeBorder),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.badge_rounded, color: semantics.safe),
                    title: Text(l10n.nationalIdCurrentRegisteredLabel),
                    subtitle: Text(currentProfile.nationalIdMasked!),
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.spaceMd),

              // Register vs Login Switcher
              SegmentedButton<_AuthTab>(
                segments: <ButtonSegment<_AuthTab>>[
                  ButtonSegment<_AuthTab>(
                    value: _AuthTab.register,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(l10n.nationalIdRegisterTab),
                  ),
                  ButtonSegment<_AuthTab>(
                    value: _AuthTab.login,
                    icon: const Icon(Icons.login_rounded),
                    label: Text(l10n.nationalIdLoginTab),
                  ),
                ],
                selected: <_AuthTab>{_tab},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) return;
                  HapticFeedback.selectionClick().ignore();
                  setState(() {
                    _tab = selection.first;
                    _errorText = null;
                  });
                },
              ),
              const SizedBox(height: AppDimensions.spaceMd),

              Card(
                child: Padding(
                  padding: AppDimensions.caregiverCardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_tab == _AuthTab.register) ...<Widget>[
                        TextField(
                          key: const Key('nid_full_name_field'),
                          controller: _fullNameCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.nationalIdFullNameLabel,
                            prefixIcon: const Icon(Icons.person_rounded),
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                      ],
                      TextField(
                        key: const Key('nid_input_field'),
                        controller: _nationalIdCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 14,
                        onChanged: _onNationalIdChanged,
                        decoration: InputDecoration(
                          labelText: l10n.nationalIdFieldLabel,
                          hintText: l10n.nationalIdFieldHint,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                      ),
                      if (_livePreview != null) ...<Widget>[
                        const SizedBox(height: AppDimensions.spaceXs),
                        if (_livePreview!.isValid)
                          Wrap(
                            spacing: AppDimensions.spaceSm,
                            runSpacing: AppDimensions.spaceXs,
                            children: <Widget>[
                              TameniStatusPill(
                                icon: Icons.check_circle_rounded,
                                label: l10n.nationalIdPreviewAgeGender(
                                  _livePreview!.age ?? 0,
                                  _livePreview!.gender == 'male'
                                      ? l10n.accountGenderMale
                                      : l10n.accountGenderFemale,
                                ),
                                foregroundColor: semantics.safe,
                                backgroundColor: semantics.safeContainer,
                                borderColor: semantics.safeBorder,
                              ),
                              TameniStatusPill(
                                icon: Icons.lock_outline_rounded,
                                label: _livePreview!.masked ?? '',
                                foregroundColor: semantics.safe,
                                backgroundColor: semantics.warmInset,
                                borderColor: semantics.cardBorder,
                              ),
                            ],
                          )
                        else
                          Text(
                            l10n.nationalIdErrorInvalidId,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: semantics.emergency,
                            ),
                          ),
                      ],
                      const SizedBox(height: AppDimensions.spaceMd),
                      TextField(
                        key: const Key('nid_pin_field'),
                        controller: _pinCtrl,
                        obscureText: _obscurePin,
                        keyboardType: TextInputType.visiblePassword,
                        decoration: InputDecoration(
                          labelText: l10n.nationalIdPinLabel,
                          hintText: l10n.nationalIdPinHint,
                          prefixIcon: const Icon(Icons.password_rounded),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscurePin = !_obscurePin),
                            icon: Icon(
                              _obscurePin
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (_tab == _AuthTab.register) ...<Widget>[
                        const SizedBox(height: AppDimensions.spaceMd),
                        TextField(
                          key: const Key('nid_phone_field'),
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: l10n.accountPhoneLabel,
                            prefixIcon: const Icon(Icons.phone_outlined),
                          ),
                        ),
                      ],
                      if (_errorText != null) ...<Widget>[
                        const SizedBox(height: AppDimensions.spaceMd),
                        Container(
                          padding: const EdgeInsetsDirectional.all(
                            AppDimensions.spaceSm,
                          ),
                          decoration: BoxDecoration(
                            color: semantics.emergencyContainer,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.statusBadgeRadius,
                            ),
                            border: Border.all(color: semantics.emergencyBorder),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.error_outline_rounded,
                                color: semantics.emergency,
                              ),
                              const SizedBox(width: AppDimensions.spaceSm),
                              Expanded(
                                child: Text(
                                  _errorText!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: semantics.emergencyTextDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppDimensions.spaceLg),
                      ElevatedButton.icon(
                        key: const Key('nid_submit_button'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(
                            double.infinity,
                            AppDimensions.elderMinTouchTarget,
                          ),
                        ),
                        onPressed: _isSubmitting ? null : () => _submit(l10n),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _tab == _AuthTab.register
                                    ? Icons.verified_user_rounded
                                    : Icons.login_rounded,
                              ),
                        label: Text(
                          _tab == _AuthTab.register
                              ? l10n.nationalIdRegisterButton
                              : l10n.nationalIdLoginButton,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
