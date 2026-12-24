# sirapp

تطبيق Flutter للمراسلة والمكالمات الصوتية والمرئية. يستخدم Firebase لتسجيل الدخول والرسائل والملفات، وAgora لنقل الصوت والفيديو.

## إعداد Agora

المكالمات تستخدم Agora App ID الموجود في `lib/main.dart`، بينما يصدر Firebase Cloud Function رمز Agora مؤقتاً بعد التحقق من المستخدم. لا تضع **Agora App Certificate** في التطبيق أو المستودع.

1. فعّل خطة Firebase Blaze وفوترة Google Cloud للمشروع، ثم فعّل Phone Authentication وCloud Firestore وCloud Functions.
2. ثبّت Firebase CLI وسجّل الدخول: `npm install -g firebase-tools` ثم `firebase login`.
3. من جذر المشروع، خزّن شهادة Agora سراً: `firebase functions:secrets:set AGORA_APP_CERTIFICATE`. أدخل قيمة App Certificate عند الطلب، ولا ترسلها في المحادثات أو تحفظها في Git.
4. ثبّت اعتماديات الوظيفة وانشرها: `cd functions && npm ci && cd ..` ثم `firebase deploy --only functions:generateAgoraToken`.
5. إذا طلب Firebase قيمة `AGORA_APP_ID` أثناء النشر، أدخل App ID نفسه المستخدم في `lib/main.dart`.
6. ابنِ APK بعد نجاح النشر. تتصل المكالمات بحسابات sirapp المسجلة فقط، وتكون رموز Agora صالحة لمدة ساعة.

إعداد Android الخاص بـ Firebase موجود في `android/app/google-services.json`. قواعد Firestore وStorage موجودة في `firestore.rules` و`storage.rules`، وتُنشر باستخدام `firebase deploy --only firestore:rules,storage`.

## بناء APK

يشغّل GitHub Actions سير العمل `Build sirapp APK` عند الدفع إلى `main` أو `master`، ويمكن تشغيله يدوياً من تبويب Actions. يُحمّل ملف `sirapp-APK` من Artifacts.
