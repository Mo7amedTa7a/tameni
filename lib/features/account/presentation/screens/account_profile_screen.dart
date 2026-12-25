import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/account/presentation/providers/account_providers.dart';
import 'package:tameni/features/account/presentation/screens/national_id_auth_screen.dart';
import 'package:tameni/features/extras/presentation/providers/extras_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Account profile editor, 6-language switcher, logout revocation, and permanent account deletion.
class AccountProfileScreen extends ConsumerStatefulWidget {
  const AccountProfileScreen({super.key});

  @override
  ConsumerState<AccountProfileScreen> createState() =>
      _AccountProfileScreenState();
}

class _AccountProfileScreenState extends ConsumerState<AccountProfileScreen> {
  final _deviceCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _gender = '';
  bool _initialized = false;

  @override
  void dispose() {
    _deviceCtrl.dispose();
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final profileAsync = ref.watch(accountControllerProvider);
    final locale =
        ref.watch(localeControllerProvider).valueOrNull ?? const Locale('ar');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountScreenTitle)),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (profile) {
            if (!_initialized) {
              _deviceCtrl.text = profile.deviceName;
              _nameCtrl.text = profile.fullName;
              _ageCtrl.text = profile.age?.toString() ?? '';
              _phoneCtrl.text = profile.phone ?? '';
              _gender = profile.gender;
              _initialized = true;
            }

            return SingleChildScrollView(
              padding: AppDimensions.caregiverScreenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Card(
                    color: profile.hasNationalId
                        ? semantics.safeContainer
                        : null,
                    shape: profile.hasNationalId
                        ? RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusMd),
                            side: BorderSide(color: semantics.safeBorder),
                          )
                        : null,
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.badge_rounded,
                                color: semantics.safe,
                              ),
                              const SizedBox(width: AppDimensions.spaceSm),
                              Expanded(
                                child: Text(
                                  l10n.nationalIdScreenTitle,
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceXs),
                          Text(
                            profile.hasNationalId
                                ? '${l10n.nationalIdCurrentRegisteredLabel}: ${profile.nationalIdMasked}'
                                : l10n.nationalIdAccountCardSubtitle,
                            style: theme.textTheme.bodyMedium,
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
                            icon: const Icon(Icons.login_rounded),
                            label: Text(l10n.nationalIdOpenScreenButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.accountProfileSectionTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          TextField(
                            controller: _deviceCtrl,
                            decoration: InputDecoration(
                              labelText: l10n.accountDeviceNameLabel,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: l10n.accountFullNameLabel,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          TextField(
                            controller: _ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.accountAgeLabel,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.accountPhoneLabel,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          Wrap(
                            spacing: AppDimensions.spaceSm,
                            children: <({String value, String label})>[
                              (value: 'male', label: l10n.accountGenderMale),
                              (value: 'female', label: l10n.accountGenderFemale),
                            ]
                                .map(
                                  (opt) => ChoiceChip(
                                    label: Text(opt.label),
                                    selected: _gender == opt.value,
                                    onSelected: (_) =>
                                        setState(() => _gender = opt.value),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                await ref
                                    .read(accountControllerProvider.notifier)
                                    .saveProfile(
                                      deviceName: _deviceCtrl.text,
                                      fullName: _nameCtrl.text,
                                      age: int.tryParse(_ageCtrl.text.trim()),
                                      gender: _gender,
                                      rawPhone: _phoneCtrl.text,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.accountSavedSuccessMsg),
                                  ),
                                );
                              } on FormatException {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text(l10n.caregiverInvalidPhoneError),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.save_rounded),
                            label: Text(l10n.caregiverSaveButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.languageSectionTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          Wrap(
                            spacing: AppDimensions.spaceSm,
                            runSpacing: AppDimensions.spaceSm,
                            children: const <({String code, String label})>[
                              (code: 'ar', label: 'العربية'),
                              (code: 'en', label: 'English'),
                              (code: 'fr', label: 'Français'),
                              (code: 'tr', label: 'Türkçe'),
                              (code: 'es', label: 'Español'),
                              (code: 'it', label: 'Italiano'),
                            ]
                                .map(
                                  (lang) => ChoiceChip(
                                    label: Text(lang.label),
                                    selected: locale.languageCode == lang.code,
                                    onSelected: (_) {
                                      HapticFeedback.selectionClick().ignore();
                                      ref
                                          .read(
                                            localeControllerProvider.notifier,
                                          )
                                          .setLocale(Locale(lang.code));
                                    },
                                  ),
                                )
                                .toList(growable: false),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                      side: BorderSide(color: semantics.emergencyBorder),
                    ),
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.accountSecurityZoneTitle,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: semantics.emergencyTextDark,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await ref
                                  .read(accountControllerProvider.notifier)
                                  .logoutCurrentSession();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.accountLoggedOutMsg)),
                              );
                            },
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(l10n.accountLogoutButton),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          ElevatedButton.icon(
                            key: const Key('account_delete_forever_button'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: semantics.emergency,
                              foregroundColor: semantics.onEmergency,
                            ),
                            onPressed: () =>
                                _confirmDeleteAccount(context, ref, l10n),
                            icon: const Icon(Icons.delete_forever_rounded),
                            label: Text(l10n.accountDeleteButton),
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

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.accountDeleteConfirmTitle),
        content: Text(l10n.accountDeleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.caregiverCancelButton),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.accountDeleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref
        .read(accountControllerProvider.notifier)
        .deleteAccountPermanently();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.accountDeletedSuccessMsg)),
    );
    Navigator.of(context).pop();
  }
}
