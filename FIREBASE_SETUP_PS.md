# د NAVA خبرتیاوو مهم یادښت

## د اپ دننه څه فعال دي؟
- Android او iOS دواړو کې د Firebase Messaging د initialization هڅه کېږي.
- د خبرتیا اجازې غوښتنه یوازې هغه مهال کېږي چې کاروونکی د خبرتیا سویچ فعال کړي.
- د مخکینۍ (foreground) خبرتیاوو ښودل په دواړو سیستمونو کې کوډ شوي دي.

## د مالک له خوا لا اړین تنظیمات
1. د Firebase Console کې د Android اپ package com.nava.nava_news_quran ثبت او google-services.json په خصوصي repo کې وساتئ.
2. د Firebase Console کې د iOS اپ ثبت کړئ، GoogleService-Info.plist چمتو کړئ، او د Apple Developer له حسابه APNs Authentication Key Firebase ته اپلوډ کړئ.
3. د iOS native فایل نصب او signing باید د iOS build مخکې تنظیم شي؛ اوسنی workflow یوازې unsigned compile check کوي.
4. د Firebase Service Account JSON یوازې په Supabase Edge Function secrets کې وساتئ، نه په Flutter اپ یا GitHub کوډ کې.
5. د خبر د خپرېدو پر مهال د Firebase HTTP v1 له لارې Push استولو لپاره Edge Function/Database trigger جوړ او deploy کړئ. په اوسني repo کې send-news-push function او push notification SQL migration نشته؛ نو یوازې د اپ دننه سویچ د سرور Push نه شي لېږلای.
6. د Android او iOS واقعي وسایلو کې اجازه، token، foreground، background او terminated حالتونه جلا وازمویئ.

**امنیت:** د Firebase private key، Supabase service-role key او نور server secrets هېڅکله د اپ دننه مه اچوئ.
