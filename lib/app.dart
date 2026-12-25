import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/app_gate/presentation/screens/app_gate_wrapper.dart';
import 'package:tameni/features/extras/presentation/providers/extras_providers.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Root application widget switching cleanly between Elder Mode and Caregiver Mode.
class TameniApp extends ConsumerWidget {
  const TameniApp({
    super.key,
    this.locale,
  });

  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairingState = ref.watch(pairingControllerProvider).valueOrNull;
    final activeMode = pairingState?.appMode ?? AppMode.elder;
    final selectedLocale = locale ??
        ref.watch(localeControllerProvider).valueOrNull ??
        const Locale('ar');

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: selectedLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: activeMode == AppMode.caregiver
          ? AppTheme.caregiverLight
          : AppTheme.elderLight,
      home: const AppGateWrapper(),
    );
  }
}
