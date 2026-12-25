import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/data/services/native_alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Interactive senior-friendly onboarding walkthrough explaining check-in, escalation, SOS, and privacy.
class OnboardingGuideScreen extends ConsumerStatefulWidget {
  const OnboardingGuideScreen({super.key});

  @override
  ConsumerState<OnboardingGuideScreen> createState() =>
      _OnboardingGuideScreenState();
}

class _OnboardingGuideScreenState extends ConsumerState<OnboardingGuideScreen> {
  int _stepIndex = 0;
  AlarmFeedbackService? _feedbackService;

  @override
  void initState() {
    super.initState();
    _feedbackService = ref.read(alarmFeedbackServiceProvider);
  }

  @override
  void dispose() {
    _feedbackService?.stopAlarm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    final steps = <({IconData icon, Color color, String title, String body})>[
      (
        icon: Icons.favorite_rounded,
        color: semantics.safe,
        title: l10n.onboardingStep1Title,
        body: l10n.onboardingStep1Body,
      ),
      (
        icon: Icons.notifications_active_rounded,
        color: semantics.warning,
        title: l10n.onboardingStep2Title,
        body: l10n.onboardingStep2Body,
      ),
      (
        icon: Icons.sos_rounded,
        color: semantics.emergency,
        title: l10n.onboardingStep3Title,
        body: l10n.onboardingStep3Body,
      ),
      (
        icon: Icons.verified_user_rounded,
        color: semantics.safe,
        title: l10n.onboardingStep4Title,
        body: l10n.onboardingStep4Body,
      ),
    ];

    final current = steps[_stepIndex];
    final isLast = _stepIndex == steps.length - 1;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.onboardingScreenTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.elderScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              LinearProgressIndicator(
                value: (_stepIndex + 1) / steps.length,
                color: semantics.safe,
              ),
              const SizedBox(height: AppDimensions.spaceLg),
              Card(
                child: Padding(
                  padding: AppDimensions.cardContentPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        current.icon,
                        size: AppDimensions.elderWakeHeroIconSize,
                        color: current.color,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      Text(
                        current.title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      Text(
                        current.body,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (_stepIndex == 1) ...<Widget>[
                        const SizedBox(height: AppDimensions.spaceMd),
                        OutlinedButton.icon(
                          onPressed: () async {
                            HapticFeedback.selectionClick().ignore();
                            final feedback =
                                ref.read(alarmFeedbackServiceProvider);
                            if (feedback is NativeAlarmFeedbackService) {
                              await feedback.playAlarmTestPreview();
                            } else {
                              await feedback.playGentleAlarm();
                            }
                          },
                          icon: const Icon(Icons.volume_up_rounded),
                          label: Text(l10n.onboardingTestSoundButton),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceLg),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(
                    double.infinity,
                    AppDimensions.elderMinTouchTarget,
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.selectionClick().ignore();
                  if (!isLast) {
                    setState(() => _stepIndex++);
                    return;
                  }
                  await ref.read(secureStorageProvider).write(
                        key: StorageKeys.onboardingCompleted,
                        value: 'true',
                      );
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text(
                  isLast
                      ? l10n.onboardingFinishButton
                      : l10n.onboardingNextButton,
                ),
              ),
              if (_stepIndex > 0) ...<Widget>[
                const SizedBox(height: AppDimensions.minInteractiveSpacing),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      double.infinity,
                      AppDimensions.elderMinTouchTarget,
                    ),
                  ),
                  onPressed: () => setState(() => _stepIndex--),
                  child: Text(l10n.commonBack),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
