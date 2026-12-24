# sirapp

حزمة جاهزة للرفع إلى GitHub وبناء ملف APK تلقائياً عبر GitHub Actions.

## المحتويات المرفقة
- `lib/main.dart`: التطبيق الكامل مع مفتاح Agora في السطر 13.
- `pubspec.yaml`: المكتبات (Agora، الصوتيات والرنات، اختيار الصور، أيقونة التطبيق).
- `.github/workflows/build_apk.yml`: ملف البناء التلقائي لملف `app-release.apk`.
- `assets/images/logo.png`: شعار sirapp (يُطبق تلقائياً كأيقونة للتطبيق).
- `assets/images/wallpaper.jpg`: خلفية الدردشة.
- `assets/sounds/ringtone.wav`: رنة المكالمات.
- `assets/sounds/msg_sound.wav`: نغمة إرسال واستقبال الرسائل.

## خطوات البناء
1. فك ضغط الملف وارفعه إلى مستودع جديد على GitHub.
2. تأكد من وضع مفتاح **Agora App ID** (وضع Testing Mode بدون Token) داخل `lib/main.dart` السطر 13.
3. ادخل إلى تبويب **Actions** على GitHub وانتظر انتهاء **Build sirapp APK**.
4. حمّل ملف **sirapp-APK** من قسم **Artifacts**.
