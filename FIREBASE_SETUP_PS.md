# د NAVA د Push خبرتیاوو تنظیم (Firebase + Supabase)

دا لارښود د مالک لپاره دی. هېڅ Secret په چټ، GitHub کوډ یا ZIP کې مه اچوئ.

## تایید شوي ID ونې (له Native فایلونو)
- Android applicationId: `com.nava.nava_news_quran`
- iOS bundle ID: `com.nava.navaNewsQuran` (iOS په دې پړاو کې نه دی بشپړ شوی)

## ۱) Firebase پروژه او Android اپ
1. https://console.firebase.google.com ته ورشئ → **Add project** → نوم: NAVA.
2. **Add app → Android** → Package name: `com.nava.nava_news_quran` (دقیقاً همدا).
3. `google-services.json` ډاونلوډ کړئ. دا فایل په ZIP یا GitHub کې مه اچوئ.
4. د فایل Base64 جوړ کړئ:
   - Linux/macOS: `base64 -w0 google-services.json`
   - Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("google-services.json"))`
5. GitHub → Repository → Settings → Secrets and variables → Actions → **New repository secret**:
   نوم `GOOGLE_SERVICES_JSON_BASE64`، ارزښت: همدا Base64.
6. CI به Package name وګوري؛ که سم نه وي، Build په روښانه خطا ودرېږي.

## ۲) د سرور Credential (یوازې Supabase Secret)
1. Firebase → Project settings → Service accounts → **Generate new private key**. JSON فایل د ځان سره خوندي وساتئ.
2. Supabase Dashboard → Edge Functions → Secrets (یا CLI) دا دوه Secrets ثبت کړئ:
   - `FIREBASE_SERVICE_ACCOUNT_JSON` = د JSON بشپړ منځپانګه
   - `PUSH_WEBHOOK_SECRET` = تصادفي اوږده کلمه (`openssl rand -hex 32`)

## ۳) ډیټابېس او Function
1. Supabase → SQL Editor: د `supabase/migrations/20261203_push_notifications.sql` منځپانګه اجرا کړئ (ړنګونکی SQL نه لري).
2. Function خپور کړئ: `supabase functions deploy send-news-push --no-verify-jwt`
3. Dashboard → Database → Webhooks → **Create**:
   - Table: `public.push_notification_log`، Event: **Insert**
   - Type: Supabase Edge Function → `send-news-push`، Method: POST
   - HTTP Header: `x-webhook-secret` = د پورته Secret ارزښت

## ۴) کار کولو طریقه
- کله چې خبر له draft/archived څخه published ته ولاړ شي، Trigger د هغه خبر لپاره یوازې یو لاګ ثبتوي؛ بیا خپرېدل هیڅ نوی Push نه لېږي.
- Webhook Function رابولي او هره ژبه (ps, fa, en, ar) ته جلا Topic (`nava_news_<ژبه>`) کې خبرتیا لېږي.
- Payload یوازې سرلیک، لنډ متن او د خبر ID لري.
- اپ د لومړي پرانیستو پر مهال اجازه غواړي؛ د Settings → خبرتیاوې له سویچ سره خاموشي/بیا فعالېدل کېږي.

## ۵) ازموینه (واقعي Android وسیله)
1. Build بریالی شي او `nava-android-apk` نصب کړئ؛ اجازه ومنئ.
2. په Admin کې نوی خبر خپور کړئ → خبرتیا راشي.
3. App Foreground، Background او Terminated حالت ازمویئ؛ د خبرتیا په کلیک خبر خلاصېږي.
4. اجازه رد کړئ، سویچ بند/روښانه کړئ، ژبه بدله کړئ، همدا خبر بیا edit کړئ (باید نوی Push رانشي).
5. که Push نه راځي، SQL Editor کې وګورئ: `select * from push_notification_log order by created_at desc;`
   (`status` او `last_error` وګورئ).

## ۶) تر اوسه پاتې
- iOS: Apple Developer Account، APNs Authentication Key، `GoogleService-Info.plist` او Push/Background entitlements اړین دي؛ لا نه دي ترسره شوي.
- ناکامې شوې (`failed`) لاګونه په اتومات ډول بیا نه لېږل کېږي.
