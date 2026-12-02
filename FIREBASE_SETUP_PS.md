# د NAVA د خبرتیاوو بشپړ تنظیم (Android او iPhone)

د Supabase نښلول یوازې د خبرونو ډیټابېس فعالوي. د موبایل Push خبرتیاوې جلا Firebase او سروري تنظیم غواړي.

## ۱) د Firebase اپونه ثبتول
1. Firebase Console کې خپله Firebase پروژه پرانیزئ.
2. د Android اپ package باید `com.nava.nava_news_quran` وي او `google-services.json` د خصوصي GitHub Repository په Root کې وساتئ.
3. د iOS اپ Bundle ID باید د Flutter له جوړ شوي native پروژې سره برابر وي: `com.nava.navaNewsQuran`.
4. د iOS لپاره `GoogleService-Info.plist` ترلاسه کړئ. د GitHub Actions د iOS build لپاره یې Base64 متن د Repository Secret په توګه د `GOOGLE_SERVICE_INFO_PLIST_BASE64` په نوم وساتئ.
5. د Apple Developer حساب کې APNs Authentication Key جوړ کړئ، بیا یې د Firebase Project Settings → Cloud Messaging → Apple app configuration کې اپلوډ کړئ. د iOS Push لپاره دا شرط دی.

## ۲) د سرور رازونه
1. Firebase → Project settings → Service accounts کې د Firebase Admin SDK private key JSON جوړ کړئ.
2. دا JSON یوازې د Supabase Edge Function Secret کې وساتئ.
3. یو اوږد او تصادفي webhook رمز جوړ کړئ او لاندې Secretونه په Supabase Dashboard → Edge Functions → Secrets کې ثبت کړئ:
   - `FIREBASE_SERVICE_ACCOUNT_JSON` = د Firebase Service Account بشپړ JSON.
   - `NAVA_PUSH_WEBHOOK_SECRET` = اوږد او تصادفي webhook رمز.
   - د Supabase سروري Secret Key په Edge Function کې د Supabase له خوا په اوتومات ډول ورکول کېږي؛ کوډ د اوسني `SUPABASE_SECRET_KEYS` او پخواني `SUPABASE_SERVICE_ROLE_KEY` چاپېریال دواړه مني. دا کلید په موبایل یا GitHub کې مه اچوئ.

## ۳) د Push جدول او Edge Function
په خپل پروژه کې د Supabase SQL Editor له لارې دا migration یو ځل اجرا کړئ:
`supabase/migrations/20261204_push_notifications.sql`

بیا د Supabase CLI له لارې:
```bash
supabase functions deploy send-news-push --no-verify-jwt
```

## ۴) د خبرونو د جدول Webhook
په Supabase Dashboard کې Database → Webhooks → Create a new webhook:

- Name: `nava-published-news-push`
- Table: `public.articles`
- Events: `INSERT` او `UPDATE`
- Type: Supabase Edge Function
- Function: `send-news-push`
- HTTP Header: `x-nava-webhook-secret`
- Header value: عین هغه رمز چې د `NAVA_PUSH_WEBHOOK_SECRET` په Secret کې مو ثبت کړی.

Function یوازې هغه مهال خبرتیا استوي چې خبر له draft څخه published ته واوړي؛ د عنوان یا متن عادي سمونونه بیا خبرتیا نه استوي. د ډیټابېس log د تکراري Push مخه نیسي.

## ۵) د موبایل ازموینه
1. نوې Android نسخه نصب او د NAVA → نور → خبرتیاوې سویچ فعال کړئ.
2. په iPhone کې د Firebase plist، APNs او Apple signing له بشپړېدو وروسته همدا کار وکړئ.
3. په مدیر پینل کې یو نوی خبر د Published په حالت کې خپور کړئ.
4. خبرتیا باید پر ګډون شوو وسایلو راشي. د مخکینۍ، شالید او بند اپ حالتونه جلا وازمویئ.

## امنیت او محدودیتونه
- د Firebase Service Account private key او Supabase service-role key یوازې د سرور رازونه دي؛ په موبایل اپ، GitHub commit، screenshot او ZIP کې یې مه ساتئ.
- د iOS اوسنی GitHub workflow بې‌لاسلیکه compile ازموینه کوي؛ TestFlight/App Store لپاره Apple Developer حساب، certificate، provisioning profile او لاسلیک ته اړتیا ده.
- د خبرتیاوو سویچ د دې وسیلې اجازه او FCM topic ګډون کنټرولوي. د Push واقعي رسېدل د پورته سروري او APNs تنظیم پورې تړلي دي.
