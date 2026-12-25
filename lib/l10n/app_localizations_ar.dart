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

  @override
  String wakeCountdownMinutesRemaining(int minutes) {
    return 'الوقت المتبقي قبل التصعيد وإبلاغ العائلة: $minutes دقيقة';
  }

  @override
  String get caregiverReminderStyleLabel => 'أسلوب تذكير الاطمئنان اليومي';

  @override
  String get caregiverReminderStyleCall => 'مكالمة بملء الشاشة';

  @override
  String get caregiverReminderStyleNotification => 'إشعار قياسي';

  @override
  String caregiverStage2DelayLabel(int hours) {
    return 'المرحلة الثانية (إرسال الرسائل الشخصية بعد عدم الرد): $hours ساعة';
  }

  @override
  String caregiverStage2HoursOption(int hours) {
    return '$hours ساعة';
  }

  @override
  String get caregiverContactPersonalMsgLabel =>
      'رسالة شخصية خاصة لهذه الجهة (تُرسل في المرحلة الثانية فقط — اختياري)';

  @override
  String get caregiverPersonalMessageSavedBadge => 'رسالة شخصية مشفّرة محفوظة';

  @override
  String get elderSosButtonLabel => 'استغاثة طارئة (SOS)';

  @override
  String sosCountdownTitle(int seconds) {
    return 'إرسال استغاثة خلال $seconds ثوانٍ...';
  }

  @override
  String get sosCountdownSubtitle =>
      'إذا ضغطت بالخطأ، اضغط على زر الإلغاء الأخضر فوراً.';

  @override
  String get sosCountdownCancelButton => 'إلغاء — أنا بخير';

  @override
  String get sosQuotaExceededMsg =>
      'تم استهلاك الحد اليومي للاستغاثة (مرتان خلال 24 ساعة).';

  @override
  String get sosActiveTitle => 'وضع الاستغاثة النشط (SOS)';

  @override
  String get sosActiveSubtitle =>
      'تم إبلاغ جهات اتصال الطوارئ بنشاط الاستغاثة. اضغط بالأسفل فور شعورك بالأمان.';

  @override
  String sosActiveRemainingMinutes(int minutes) {
    return 'المدة المتبقية للاستغاثة النشطة: $minutes دقيقة';
  }

  @override
  String get sosActiveNearbyBroadcastBadge => 'البث للمستخدمين القريبين مفعّل';

  @override
  String get sosActiveResolveButton => 'أنا بخير الآن — إنهاء الاستغاثة';

  @override
  String get sosCallEmergencyPoliceButton => 'الاتصال بشرطة النجدة (122)';

  @override
  String get nearbySosScreenTitle => 'الاستغاثة للقريبين (Nearby SOS)';

  @override
  String get nearbySosRefreshAction => 'تحديث القريبين';

  @override
  String get nearbySosPrivacyTitle => 'إعدادات البث للمستخدمين القريبين';

  @override
  String get nearbySosPrivacyDesc =>
      'خيار اختياري تماماً؛ عند تفعيله فقط يتم بث استغاثتك لمستخدمي التطبيق المحيطين بك أثناء حالة SOS النشطة.';

  @override
  String get nearbySosBroadcastSwitchLabel => 'السماح ببث الاستغاثة للمحيطين';

  @override
  String get nearbySosSharePhoneSwitchLabel =>
      'مشاركة رقم الهاتف مع القريبين أثناء الاستغاثة فقط';

  @override
  String get nearbySosScanNowButton => 'فحص الاستغاثات القريبة الآن';

  @override
  String get nearbySosNoAlerts => 'لا توجد استغاثات نشطة قريبة منك حالياً.';

  @override
  String nearbySosDistanceMeters(int meters) {
    return 'المسافة التقريبية: $meters متر';
  }

  @override
  String get nearbySosSafetyReminder =>
      'تذكير أمان: حافظ على سلامتك الشخصية وتواصل مع شرطة النجدة (122) عند الحاجة.';

  @override
  String get nearbySosOpenMapsButton => 'فتح الاتجاهات في Google Maps';

  @override
  String get nearbySosCallRequesterButton => 'الاتصال بالمستغيث';

  @override
  String get nearbySosReportAbuseButton => 'إبلاغ عن إساءة استخدام';

  @override
  String get nearbySosReportSuccessMsg => 'تم استلام البلاغ وتسجيله للمراجعة.';

  @override
  String get nearbySosReportFailedMsg => 'تعذر إرسال البلاغ حالياً.';

  @override
  String get oemGuideTitle => 'إرشادات تشغيل المنبه على هواتف المصنّعين';

  @override
  String get oemGuideSubtitle =>
      'بعض الهواتف توقف المنبهات في الخلفية تلقائياً؛ اتبع خطوات نوع هاتفك لضمان الرنين فوق شاشة القفل:';

  @override
  String get oemHuaweiTitle => 'Huawei / Honor (هواوي / هونر)';

  @override
  String get oemHuaweiSteps =>
      'الإعدادات ← البطارية ← تشغيل التطبيقات (App Launch) ← أوقف «إدارة تلقائية» لتطبيق طمّني وفعّل التشغيل التلقائي والعمل في الخلفية.';

  @override
  String get oemXiaomiTitle => 'Xiaomi / Redmi / POCO (شاومي)';

  @override
  String get oemXiaomiSteps =>
      'الإعدادات ← التطبيقات ← طمّني ← فعّل «التشغيل التلقائي (Autostart)» + «العرض على شاشة القفل» + «فتح النوافذ في الخلفية».';

  @override
  String get oemOppoVivoTitle => 'Oppo / Realme / Vivo (أوبو / ريلمي / فيفو)';

  @override
  String get oemOppoVivoSteps =>
      'الإعدادات ← إدارة التطبيقات ← طمّني ← استهلاك البطارية ← السماح بالنشاط في الخلفية والتشغيل التلقائي.';

  @override
  String get oemSamsungTitle => 'Samsung (سامسونج)';

  @override
  String get oemSamsungSteps =>
      'الإعدادات ← التطبيقات ← طمّني ← البطارية ← اختر «غير مقيد (Unrestricted)».';

  @override
  String get onboardingScreenTitle => 'الدليل التفاعلي لتطبيق طمّني';

  @override
  String get onboardingStep1Title => 'اطمئنان يومي بضغطة واحدة';

  @override
  String get onboardingStep1Body =>
      'كل يوم في الموعد المحدد، اضغط على الزر الأخضر «أنا بخير» لطمأنة عائلتك بدون تعقيد وحتى بدون إنترنت.';

  @override
  String get onboardingStep2Title => 'تصعيد تدريجي ذكي عند عدم الرد';

  @override
  String get onboardingStep2Body =>
      'إذا لم يتم الرد على التنبيه الأول، يتصاعد المنبه تلقائياً ثم يتولى السيرفر إبلاغ الأهل وإرسال رابط الحالة المؤقت.';

  @override
  String get onboardingStep3Title => 'استغاثة فورية آمنة (SOS)';

  @override
  String get onboardingStep3Body =>
      'في الطوارئ، زر SOS يبدأ عدّاً تنازلياً 3 ثوانٍ لإلغاء أي ضغطة غير مقصودة ثم يبلّغ الأهل فوراً.';

  @override
  String get onboardingStep4Title => 'خصوصية صارمة وحماية للبيانات';

  @override
  String get onboardingStep4Body =>
      'لا يوجد تتبع مستمر للموقع؛ يُستخدم الموقع فقط أثناء الطوارئ بموافقة صريحة، وتُلغى الروابط فور التأكيد.';

  @override
  String get onboardingTestSoundButton => 'تجربة صوت التنبيه';

  @override
  String get onboardingNextButton => 'التالي';

  @override
  String get onboardingFinishButton => 'ابدأ استخدام طمّني';

  @override
  String get notificationsScreenTitle => 'سجل الإشعارات والتنبيهات';

  @override
  String get notificationsMarkAllReadButton => 'تعليم الكل كمقروء';

  @override
  String get notificationsEmptyText => 'لا توجد إشعارات مسجلة حالياً.';

  @override
  String get privacyPolicyScreenTitle => 'سياسة الخصوصية وشروط الاستخدام';

  @override
  String get privacySectionLocationTitle => 'الموقع الجغرافي للطوارئ فقط';

  @override
  String get privacySectionLocationBody =>
      'لا يقوم تطبيق طمّني بأي تتبع مستمر في الخلفية. يُلتقط الموقع فقط بموافقة صريحة أثناء التصعيد الطارئ غير المؤكد أو عند تأكيد استغاثة SOS، ويُلغى رابط الحالة فور ضغط «أنا بخير».';

  @override
  String get privacySectionStorageTitle => 'التخزين المشفّر والرسائل الشخصية';

  @override
  String get privacySectionStorageBody =>
      'جميع التوكنات وجهات الاتصال والرسائل الشخصية محفوظة داخل التخزين المشفّر للنظام (Android Keystore / iOS Keychain) مع تعطيل النسخ الاحتياطي غير المشفّر، وتتم المزامنة حصراً عبر HTTPS/TLS.';

  @override
  String get privacySectionNearbyTitle =>
      'البث للمستخدمين القريبين (Nearby SOS)';

  @override
  String get privacySectionNearbyBody =>
      'ميزة اختيارية بالكامل متوقفة افتراضياً. مشاركة رقم الهاتف مع القريبين تتطلب موافقة مستقلة وتنتهي تلقائياً بانتهاء الاستغاثة.';

  @override
  String get privacySectionDeletionTitle =>
      'الاحتفاظ بالبيانات وحذف الحساب النهائي';

  @override
  String get privacySectionDeletionBody =>
      'يمكنك في أي وقت تسجيل الخروج لإبطال الجلسة فوراً أو حذف الحساب بالكامل من شاشة الملف الشخصي، مما يمسح جميع السجلات والجهات والدورات نهائياً.';

  @override
  String get accountScreenTitle => 'الملف الشخصي واللغة والحساب';

  @override
  String get accountProfileSectionTitle => 'بيانات الملف الشخصي';

  @override
  String get accountDeviceNameLabel => 'اسم جهاز كبير السن';

  @override
  String get accountFullNameLabel => 'الاسم الكامل (اختياري)';

  @override
  String get accountAgeLabel => 'العمر (اختياري)';

  @override
  String get accountPhoneLabel => 'رقم الهاتف الدولي E.164 (اختياري)';

  @override
  String get accountGenderMale => 'ذكر';

  @override
  String get accountGenderFemale => 'أنثى';

  @override
  String get accountSavedSuccessMsg => 'تم حفظ بيانات الملف الشخصي بنجاح.';

  @override
  String get languageSectionTitle => 'لغة التطبيق';

  @override
  String get accountSecurityZoneTitle => 'أمان الجلسة وحذف الحساب';

  @override
  String get accountLogoutButton => 'تسجيل الخروج وإبطال الجلسة';

  @override
  String get accountLoggedOutMsg => 'تم تسجيل الخروج وإبطال الجلسة بنجاح.';

  @override
  String get accountDeleteButton => 'حذف الحساب نهائياً';

  @override
  String get accountDeleteConfirmTitle => 'تأكيد الحذف النهائي للحساب';

  @override
  String get accountDeleteConfirmBody =>
      'سيؤدي هذا إلى حذف جميع المواعيد وجهات الطوارئ والسجلات نهائياً ولا يمكن التراجع عنه.';

  @override
  String get accountDeletedSuccessMsg => 'تم حذف الحساب وجميع بياناته نهائياً.';

  @override
  String get supportScreenTitle => 'الدعم الفني والتذاكر';

  @override
  String get supportNewTicketButton => 'تذكرة جديدة';

  @override
  String get supportEmptyText =>
      'لا توجد تذاكر دعم فني حالياً. يمكنك فتح تذكرة إذا واجهت أي مشكلة.';

  @override
  String get supportStatusNew => 'جديدة';

  @override
  String get supportStatusInProgress => 'قيد المعالجة';

  @override
  String get supportStatusResolved => 'تم الحل';

  @override
  String get supportStatusClosed => 'مغلقة';

  @override
  String get supportTypeAlarm => 'مشكلة في المنبه أو المواعيد';

  @override
  String get supportTypeSos => 'مشكلة في الاستغاثة SOS';

  @override
  String get supportTypePairing => 'مشكلة في ربط العائلة';

  @override
  String get supportTypeAccount => 'الحساب والخصوصية';

  @override
  String get supportTypeSuggestion => 'اقتراح تحسين';

  @override
  String get supportSubjectLabel => 'عنوان المشكلة';

  @override
  String get supportMessageLabel => 'تفاصيل المشكلة';

  @override
  String get supportSendButton => 'إرسال';

  @override
  String get supportReplyHint => 'اكتب ردك هنا...';

  @override
  String get supportCreatedSuccessMsg => 'تم إرسال تذكرة الدعم الفني بنجاح.';

  @override
  String get supportPendingOpenTicketError =>
      'لديك تذكرة مفتوحة بانتظار الرد؛ يمكنك الرد داخلها مباشرة.';

  @override
  String get supportSubmitFailedMsg => 'تعذر إرسال التذكرة حالياً.';

  @override
  String get donationsScreenTitle => 'دعم استمرار خدمة طمّني';

  @override
  String get donationsHeaderTitle => 'ساهم في إبقاء طمّني مجانياً لكبار السن';

  @override
  String get donationsHeaderSubtitle =>
      'مساهمتك الاختيارية تساعد في تغطية تكلفة السيرفرات وتنبيهات ومكالمات الطوارئ.';

  @override
  String get donationsManualTransferTitle =>
      'توثيق تحويل يدوي (InstaPay / Vodafone Cash)';

  @override
  String get donationsReferenceLabel => 'رقم المرجع / العملية';

  @override
  String get donationsNoteLabel => 'ملاحظة اختيارية';

  @override
  String get donationsSubmitReceiptButton => 'إرسال الإيصال للمراجعة';

  @override
  String get donationsReferenceRequiredError =>
      'يرجى إدخال رقم عملية صحيح (4 أحرف على الأقل).';

  @override
  String get donationsSubmittedSuccessMsg =>
      'شكراً لدعمك! تم تسجيل الإيصال للمراجعة في سجل التدقيق.';

  @override
  String get donationsSubmittedFailedMsg => 'تعذر إرسال الإيصال حالياً.';

  @override
  String get caregiverServicesHubTitle => 'الأدوات والخدمات الإضافية';

  @override
  String get caregiverLockNotificationSwitchLabel =>
      'تفعيل زر SOS الدائم على شاشة القفل (Android)';

  @override
  String get caregiverOpenOemGuideButton => 'أذونات المصنّعين والبطارية';

  @override
  String get caregiverOpenAccountButton => 'الملف الشخصي واللغة والحساب';

  @override
  String get caregiverOpenSupportButton => 'الدعم الفني والتذاكر';

  @override
  String get caregiverOpenDonationsButton => 'دعم استمرار الخدمة';

  @override
  String get caregiverOpenOnboardingButton => 'الدليل التفاعلي';

  @override
  String get caregiverOpenPrivacyButton => 'سياسة الخصوصية والشروط';

  @override
  String get caregiverOpenNotificationsButton => 'سجل الإشعارات';

  @override
  String get caregiverOpenNearbySosButton => 'الاستغاثة للقريبين (Nearby SOS)';

  @override
  String get nationalIdScreenTitle => 'التسجيل والدخول بالرقم القومي';

  @override
  String get nationalIdPrivacyNotice =>
      'خصوصية مشددة: يتم تشفير الرقم القومي المصري بتجزئة SHA-256 آمنة ولا يُخزّن أو يُعرض أبداً بشكله الكامل.';

  @override
  String get nationalIdCurrentRegisteredLabel => 'الرقم القومي المسجّل';

  @override
  String get nationalIdAccountCardSubtitle =>
      'سجّل بالرقم القومي المصري (14 رقماً) لحفظ حسابك ومواعيدك وربط العائلة بسهولة عبر أكثر من هاتف.';

  @override
  String get nationalIdOpenScreenButton => 'التسجيل / الدخول بالرقم القومي';

  @override
  String get nationalIdRegisterTab => 'إنشاء حساب جديد';

  @override
  String get nationalIdLoginTab => 'تسجيل الدخول';

  @override
  String get nationalIdFullNameLabel => 'الاسم الكامل';

  @override
  String get nationalIdFieldLabel => 'الرقم القومي المصري (14 رقماً)';

  @override
  String get nationalIdFieldHint => 'مثال: 28506150101234';

  @override
  String nationalIdPreviewAgeGender(int age, String gender) {
    return 'العمر: $age سنة • النوع: $gender';
  }

  @override
  String get nationalIdPinLabel => 'الرقم السري (4 أرقام أو أكثر)';

  @override
  String get nationalIdPinHint => 'أدخل رقماً سرياً تحفظه لتسجيل الدخول لاحقاً';

  @override
  String get nationalIdRegisterButton => 'إنشاء الحساب بالرقم القومي';

  @override
  String get nationalIdLoginButton => 'تسجيل الدخول بالرقم القومي';

  @override
  String get nationalIdRegisterSuccessMsg =>
      'تم إنشاء الحساب بالرقم القومي وحفظ بياناتك بنجاح.';

  @override
  String get nationalIdLoginSuccessMsg =>
      'تم تسجيل الدخول واستعادة حسابك ومواعيدك بنجاح.';

  @override
  String get nationalIdErrorNameRequired => 'يرجى إدخال الاسم الكامل أولاً.';

  @override
  String get nationalIdErrorInvalidId =>
      'الرقم القومي المصري غير صحيح؛ يجب أن يتكون من 14 رقماً صحيحاً (تاريخ ميلاد ومحافظة).';

  @override
  String get nationalIdErrorInvalidPin =>
      'يرجى إدخال رقم سري لا يقل عن 4 أحرف أو أرقام.';

  @override
  String get nationalIdErrorAlreadyRegistered =>
      'هذا الرقم القومي مسجّل بالفعل؛ تم تحويلك لتسجيل الدخول.';

  @override
  String get nationalIdErrorInvalidCredentials =>
      'الرقم القومي أو الرقم السري غير صحيح.';

  @override
  String get nationalIdErrorNetwork =>
      'تعذر الاتصال بالسيرفر حالياً؛ تأكد من الإنترنت وحاول مجدداً.';

  @override
  String get blockedScreenTitle => 'الحساب موقوف مؤقتاً';

  @override
  String get blockedScreenHeading => 'تم تعليق هذا الحساب مؤقتاً';

  @override
  String get blockedScreenDefaultReason =>
      'تم تقييد الوصول لهذا الحساب لأسباب أمنية. يمكنك التواصل مع الدعم الفني لمراجعة الحالة.';

  @override
  String pairingMonitoringElderLabel(String elderName) {
    return 'جاري متابعة: $elderName';
  }

  @override
  String get pairingLinkedFamilyTitle => 'أفراد العائلة المرتبطون بهذا الهاتف';

  @override
  String get pairingOfflineTokenWarning =>
      'تنبيه: تعذر الاتصال بالسيرفر، هذا الرمز محلي فقط ولن يعمل على هاتف آخر. تأكد من الإنترنت ثم أعد إنشاء الرمز.';

  @override
  String get pairingOtpCopiedMsg => 'تم نسخ رمز الربط (6 أرقام).';

  @override
  String get pairingCopyOtpButton => 'نسخ الرمز';

  @override
  String get pairingQrCopiedMsg => 'تم نسخ رابط QR للربط.';

  @override
  String get pairingCopyQrLinkButton => 'نسخ رابط QR';

  @override
  String get pairingTwoPhoneHint =>
      'على هاتف كبير السن اضغط «إنشاء رمز ربط جديد»، ثم أدخل اسمك والـ 6 أرقام هنا على هاتفك للربط الفوري عبر الإنترنت.';

  @override
  String get pairingAdvancedOptionsToggle =>
      'خيارات إضافية (الرقم القومي أو لصق رابط QR)';

  @override
  String get pairingOptionalElderNidLabel =>
      'الرقم القومي لكبير السن (اختياري للتحقق الإضافي)';

  @override
  String get pairingOptionalQrPasteLabel =>
      'لصق رابط QR (اختياري: tameni://pair?...)';

  @override
  String get pairingPasteClipboardTooltip => 'لصق من الحافظة';

  @override
  String get pairingErrorNetwork =>
      'تعذر الاتصال بالسيرفر لتأكيد الرمز. تأكد من الإنترنت وحاول مرة أخرى.';

  @override
  String get caregiverRefreshRemoteTooltip => 'تحديث حالة كبير السن من السيرفر';

  @override
  String caregiverActiveRemoteSosBanner(String elderName) {
    return 'استغاثة طارئة SOS نشطة الآن من هاتف $elderName!';
  }

  @override
  String caregiverLastLiveSyncBadge(String time) {
    return 'آخر تحديث مباشر: $time';
  }

  @override
  String get wakeIncomingCallBadge => 'مكالمة اطمئنان واردة — جاري الرنين...';

  @override
  String get wakeReturnToDashboardButton => 'العودة للوحة المتابع';

  @override
  String caregiverSlotsCountBadge(int count, int max) {
    return '$count من $max مواعيد';
  }

  @override
  String get caregiverTapSlotToEditHint =>
      'اضغط على أي موعد لتعديله، أو اضغط × لحذفه، ويمكنك إضافة حتى 12 موعداً يومياً.';

  @override
  String get caregiverEscalationSpeedLabel => 'سرعة التصعيد بين المراحل';

  @override
  String get caregiverSpeedFastTest => 'سريع للتجربة (2د/2د/2د)';

  @override
  String get caregiverSpeedMedium => 'متوسط (10د/10د/10د)';

  @override
  String get caregiverSpeedStandard => 'قياسي (30د/15د/15د)';

  @override
  String get caregiverQuickTestIn1MinButton => 'منبه تجريبي بعد دقيقة';

  @override
  String caregiverQuickTestScheduledMsg(String time) {
    return 'تم ضبط منبه حقيقي في $time — انتظر دقيقة وستبدأ المكالمة الوهمية والصوت تلقائياً.';
  }
}
