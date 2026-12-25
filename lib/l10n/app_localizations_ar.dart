// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'طمّني';

  @override
  String get foundationReadyTitle => 'تم تأسيس بنية تطبيق طمّني';

  @override
  String get foundationReadySubtitle =>
      'تم إعداد الهوية البصرية ونظام التصعيد والتخزين المشفّر بنجاح.';

  @override
  String get statusIdle => 'في انتظار موعد الاطمئنان اليومي';

  @override
  String get statusStage1Gentle => 'حان وقت الاطمئنان اليومي';

  @override
  String get statusStage2Reminder => 'تذكير إضافي لتأكيد الاطمئنان';

  @override
  String get statusStage3Urgent => 'تنبيه عاجل: يرجى الضغط لتأكيد الأمان';

  @override
  String get statusEscalatedEmergency => 'تم إبلاغ أفراد العائلة المتابعين';

  @override
  String get statusAcknowledged => 'تم التأكيد اليوم بنجاح';

  @override
  String get elderFamilyButton => 'العائلة';

  @override
  String elderNextAlarmTime(String time) {
    return 'الموعد اليومي القادم: $time';
  }

  @override
  String get elderIdleDescription =>
      'كل شيء هادئ الآن. يمكنك التأكيد مسبقاً في أي وقت.';

  @override
  String get elderAcknowledgedDescription =>
      'طابت أوقاتك! تم حفظ تأكيد اليوم وسيتم مزامنته مع عائلتك تلقائياً.';

  @override
  String get elderConfirmNowPrimaryButton => 'أنا بخير — تأكيد الاطمئنان';

  @override
  String get elderConfirmedReassuranceButton => 'تم التأكيد اليوم';

  @override
  String get elderCheckInConfirmedSnackbar => 'تم تسجيل اطمئنانك بنجاح';

  @override
  String get elderPermissionWarningTitle => 'إعدادات التنبيه غير مكتملة';

  @override
  String get elderPermissionWarningBody =>
      'لضمان رنين المنبه في موعده حتى أثناء سكون الهاتف، يرجى تفعيل الأذونات المطلوبة.';

  @override
  String get elderOpenPermissionsButton => 'مراجعة أذونات المنبه';

  @override
  String elderPairedWithLabel(String name) {
    return 'مرتبط مع: $name';
  }

  @override
  String get elderNotPairedLabel => 'لم يتم الربط مع فرد من العائلة بعد';

  @override
  String get wakeStage1Subtitle =>
      'صباح الخير، يرجى الضغط على الزر بالأسفل لطمأنة عائلتك بأنك بخير.';

  @override
  String get wakeStage2Subtitle =>
      'مرّ وقت التنبيه الأول. اضغط على الزر بالأسفل لإيقاف التذكير وطمأنة أهلك.';

  @override
  String get wakeStage3Subtitle =>
      'تنبيه عاجل قبل إبلاغ العائلة! اضغط فوراً على الزر الأخضر لتأكيد سلامتك.';

  @override
  String get wakeEmergencySubtitle =>
      'تم إرسال إشعار طوارئ إلى المتابعين. إذا كنت بخير، اضغط على الزر بالأسفل فوراً.';

  @override
  String get wakeOfflineBadge => 'يعمل حتى بدون اتصال بالإنترنت';

  @override
  String get permissionsScreenTitle => 'أذونات المنبه الموثوق';

  @override
  String get permissionsScreenSubtitle =>
      'تضمن هذه الإعدادات عمل المنبه بدقة حتى عند إغلاق الشاشة أو تفعيل توفير البطارية.';

  @override
  String get permissionNotificationsTitle => 'إشعارات المنبه والتنبيه الكامل';

  @override
  String get permissionNotificationsDesc =>
      'لإظهار شاشة الاطمئنان الكبيرة فور حلول الموعد.';

  @override
  String get permissionExactAlarmTitle => 'جدولة المنبه في الوقت الدقيق';

  @override
  String get permissionExactAlarmDesc =>
      'لتشغيل مراحل التصعيد في دقائقها المحددة دون تأخير.';

  @override
  String get permissionBatteryTitle => 'استثناء من تحسين البطارية';

  @override
  String get permissionBatteryDesc =>
      'لمنع النظام من إيقاف المنبه أثناء وضع السكون العميق (Doze).';

  @override
  String get permissionGrantedBadge => 'مفعّل';

  @override
  String get permissionEnableButton => 'تفعيل الآن';

  @override
  String get commonBack => 'رجوع';

  @override
  String get pairingScreenTitle => 'ربط العائلة وتبديل الوضع';

  @override
  String get pairingElderCardTitle => 'رمز ربط جهاز كبير السن';

  @override
  String get pairingSingleUseNotice =>
      'صالح لمرة واحدة فقط وينتهي خلال 10 دقائق.';

  @override
  String get pairingOtpLabel => 'رمز التحقق';

  @override
  String pairingExpiresAt(String time) {
    return 'ينتهي في: $time';
  }

  @override
  String get pairingGenerateCodeButton => 'إنشاء رمز ربط جديد';

  @override
  String get pairingCaregiverVerifyTitle => 'ربط حساب المتابع (العائلة)';

  @override
  String get pairingCaregiverNameLabel => 'اسم المتابع';

  @override
  String get pairingOtpInputLabel => 'أدخل رمز التحقق (6 أرقام)';

  @override
  String get pairingVerifyButton => 'تأكيد الربط الآمن';

  @override
  String pairingActiveSessionBadge(String name) {
    return 'مقترن مع المتابع: $name';
  }

  @override
  String get pairingUnpairButton => 'إلغاء الاقتران';

  @override
  String get pairingSuccessMessage => 'تم الربط الآمن بنجاح';

  @override
  String get pairingErrorInvalidOtp =>
      'رمز الربط غير صحيح أو لا يطابق الرمز النشط.';

  @override
  String get pairingErrorExpiredOtp =>
      'انتهت صلاحية رمز الربط (10 دقائق). أنشئ رمزاً جديداً.';

  @override
  String get pairingErrorUsedOtp =>
      'تم استخدام هذا الرمز مسبقاً. أنشئ رمزاً جديداً.';

  @override
  String get pairingErrorNameRequired => 'يرجى إدخال اسم المتابع أولاً.';

  @override
  String get modeSwitchSectionTitle => 'تبديل وضع الاستخدام';

  @override
  String get modeSwitchToCaregiver => 'فتح لوحة المتابع (العائلة)';

  @override
  String get modeSwitchToElder => 'العودة إلى وضع كبير السن';

  @override
  String get caregiverDashboardTitle => 'لوحة المتابع والعائلة';

  @override
  String get caregiverOpenPairingAction => 'الربط ووضع كبير السن';

  @override
  String get caregiverLockedTitle => 'الوصول مقيد بالربط الآمن (RBAC)';

  @override
  String get caregiverLockedBody =>
      'لا يمكن عرض سجلات الاطمئنان أو تعديل جدول المنبه أو جهات الطوارئ إلا بعد التحقق عبر رمز ربط صالح من جهاز كبير السن.';

  @override
  String get caregiverLockedAction => 'إتمام الربط عبر OTP / QR';

  @override
  String get caregiverLiveStatusTitle => 'حالة الاطمئنان ونبض الجهاز';

  @override
  String caregiverBatteryLabel(int percent) {
    return 'نسبة البطارية: $percent%';
  }

  @override
  String get caregiverLowBatteryWarning =>
      'تنبيه: بطارية هاتف كبير السن منخفضة (أقل من 15%).';

  @override
  String get caregiverDeviceOnline => 'متصل بالشبكة';

  @override
  String get caregiverDeviceOffline => 'غير متصل حالياً';

  @override
  String caregiverPendingSyncBadge(int count) {
    return 'بانتظار المزامنة: $count';
  }

  @override
  String get caregiverPrivacyLocationTitle => 'الخصوصية والموقع الجغرافي';

  @override
  String get caregiverPrivacyLocationRule =>
      'لا يُرسل الموقع الجغرافي إطلاقاً في الخلفية؛ يُتاح فقط أثناء التصعيد النشط غير المؤكد وبموافقة صريحة.';

  @override
  String get caregiverPrivacyLocationConsentLabel =>
      'السماح بمشاركة الموقع أثناء الطوارئ فقط';

  @override
  String get caregiverPrivacyLocationActive =>
      'مشاركة الموقع: نشطة (حالة تصعيد طارئة)';

  @override
  String get caregiverPrivacyLocationInactive =>
      'مشاركة الموقع: متوقفة لحماية الخصوصية';

  @override
  String get caregiverScheduleTitle => 'جدول المنبه اليومي والتصعيد';

  @override
  String caregiverDailyCheckInTime(String time) {
    return 'موعد الاطمئنان اليومي: $time';
  }

  @override
  String caregiverEscalationWindows(int m1, int m2, int m3) {
    return 'مراحل التصعيد: المرحلة 1 ($m1 د) ← المرحلة 2 ($m2 د) ← المرحلة 3 ($m3 د)';
  }

  @override
  String get caregiverEditTimeButton => 'تعديل الموعد اليومي';

  @override
  String get caregiverScheduleUpdatedMsg =>
      'تم تحديث جدول المنبه وتسجيله في سجل الأمان';

  @override
  String get caregiverContactsTitle => 'جهات اتصال الطوارئ (E.164)';

  @override
  String get caregiverAddContactButton => 'إضافة جهة طوارئ';

  @override
  String get caregiverNoContacts => 'لم تُضف جهات اتصال طوارئ بعد.';

  @override
  String get caregiverContactNameLabel => 'الاسم';

  @override
  String get caregiverContactRelationLabel => 'صلة القرابة';

  @override
  String get caregiverContactPhoneLabel =>
      'رقم الهاتف الدولي (مثال: +201012345678)';

  @override
  String get caregiverInvalidPhoneError =>
      'يجب إدخال رقم هاتف دولي صحيح بصيغة E.164 يبدأ بـ +.';

  @override
  String get caregiverSaveButton => 'حفظ';

  @override
  String get caregiverCancelButton => 'إلغاء';

  @override
  String get caregiverLogsTitle => 'سجل الاطمئنان والتدقيق الأمني';

  @override
  String get caregiverNoLogs => 'لا توجد سجلات مسجلة بعد.';

  @override
  String get caregiverSimulationTitle => 'أدوات التحقق ومحاكاة التصعيد';

  @override
  String get caregiverTriggerStage1Button => 'تجربة رنين المنبه (المرحلة 1)';

  @override
  String get caregiverAdvanceStageButton => 'تصعيد للمرحلة التالية';

  @override
  String get caregiverEmergencyAlertCooldownMsg =>
      'تم إرسال تنبيه الطوارئ. الحماية تمنع التكرار لمدة 5 دقائق.';

  @override
  String get caregiverEmergencyAlertSentMsg =>
      'تم تسجيل إرسال تنبيه الطوارئ لجهات الاتصال.';

  @override
  String get caregiverSyncNowButton => 'مزامنة الآن';

  @override
  String get caregiverSyncSuccessMsg =>
      'تمت مزامنة السجلات المعلقة مع الخادم بنجاح.';

  @override
  String get caregiverSyncNotConfiguredMsg =>
      'التطبيق يعمل حالياً محلياً (لم يتم ضبط رابط الخادم بعد).';

  @override
  String elderDailySlotsBadge(String slots) {
    return 'مواعيد الاطمئنان اليومية: $slots';
  }

  @override
  String get caregiverAddSlotButton => 'إضافة موعد آخر';

  @override
  String get caregiverIntervalPresetButton => 'توزيع تلقائي على فترات';

  @override
  String get caregiverPresetDialogTitle => 'اختيار فترات الاطمئنان اليومية';

  @override
  String get caregiverPreset2x => 'مرتان يومياً (09:00 و 21:00)';

  @override
  String get caregiverPreset3x =>
      '3 مرات يومياً كل 6 ساعات (09:00، 15:00، 21:00)';

  @override
  String get caregiverPreset4x =>
      '4 مرات يومياً كل 4 ساعات (09:00، 13:00، 17:00، 21:00)';

  @override
  String caregiverSlotOverlapError(int minutes) {
    return 'لا يمكن إضافة موعد قريب جداً؛ يجب ترك فاصل $minutes دقيقة على الأقل لمنع تداخل التصعيد.';
  }

  @override
  String get caregiverAutoDispatchNote =>
      'عند انتهاء مراحل أي موعد دون استجابة، يقوم الخادم تلقائياً بالاتصال الهاتفي وإرسال رسائل الطوارئ للأرقام أدناه بالترتيب.';

  @override
  String get caregiverContactTelegramLabel =>
      'معرّف تيليجرام للمكالمة الصوتية المجانية (اختياري: @username)';

  @override
  String get caregiverInvalidTelegramError =>
      'يرجى كتابة معرّف تيليجرام صحيح مثل @username أو تركه فارغاً.';

  @override
  String get caregiverFcmReadyBadge => 'إشعارات Firebase: مفعّلة';

  @override
  String get caregiverFcmPendingSetupBadge =>
      'إشعارات Firebase: بانتظار ملف الإعداد';

  @override
  String get appGateClockWarningTitle => 'توقيت الهاتف غير مضبوط بدقة';

  @override
  String appGateClockWarningBody(int minutes) {
    return 'تم رصد فرق قدره $minutes دقيقة بين ساعة هاتفك والتوقيت الصحيح. يرجى تفعيل «التاريخ والوقت التلقائي» من إعدادات الهاتف لضمان رنين منبه الاطمئنان في موعده الدقيق.';
  }

  @override
  String get appGateRecheckButton => 'إعادة الفحص الآن';

  @override
  String get appGateContinueAnywayButton => 'المتابعة الآن';

  @override
  String get appGateMaintenanceTitle => 'الخدمة في صيانة دورية مؤقتة';

  @override
  String get appGateMaintenanceDefaultBody =>
      'نعمل حالياً على تحسين خدمة طمّني. يمكنك الاستمرار في استخدام منبه الاطمئنان المحلي بدون إنترنت.';

  @override
  String get appGateUpdateRequiredTitle => 'يرجى تحديث تطبيق طمّني';

  @override
  String appGateUpdateRequiredBody(String minVersion, String latestVersion) {
    return 'إصدارك الحالي قديم مقارنة بالحد الأدنى المطلوب ($minVersion). يرجى التحديث إلى الإصدار $latestVersion لضمان استمرار المزامنة والتنبيهات.';
  }

  @override
  String get appGateContinueOfflineButton => 'المتابعة للوضع المحلي';

  @override
  String get appGateBiometricTitle => 'لوحة المتابع محمية بالبصمة';

  @override
  String get appGateBiometricBody =>
      'لضمان عدم تعديل المواعيد أو جهات الطوارئ بالخطأ، يرجى تأكيد هويتك بالبصمة أو الوجه للمتابعة.';

  @override
  String get appGateBiometricReason =>
      'تأكيد الهوية لفتح لوحة المتابع في تطبيق طمّني';

  @override
  String get appGateBiometricUnlockButton => 'فتح بالبصمة / Face ID';

  @override
  String get appGateBiometricFailedMsg =>
      'لم يتم التحقق من الهوية. حاول مرة أخرى.';

  @override
  String get caregiverBiometricTitle => 'القفل البيومتري للوحة المتابع';

  @override
  String get caregiverBiometricRule =>
      'يحمي إعدادات المواعيد وجهات الطوارئ بالبصمة أو Face ID، بينما يظل وضع كبير السن مفتوحاً فوراً للطوارئ.';

  @override
  String get caregiverBiometricSwitchLabel => 'تفعيل القفل بالبصمة / Face ID';

  @override
  String get caregiverBiometricUnavailableNote =>
      'المصادقة الحيوية غير مفعّلة أو غير مدعومة على هذا الجهاز حالياً.';

  @override
  String get caregiverBiometricEnabledMsg =>
      'تم تفعيل القفل البيومتري للوحة المتابع';

  @override
  String get caregiverBiometricDisabledMsg =>
      'تم إيقاف القفل البيومتري للوحة المتابع';
}
