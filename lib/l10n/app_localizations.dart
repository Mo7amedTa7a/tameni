import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_tr.dart';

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
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('tr'),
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

  /// No description provided for @wakeCountdownMinutesRemaining.
  ///
  /// In ar, this message translates to:
  /// **'الوقت المتبقي قبل التصعيد وإبلاغ العائلة: {minutes} دقيقة'**
  String wakeCountdownMinutesRemaining(int minutes);

  /// No description provided for @caregiverReminderStyleLabel.
  ///
  /// In ar, this message translates to:
  /// **'أسلوب تذكير الاطمئنان اليومي'**
  String get caregiverReminderStyleLabel;

  /// No description provided for @caregiverReminderStyleCall.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة بملء الشاشة'**
  String get caregiverReminderStyleCall;

  /// No description provided for @caregiverReminderStyleNotification.
  ///
  /// In ar, this message translates to:
  /// **'إشعار قياسي'**
  String get caregiverReminderStyleNotification;

  /// No description provided for @caregiverStage2DelayLabel.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة الثانية (إرسال الرسائل الشخصية بعد عدم الرد): {hours} ساعة'**
  String caregiverStage2DelayLabel(int hours);

  /// No description provided for @caregiverStage2HoursOption.
  ///
  /// In ar, this message translates to:
  /// **'{hours} ساعة'**
  String caregiverStage2HoursOption(int hours);

  /// No description provided for @caregiverContactPersonalMsgLabel.
  ///
  /// In ar, this message translates to:
  /// **'رسالة شخصية خاصة لهذه الجهة (تُرسل في المرحلة الثانية فقط — اختياري)'**
  String get caregiverContactPersonalMsgLabel;

  /// No description provided for @caregiverPersonalMessageSavedBadge.
  ///
  /// In ar, this message translates to:
  /// **'رسالة شخصية مشفّرة محفوظة'**
  String get caregiverPersonalMessageSavedBadge;

  /// No description provided for @elderSosButtonLabel.
  ///
  /// In ar, this message translates to:
  /// **'استغاثة طارئة (SOS)'**
  String get elderSosButtonLabel;

  /// No description provided for @sosCountdownTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال استغاثة خلال {seconds} ثوانٍ...'**
  String sosCountdownTitle(int seconds);

  /// No description provided for @sosCountdownSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إذا ضغطت بالخطأ، اضغط على زر الإلغاء الأخضر فوراً.'**
  String get sosCountdownSubtitle;

  /// No description provided for @sosCountdownCancelButton.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء — أنا بخير'**
  String get sosCountdownCancelButton;

  /// No description provided for @sosQuotaExceededMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم استهلاك الحد اليومي للاستغاثة (مرتان خلال 24 ساعة).'**
  String get sosQuotaExceededMsg;

  /// No description provided for @sosActiveTitle.
  ///
  /// In ar, this message translates to:
  /// **'وضع الاستغاثة النشط (SOS)'**
  String get sosActiveTitle;

  /// No description provided for @sosActiveSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إبلاغ جهات اتصال الطوارئ بنشاط الاستغاثة. اضغط بالأسفل فور شعورك بالأمان.'**
  String get sosActiveSubtitle;

  /// No description provided for @sosActiveRemainingMinutes.
  ///
  /// In ar, this message translates to:
  /// **'المدة المتبقية للاستغاثة النشطة: {minutes} دقيقة'**
  String sosActiveRemainingMinutes(int minutes);

  /// No description provided for @sosActiveNearbyBroadcastBadge.
  ///
  /// In ar, this message translates to:
  /// **'البث للمستخدمين القريبين مفعّل'**
  String get sosActiveNearbyBroadcastBadge;

  /// No description provided for @sosActiveResolveButton.
  ///
  /// In ar, this message translates to:
  /// **'أنا بخير الآن — إنهاء الاستغاثة'**
  String get sosActiveResolveButton;

  /// No description provided for @sosCallEmergencyPoliceButton.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بشرطة النجدة (122)'**
  String get sosCallEmergencyPoliceButton;

  /// No description provided for @nearbySosScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاستغاثة للقريبين (Nearby SOS)'**
  String get nearbySosScreenTitle;

  /// No description provided for @nearbySosRefreshAction.
  ///
  /// In ar, this message translates to:
  /// **'تحديث القريبين'**
  String get nearbySosRefreshAction;

  /// No description provided for @nearbySosPrivacyTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات البث للمستخدمين القريبين'**
  String get nearbySosPrivacyTitle;

  /// No description provided for @nearbySosPrivacyDesc.
  ///
  /// In ar, this message translates to:
  /// **'خيار اختياري تماماً؛ عند تفعيله فقط يتم بث استغاثتك لمستخدمي التطبيق المحيطين بك أثناء حالة SOS النشطة.'**
  String get nearbySosPrivacyDesc;

  /// No description provided for @nearbySosBroadcastSwitchLabel.
  ///
  /// In ar, this message translates to:
  /// **'السماح ببث الاستغاثة للمحيطين'**
  String get nearbySosBroadcastSwitchLabel;

  /// No description provided for @nearbySosSharePhoneSwitchLabel.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة رقم الهاتف مع القريبين أثناء الاستغاثة فقط'**
  String get nearbySosSharePhoneSwitchLabel;

  /// No description provided for @nearbySosScanNowButton.
  ///
  /// In ar, this message translates to:
  /// **'فحص الاستغاثات القريبة الآن'**
  String get nearbySosScanNowButton;

  /// No description provided for @nearbySosNoAlerts.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد استغاثات نشطة قريبة منك حالياً.'**
  String get nearbySosNoAlerts;

  /// No description provided for @nearbySosDistanceMeters.
  ///
  /// In ar, this message translates to:
  /// **'المسافة التقريبية: {meters} متر'**
  String nearbySosDistanceMeters(int meters);

  /// No description provided for @nearbySosSafetyReminder.
  ///
  /// In ar, this message translates to:
  /// **'تذكير أمان: حافظ على سلامتك الشخصية وتواصل مع شرطة النجدة (122) عند الحاجة.'**
  String get nearbySosSafetyReminder;

  /// No description provided for @nearbySosOpenMapsButton.
  ///
  /// In ar, this message translates to:
  /// **'فتح الاتجاهات في Google Maps'**
  String get nearbySosOpenMapsButton;

  /// No description provided for @nearbySosCallRequesterButton.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالمستغيث'**
  String get nearbySosCallRequesterButton;

  /// No description provided for @nearbySosReportAbuseButton.
  ///
  /// In ar, this message translates to:
  /// **'إبلاغ عن إساءة استخدام'**
  String get nearbySosReportAbuseButton;

  /// No description provided for @nearbySosReportSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام البلاغ وتسجيله للمراجعة.'**
  String get nearbySosReportSuccessMsg;

  /// No description provided for @nearbySosReportFailedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال البلاغ حالياً.'**
  String get nearbySosReportFailedMsg;

  /// No description provided for @oemGuideTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرشادات تشغيل المنبه على هواتف المصنّعين'**
  String get oemGuideTitle;

  /// No description provided for @oemGuideSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'بعض الهواتف توقف المنبهات في الخلفية تلقائياً؛ اتبع خطوات نوع هاتفك لضمان الرنين فوق شاشة القفل:'**
  String get oemGuideSubtitle;

  /// No description provided for @oemHuaweiTitle.
  ///
  /// In ar, this message translates to:
  /// **'Huawei / Honor (هواوي / هونر)'**
  String get oemHuaweiTitle;

  /// No description provided for @oemHuaweiSteps.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات ← البطارية ← تشغيل التطبيقات (App Launch) ← أوقف «إدارة تلقائية» لتطبيق طمّني وفعّل التشغيل التلقائي والعمل في الخلفية.'**
  String get oemHuaweiSteps;

  /// No description provided for @oemXiaomiTitle.
  ///
  /// In ar, this message translates to:
  /// **'Xiaomi / Redmi / POCO (شاومي)'**
  String get oemXiaomiTitle;

  /// No description provided for @oemXiaomiSteps.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات ← التطبيقات ← طمّني ← فعّل «التشغيل التلقائي (Autostart)» + «العرض على شاشة القفل» + «فتح النوافذ في الخلفية».'**
  String get oemXiaomiSteps;

  /// No description provided for @oemOppoVivoTitle.
  ///
  /// In ar, this message translates to:
  /// **'Oppo / Realme / Vivo (أوبو / ريلمي / فيفو)'**
  String get oemOppoVivoTitle;

  /// No description provided for @oemOppoVivoSteps.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات ← إدارة التطبيقات ← طمّني ← استهلاك البطارية ← السماح بالنشاط في الخلفية والتشغيل التلقائي.'**
  String get oemOppoVivoSteps;

  /// No description provided for @oemSamsungTitle.
  ///
  /// In ar, this message translates to:
  /// **'Samsung (سامسونج)'**
  String get oemSamsungTitle;

  /// No description provided for @oemSamsungSteps.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات ← التطبيقات ← طمّني ← البطارية ← اختر «غير مقيد (Unrestricted)».'**
  String get oemSamsungSteps;

  /// No description provided for @onboardingScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدليل التفاعلي لتطبيق طمّني'**
  String get onboardingScreenTitle;

  /// No description provided for @onboardingStep1Title.
  ///
  /// In ar, this message translates to:
  /// **'اطمئنان يومي بضغطة واحدة'**
  String get onboardingStep1Title;

  /// No description provided for @onboardingStep1Body.
  ///
  /// In ar, this message translates to:
  /// **'كل يوم في الموعد المحدد، اضغط على الزر الأخضر «أنا بخير» لطمأنة عائلتك بدون تعقيد وحتى بدون إنترنت.'**
  String get onboardingStep1Body;

  /// No description provided for @onboardingStep2Title.
  ///
  /// In ar, this message translates to:
  /// **'تصعيد تدريجي ذكي عند عدم الرد'**
  String get onboardingStep2Title;

  /// No description provided for @onboardingStep2Body.
  ///
  /// In ar, this message translates to:
  /// **'إذا لم يتم الرد على التنبيه الأول، يتصاعد المنبه تلقائياً ثم يتولى السيرفر إبلاغ الأهل وإرسال رابط الحالة المؤقت.'**
  String get onboardingStep2Body;

  /// No description provided for @onboardingStep3Title.
  ///
  /// In ar, this message translates to:
  /// **'استغاثة فورية آمنة (SOS)'**
  String get onboardingStep3Title;

  /// No description provided for @onboardingStep3Body.
  ///
  /// In ar, this message translates to:
  /// **'في الطوارئ، زر SOS يبدأ عدّاً تنازلياً 3 ثوانٍ لإلغاء أي ضغطة غير مقصودة ثم يبلّغ الأهل فوراً.'**
  String get onboardingStep3Body;

  /// No description provided for @onboardingStep4Title.
  ///
  /// In ar, this message translates to:
  /// **'خصوصية صارمة وحماية للبيانات'**
  String get onboardingStep4Title;

  /// No description provided for @onboardingStep4Body.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تتبع مستمر للموقع؛ يُستخدم الموقع فقط أثناء الطوارئ بموافقة صريحة، وتُلغى الروابط فور التأكيد.'**
  String get onboardingStep4Body;

  /// No description provided for @onboardingTestSoundButton.
  ///
  /// In ar, this message translates to:
  /// **'تجربة صوت التنبيه'**
  String get onboardingTestSoundButton;

  /// No description provided for @onboardingNextButton.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get onboardingNextButton;

  /// No description provided for @onboardingFinishButton.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ استخدام طمّني'**
  String get onboardingFinishButton;

  /// No description provided for @notificationsScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل الإشعارات والتنبيهات'**
  String get notificationsScreenTitle;

  /// No description provided for @notificationsMarkAllReadButton.
  ///
  /// In ar, this message translates to:
  /// **'تعليم الكل كمقروء'**
  String get notificationsMarkAllReadButton;

  /// No description provided for @notificationsEmptyText.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات مسجلة حالياً.'**
  String get notificationsEmptyText;

  /// No description provided for @privacyPolicyScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية وشروط الاستخدام'**
  String get privacyPolicyScreenTitle;

  /// No description provided for @privacySectionLocationTitle.
  ///
  /// In ar, this message translates to:
  /// **'الموقع الجغرافي للطوارئ فقط'**
  String get privacySectionLocationTitle;

  /// No description provided for @privacySectionLocationBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يقوم تطبيق طمّني بأي تتبع مستمر في الخلفية. يُلتقط الموقع فقط بموافقة صريحة أثناء التصعيد الطارئ غير المؤكد أو عند تأكيد استغاثة SOS، ويُلغى رابط الحالة فور ضغط «أنا بخير».'**
  String get privacySectionLocationBody;

  /// No description provided for @privacySectionStorageTitle.
  ///
  /// In ar, this message translates to:
  /// **'التخزين المشفّر والرسائل الشخصية'**
  String get privacySectionStorageTitle;

  /// No description provided for @privacySectionStorageBody.
  ///
  /// In ar, this message translates to:
  /// **'جميع التوكنات وجهات الاتصال والرسائل الشخصية محفوظة داخل التخزين المشفّر للنظام (Android Keystore / iOS Keychain) مع تعطيل النسخ الاحتياطي غير المشفّر، وتتم المزامنة حصراً عبر HTTPS/TLS.'**
  String get privacySectionStorageBody;

  /// No description provided for @privacySectionNearbyTitle.
  ///
  /// In ar, this message translates to:
  /// **'البث للمستخدمين القريبين (Nearby SOS)'**
  String get privacySectionNearbyTitle;

  /// No description provided for @privacySectionNearbyBody.
  ///
  /// In ar, this message translates to:
  /// **'ميزة اختيارية بالكامل متوقفة افتراضياً. مشاركة رقم الهاتف مع القريبين تتطلب موافقة مستقلة وتنتهي تلقائياً بانتهاء الاستغاثة.'**
  String get privacySectionNearbyBody;

  /// No description provided for @privacySectionDeletionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاحتفاظ بالبيانات وحذف الحساب النهائي'**
  String get privacySectionDeletionTitle;

  /// No description provided for @privacySectionDeletionBody.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك في أي وقت تسجيل الخروج لإبطال الجلسة فوراً أو حذف الحساب بالكامل من شاشة الملف الشخصي، مما يمسح جميع السجلات والجهات والدورات نهائياً.'**
  String get privacySectionDeletionBody;

  /// No description provided for @accountScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي واللغة والحساب'**
  String get accountScreenTitle;

  /// No description provided for @accountProfileSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الملف الشخصي'**
  String get accountProfileSectionTitle;

  /// No description provided for @accountDeviceNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم جهاز كبير السن'**
  String get accountDeviceNameLabel;

  /// No description provided for @accountFullNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل (اختياري)'**
  String get accountFullNameLabel;

  /// No description provided for @accountAgeLabel.
  ///
  /// In ar, this message translates to:
  /// **'العمر (اختياري)'**
  String get accountAgeLabel;

  /// No description provided for @accountPhoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف الدولي E.164 (اختياري)'**
  String get accountPhoneLabel;

  /// No description provided for @accountGenderMale.
  ///
  /// In ar, this message translates to:
  /// **'ذكر'**
  String get accountGenderMale;

  /// No description provided for @accountGenderFemale.
  ///
  /// In ar, this message translates to:
  /// **'أنثى'**
  String get accountGenderFemale;

  /// No description provided for @accountSavedSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ بيانات الملف الشخصي بنجاح.'**
  String get accountSavedSuccessMsg;

  /// No description provided for @languageSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'لغة التطبيق'**
  String get languageSectionTitle;

  /// No description provided for @accountSecurityZoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'أمان الجلسة وحذف الحساب'**
  String get accountSecurityZoneTitle;

  /// No description provided for @accountLogoutButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج وإبطال الجلسة'**
  String get accountLogoutButton;

  /// No description provided for @accountLoggedOutMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الخروج وإبطال الجلسة بنجاح.'**
  String get accountLoggedOutMsg;

  /// No description provided for @accountDeleteButton.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get accountDeleteButton;

  /// No description provided for @accountDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحذف النهائي للحساب'**
  String get accountDeleteConfirmTitle;

  /// No description provided for @accountDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيؤدي هذا إلى حذف جميع المواعيد وجهات الطوارئ والسجلات نهائياً ولا يمكن التراجع عنه.'**
  String get accountDeleteConfirmBody;

  /// No description provided for @accountDeletedSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الحساب وجميع بياناته نهائياً.'**
  String get accountDeletedSuccessMsg;

  /// No description provided for @supportScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدعم الفني والتذاكر'**
  String get supportScreenTitle;

  /// No description provided for @supportNewTicketButton.
  ///
  /// In ar, this message translates to:
  /// **'تذكرة جديدة'**
  String get supportNewTicketButton;

  /// No description provided for @supportEmptyText.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تذاكر دعم فني حالياً. يمكنك فتح تذكرة إذا واجهت أي مشكلة.'**
  String get supportEmptyText;

  /// No description provided for @supportStatusNew.
  ///
  /// In ar, this message translates to:
  /// **'جديدة'**
  String get supportStatusNew;

  /// No description provided for @supportStatusInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد المعالجة'**
  String get supportStatusInProgress;

  /// No description provided for @supportStatusResolved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحل'**
  String get supportStatusResolved;

  /// No description provided for @supportStatusClosed.
  ///
  /// In ar, this message translates to:
  /// **'مغلقة'**
  String get supportStatusClosed;

  /// No description provided for @supportTypeAlarm.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في المنبه أو المواعيد'**
  String get supportTypeAlarm;

  /// No description provided for @supportTypeSos.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في الاستغاثة SOS'**
  String get supportTypeSos;

  /// No description provided for @supportTypePairing.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في ربط العائلة'**
  String get supportTypePairing;

  /// No description provided for @supportTypeAccount.
  ///
  /// In ar, this message translates to:
  /// **'الحساب والخصوصية'**
  String get supportTypeAccount;

  /// No description provided for @supportTypeSuggestion.
  ///
  /// In ar, this message translates to:
  /// **'اقتراح تحسين'**
  String get supportTypeSuggestion;

  /// No description provided for @supportSubjectLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المشكلة'**
  String get supportSubjectLabel;

  /// No description provided for @supportMessageLabel.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المشكلة'**
  String get supportMessageLabel;

  /// No description provided for @supportSendButton.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get supportSendButton;

  /// No description provided for @supportReplyHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ردك هنا...'**
  String get supportReplyHint;

  /// No description provided for @supportCreatedSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال تذكرة الدعم الفني بنجاح.'**
  String get supportCreatedSuccessMsg;

  /// No description provided for @supportPendingOpenTicketError.
  ///
  /// In ar, this message translates to:
  /// **'لديك تذكرة مفتوحة بانتظار الرد؛ يمكنك الرد داخلها مباشرة.'**
  String get supportPendingOpenTicketError;

  /// No description provided for @supportSubmitFailedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال التذكرة حالياً.'**
  String get supportSubmitFailedMsg;

  /// No description provided for @donationsScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'دعم استمرار خدمة طمّني'**
  String get donationsScreenTitle;

  /// No description provided for @donationsHeaderTitle.
  ///
  /// In ar, this message translates to:
  /// **'ساهم في إبقاء طمّني مجانياً لكبار السن'**
  String get donationsHeaderTitle;

  /// No description provided for @donationsHeaderSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مساهمتك الاختيارية تساعد في تغطية تكلفة السيرفرات وتنبيهات ومكالمات الطوارئ.'**
  String get donationsHeaderSubtitle;

  /// No description provided for @donationsManualTransferTitle.
  ///
  /// In ar, this message translates to:
  /// **'توثيق تحويل يدوي (InstaPay / Vodafone Cash)'**
  String get donationsManualTransferTitle;

  /// No description provided for @donationsReferenceLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم المرجع / العملية'**
  String get donationsReferenceLabel;

  /// No description provided for @donationsNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة اختيارية'**
  String get donationsNoteLabel;

  /// No description provided for @donationsSubmitReceiptButton.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الإيصال للمراجعة'**
  String get donationsSubmitReceiptButton;

  /// No description provided for @donationsReferenceRequiredError.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال رقم عملية صحيح (4 أحرف على الأقل).'**
  String get donationsReferenceRequiredError;

  /// No description provided for @donationsSubmittedSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'شكراً لدعمك! تم تسجيل الإيصال للمراجعة في سجل التدقيق.'**
  String get donationsSubmittedSuccessMsg;

  /// No description provided for @donationsSubmittedFailedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال الإيصال حالياً.'**
  String get donationsSubmittedFailedMsg;

  /// No description provided for @caregiverServicesHubTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأدوات والخدمات الإضافية'**
  String get caregiverServicesHubTitle;

  /// No description provided for @caregiverLockNotificationSwitchLabel.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل زر SOS الدائم على شاشة القفل (Android)'**
  String get caregiverLockNotificationSwitchLabel;

  /// No description provided for @caregiverOpenOemGuideButton.
  ///
  /// In ar, this message translates to:
  /// **'أذونات المصنّعين والبطارية'**
  String get caregiverOpenOemGuideButton;

  /// No description provided for @caregiverOpenAccountButton.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي واللغة والحساب'**
  String get caregiverOpenAccountButton;

  /// No description provided for @caregiverOpenSupportButton.
  ///
  /// In ar, this message translates to:
  /// **'الدعم الفني والتذاكر'**
  String get caregiverOpenSupportButton;

  /// No description provided for @caregiverOpenDonationsButton.
  ///
  /// In ar, this message translates to:
  /// **'دعم استمرار الخدمة'**
  String get caregiverOpenDonationsButton;

  /// No description provided for @caregiverOpenOnboardingButton.
  ///
  /// In ar, this message translates to:
  /// **'الدليل التفاعلي'**
  String get caregiverOpenOnboardingButton;

  /// No description provided for @caregiverOpenPrivacyButton.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية والشروط'**
  String get caregiverOpenPrivacyButton;

  /// No description provided for @caregiverOpenNotificationsButton.
  ///
  /// In ar, this message translates to:
  /// **'سجل الإشعارات'**
  String get caregiverOpenNotificationsButton;

  /// No description provided for @caregiverOpenNearbySosButton.
  ///
  /// In ar, this message translates to:
  /// **'الاستغاثة للقريبين (Nearby SOS)'**
  String get caregiverOpenNearbySosButton;

  /// No description provided for @nationalIdScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'التسجيل والدخول بالرقم القومي'**
  String get nationalIdScreenTitle;

  /// No description provided for @nationalIdPrivacyNotice.
  ///
  /// In ar, this message translates to:
  /// **'خصوصية مشددة: يتم تشفير الرقم القومي المصري بتجزئة SHA-256 آمنة ولا يُخزّن أو يُعرض أبداً بشكله الكامل.'**
  String get nationalIdPrivacyNotice;

  /// No description provided for @nationalIdCurrentRegisteredLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرقم القومي المسجّل'**
  String get nationalIdCurrentRegisteredLabel;

  /// No description provided for @nationalIdAccountCardSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل بالرقم القومي المصري (14 رقماً) لحفظ حسابك ومواعيدك وربط العائلة بسهولة عبر أكثر من هاتف.'**
  String get nationalIdAccountCardSubtitle;

  /// No description provided for @nationalIdOpenScreenButton.
  ///
  /// In ar, this message translates to:
  /// **'التسجيل / الدخول بالرقم القومي'**
  String get nationalIdOpenScreenButton;

  /// No description provided for @nationalIdRegisterTab.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب جديد'**
  String get nationalIdRegisterTab;

  /// No description provided for @nationalIdLoginTab.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get nationalIdLoginTab;

  /// No description provided for @nationalIdFullNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get nationalIdFullNameLabel;

  /// No description provided for @nationalIdFieldLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرقم القومي المصري (14 رقماً)'**
  String get nationalIdFieldLabel;

  /// No description provided for @nationalIdFieldHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 28506150101234'**
  String get nationalIdFieldHint;

  /// No description provided for @nationalIdPreviewAgeGender.
  ///
  /// In ar, this message translates to:
  /// **'العمر: {age} سنة • النوع: {gender}'**
  String nationalIdPreviewAgeGender(int age, String gender);

  /// No description provided for @nationalIdPinLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرقم السري (4 أرقام أو أكثر)'**
  String get nationalIdPinLabel;

  /// No description provided for @nationalIdPinHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقماً سرياً تحفظه لتسجيل الدخول لاحقاً'**
  String get nationalIdPinHint;

  /// No description provided for @nationalIdRegisterButton.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب بالرقم القومي'**
  String get nationalIdRegisterButton;

  /// No description provided for @nationalIdLoginButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول بالرقم القومي'**
  String get nationalIdLoginButton;

  /// No description provided for @nationalIdRegisterSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء الحساب بالرقم القومي وحفظ بياناتك بنجاح.'**
  String get nationalIdRegisterSuccessMsg;

  /// No description provided for @nationalIdLoginSuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الدخول واستعادة حسابك ومواعيدك بنجاح.'**
  String get nationalIdLoginSuccessMsg;

  /// No description provided for @nationalIdErrorNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال الاسم الكامل أولاً.'**
  String get nationalIdErrorNameRequired;

  /// No description provided for @nationalIdErrorInvalidId.
  ///
  /// In ar, this message translates to:
  /// **'الرقم القومي المصري غير صحيح؛ يجب أن يتكون من 14 رقماً صحيحاً (تاريخ ميلاد ومحافظة).'**
  String get nationalIdErrorInvalidId;

  /// No description provided for @nationalIdErrorInvalidPin.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال رقم سري لا يقل عن 4 أحرف أو أرقام.'**
  String get nationalIdErrorInvalidPin;

  /// No description provided for @nationalIdErrorAlreadyRegistered.
  ///
  /// In ar, this message translates to:
  /// **'هذا الرقم القومي مسجّل بالفعل؛ تم تحويلك لتسجيل الدخول.'**
  String get nationalIdErrorAlreadyRegistered;

  /// No description provided for @nationalIdErrorInvalidCredentials.
  ///
  /// In ar, this message translates to:
  /// **'الرقم القومي أو الرقم السري غير صحيح.'**
  String get nationalIdErrorInvalidCredentials;

  /// No description provided for @nationalIdErrorNetwork.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال بالسيرفر حالياً؛ تأكد من الإنترنت وحاول مجدداً.'**
  String get nationalIdErrorNetwork;

  /// No description provided for @blockedScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحساب موقوف مؤقتاً'**
  String get blockedScreenTitle;

  /// No description provided for @blockedScreenHeading.
  ///
  /// In ar, this message translates to:
  /// **'تم تعليق هذا الحساب مؤقتاً'**
  String get blockedScreenHeading;

  /// No description provided for @blockedScreenDefaultReason.
  ///
  /// In ar, this message translates to:
  /// **'تم تقييد الوصول لهذا الحساب لأسباب أمنية. يمكنك التواصل مع الدعم الفني لمراجعة الحالة.'**
  String get blockedScreenDefaultReason;

  /// No description provided for @pairingMonitoringElderLabel.
  ///
  /// In ar, this message translates to:
  /// **'جاري متابعة: {elderName}'**
  String pairingMonitoringElderLabel(String elderName);

  /// No description provided for @pairingLinkedFamilyTitle.
  ///
  /// In ar, this message translates to:
  /// **'أفراد العائلة المرتبطون بهذا الهاتف'**
  String get pairingLinkedFamilyTitle;

  /// No description provided for @pairingOfflineTokenWarning.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: تعذر الاتصال بالسيرفر، هذا الرمز محلي فقط ولن يعمل على هاتف آخر. تأكد من الإنترنت ثم أعد إنشاء الرمز.'**
  String get pairingOfflineTokenWarning;

  /// No description provided for @pairingOtpCopiedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ رمز الربط (6 أرقام).'**
  String get pairingOtpCopiedMsg;

  /// No description provided for @pairingCopyOtpButton.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الرمز'**
  String get pairingCopyOtpButton;

  /// No description provided for @pairingQrCopiedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ رابط QR للربط.'**
  String get pairingQrCopiedMsg;

  /// No description provided for @pairingCopyQrLinkButton.
  ///
  /// In ar, this message translates to:
  /// **'نسخ رابط QR'**
  String get pairingCopyQrLinkButton;

  /// No description provided for @pairingTwoPhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'على هاتف كبير السن اضغط «إنشاء رمز ربط جديد»، ثم أدخل اسمك والـ 6 أرقام هنا على هاتفك للربط الفوري عبر الإنترنت.'**
  String get pairingTwoPhoneHint;

  /// No description provided for @pairingAdvancedOptionsToggle.
  ///
  /// In ar, this message translates to:
  /// **'خيارات إضافية (الرقم القومي أو لصق رابط QR)'**
  String get pairingAdvancedOptionsToggle;

  /// No description provided for @pairingOptionalElderNidLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرقم القومي لكبير السن (اختياري للتحقق الإضافي)'**
  String get pairingOptionalElderNidLabel;

  /// No description provided for @pairingOptionalQrPasteLabel.
  ///
  /// In ar, this message translates to:
  /// **'لصق رابط QR (اختياري: tameni://pair?...)'**
  String get pairingOptionalQrPasteLabel;

  /// No description provided for @pairingPasteClipboardTooltip.
  ///
  /// In ar, this message translates to:
  /// **'لصق من الحافظة'**
  String get pairingPasteClipboardTooltip;

  /// No description provided for @pairingErrorNetwork.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال بالسيرفر لتأكيد الرمز. تأكد من الإنترنت وحاول مرة أخرى.'**
  String get pairingErrorNetwork;

  /// No description provided for @caregiverRefreshRemoteTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تحديث حالة كبير السن من السيرفر'**
  String get caregiverRefreshRemoteTooltip;

  /// No description provided for @caregiverActiveRemoteSosBanner.
  ///
  /// In ar, this message translates to:
  /// **'استغاثة طارئة SOS نشطة الآن من هاتف {elderName}!'**
  String caregiverActiveRemoteSosBanner(String elderName);

  /// No description provided for @caregiverLastLiveSyncBadge.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث مباشر: {time}'**
  String caregiverLastLiveSyncBadge(String time);

  /// No description provided for @wakeIncomingCallBadge.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة اطمئنان واردة — جاري الرنين...'**
  String get wakeIncomingCallBadge;

  /// No description provided for @wakeReturnToDashboardButton.
  ///
  /// In ar, this message translates to:
  /// **'العودة للوحة المتابع'**
  String get wakeReturnToDashboardButton;

  /// No description provided for @caregiverSlotsCountBadge.
  ///
  /// In ar, this message translates to:
  /// **'{count} من {max} مواعيد'**
  String caregiverSlotsCountBadge(int count, int max);

  /// No description provided for @caregiverTapSlotToEditHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي موعد لتعديله، أو اضغط × لحذفه، ويمكنك إضافة حتى 12 موعداً يومياً.'**
  String get caregiverTapSlotToEditHint;

  /// No description provided for @caregiverEscalationSpeedLabel.
  ///
  /// In ar, this message translates to:
  /// **'سرعة التصعيد بين المراحل'**
  String get caregiverEscalationSpeedLabel;

  /// No description provided for @caregiverSpeedFastTest.
  ///
  /// In ar, this message translates to:
  /// **'سريع للتجربة (2د/2د/2د)'**
  String get caregiverSpeedFastTest;

  /// No description provided for @caregiverSpeedMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط (10د/10د/10د)'**
  String get caregiverSpeedMedium;

  /// No description provided for @caregiverSpeedStandard.
  ///
  /// In ar, this message translates to:
  /// **'قياسي (30د/15د/15د)'**
  String get caregiverSpeedStandard;

  /// No description provided for @caregiverQuickTestIn1MinButton.
  ///
  /// In ar, this message translates to:
  /// **'منبه تجريبي بعد دقيقة'**
  String get caregiverQuickTestIn1MinButton;

  /// No description provided for @caregiverQuickTestScheduledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم ضبط منبه حقيقي في {time} — انتظر دقيقة وستبدأ المكالمة الوهمية والصوت تلقائياً.'**
  String caregiverQuickTestScheduledMsg(String time);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'en',
    'es',
    'fr',
    'it',
    'tr',
  ].contains(locale.languageCode);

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
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
