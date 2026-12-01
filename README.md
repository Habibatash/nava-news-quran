# NAVA — News & Quran

**د خپلواک خبري او قرآني اپلیکیشن Flutter پروژه** د Android او iPhone لپاره.

دا یوه روانه پرمختیایي پروژه ده. پړاوونه به په همدې اصلي کوډبیس کې بشپړېږي؛ منځني ZIP فایلونه به نه صادرېږي.

## د NAVA نښه

- `assets/icon/nava_app_icon.png` د اپلیکیشن launcher icon دی.
- `assets/brand/nava_icon_user_source.webp` د کاروونکي د سپارل شوي آیکون اصلي فایل دی.
- Splash او د اپ دننه برانډ هم د NAVA له همدې نښې استفاده کوي.

## موجود بنسټ

- Flutter/Dart اپلیکیشن د Android او iOS لپاره.
- پښتو، دري، انګلیسي او عربي؛ د ژبې له مخې RTL/LTR.
- Light، Dark او System theme؛ د کاروونکي انتخاب خوندي کېږي.
- متحرک Splash، کورپاڼه، کټګورۍ، د خبر لټون او تفصیلي لوستل.
- د Supabase لپاره د خبرونو Repository.
- د قرآن برخه تر تایید شوې سرچینې مخکې اټکلي آیتونه نه ښکاره کوي.
- د Supabase schema، RLS او د مدیر/ایډیټر رول بنسټ.
- د NewsArticle او NewsCategory unit tests.

## چلول

اړتیاوې: Flutter stable، Dart، Android SDK؛ د iOS لپاره macOS او Xcode.

```bash
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter run
```

## Supabase

1. په Supabase کې پروژه جوړه کړئ.
2. د SQL Editor له لارې `supabase/schema.sql` اجرا کړئ.
3. د Auth له لارې باوري مدیر حساب جوړ کړئ.
4. د پروفایل role د خپل مدیر UUID لپاره `admin` کړئ؛ اړونده SQL په schema کې تشریح شوی.
5. یوازې Project URL او anon/public key وکاروئ:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

**Service-role/secret key هېڅکله په موبایل اپ کې مه اچوئ.**

## اتومات Build

`.github/workflows/build.yml` د main پر push او PR د Android او iOS CI اجرا کوي. د Android Release APK د `nava-android-apk` په نوم د Actions artifact په توګه ۳۰ ورځې ساتل کېږي. دا د ازمایښتي نصب لپاره build دی؛ د Play Store لپاره به وروسته د شخصي release signing key جلا او خوندي تنظیم شي.

iOS job اوس بې‌لاسلیکه compile check کوي. د iPhone لپاره د نصبېدونکي TestFlight/App Store build د Apple Developer حساب، signing certificate، provisioning profile او App Store Connect تنظیماتو ته اړتیا لري.

## لا پاتې کارونه

- د Supabase URL او anon key تر برابرېدو وروسته د ژوندیو خبرونو فعالول.
- د مدیر ننوتل او د خبر جوړول/سمول/خپرول.
- د قرآن بشپړ کره متن، ۱۱۴ سورتونه او آنلاین تلاوت.
- ویډیو، Push notifications، خوښې، شریکول او پرمختللي رسنیز امکانات.
- د Android/iOS واقعي ازموینې او د Store لاسلیک.

د بشپړ پړاوونو نقشه په `docs/PROJECT_PLAN_PS.md` کې ده. د قرآن لپاره تر تایید شوې سرچینې مخکې نمونه آیتونه نه کارول کېږي.
