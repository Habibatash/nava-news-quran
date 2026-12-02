# د NAVA پروژې د سپارلو او دوام لپاره لارښود (AI HANDOFF PROMPT)

ته د Flutter، Dart، Supabase، Firebase Cloud Messaging او Android/iOS د یو لوړپوړي سافټویر انجنیر په توګه کار کوې. دا ZIP د موجودې NAVA پروژې اصلي سرچینه ده. ستا دنده د همدې پروژې دوام، بشپړول، ازموینه او خوندي ساتل دي؛ نوې جلا پروژه له صفره مه جوړوه.

## ۱) د پروژې هویت او ثابتې غوښتنې

- د اپلیکیشن ښکاره نوم په هر ځای کې یوازې **NAVA** دی. په AppBar، Splash، About، Settings، Android launcher label، iOS display name او د کاروونکي په مخامخ UI کې اوږده بدیل نومونه مه کاروه.
- اپلیکیشن د Android او iPhone/iOS لپاره Flutter کې جوړېږي.
- اصلي اپ آیکون د کاروونکي سپارل شوی NAVA نښان دی. موجود آیکونونه مه بدلوه او د کاروونکي له تایید پرته نوی نښان مه جوړوه.
- اصلي ژبې: پښتو، دري، انګلیسي او عربي؛ RTL/LTR د ژبې له مخې.
- د کاروونکي تجربه باید Android-first، ساده، ښکلي، چټک او د کوچنیو سکرینونو لپاره مناسبه وي.
- د کار پړاوونه منظم وساته؛ د یوې برخې د بشپړېدو ادعا یوازې د Analyzer، Tests، CI او اړوند عملي تایید وروسته وکړه.
- د موجودو خبرونو، قرآن، احراز هویت، پیغامونو او ډیټابېس جوړښتونو له بیا لیکلو/له منځه وړلو ډډه وکړه.

## ۲) د سرچینې اوسنی حالت

- GitHub Repository: https://github.com/Habibatash/nava-news-quran
- اصلي څانګه: main
- د ZIP د جوړولو پر مهال د اصلي څانګې تایید شوی Commit: 0e1731250bd49b82d8b9b8f9c2207ac1eef489d8
- د Flutter نسخه په GitHub Actions کې: 3.50.1 (stable)
- د pubspec نسخه: 0.7.3+10
- Dart SDK constraint: >=3.11.0 <4.0.0
- د دې Commit د CI وروستۍ ثبت شوې پایله بریالۍ وه: Android release APK او iOS unsigned compile check دواړه success.
- د iOS او Android د Native فولډرونو سرچینې د CI په Build کې د `flutter create --platforms=android,ios --org com.nava --project-name nava_news_quran .` له لارې تولیدېږي. په دې ZIP کې د Native تولید شوي فایلونه هم د اسانتیا لپاره شامل دي؛ اصلي workflow هم د دوی د بیا تولید منطق لري.
- د APK Artifact نوم په GitHub Actions کې `nava-android-apk` دی.

## ۳) اوس مهال په سرچینه کې موجودې برخې

مخکې له هر بدلون څخه ټول مهم فایلونه ولوله، په ځانګړي ډول:
- `lib/main.dart`
- `lib/app/app_config.dart`
- `lib/app/app_controller.dart`
- `lib/screens/app_shell.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/more_screen.dart`
- `lib/screens/admin_screen.dart`
- `lib/screens/admin_article_editor_screen.dart`
- `lib/screens/article_detail_screen.dart`
- `lib/screens/quran_screen.dart`
- `lib/screens/quran_surah_reader_screen.dart`
- `lib/features/messaging/`
- `lib/services/`
- `lib/l10n/`
- `supabase/schema.sql`
- `supabase/migrations/`
- `.github/workflows/build.yml`
- `README.md` او `docs/PROJECT_PLAN_PS.md`

اوسني کوډ کې دا بنسټونه شته:
1. Flutter اپ، متحرک Splash، NAVA آیکون، Navigation، کورپاڼه، کټګورۍ او د خبر تفصیلي لوست.
2. پښتو، دري، انګلیسي او عربي ژبې؛ Light/Dark/System Theme.
3. د Supabase خبرونو سرچینه، عاجل/ځانګړي خبرونه، د خبرونو مدیر پینل، څوژبني سرلیک/لنډیز/متن، مسوده، خپرول، آرشیف، حذف او د پوښ انځور Upload.
4. د تبصرو د تایید/رد مدیر کتار، لایکونه، تبصرې او د کتنو ورځنی شمېر؛ د ډېرو لوستل شویو خبرونو برخه.
5. د قرآن آنلاین فهرست، د عربي متن لوستل، آنلاین تلاوت او د وروستي لوست ځای ساتل. د قرآن د متن او غږ د سرچینو کره‌والی او د کارونې اجازه وساته.
6. د شخصي اړیکو، متن/غږ پیغامونو او WebRTC غږیز تماس لپاره د Messaging ماډیول او Supabase migration شته؛ د واقعي کارکردګۍ ازموینه یې په Backend او دوو واقعي وسایلو کې جلا وکړه.
7. د موبایل د ایمیل تایید callback: `com.nava.newsapp://auth-callback/`.
8. په About برخه کې د جوړوونکي نوم **حبیب عطاش**، د WhatsApp شمېره **0794180038** (د نړیوال لینک لپاره +93794180038)، او د X حساب **https://x.com/Ha_afghan123** ثبت دي.
9. په About/More برخه کې د تماس، اپ شریکولو، تنظیماتو او د نړۍ د ساعتونو برخه شته. د نړۍ د ساعتونو د محاسبې لپاره د timezone database کارول کېږي؛ د کاروونکي ځايي وخت او کابل، دوشنبه، اسلام‌آباد، دوبۍ، استانبول، لندن، نیویارک او توکیو ښودل کېږي.

## ۴) د Supabase اتصال او امنیت

- په GitHub Actions Secrets کې د `SUPABASE_URL` او `SUPABASE_ANON_KEY` نومونه کارول کېږي. دویم ارزښت د Supabase Public/Publishable Key لپاره کارول کېږي؛ د پخواني anon JWT format ملاتړ هم شته.
- په موبایل یا عام GitHub کوډ کې هېڅکله `service_role`، `sb_secret_`، د Firebase service-account private key، یا نور server secrets مه ځای پر ځای کوه.
- `lib/app/app_config.dart` د Build-time `--dart-define` ارزښتونه پاکوي، URL/Key validate کوي او startup diagnostics برابروي.
- د Supabase Auth د موبایل callback باید له `com.nava.newsapp://auth-callback/` سره برابر وي. د Supabase Authentication → URL Configuration په Redirect URLs کې همدا URL باید ثبت وي. Android Manifest او iOS URL Scheme هم باید ورسره برابر وي.
- د Supabase د Database فایلونه:
  - `supabase/schema.sql`: لومړنی schema، categories، articles، profiles، likes، comments او RLS.
  - `supabase/migrations/20261202_news_management.sql`: د خبرونو د کتنو privacy-preserving ثبت.
  - `supabase/migrations/20261201_chat_module.sql`: د پیغامونو/Chat اړوند جوړښت.
- د پروژې مالک تایید کړی چې `schema.sql` او `20261202_news_management.sql` یې په خپل Supabase پروژه کې اجرا کړي دي. د `20261201_chat_module.sql` اجرا شوی حالت نه دی تایید شوی. مخکې له اجرا څخه د ډیټابېس حالت وګوره؛ موجود schema یا migration په ړندو سترګو بیا مه اجرا کوه.
- د مدیر لومړنی حساب باید په Supabase Auth کې جوړ او د هماغه UUID لپاره `user_profiles.role='admin'` وټاکل شي. د مدیر رول یوازې د مالک په باوري حساب کې تنظیم کړه.
- د Dashboard یا د Backend د بدلونونو پر مهال د کاروونکي موجود معلومات مه ړنګوه او destructive SQL مه کاروه.

## ۵) د «نور» (More) برخې مشخصات

دا برخه باید د همدې غوښتنې مطابق وساتل شي:
- «زموږ په اړه»: په سمه پښتو/دري/انګلیسي/عربي ژباړه؛ NAVA د خبرونو او قرآن لپاره خپلواک اپ دی؛ جوړوونکی حبیب عطاش.
- «زموږ سره اړیکه»: WhatsApp 0794180038 او X @Ha_afghan123. د اړیکې بلنه په سمه ګرامري بڼه: «که غواړئ ستاسو لپاره هم د دې په څېر یو اپلیکیشن جوړ شي، د مشورې او همکارۍ لپاره له موږ سره اړیکه ونیسئ.»
- «د نړۍ وختونه»: د وسیلې محلي وخت او د ټاکلو ښارونو د وختونو کره محاسبه؛ د timezone/DST بدلونونه په پام کې ونیسه.
- «اپلیکیشن شریکول»: د share_plus له لارې.
- «تنظیمات»: د موجود settings screen سره وصل.
- ټول Text keys په څلورو ژبو کې وساته؛ hard-coded UI strings مه زیاتوه، پرته له ثابت Brand/URLs/شمېرو.

## ۶) تر ټولو مهم پاتې کار: Push Notifications

**Firebase پروژه لا نه ده جوړه شوې او FCM په دې ZIP کې لا بشپړ فعال نه دی.** د خبرتیاوو یادونه په More برخه کې یوازې د setup اړتیا ښيي. دا کار باید په راتلونکي پړاو کې په رښتینې بڼه بشپړ شي:

1. د پروژې مالک ته د Firebase Console له لارې د پروژې جوړول او د Android/iOS اپونو ثبتول قدم په قدم وښیه.
2. د اصلي Android applicationId او iOS bundle identifier ارزښتونه له generated/native فایلونو څخه په دقیق ډول تایید کړه؛ اټکل مه کوه.
3. د FlutterFire/FCM اړین dependencies او initialization تنظیم کړه؛ د Android 13+ notification permission، Android notification channel او iOS notification authorization تنظیم کړه.
4. د iOS لپاره د APNs Authentication Key د Firebase Console سره د مالک په مرسته ونښلوه؛ iOS Push تر APNs تنظیم پرته بشپړ مه بوله.
5. د FCM device token په خوندي طریقه ثبت/تازه/حذف کړه. د کارونکي د خبرتیاوو رضایت او تنظیمات ورکړه.
6. د خبر د خپرېدو پر مهال یوازې هغه وخت Push واستوه چې article status له draft څخه published ته واوړي؛ په update کې د هر بدلون لپاره duplicate notifications مه لېږه. د idempotency/notification log ساتنه وکړه.
7. Push باید د سرور له خوا واستول شي: Supabase Edge Function/Database Trigger یا خوندي Webhook دې د Firebase HTTP v1 API سره وصل شي. د Firebase Service Account credential یوازې د Supabase Edge Function Secret/سرور په Secret Manager کې وساته. دا private key په Flutter، GitHub عام فایل، CI log یا ZIP کې هېڅکله مه اچوه.
8. د ټولو خبرونو لپاره مناسب topic لکه `nava_news` یا د کارنانو د رضایت پر بنسټ device-targeting وټاکه. د unsubscribe/opt-out اختیار هم ورزیات کړه.
9. Push payload کې یوازې title/body/article id/deep-link وساته؛ حساس شخصي معلومات مه لېږه. د خبر پر notification tap باید اړوند خبر خلاص شي.
10. په Android واقعي وسیله او iOS حقیقي وسیله/TestFlight کې foreground، background، terminated، permission-denied، token refresh، logout او duplicate scenarios وازمویه.
11. که Firebase config فایلونه نه وي، کاروونکي ته وښیه چې څنګه یې له Firebase Console څخه ترلاسه کړي. هېڅکله جعلي `google-services.json` یا `GoogleService-Info.plist` مه جوړوه.

## ۷) Build، CI او ازموینې

- د GitHub Actions اصلي workflow: `.github/workflows/build.yml`.
- Flutter 3.50.1 stable وکاروه، مګر مخکې له بدلون څخه dependency compatibility وګوره.
- د هر پړاو وروسته دا اجرا/تایید کړه:
  - `flutter pub get`
  - `dart format --output=none --set-exit-if-changed .`
  - `flutter analyze --no-fatal-infos`
  - `flutter test --reporter expanded`
  - `flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
  - iOS unsigned compile په macOS CI کې.
- په GitHub Actions کې د `SUPABASE_URL` او `SUPABASE_ANON_KEY` Secrets څخه Build-time defines ورکول کېږي. د ارزښتونو چاپ/echo مه کوه.
- د iOS unsigned compile د نصب کېدونکي IPA معنا نه لري. د TestFlight/App Store لپاره Apple Developer Account، certificate، provisioning profile او App Store Connect ته اړتیا ده.
- د APK د Download لارښوونې: GitHub → Actions → وروستی بریالی Workflow → Artifacts → `nava-android-apk`.
- د هر Build د بریا ادعا یوازې د GitHub Actions د حقیقي نتیجې او artifact له تایید وروسته وکړه.

## ۸) د کیفیت، امنیت او UX شرایط

- Android-first؛ د 360×800، 390×844، 412×915، tablet او desktop پراخوالی وازمویه.
- RTL/LTR، کیبورډ، SafeArea، dark/light theme، screen reader semantics او text scaling ته پام.
- په اوږدو لېستونو کې pagination/lazy loading او د غیر ضروري API غوښتنو مخنیوی.
- د URL، upload، MIME/signature، file size، SQL/RLS، auth roles او permissions validation وساته.
- د کارنانو privacy، chat blocking/reporting، notification opt-in او unsubscribe ته پام.
- د کاروونکي حقیقي نوم، ایمیل، API keys، OAuth secrets، database passwords یا private keys په prompt، logs، screenshot یا source archive کې مه خپروه.
- د کاروونکي له سپارل شوو معلوماتو پرته د تماس معلومات، د قرآن سرچینې، احصایې، کارکردګي یا deployment حالت مه اختراع کوه.

## ۹) د کار کولو طریقه

1. لومړی د ZIP ټول فایلونه او GitHub main branch پرتله کړه او د وروستي commit حالت تایید کړه.
2. د موجود architecture، dependencies، tests، SQL schema او CI workflow لنډ audit جوړ کړه.
3. د پاتې کارونو واضح پړاوونه تعریف کړه؛ لومړیتوب: Firebase Push Notifications او د Supabase Auth/News بشپړ end-to-end ازموینه.
4. هره برخه په کوچنیو، د بیاکتنې وړ بدلونونو کې پلي کړه؛ د موجود کار د بیا لیکلو څخه ډډه وکړه.
5. د Build د خطا اصلي logs ولوله او علت یې اصلاح کړه؛ یوازې د خطا د پټولو لپاره lint/test disable مه کوه.
6. د مالک له خوا اړین حسابونه/ترتیبات (Firebase Console، APNs، Supabase) په قدم‌په‌قدم لارښوونو کې وغواړه. له هغه څخه هېڅ Secret په چټ کې مه غواړه.
7. د هر پړاو وروسته د ترسره شویو او پاتې کارونو واضح راپور ورکړه. د بشپړوالي په اړه رښتینی او مشخص اوسه.
8. وروستی تحویل باید یو منظم ZIP، README، د تنظیماتو لارښود، SQL migrations او د Build لارښوونې ولري.

**اصلي هدف:** د همدې موجودې NAVA پروژې دوام او بشپړول، نه د هغې بدیل یا له صفره نوې اپلیکیشن جوړول.
