import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/screens/caregiver_dashboard_screen.dart';
import 'package:tameni/features/elder_home/presentation/screens/elder_home_screen.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Root application widget switching cleanly between Elder Mode and Caregiver Mode.
class TameniApp extends ConsumerWidget {
  const TameniApp({
    super.key,
    this.locale = const Locale('ar'),
  });

  final Locale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairingState = ref.watch(pairingControllerProvider).valueOrNull;
    final activeMode = pairingState?.appMode ?? AppMode.elder;

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: activeMode == AppMode.caregiver
          ? AppTheme.caregiverLight
          : AppTheme.elderLight,
      home: activeMode == AppMode.caregiver
          ? const CaregiverDashboardScreen()
          : const ElderHomeScreen(),
    );
  }
}
