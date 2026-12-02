# د NAVA د حساب د تایید ایمیل تنظیم — Custom SMTP

د NAVA د حساب تایید د Supabase Auth له لارې ترسره کېږي. که تایید لینک نه راځي، د اپ کوډ یوازې په خپله ایمیل نه شي لېږلی؛ په Supabase کې باید د ایمیل لېږونکی تنظیم شي.

## زما سپارښتنه: Resend

Resend د SMTP معلومات ورکوي چې له Supabase سره نښلول کېدای شي. د SMTP رمز به یو Resend API Key وي؛ دا د Gmail پټنوم نه دی.

### لومړی: په Resend کې حساب او د لېږلو Domain

1. په موبایل کې دا ویبپاڼه خلاصه کړه: https://resend.com
2. حساب جوړ کړه او Dashboard ته ننوځه.
3. له مېنو څخه **Domains** وټاکه.
4. **Add Domain** ووهه او هغه Domain ولیکه چې ته یې مالک یې، لکه `example.com` یا د ایمیل لپاره جلا فرعي Domain لکه `mail.example.com`.
5. Resend به څو DNS ریکارډونه درکړي؛ عموماً د DKIM او SPF لپاره. هماغه ریکارډونه د Domain د DNS مدیریت په پاڼه کې اضافه کړه. ریکارډونه له ځانه مه جوړوه او مه یې بدلوله.
6. بېرته Resend ته راشه او **Verify** ووهه. تر هغه مه ځه چې Domain د Verified/Active حالت ته نه وي رسېدلی.

**مهم:** د عامو کاروونکو لپاره باید داسې Domain ولرې چې د DNS تنظیم یې ستا په واک کې وي. یوازې د Gmail شخصي پته د NAVA د عامو تایید ایمیلونو د لېږونکي Domain بدیل نه ده. د لېږونکي پته باید د Resend له خوا تایید شوي Domain لاندې وي، لکه `no-reply@mail.example.com`.

### دویم: Resend API Key جوړول

1. په Resend کې **API Keys** خلاص کړه.
2. **Create API Key** ووهه.
3. نوم ورکړه: `NAVA Supabase SMTP`.
4. Permission کې **Sending access** وټاکه او د NAVA د تایید شوي Domain اجازه ورکړه.
5. Key جوړ کړه او په امن ځای کې یې وساته. دا Key بیا ښايي بشپړ ښکاره نه شي.

دا Key د Supabase SMTP Password دی، نه د Gmail رمز. له بل چا سره یې مه شریکوه او په GitHub یا اپ کې یې مه لیکه.

### درېیم: په Supabase کې Custom SMTP فعالول

1. دا خلاص کړه: https://supabase.com/dashboard
2. د NAVA خپله Project وټاکه.
3. له کیڼ مېنو **Authentication** خلاص کړه.
4. د Auth د تنظیماتو په پاڼه کې **SMTP Settings** پیدا کړه.
5. **Enable Custom SMTP** فعال کړه.
6. لاندې معلومات همداسې ولیکه:

| د Supabase ساحه | ارزښت |
|---|---|
| Sender name | NAVA |
| Sender email | `no-reply@mail.example.com` — د خپل تایید شوي Domain پته وکاروه |
| Host | `smtp.resend.com` |
| Port | `465` |
| Username | `resend` |
| Password | هغه Resend API Key چې پورته دې جوړ کړ |

7. **Save** ووهه.

د Resend د SMTP رسمي معلومات Host `smtp.resend.com`، Port `465`، Username `resend` او Password د API Key ارزښت دی. که ستا Resend Dashboard بل Port درته وښيي، د هماغه خدمت تازه رسمي معلومات تعقیب کړه.

### څلورم: د حساب تایید تنظیمات مه بندوه

1. په Supabase کې **Authentication → Providers → Email** ته لاړ شه.
2. **Email signups** فعال وساته.
3. **Confirm email** فعال وساته. دا مه بندوه؛ بندول یې د ایمیل تایید امنیتي ساتنه له منځه وړي.
4. **Authentication → URL Configuration** ته لاړ شه.
5. د **Redirect URLs** په برخه کې دا دقیق آدرس اضافه کړه:

```text
com.nava.newsapp://auth-callback/
```

6. په **Authentication → Email Templates → Confirm signup** کې د تایید لینک باید `{{ .ConfirmationURL }}` وکاروي. د بېلګې Template:

```html
<h2>Confirm your NAVA account</h2>
<p>Tap the link below to verify your email address.</p>
<p><a href="{{ .ConfirmationURL }}">Confirm email address</a></p>
```

### پنځم: ازموینه

1. په NAVA کې د اړیکو/پیغامونو برخه خلاصه کړه.
2. د بل ایمیل په وسیله د ازموینې حساب جوړ کړه.
3. د Inbox او Spam/Junk دواړه وګوره.
4. د NAVA د تایید ایمیل د بیا لېږلو تڼۍ هم وازمویه.
5. لینک خلاص کړه؛ باید NAVA ته بېرته راوګرځې او حساب تایید شي.
6. که ایمیل نه وي راغلی، د Resend په **Emails** برخه کې وګوره چې ایمیل ثبت شوی، rejected شوی، bounced شوی او که delivered ښودل شوی دی.
7. د Supabase **Authentication → Logs** کې د Auth اړوند خطا هم وګوره.

### عامې ستونزې

- `Email address not authorized`: Custom SMTP نه دی فعال شوی، یا Save شوی SMTP سم نه دی.
- `Invalid login` یا authentication error: Host/Port/Username غلط دي یا د Resend API Key ناسم دی.
- `Domain not verified`: د Resend Domain او DNS ریکارډونه بشپړ نه دي.
- ایمیل Spam ته ځي: د Resend Domain لپاره SPF او DKIM تایید کړه؛ DMARC هم د Domain له DNS سره د Resend د لارښود مطابق تنظیم کړه.
- د لېږلو حد: د Supabase Auth د ایمیل rate limit په Authentication Rate Limits کې وګوره. د Supabase Default لېږونکی اوس یوازې ۲ ایمیلونه په ساعت کې لېږي او یوازې د پروژې د Organization مخکې مجاز ټیمي ایمیلونو ته؛ دا د عامو کاروونکو لپاره مناسب نه دی.

**امنیت:** د Gmail شخصي پټنوم، د Resend API Key، د SMTP Password، او نور Secrets په چټ، عکس، GitHub یا د Flutter په کوډ کې مه شریکوه. یوازې د Supabase په SMTP Settings کې یې ثبت کړه.
