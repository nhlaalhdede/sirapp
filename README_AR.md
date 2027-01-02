# sirapp

حزمة جاهزة للرفع إلى GitHub وبناء ملف APK تلقائياً عبر GitHub Actions.

## المحتويات المرفقة
- `lib/main.dart`: التطبيق الكامل باسم **SirApp** مع مفتاح Agora (`agoraAppId`) ومعرّف Google Web Client ID (`googleServerClientId`) وتهيئة `GoogleSignIn.instance.initialize`.
- `pubspec.yaml`: المكتبات (Agora، `google_sign_in`، الصوتيات والرنات، اختيار الصور، أيقونة التطبيق).
- `.github/workflows/build_apk.yaml`: ملف البناء التلقائي لملف `app-release.apk`.
- `assets/images/logo.png`: شعار sirapp (يُطبق تلقائياً كأيقونة للتطبيق).
- `assets/images/wallpaper.jpg`: خلفية الدردشة.
- `assets/sounds/ringtone.wav`: رنة المكالمات.
- `assets/sounds/msg_sound.wav`: نغمة إرسال واستقبال الرسائل.

## خطوات البناء
1. فك ضغط الملف وارفعه إلى مستودع جديد على GitHub.
2. داخل `lib/main.dart`: ضع مفتاح **Agora App ID** في `agoraAppId` وضع **Web Client ID** في `googleServerClientId` عند تفعيل تسجيل الدخول بـ Google.
3. ادخل إلى تبويب **Actions** على GitHub وانتظر انتهاء **Build sirapp APK**.
4. حمّل ملف **sirapp-APK** من قسم **Artifacts**.
