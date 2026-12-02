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
- د مدیر پینل: د مدیر/اېډېټر ننوتل، د خبر جوړول/سمون، مسوده، خپرول، آرشیف او حذف.
- د خبر سرلیک، لنډیز او متن په پښتو، دري، انګلیسي او عربي ژبو کې د داخلولو اختیار.
- د کورپاڼې عاجل، ځانګړي، ویډیويي، د کټګوریو، تازه او ډېرو لوستل شویو خبرونو جلا افقي سکرول کتارونه؛ د کورپاڼې یوازې یوه Search تڼۍ.
- د خبر په پاڼه کې دننه YouTube، MP4 او M3U8 ویډیو پلیر، او د لایک، تبصرې او شریکولو منظم ټولنیز کارت.
- د Android ویډیو پلیبک لږ تر لږه API 24 غواړي؛ د iOS ویډیو پلیبک لږ تر لږه iOS 13 غواړي.
- د پوښ انځور upload د ۱۵ MB حد او د فایل د ریښتینې بڼې signature check سره؛ د ویډیو لپاره یوازې HTTPS لینک.
- د تبصرو د تایید/رد مدیر کتار، د خبر کتنې شمېر او د ډېرو لوستل شویو خبرونو برخه.
- د Supabase schema، RLS او د مدیر/اېډېټر رول بنسټ.
- د قرآن ټول ۱۱۴ سورتونه او ۶۲۳۶ آیتونه د Tanzil عثماني متن په توګه د اپ دننه خوندي دي؛ د لومړي ځل له انټرنېټ پرته هم لوستل کېږي.
- آیت په آیت لوست، د ۱۶ کرښو د مطالعې بڼه، د وروستي لوست ځای ساتل او آنلاین د مشاري العفاسي تلاوت.
- د NewsArticle او NewsCategory لپاره unit tests.
- GitHub Actions د Android APK، د iOS بې‌لاسلیکه compile ازموینه او د اصلي سرچینې ZIP جوړول.
- د GPS له مخې د لمانځه ورځني وختونه، د ښار انتخاب او د هجري کال د رمضان جدول.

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
د ژوندیو خبرونو او مدیر پینل د فعالولو لپاره باید جلا Supabase پروژه جوړه شي. لومړی `supabase/schema.sql` د SQL Editor له لارې اجرا کړئ، بیا `supabase/migrations/20261202_news_management.sql` اجرا کړئ. دغه migration د کتنو د ورځني شمېر خوندي RPC برابروي. د اپ د اتصال لپاره `SUPABASE_URL` او `SUPABASE_ANON_KEY` د Dart define له لارې ورکړئ:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

**د Supabase service-role/secret key هېڅکله په موبایل اپ یا عام GitHub فایلونو کې مه اچوئ.**

د مدیر د لومړي حساب جوړولو طریقه:
1. په Supabase Authentication > Users کې د خپل باوري برېښنالیک لپاره حساب جوړ کړئ.
2. د هماغه حساب ایمیل په Supabase Auth کې تایید کړئ.
3. په SQL Editor کې لاندې query اجرا کړئ؛ خپل دقیق Auth ایمیل د نمونې پر ځای ولیکئ:

```sql
update public.user_profiles p
set role = 'admin'
from auth.users u
where p.user_id = u.id
  and lower(u.email) = lower('YOUR_LOGIN_EMAIL');
```

وروسته NAVA پرانیځئ او په کورپاڼه کې د لټون تر څنګ د مدیر آیکن ووهئ؛ د همدې Auth ایمیل او پټنوم په وسیله ننوځئ. که د اجازې پیغام ښکاره شي، په SQL Editor کې پورته query بیا اجرا کړئ او د ایمیل املا وګورئ. یوازې `admin` او `editor` رولونه د منځپانګې مدیریت کولای شي؛ عام کارنان یوازې خپاره شوي خبرونه ویني. د تبصرو منظوري/ردول هم د همدې مدیر پینل له لارې کېږي.

د لیدنو شمېر د یوه اپ نصب لپاره د هر خبر یوه لیدنه په هره UTC ورځ حسابوي؛ IP پته، برېښنالیک او د کارونکي نوم د کتنو لپاره نه ساتل کېږي. د حذف عمل د تایید کړکۍ لري او تړلې تبصرې/لایکونه د ډیټابېس له cascade سره لرې کېږي.

### Firebase Cloud Messaging (Android and iOS setup)
- د پروژې Android Firebase config د خصوصي Repository په Root کې د `google-services.json` په نوم ساتل کېږي.
- GitHub Actions د package name `com.nava.nava_news_quran` تاییدوي، فایل د Build په وخت کې `android/app/google-services.json` ته کاپي کوي او Google Services Gradle plugin فعالوي.
- په Flutter کې `firebase_core`، `firebase_messaging` او `flutter_local_notifications` کارول کېږي؛ د خبرتیاوو اجازه یوازې هغه وخت غوښتل کېږي چې کاروونکی د More برخې Notification switch فعال کړي.
- Android او iOS دواړه د `nava_news` FCM topic کې ګډون کولای شي، خو iOS یوازې د `GoogleService-Info.plist` او APNs تر تنظیم وروسته.
- د خبر د خپرېدو اتومات Push لپاره `supabase/migrations/20261204_push_notifications.sql` اجرا، `send-news-push` Edge Function خپرول او د `articles` جدول Database Webhook جوړول اړین دي. بشپړ ګامونه په `FIREBASE_SETUP_PS.md` کې دي.
- د Firebase Service Account private key یوازې په Supabase Edge Function Secret کې وساتئ؛ د موبایل اپ، GitHub سرچینې او ZIP برخه یې مه جوړوئ.

### د ایمیل تایید او د موبایل Deep Link
- د NAVA د تایید callback: `com.nava.newsapp://auth-callback/`.
- په Supabase Dashboard کې Authentication → URL Configuration ته لاړ شئ.
- `Site URL` په `com.nava.newsapp://auth-callback/` واړوئ؛ په `Redirect URLs` کې هم عین callback اضافه کړئ.
- په Android کې د `com.nava.newsapp://auth-callback/` scheme/host د Build Workflow له لارې MainActivity ته ثبتېږي؛ په iOS کې په Info.plist کې URL Scheme ثبتېږي.
- `supabase_flutter` د callback لینک داخلي اداره کوي او د auth session بدلونونه خپروي؛ د مدیر پاڼه همدغه بدلون ته غوږ نیسي.
- د Site URL له بدلولو وروسته نوی invitation email ولېږئ. مخکې لېږل شوي لینکونه ښايي لا هم پخوانی `localhost:3000` redirect ولري.
- که د Auth ایمیل template په لاس بدل شوی وي او لینک کې `{{ .SiteURL }}` مستقیم کاروي، د redirect هدف لپاره د Supabase د لارښود مطابق `{{ .RedirectTo }}` وکاروئ.

## د قرآن کریم ماډیول

- د ۱۱۴ سورتونو فهرست او ټول ۶۲۳۶ آیتونه د اپ په شتمنیو کې د Tanzil د عثماني متن په بڼه خوندي دي؛ د قرآن متن آفلاین لوستل کېږي.
- آیت په آیت لوست، د ۱۶ کرښو د مطالعې جلا بڼه، د لټون او د وروستي لوست ځای ساتل.
- د ۱۶ کرښو بڼه د موبایل د عرض له مخې متن په ۱۶ کرښو کې تنظیموي؛ دا د چاپي مصحف د ۵۴۸ مخونو عین کرښه‌مات نه دي.
- غږیز تلاوت لا هم د `ar.alafasy` له CDN څخه آنلاین خپرېږي؛ د غږ لپاره انټرنېټ ته اړتیا ده.
- د متن املا او اعراب هماغسې ساتل کېږي. د متن attribution او license په `assets/quran/ATTRIBUTION.md` کې دي. د تلاوت غږ د قاري د حقونو تابع دی؛ د تجارتي استعمال لپاره د اجازې شرطونه جلا تایید کړئ.


## د ایمیل تایید او SMTP

د Chat د حساب جوړولو پر مهال NAVA د Supabase Auth د تایید لینک غوښتنه کوي او د تایید ایمیل د بیا لېږلو تڼۍ هم لري. د ایمیل واقعي رسېدل د Supabase SMTP تنظیم پورې تړلي دي؛ د عامو کاروونکو لپاره Custom SMTP اړین دی. د ګام په ګام لارښود لپاره `SUPABASE_EMAIL_SETUP_PS.md` وګورئ. د SMTP رمز یوازې په Supabase Dashboard کې وساتئ، په اپ یا GitHub کې یې مه اچوئ.

## د خبرونو آفلاین لوستل

- د خبرونو کټګورۍ، د خبر لېستونه، تفصیلي متنونه او د ډېرو لوستل شویو خبرونو لېست د لومړي آنلاین ترلاسه کولو وروسته د موبایل په محلي حافظه کې خوندي کېږي.
- د پوښ انځورونه هم د لومړي ښودلو پر مهال محلي cache ته ښکته کېږي.
- د هماغو ښکته شوو خبرونو متن او انځورونه وروسته له انټرنېټ پرته پرانیستل کېږي. د نوو خبرونو تازه کول، ویډیو، لایک، تبصره او خبرتیاوې لا هم انټرنېټ غواړي.

## د شخصي پیغامونو ماډیول

د خبرو سیستم په جلا فایلونو کې ساتل شوی، څو د خبرونو او قرآن برخې ګډې نه شي:
- حساب جوړول/ننوتل، د کارن نوم او د اړیکې د غوښتنې اختیار (په پیل کې بند).
- د دقیق کارن نوم له لارې د اړیکې غوښتنه؛ خبرې یوازې د ترلاسه کوونکي تر منلو وروسته پیلېږي.
- شخصي متني پیغامونه او غږیز یادښتونه (تر ۹۰ ثانیو او ۳ MB پورې).
- د ۱-پر-۱ غږیز تماس WebRTC سیګنال؛ د اړیکې باثباته کېدو لپاره د TURN خدمت ته اړتیا شته.
- بندول او شکایت ثبتول؛ د غږیزو فایلونو لپاره شخصي Storage او لنډمهاله signed URLs.
- د خبرو امنیتي SQL په `supabase/migrations/20261201_chat_module.sql` کې دی.

### د پیغامونو Backend فعالول
1. د Supabase لومړنی `supabase/schema.sql` په SQL Editor کې اجرا کړئ.
2. د خبرونو د کتنو لپاره `supabase/migrations/20261202_news_management.sql` اجرا کړئ.
3. د شخصي خبرو لپاره `supabase/migrations/20261201_chat_module.sql` اجرا کړئ.
4. په Supabase کې Realtime private channels فعال کړئ او `chat_messages` publication وګورئ.
5. د TURN لپاره `TURN_URLS` او `TURN_SHARED_SECRET` د Supabase Edge Function secrets کې تنظیم کړئ؛ دا رازونه هېڅکله په موبایل یا GitHub کې مه ساتئ.
6. `supabase/functions/nava-ice-servers/index.ts` د `supabase functions deploy nava-ice-servers` په وسیله خپور کړئ.

**یادونه:** د Supabase URL او public/anon key تر نښلېدو، SQL migration تر اجرا، او TURN خدمت تر تنظیم مخکې د پیغامونو او زنګونو برخې په ژوندۍ بڼه نه فعالېږي. د STUN-only تماسونه په ټولو شبکو کې د باور وړ نه وي. شخصي تماسونه تر هغه نه پیلېږي څو د اړیکې غوښتنه ومنل شي.

## لا پاتې برخې
- د خبرونو د کارنانو لایک، تبصرې، شریکول؛ د شخصي پیغامونو، غږیزو یادښتونو او WebRTC تماسونو Backend ته د مالک د Supabase تنظیم ته اړتیا ده.
- د پښتو/دري ژباړو او نورو قاریانو د دقت او د کارونې د حقونو جلا ارزونه.
- د Push Notifications، خوښې، د خبر کتنو شمېر او د پیغامونو خبرتیاوې.
- د Android/iOS واقعي ازموینې او د Store لاسلیک.

د پړاوونو تفصیلي نقشه: `docs/PROJECT_PLAN_PS.md`.


## د لمانځه وختونه او رمضان
- د «نور» په برخه کې د لمانځه وختونه شته. د GPS اجازې وروسته د موبایل اوسنی ځای اخلي؛ د ځای د ټاکلو لپاره د ښارونو لېست هم شته.
- د محاسبې طریقه: Karachi (method 1) او Hanafi Asr (school 1). د خپل محل د جومات له تقویم سره یې پرتله کړئ.
- د رمضان جدول د ټاکلي هجري کال لپاره د AlAdhan خدمت څخه ترلاسه کېږي؛ سحري د فجر او افطار د مغرب پر وخت ښودل کېږي.
