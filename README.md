# NAVA — News & Quran

**د خپلواک خبري او قرآني اپلیکیشن Flutter پروژه** د Android او iPhone لپاره.

دا یوه روانه پرمختیایي پروژه ده. ټول پړاوونه به په همدې Repository کې ساتل کېږي؛ منځني ZIP فایلونه نه صادریږي.

## د NAVA نښه
- `assets/icon/nava_app_icon.png` د Android/iOS launcher-icon سرچینه ده.
- `assets/brand/nava_icon_user_source.webp` ستا د ورکړل شوي اصلي NAVA نښان د اپ دننه انځور دی.
- د Splash Screen او د اپ دننه برانډ له همدې نښې استفاده کوي.

## په دې بنسټیز پړاو کې
- Flutter/Dart بنسټ د Android او iOS لپاره.
- پښتو، دري، انګلیسي او عربي؛ د ژبې له مخې RTL/LTR.
- Light، Dark او System theme؛ د کاروونکي انتخاب خوندي کېږي.
- متحرک Splash، کورپاڼه، کټګورۍ، لټون او د خبر تفصیلي پاڼه.
- د خبرونو Supabase repository او د تازه/عاجل/ځانګړو خبرونو ښودلو منطق.
- د Supabase schema، RLS او د مدیر/اېډېټر رول بنسټ.
- د قرآن برخه د کره سرچینې تر تایید پورې تشریحي حالت ښيي؛ اټکلي آیتونه نه ښيي.
- د NewsArticle او NewsCategory لپاره unit tests.
- GitHub Actions د Android APK او د iOS بې‌لاسلیکه compile ازموینه.

## محلي چلول
اړتیاوې: Flutter stable او Dart SDK. د Android لپاره Android SDK؛ د iOS لپاره macOS او Xcode.

```bash
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter run
```

## د Build بهیر
په GitHub کې د `main` څانګې هر push د Actions workflow فعالوي. که تحلیل او ازموینې بریالۍ شي، د Android release APK به د `nava-android-apk` artifact په توګه د ۳۰ ورځو لپاره موجود وي.

iOS workflow اوس یوازې unsigned compile check دی. د iPhone لپاره TestFlight/App Store نصبېدونکی build د Apple Developer حساب، لاسلیک certificate، provisioning profile او App Store Connect تنظیماتو ته اړتیا لري.

## Supabase Backend
د ژوندیو خبرونو لپاره باید جلا Supabase پروژه جوړه شي او `supabase/schema.sql` د SQL Editor له لارې اجرا شي. بیا اپ د `SUPABASE_URL` او `SUPABASE_ANON_KEY` د Dart define له لارې ونښلوئ:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

**د Supabase service-role/secret key هېڅکله په موبایل اپ یا عام GitHub فایلونو کې مه اچوئ.**

د مدیر لومړنی رول باید د باوري حساب له جوړېدو وروسته د SQL په وروستي امنیتي لارښود کې تشریح شوي ډول وټاکل شي. عام کارنان یوازې خپاره شوي خبرونه لوستلی شي.

## لا پاتې برخې
- د مدیر ننوتل او د خبر جوړول، سمول، مسوده، خپرول او آرشیف.
- د قرآن بشپړ تایید شوی متن، ټول ۱۱۴ سورتونه، او آنلاین غږیز تلاوت.
- د ویډیو، Push Notifications، خوښې، شریکولو او خبر کتنو شمېر.
- د Android/iOS واقعي ازموینې او د Store لاسلیک.

د پړاوونو تفصیلي نقشه: `docs/PROJECT_PLAN_PS.md`.
