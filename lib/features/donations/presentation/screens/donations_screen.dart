import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

class _DonationTier {
  const _DonationTier({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.amountEgp,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final int amountEgp;
}

const List<_DonationTier> _fallbackTiers = <_DonationTier>[
  _DonationTier(
    id: 'support_alerts_50',
    titleAr: 'دعم تنبيهات الطوارئ',
    titleEn: 'Emergency Alerts Support',
    descAr: 'يساعد في تغطية تكلفة الخوادم وإشعارات الطوارئ الشهرية.',
    descEn: 'Helps cover monthly server and emergency notification costs.',
    amountEgp: 50,
  ),
  _DonationTier(
    id: 'support_family_150',
    titleAr: 'دعم أسرة كاملة لمدة شهر',
    titleEn: 'Support a Family for a Month',
    descAr: 'يساهم في إبقاء خدمة طمّني مجانية ومستقرة لكبار السن.',
    descEn: 'Helps keep Tameni free and reliable for senior families.',
    amountEgp: 150,
  ),
  _DonationTier(
    id: 'support_community_500',
    titleAr: 'دعم استمرارية الخدمة المجتمعية',
    titleEn: 'Community Safety Sustainer',
    descAr: 'يدعم استضافة السيرفر والرسائل والمكالمات الطارئة لعشرات الأسر.',
    descEn: 'Supports hosting and emergency alerts for dozens of families.',
    amountEgp: 500,
  ),
];

/// Transparent optional service-support screen (InstaPay / Vodafone Cash manual receipt audit).
class DonationsScreen extends ConsumerStatefulWidget {
  const DonationsScreen({super.key});

  @override
  ConsumerState<DonationsScreen> createState() => _DonationsScreenState();
}

class _DonationsScreenState extends ConsumerState<DonationsScreen> {
  String _selectedTierId = _fallbackTiers.first.id;
  String _paymentMethod = 'instapay';
  final _refCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _refCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.donationsScreenTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.caregiverScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                color: semantics.safeContainer,
                child: Padding(
                  padding: AppDimensions.caregiverCardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        Icons.volunteer_activism_rounded,
                        size: AppDimensions.elderStatusIconSize,
                        color: semantics.safe,
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      Text(
                        l10n.donationsHeaderTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppDimensions.spaceXs),
                      Text(
                        l10n.donationsHeaderSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              ..._fallbackTiers.map(
                (tier) => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AppDimensions.spaceSm,
                  ),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusMd),
                      side: BorderSide(
                        color: _selectedTierId == tier.id
                            ? semantics.safe
                            : semantics.cardBorder,
                        width: _selectedTierId == tier.id
                            ? AppDimensions.borderEmphasis
                            : AppDimensions.borderSubtle,
                      ),
                    ),
                    child: ListTile(
                      onTap: () => setState(() => _selectedTierId = tier.id),
                      leading: Icon(
                        _selectedTierId == tier.id
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: semantics.safe,
                      ),
                      title: Text(isArabic ? tier.titleAr : tier.titleEn),
                      subtitle: Text(isArabic ? tier.descAr : tier.descEn),
                      trailing: Text(
                        '${tier.amountEgp} EGP',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: semantics.safe,
                        ),
                      ),
                    ),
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
                        l10n.donationsManualTransferTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      Wrap(
                        spacing: AppDimensions.spaceSm,
                        children: <({String id, String label})>[
                          (id: 'instapay', label: 'InstaPay'),
                          (id: 'vodafone_cash', label: 'Vodafone Cash'),
                        ]
                            .map(
                              (m) => ChoiceChip(
                                label: Text(m.label),
                                selected: _paymentMethod == m.id,
                                onSelected: (_) =>
                                    setState(() => _paymentMethod = m.id),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      TextField(
                        controller: _refCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.donationsReferenceLabel,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      TextField(
                        controller: _noteCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.donationsNoteLabel,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      ElevatedButton.icon(
                        onPressed: _submitting ? null : () => _submit(l10n),
                        icon: const Icon(Icons.receipt_long_rounded),
                        label: Text(l10n.donationsSubmitReceiptButton),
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

  Future<void> _submit(AppLocalizations l10n) async {
    final refCode = _refCtrl.text.trim();
    if (refCode.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.donationsReferenceRequiredError)),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final store = ref.read(secureStorageProvider);
      final caregiverToken =
          await store.read(key: StorageKeys.caregiverAuthToken);
      var elderId = (caregiverToken != null && caregiverToken.isNotEmpty
              ? await store.read(key: StorageKeys.pairedElderId)
              : null) ??
          await store.read(key: StorageKeys.elderDeviceId);
      var token = caregiverToken ?? (await store.read(key: StorageKeys.authToken));
      if (elderId == null || token == null) {
        final reg = await ref
            .read(tameniApiClientProvider)
            .registerElderDevice(deviceName: 'Tameni Device');
        if (reg != null) {
          elderId = reg.elderId;
          token = reg.token;
          await store.write(key: StorageKeys.elderDeviceId, value: elderId);
          await store.write(key: StorageKeys.authToken, value: token);
        }
      }

      if (elderId != null && token != null) {
        final res = await ref
            .read(tameniApiClientProvider)
            .submitManualDonation(
              elderId: elderId,
              authToken: token,
              packageId: _selectedTierId,
              paymentMethod: _paymentMethod,
              referenceCode: refCode,
              note: _noteCtrl.text.trim(),
              idempotencyKey: 'don_${DateTime.now().microsecondsSinceEpoch}',
            );
        if (!mounted) return;
        if (res.statusCode == 201 || res.statusCode == 200) {
          _refCtrl.clear();
          _noteCtrl.clear();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.donationsSubmittedSuccessMsg)),
          );
          return;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.donationsSubmittedFailedMsg)),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
