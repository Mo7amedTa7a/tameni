# طمّني — Tameni

تطبيق موبايل بـ **Flutter** مخصص لكبار السن (**Elder Mode**) ومتابعيهم من العائلة (**Caregiver Mode**) للتحقق اليومي من الأمان عبر منبه دوري موثوق وتصعيد تدريجي عند عدم الاستجابة، مدعوم بخادم **Node.js (Express) + MongoDB**.

## المزايا الرئيسية
- **وضع كبير السن (Elder Mode):** واجهة عربية RTL عالية التباين بخط `Cairo` المدمج، زر تأكيد واحد ضخم (`96–120dp`)، تغذية لمسية وصوتية، وعمل **100% دون إنترنت** مع مزامنة تلقائية عند عودة الشبكة.
- **منبهات متعددة يومياً + آلة حالة للتصعيد:** دعم مواعيد يومية متعددة أو موزعة على فترات مع منع التداخل، وتدرّج حتمي عبر المراحل: `IDLE` ← `STAGE_1_GENTLE` ← `STAGE_2_REMINDER` ← `STAGE_3_URGENT` ← `ESCALATED_EMERGENCY` / `ACKNOWLEDGED`.
- **لوحة المتابع والاقتران الآمن (RBAC):** ربط مشفّر عبر رمز OTP/QR لمرة واحدة صالح لمدة 10 دقائق، متابعة نبض الجهاز وانخفاض البطارية (`< 15%`)، خصوصية الموقع الجغرافي أثناء الطوارئ فقط، وسجل تدقيق أمني.
- **خادم Node.js (Express) + MongoDB:** مزامنة Offline، تحقق E.164 وإخفاء الأرقام، Rate Limiting، **مراقب السيرفر (Watchdog)**، وإرسال تنبيهات ومكالمات الطوارئ (Twilio Voice/SMS + Telegram Bot + Webhook).

## التشغيل المحلي

### 1. الباك إند (`backend/`)
```powershell
cd backend
npm install
copy .env.example .env
npm test
npm start
```

### 2. تطبيق Flutter
```powershell
flutter pub get
flutter gen-l10n
flutter test
flutter run -d chrome --dart-define=TAMENI_API_URL=http://127.0.0.1:4000/api/v1 --dart-define=TAMENI_ALLOW_DEV_LOOPBACK_HTTP=true
```
