import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// 3-second cancellable countdown bottom sheet preventing accidental SOS triggers.
class SosCountdownSheet extends StatefulWidget {
  const SosCountdownSheet({
    super.key,
    this.initialSeconds = 3,
  });

  final int initialSeconds;

  /// Shows the countdown sheet and returns `true` only if the countdown completes.
  static Future<bool> show(
    BuildContext context, {
    int initialSeconds = 3,
  }) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: false,
      builder: (_) => SosCountdownSheet(initialSeconds: initialSeconds),
    );
    return confirmed == true;
  }

  @override
  State<SosCountdownSheet> createState() => _SosCountdownSheetState();
}

class _SosCountdownSheetState extends State<SosCountdownSheet> {
  late int _secondsRemaining;
  StreamSubscription<int>? _ticker;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.initialSeconds;
    _ticker = Stream<int>.periodic(
      const Duration(seconds: 1),
      (tick) => widget.initialSeconds - tick - 1,
    ).listen((remaining) {
      if (!mounted) return;
      if (remaining <= 0) {
        _ticker?.cancel();
        HapticFeedback.heavyImpact().ignore();
        Navigator.of(context).pop(true);
      } else {
        HapticFeedback.selectionClick().ignore();
        setState(() => _secondsRemaining = remaining);
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return SafeArea(
      child: SingleChildScrollView(
        padding: AppDimensions.elderScreenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Icon(
              Icons.sos_rounded,
              size: AppDimensions.elderWakeHeroIconSize,
              color: semantics.emergency,
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Text(
              l10n.sosCountdownTitle(_secondsRemaining),
              textAlign: TextAlign.center,
              style: theme.textTheme.displayMedium?.copyWith(
                color: semantics.emergencyTextDark,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              l10n.sosCountdownSubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: AppDimensions.spaceLg),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppDimensions.elderMinTouchTarget,
              ),
              child: ElevatedButton.icon(
                key: const Key('sos_countdown_cancel_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: semantics.safe,
                  foregroundColor: semantics.onSafe,
                  minimumSize: const Size(
                    double.infinity,
                    AppDimensions.elderPrimaryButtonMinHeight,
                  ),
                ),
                onPressed: () {
                  _ticker?.cancel();
                  HapticFeedback.selectionClick().ignore();
                  Navigator.of(context).pop(false);
                },
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.sosCountdownCancelButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
