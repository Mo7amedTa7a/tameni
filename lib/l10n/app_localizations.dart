import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'طمّني'**
  String get appTitle;

  /// No description provided for @foundationReadyTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تأسيس بنية تطبيق طمّني'**
  String get foundationReadyTitle;

  /// No description provided for @foundationReadySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إعداد الهوية البصرية ونظام التصعيد والتخزين المشفّر بنجاح.'**
  String get foundationReadySubtitle;

  /// No description provided for @statusIdle.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار موعد الاطمئنان اليومي'**
  String get statusIdle;

  /// No description provided for @statusStage1Gentle.
  ///
  /// In ar, this message translates to:
  /// **'حان وقت الاطمئنان اليومي'**
  String get statusStage1Gentle;

  /// No description provided for @statusStage2Reminder.
  ///
  /// In ar, this message translates to:
  /// **'تذكير إضافي لتأكيد الاطمئنان'**
  String get statusStage2Reminder;

  /// No description provided for @statusStage3Urgent.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه عاجل: يرجى الضغط لتأكيد الأمان'**
  String get statusStage3Urgent;

  /// No description provided for @statusEscalatedEmergency.
  ///
  /// In ar, this message translates to:
  /// **'تم إبلاغ أفراد العائلة المتابعين'**
  String get statusEscalatedEmergency;

  /// No description provided for @statusAcknowledged.
  ///
  /// In ar, this message translates to:
  /// **'تم التأكيد اليوم بنجاح'**
  String get statusAcknowledged;

  /// No description provided for @elderFamilyButton.
  ///
  /// In ar, this message translates to:
  /// **'العائلة'**
  String get elderFamilyButton;

  /// No description provided for @elderNextAlarmTime.
  ///
  /// In ar, this message translates to:
  /// **'الموعد اليومي القادم: {time}'**
  String elderNextAlarmTime(String time);

  /// No description provided for @elderIdleDescription.
  ///
  /// In ar, this message translates to:
  /// **'كل شيء هادئ الآن. يمكنك التأكيد مسبقاً في أي وقت.'**
  String get elderIdleDescription;

  /// No description provided for @elderAcknowledgedDescription.
  ///
  /// In ar, this message translates to:
  /// **'طابت أوقاتك! تم حفظ تأكيد اليوم وسيتم مزامنته مع عائلتك تلقائياً.'**
  String get elderAcknowledgedDescription;

  /// No description provided for @elderConfirmNowPrimaryButton.
  ///
  /// In ar, this message translates to:
  /// **'أنا بخير — تأكيد الاطمئنان'**
  String get elderConfirmNowPrimaryButton;

  /// No description provided for @elderConfirmedReassuranceButton.
  ///
  /// In ar, this message translates to:
  /// **'تم التأكيد اليوم'**
  String get elderConfirmedReassuranceButton;

  /// No description provided for @elderCheckInConfirmedSnackbar.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل اطمئنانك بنجاح'**
  String get elderCheckInConfirmedSnackbar;

  /// No description provided for @elderPermissionWarningTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات التنبيه غير مكتملة'**
  String get elderPermissionWarningTitle;

  /// No description provided for @elderPermissionWarningBody.
  ///
  /// In ar, this message translates to:
  /// **'لضمان رنين المنبه في موعده حتى أثناء سكون الهاتف، يرجى تفعيل الأذونات المطلوبة.'**
  String get elderPermissionWarningBody;

  /// No description provided for @elderOpenPermissionsButton.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة أذونات المنبه'**
  String get elderOpenPermissionsButton;

  /// No description provided for @elderPairedWithLabel.
  ///
  /// In ar, this message translates to:
  /// **'مرتبط مع: {name}'**
  String elderPairedWithLabel(String name);

  /// No description provided for @elderNotPairedLabel.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم الربط مع فرد من العائلة بعد'**
  String get elderNotPairedLabel;

  /// No description provided for @wakeStage1Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير، يرجى الضغط على الزر بالأسفل لطمأنة عائلتك بأنك بخير.'**
  String get wakeStage1Subtitle;

  /// No description provided for @wakeStage2Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'مرّ وقت التنبيه الأول. اضغط على الزر بالأسفل لإيقاف التذكير وطمأنة أهلك.'**
  String get wakeStage2Subtitle;

  /// No description provided for @wakeStage3Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه عاجل قبل إبلاغ العائلة! اضغط فوراً على الزر الأخضر لتأكيد سلامتك.'**
  String get wakeStage3Subtitle;

  /// No description provided for @wakeEmergencySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال إشعار طوارئ إلى المتابعين. إذا كنت بخير، اضغط على الزر بالأسفل فوراً.'**
  String get wakeEmergencySubtitle;

  /// No description provided for @wakeOfflineBadge.
  ///
  /// In ar, this message translates to:
  /// **'يعمل حتى بدون اتصال بالإنترنت'**
  String get wakeOfflineBadge;

  /// No description provided for @permissionsScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'أذونات المنبه الموثوق'**
  String get permissionsScreenTitle;

  /// No description provided for @permissionsScreenSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تضمن هذه الإعدادات عمل المنبه بدقة حتى عند إغلاق الشاشة أو تفعيل توفير البطارية.'**
  String get permissionsScreenSubtitle;

  /// No description provided for @permissionNotificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات المنبه والتنبيه الكامل'**
  String get permissionNotificationsTitle;

  /// No description provided for @permissionNotificationsDesc.
  ///
  /// In ar, this message translates to:
  /// **'لإظهار شاشة الاطمئنان الكبيرة فور حلول الموعد.'**
  String get permissionNotificationsDesc;

  /// No description provided for @permissionExactAlarmTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدولة المنبه في الوقت الدقيق'**
  String get permissionExactAlarmTitle;

  /// No description provided for @permissionExactAlarmDesc.
  ///
  /// In ar, this message translates to:
  /// **'لتشغيل مراحل التصعيد في دقائقها المحددة دون تأخير.'**
  String get permissionExactAlarmDesc;

  /// No description provided for @permissionBatteryTitle.
  ///
  /// In ar, this message translates to:
  /// **'استثناء من تحسين البطارية'**
  String get permissionBatteryTitle;

  /// No description provided for @permissionBatteryDesc.
  ///
  /// In ar, this message translates to:
  /// **'لمنع النظام من إيقاف المنبه أثناء وضع السكون العميق (Doze).'**
  String get permissionBatteryDesc;

  /// No description provided for @permissionGrantedBadge.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get permissionGrantedBadge;

  /// No description provided for @permissionEnableButton.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الآن'**
  String get permissionEnableButton;

  /// No description provided for @commonBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get commonBack;

  /// No description provided for @pairingScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط العائلة وتبديل الوضع'**
  String get pairingScreenTitle;

  /// No description provided for @pairingElderCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز ربط جهاز كبير السن'**
  String get pairingElderCardTitle;

  /// No description provided for @pairingSingleUseNotice.
  ///
  /// In ar, this message translates to:
  /// **'صالح لمرة واحدة فقط وينتهي خلال 10 دقائق.'**
  String get pairingSingleUseNotice;

  /// No description provided for @pairingOtpLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get pairingOtpLabel;

  /// No description provided for @pairingExpiresAt.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي في: {time}'**
  String pairingExpiresAt(String time);

  /// No description provided for @pairingGenerateCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء رمز ربط جديد'**
  String get pairingGenerateCodeButton;

  /// No description provided for @pairingCaregiverVerifyTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط حساب المتابع (العائلة)'**
  String get pairingCaregiverVerifyTitle;

  /// No description provided for @pairingCaregiverNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم المتابع'**
  String get pairingCaregiverNameLabel;

  /// No description provided for @pairingOtpInputLabel.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق (6 أرقام)'**
  String get pairingOtpInputLabel;

  /// No description provided for @pairingVerifyButton.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الربط الآمن'**
  String get pairingVerifyButton;

  /// No description provided for @pairingActiveSessionBadge.
  ///
  /// In ar, this message translates to:
  /// **'مقترن مع المتابع: {name}'**
  String pairingActiveSessionBadge(String name);

  /// No description provided for @pairingUnpairButton.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الاقتران'**
  String get pairingUnpairButton;

  /// No description provided for @pairingSuccessMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم الربط الآمن بنجاح'**
  String get pairingSuccessMessage;

  /// No description provided for @pairingErrorInvalidOtp.
  ///
  /// In ar, this message translates to:
  /// **'رمز الربط غير صحيح أو لا يطابق الرمز النشط.'**
  String get pairingErrorInvalidOtp;

  /// No description provided for @pairingErrorExpiredOtp.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية رمز الربط (10 دقائق). أنشئ رمزاً جديداً.'**
  String get pairingErrorExpiredOtp;

  /// No description provided for @pairingErrorUsedOtp.
  ///
  /// In ar, this message translates to:
  /// **'تم استخدام هذا الرمز مسبقاً. أنشئ رمزاً جديداً.'**
  String get pairingErrorUsedOtp;

  /// No description provided for @pairingErrorNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال اسم المتابع أولاً.'**
  String get pairingErrorNameRequired;

  /// No description provided for @modeSwitchSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'تبديل وضع الاستخدام'**
  String get modeSwitchSectionTitle;

  /// No description provided for @modeSwitchToCaregiver.
  ///
  /// In ar, this message translates to:
  /// **'فتح لوحة المتابع (العائلة)'**
  String get modeSwitchToCaregiver;

  /// No description provided for @modeSwitchToElder.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى وضع كبير السن'**
  String get modeSwitchToElder;

  /// No description provided for @caregiverDashboardTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المتابع والعائلة'**
  String get caregiverDashboardTitle;

  /// No description provided for @caregiverOpenPairingAction.
  ///
  /// In ar, this message translates to:
  /// **'الربط ووضع كبير السن'**
  String get caregiverOpenPairingAction;

  /// No description provided for @caregiverLockedTitle.
  ///
  /// In ar, this message translates to:
  /// **'الوصول مقيد بالربط الآمن (RBAC)'**
  String get caregiverLockedTitle;

  /// No description provided for @caregiverLockedBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن عرض سجلات الاطمئنان أو تعديل جدول المنبه أو جهات الطوارئ إلا بعد التحقق عبر رمز ربط صالح من جهاز كبير السن.'**
  String get caregiverLockedBody;

  /// No description provided for @caregiverLockedAction.
  ///
  /// In ar, this message translates to:
  /// **'إتمام الربط عبر OTP / QR'**
  String get caregiverLockedAction;

  /// No description provided for @caregiverLiveStatusTitle.
  ///
  /// In ar, this message translates to:
  /// **'حالة الاطمئنان ونبض الجهاز'**
  String get caregiverLiveStatusTitle;

  /// No description provided for @caregiverBatteryLabel.
  ///
  /// In ar, this message translates to:
  /// **'نسبة البطارية: {percent}%'**
  String caregiverBatteryLabel(int percent);

  /// No description provided for @caregiverLowBatteryWarning.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: بطارية هاتف كبير السن منخفضة (أقل من 15%).'**
  String get caregiverLowBatteryWarning;

  /// No description provided for @caregiverDeviceOnline.
  ///
  /// In ar, this message translates to:
  /// **'متصل بالشبكة'**
  String get caregiverDeviceOnline;

  /// No description provided for @caregiverDeviceOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل حالياً'**
  String get caregiverDeviceOffline;

  /// No description provided for @caregiverPendingSyncBadge.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار المزامنة: {count}'**
  String caregiverPendingSyncBadge(int count);

  /// No description provided for @caregiverPrivacyLocationTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية والموقع الجغرافي'**
  String get caregiverPrivacyLocationTitle;

  /// No description provided for @caregiverPrivacyLocationRule.
  ///
  /// In ar, this message translates to:
  /// **'لا يُرسل الموقع الجغرافي إطلاقاً في الخلفية؛ يُتاح فقط أثناء التصعيد النشط غير المؤكد وبموافقة صريحة.'**
  String get caregiverPrivacyLocationRule;

  /// No description provided for @caregiverPrivacyLocationConsentLabel.
  ///
  /// In ar, this message translates to:
  /// **'السماح بمشاركة الموقع أثناء الطوارئ فقط'**
  String get caregiverPrivacyLocationConsentLabel;

  /// No description provided for @caregiverPrivacyLocationActive.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الموقع: نشطة (حالة تصعيد طارئة)'**
  String get caregiverPrivacyLocationActive;

  /// No description provided for @caregiverPrivacyLocationInactive.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الموقع: متوقفة لحماية الخصوصية'**
  String get caregiverPrivacyLocationInactive;

  /// No description provided for @caregiverScheduleTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول المنبه اليومي والتصعيد'**
  String get caregiverScheduleTitle;

  /// No description provided for @caregiverDailyCheckInTime.
  ///
  /// In ar, this message translates to:
  /// **'موعد الاطمئنان اليومي: {time}'**
  String caregiverDailyCheckInTime(String time);

  /// No description provided for @caregiverEscalationWindows.
  ///
  /// In ar, this message translates to:
  /// **'مراحل التصعيد: المرحلة 1 ({m1} د) ← المرحلة 2 ({m2} د) ← المرحلة 3 ({m3} د)'**
  String caregiverEscalationWindows(int m1, int m2, int m3);

  /// No description provided for @caregiverEditTimeButton.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الموعد اليومي'**
  String get caregiverEditTimeButton;

  /// No description provided for @caregiverScheduleUpdatedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث جدول المنبه وتسجيله في سجل الأمان'**
  String get caregiverScheduleUpdatedMsg;

  /// No description provided for @caregiverContactsTitle.
  ///
  /// In ar, this message translates to:
  /// **'جهات اتصال الطوارئ (E.164)'**
  String get caregiverContactsTitle;

  /// No description provided for @caregiverAddContactButton.
  ///
  /// In ar, this message translates to:
  /// **'إضافة جهة طوارئ'**
  String get caregiverAddContactButton;

  /// No description provided for @caregiverNoContacts.
  ///
  /// In ar, this message translates to:
  /// **'لم تُضف جهات اتصال طوارئ بعد.'**
  String get caregiverNoContacts;

  /// No description provided for @caregiverContactNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get caregiverContactNameLabel;

  /// No description provided for @caregiverContactRelationLabel.
  ///
  /// In ar, this message translates to:
  /// **'صلة القرابة'**
  String get caregiverContactRelationLabel;

  /// No description provided for @caregiverContactPhoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف الدولي (مثال: +201012345678)'**
  String get caregiverContactPhoneLabel;

  /// No description provided for @caregiverInvalidPhoneError.
  ///
  /// In ar, this message translates to:
  /// **'يجب إدخال رقم هاتف دولي صحيح بصيغة E.164 يبدأ بـ +.'**
  String get caregiverInvalidPhoneError;

  /// No description provided for @caregiverSaveButton.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get caregiverSaveButton;

  /// No description provided for @caregiverCancelButton.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get caregiverCancelButton;

  /// No description provided for @caregiverLogsTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل الاطمئنان والتدقيق الأمني'**
  String get caregiverLogsTitle;

  /// No description provided for @caregiverNoLogs.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد سجلات مسجلة بعد.'**
  String get caregiverNoLogs;

  /// No description provided for @caregiverSimulationTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدوات التحقق ومحاكاة التصعيد'**
  String get caregiverSimulationTitle;

  /// No description provided for @caregiverTriggerStage1Button.
  ///
  /// In ar, this message translates to:
  /// **'تجربة رنين المنبه (المرحلة 1)'**
  String get caregiverTriggerStage1Button;

  /// No description provided for @caregiverAdvanceStageButton.
  ///
  /// In ar, this message translates to:
  /// **'تصعيد للمرحلة التالية'**
  String get caregiverAdvanceStageButton;

  /// No description provided for @caregiverEmergencyAlertCooldownMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال تنبيه الطوارئ. الحماية تمنع التكرار لمدة 5 دقائق.'**
  String get caregiverEmergencyAlertCooldownMsg;

  /// No description provided for @caregiverEmergencyAlertSentMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل إرسال تنبيه الطوارئ لجهات الاتصال.'**
  String get caregiverEmergencyAlertSentMsg;

  /// No description provided for @caregiverSyncNowButton.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة الآن'**
  String get caregiverSyncNowButton;

  /// No description provided for @caregiverSyncSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تمت مزامنة السجلات المعلقة مع الخادم بنجاح.'**
  String get caregiverSyncSuccessMsg;

  /// No description provided for @caregiverSyncNotConfiguredMsg.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق يعمل حالياً محلياً (لم يتم ضبط رابط الخادم بعد).'**
  String get caregiverSyncNotConfiguredMsg;

  /// No description provided for @elderDailySlotsBadge.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد الاطمئنان اليومية: {slots}'**
  String elderDailySlotsBadge(String slots);

  /// No description provided for @caregiverAddSlotButton.
  ///
  /// In ar, this message translates to:
  /// **'إضافة موعد آخر'**
  String get caregiverAddSlotButton;

  /// No description provided for @caregiverIntervalPresetButton.
  ///
  /// In ar, this message translates to:
  /// **'توزيع تلقائي على فترات'**
  String get caregiverIntervalPresetButton;

  /// No description provided for @caregiverPresetDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختيار فترات الاطمئنان اليومية'**
  String get caregiverPresetDialogTitle;

  /// No description provided for @caregiverPreset2x.
  ///
  /// In ar, this message translates to:
  /// **'مرتان يومياً (09:00 و 21:00)'**
  String get caregiverPreset2x;

  /// No description provided for @caregiverPreset3x.
  ///
  /// In ar, this message translates to:
  /// **'3 مرات يومياً كل 6 ساعات (09:00، 15:00، 21:00)'**
  String get caregiverPreset3x;

  /// No description provided for @caregiverPreset4x.
  ///
  /// In ar, this message translates to:
  /// **'4 مرات يومياً كل 4 ساعات (09:00، 13:00، 17:00، 21:00)'**
  String get caregiverPreset4x;

  /// No description provided for @caregiverSlotOverlapError.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن إضافة موعد قريب جداً؛ يجب ترك فاصل {minutes} دقيقة على الأقل لمنع تداخل التصعيد.'**
  String caregiverSlotOverlapError(int minutes);

  /// No description provided for @caregiverAutoDispatchNote.
  ///
  /// In ar, this message translates to:
  /// **'عند انتهاء مراحل أي موعد دون استجابة، يقوم الخادم تلقائياً بالاتصال الهاتفي وإرسال رسائل الطوارئ للأرقام أدناه بالترتيب.'**
  String get caregiverAutoDispatchNote;

  /// No description provided for @caregiverContactTelegramLabel.
  ///
  /// In ar, this message translates to:
  /// **'معرّف تيليجرام للمكالمة الصوتية المجانية (اختياري: @username)'**
  String get caregiverContactTelegramLabel;

  /// No description provided for @caregiverInvalidTelegramError.
  ///
  /// In ar, this message translates to:
  /// **'يرجى كتابة معرّف تيليجرام صحيح مثل @username أو تركه فارغاً.'**
  String get caregiverInvalidTelegramError;

  /// No description provided for @caregiverFcmReadyBadge.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات Firebase: مفعّلة'**
  String get caregiverFcmReadyBadge;

  /// No description provided for @caregiverFcmPendingSetupBadge.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات Firebase: بانتظار ملف الإعداد'**
  String get caregiverFcmPendingSetupBadge;

  /// No description provided for @appGateClockWarningTitle.
  ///
  /// In ar, this message translates to:
  /// **'توقيت الهاتف غير مضبوط بدقة'**
  String get appGateClockWarningTitle;

  /// No description provided for @appGateClockWarningBody.
  ///
  /// In ar, this message translates to:
  /// **'تم رصد فرق قدره {minutes} دقيقة بين ساعة هاتفك والتوقيت الصحيح. يرجى تفعيل «التاريخ والوقت التلقائي» من إعدادات الهاتف لضمان رنين منبه الاطمئنان في موعده الدقيق.'**
  String appGateClockWarningBody(int minutes);

  /// No description provided for @appGateRecheckButton.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الفحص الآن'**
  String get appGateRecheckButton;

  /// No description provided for @appGateContinueAnywayButton.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة الآن'**
  String get appGateContinueAnywayButton;

  /// No description provided for @appGateMaintenanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخدمة في صيانة دورية مؤقتة'**
  String get appGateMaintenanceTitle;

  /// No description provided for @appGateMaintenanceDefaultBody.
  ///
  /// In ar, this message translates to:
  /// **'نعمل حالياً على تحسين خدمة طمّني. يمكنك الاستمرار في استخدام منبه الاطمئنان المحلي بدون إنترنت.'**
  String get appGateMaintenanceDefaultBody;

  /// No description provided for @appGateUpdateRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'يرجى تحديث تطبيق طمّني'**
  String get appGateUpdateRequiredTitle;

  /// No description provided for @appGateUpdateRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'إصدارك الحالي قديم مقارنة بالحد الأدنى المطلوب ({minVersion}). يرجى التحديث إلى الإصدار {latestVersion} لضمان استمرار المزامنة والتنبيهات.'**
  String appGateUpdateRequiredBody(String minVersion, String latestVersion);

  /// No description provided for @appGateContinueOfflineButton.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة للوضع المحلي'**
  String get appGateContinueOfflineButton;

  /// No description provided for @appGateBiometricTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المتابع محمية بالبصمة'**
  String get appGateBiometricTitle;

  /// No description provided for @appGateBiometricBody.
  ///
  /// In ar, this message translates to:
  /// **'لضمان عدم تعديل المواعيد أو جهات الطوارئ بالخطأ، يرجى تأكيد هويتك بالبصمة أو الوجه للمتابعة.'**
  String get appGateBiometricBody;

  /// No description provided for @appGateBiometricReason.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الهوية لفتح لوحة المتابع في تطبيق طمّني'**
  String get appGateBiometricReason;

  /// No description provided for @appGateBiometricUnlockButton.
  ///
  /// In ar, this message translates to:
  /// **'فتح بالبصمة / Face ID'**
  String get appGateBiometricUnlockButton;

  /// No description provided for @appGateBiometricFailedMsg.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم التحقق من الهوية. حاول مرة أخرى.'**
  String get appGateBiometricFailedMsg;

  /// No description provided for @caregiverBiometricTitle.
  ///
  /// In ar, this message translates to:
  /// **'القفل البيومتري للوحة المتابع'**
  String get caregiverBiometricTitle;

  /// No description provided for @caregiverBiometricRule.
  ///
  /// In ar, this message translates to:
  /// **'يحمي إعدادات المواعيد وجهات الطوارئ بالبصمة أو Face ID، بينما يظل وضع كبير السن مفتوحاً فوراً للطوارئ.'**
  String get caregiverBiometricRule;

  /// No description provided for @caregiverBiometricSwitchLabel.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل القفل بالبصمة / Face ID'**
  String get caregiverBiometricSwitchLabel;

  /// No description provided for @caregiverBiometricUnavailableNote.
  ///
  /// In ar, this message translates to:
  /// **'المصادقة الحيوية غير مفعّلة أو غير مدعومة على هذا الجهاز حالياً.'**
  String get caregiverBiometricUnavailableNote;

  /// No description provided for @caregiverBiometricEnabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل القفل البيومتري للوحة المتابع'**
  String get caregiverBiometricEnabledMsg;

  /// No description provided for @caregiverBiometricDisabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف القفل البيومتري للوحة المتابع'**
  String get caregiverBiometricDisabledMsg;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
