import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/repositories/check_in_state_repository_impl.dart';

/// Background isolate callback triggered by native `AndroidAlarmManager` on wake/Doze.
@pragma('vm:entry-point')
Future<void> tameniBackgroundAlarmCallback(int alarmId) async {
  const logTag = 'TameniBgAlarm';
  try {
    WidgetsFlutterBinding.ensureInitialized();
    final repository = CheckInStateRepositoryImpl(
      localDataSource: CheckInLocalDataSource(
        secureStorage: FlutterSecureStorageService(),
      ),
    );
    final reconciled = await repository.reconcileCycle(
      now: DateTime.now().toUtc(),
    );
    AppLogger.info(
      logTag,
      'Reconciled alarmId=$alarmId -> stage=${reconciled?.currentStage.code}',
    );
  } catch (error, stackTrace) {
    AppLogger.error(
      logTag,
      'Background alarm callback failed for alarmId=$alarmId',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

Future<void> initializeAndroidAlarmManager() async {
  await AndroidAlarmManager.initialize();
}

Future<void> scheduleAndroidExactWakeAlarm({
  required DateTime whenLocal,
  required int alarmId,
}) async {
  await AndroidAlarmManager.oneShotAt(
    whenLocal,
    alarmId,
    tameniBackgroundAlarmCallback,
    exact: true,
    allowWhileIdle: true,
    wakeup: true,
    rescheduleOnReboot: true,
  );
}

Future<void> cancelAndroidExactWakeAlarm(int alarmId) async {
  await AndroidAlarmManager.cancel(alarmId);
}
