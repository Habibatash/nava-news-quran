# د NAVA د حساب د تایید ایمیل تنظیم

د NAVA د حساب جوړولو کوډ د Supabase Auth له لارې د تایید لینک غواړي او د موبایل ژور لینک (deep link) ورسره لېږي. که کارن ته هېڅ ایمیل نه رسېږي، یوازې د Flutter کوډ بدلول د ایمیل د رسېدو ستونزه نه شي حل کولای؛ د Supabase د ایمیل لېږلو خدمت باید سم تنظیم وي.

## ۱. خپل SMTP لېږونکی تنظیم کړئ
1. په Supabase Dashboard کې خپله پروژه پرانیزئ.
2. Authentication → SMTP Settings ته لاړ شئ.
3. Custom SMTP فعال کړئ.
4. د خپل باوري ایمیل لېږونکي (SMTP provider) معلومات ولیکئ:
   - Host
   - Port (د provider له خوا ورکړل شوی TLS/SSL port)
   - Username
   - Password / SMTP API credential
   - Sender email (باید د provider له خوا تایید شوی وي)
   - Sender name: NAVA
5. Save کړئ.
6. د خپل SMTP provider له خوا د Sender domain لپاره SPF او DKIM (او که موجود وي DMARC) تایید کړئ، څو ایمیلونه Spam ته کم ولاړ شي.

**مهم:** د Supabase ازمایښتي/default SMTP یوازې د پروژې د Organization د ټیم مخکې مجاز ایمیلونو ته لېږل کوي؛ نورو ته `Email address not authorized` خطا ورکوي. د دې خدمت اوسنی حد ۲ ایمیلونه په ساعت کې دی او دا مقدار بدلېدای شي. د NAVA د عامو کاروونکو لپاره Custom SMTP حتمي دی. خپل SMTP رمز یوازې په Supabase Dashboard کې ثبت کړئ؛ په اپ، GitHub یا ChatGPT کې یې مه اچوئ.

## ۲. د تایید ایمیل تنظیم
1. Authentication → Providers → Email ته لاړ شئ.
2. د Email signups اجازه فعاله وساتئ.
3. Confirm email فعاله وساتئ، څو د خلکو حسابونه د ایمیل له تایید وروسته فعال شي.
4. Authentication → Email Templates → Confirm signup کې د تایید لینک داسې وساتئ:

```html
<h2>Confirm your NAVA account</h2>
<p>Tap the link below to verify your email address.</p>
<p><a href="{{ .ConfirmationURL }}">Confirm email address</a></p>
```

## ۳. د موبایل تایید لینک
په Authentication → URL Configuration کې د Redirect URLs لېست ته دا دقیق لینک ورزیات کړئ:

```text
com.nava.newsapp://auth-callback/
```

NAVA د حساب جوړولو او د تایید ایمیل د بیا لېږلو پر مهال همدا Redirect URL لېږي. Android او iOS دواړو کې د URL Scheme اړوند native تنظیم د Build workflow له لارې جوړېږي.

## ۴. د NAVA دننه
- د حساب جوړولو وروسته به کارن د ایمیل تایید پیغام وویني.
- د تایید ایمیل د بیا لېږلو تڼۍ به هم موجوده وي.
- د ایمیل Inbox او Spam/Junk دواړه باید وکتل شي.
- تر تایید وروسته کارن بېرته NAVA ته راګرځي او بیا ننوتل کوي.

## ۵. که ایمیل لا هم نه راځي
1. Supabase Dashboard → Logs → Auth کې د sign-up او SMTP handoff خطا وګورئ.
2. د خپل SMTP provider د Activity/Email logs پاڼه وګورئ چې Supabase پیغام ورته سپارلی که نه.
3. د Sender email او domain تایید، SMTP رمز، port او TLS تنظیمات بیا وکتئ.
4. د گیرونکي Spam/Junk، blocked senders او suppression list وګورئ.

Supabase د خپل SMTP provider تر لاس پورې د پیغام د سپارلو حالت ثبتوي؛ وروسته Inbox ته رسېدل د گیرونکي ایمیل خدمت او د لېږونکي provider پورې تړلي وي.
