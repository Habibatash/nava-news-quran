import 'package:flutter/widgets.dart';
import 'nava_strings.dart';

class AdminStrings extends NavaStrings {
  const AdminStrings(super.languageCode);

  static AdminStrings of(BuildContext context) =>
      AdminStrings(Localizations.localeOf(context).languageCode);

  static const Map<String, Map<String, String>> _admin = {
    'ps': {
      'admin_panel':'د خبرونو مدیریت','admin_sign_in':'د مدیر ننوتل','admin_sign_in_note':'یوازې باوري مدیران او اېډېټران دې برخې ته داخلېدای شي.',
      'email':'برېښنالیک','password':'پټنوم','valid_email':'سم برېښنالیک ولیکئ.','password_too_short':'پټنوم لږ تر لږه ۸ توري ولري.',
      'sign_in':'ننوتل','admin_security_note':'حساب باید د NAVA په سرور کې جوړ او د مدیر یا اېډېټر رول ولري.',
      'sign_out':'وتل','no_admin_access':'د مدیریت اجازه نه لرئ','no_admin_access_body':'دا حساب یوازې د لوستونکي رول لري. باوري مدیر دې د مدیر یا اېډېټر اجازه ورکړي.',
      'role':'ستاسو رول','admin_role':'مدیر','editor_role':'اېډېټر','new_article':'نوی خبر','manage_articles':'خبرونه او مسودې',
      'no_articles_admin':'تر اوسه خبر نشته','create_first_article':'د نوي خبر د لیکلو لپاره لاندې تڼۍ وکاروئ.',
      'published':'خپور شوی','archived':'آرشیف شوی','draft':'مسوده','article_actions':'د خبر کړنې','edit':'سمون','publish':'خپرول',
      'move_to_draft':'مسودې ته لېږل','archive':'آرشیف کول','refresh':'تازه کول','saved':'بدلونونه خوندي شول.',
      'edit_article':'د خبر سمون','article_title':'د خبر سرلیک','category':'کټګوري','article_summary':'لنډیز (اختیاري)',
      'article_body':'د خبر بشپړ متن','cover_image':'د خبر انځور','image_too_large':'انځور باید له ۱۵ مېګابایټه کوچنی وي.',
      'choose_image':'له موبایل څخه انځور وټاکئ','image_url_optional':'یا د انځور لینک (اختیاري)','video_url_optional':'د ویډیو لینک (اختیاري)',
      'mark_breaking':'عاجل خبر وټاکئ','mark_featured':'ځانګړی خبر وټاکئ',
      'editor_security_note':'یوازې خپاره شوي خبرونه عام لوستونکي ویني. مسودې او آرشیف شوي خبرونه عام نه دي.',
      'save_draft':'مسوده خوندي کړئ','required_field':'دا برخه اړینه ده.',
      'categories_missing':'په سرور کې فعاله کټګورۍ نشته. لومړی یې په ډیټابېس کې فعاله کړئ.',
      'connection_error':'له سرور سره اړیکه ټینګه نه شوه.','retry':'بیا هڅه','backend_title':'سرور نه دی نښلول شوی',
      'backend_body':'د مدیر برخې لپاره د Supabase URL او عامه کلید ته اړتیا ده.'
    },
    'fa': {
      'admin_panel':'مدیریت خبرها','admin_sign_in':'ورود مدیر','admin_sign_in_note':'فقط مدیران و ویراستاران تأییدشده می‌توانند وارد شوند.',
      'email':'ایمیل','password':'گذرواژه','valid_email':'ایمیل معتبر وارد کنید.','password_too_short':'گذرواژه باید حداقل ۸ نویسه باشد.',
      'sign_in':'ورود','admin_security_note':'حساب باید در سرور NAVA ساخته شده و نقش مدیر یا ویراستار داشته باشد.',
      'sign_out':'خروج','no_admin_access':'اجازه مدیریت ندارید','no_admin_access_body':'این حساب نقش خواننده دارد. مدیر معتبر باید نقش مدیر یا ویراستار بدهد.',
      'role':'نقش شما','admin_role':'مدیر','editor_role':'ویراستار','new_article':'خبر جدید','manage_articles':'خبرها و پیش‌نویس‌ها',
      'no_articles_admin':'هنوز خبری وجود ندارد','create_first_article':'برای نوشتن خبر جدید از دکمه زیر استفاده کنید.',
      'published':'منتشر شده','archived':'بایگانی شده','draft':'پیش‌نویس','article_actions':'عملیات خبر','edit':'ویرایش','publish':'انتشار',
      'move_to_draft':'انتقال به پیش‌نویس','archive':'بایگانی','refresh':'تازه‌سازی','saved':'تغییرات ذخیره شد.',
      'edit_article':'ویرایش خبر','article_title':'عنوان خبر','category':'دسته‌بندی','article_summary':'خلاصه (اختیاری)',
      'article_body':'متن کامل خبر','cover_image':'تصویر خبر','image_too_large':'اندازه تصویر باید کمتر از ۱۵ مگابایت باشد.',
      'choose_image':'انتخاب تصویر از موبایل','image_url_optional':'یا نشانی تصویر (اختیاری)','video_url_optional':'نشانی ویدیو (اختیاری)',
      'mark_breaking':'خبر فوری','mark_featured':'خبر ویژه',
      'editor_security_note':'فقط خبرهای منتشرشده برای خوانندگان عمومی قابل مشاهده‌اند. پیش‌نویس‌ها و خبرهای بایگانی‌شده عمومی نیستند.',
      'save_draft':'ذخیره پیش‌نویس','required_field':'تکمیل این بخش الزامی است.',
      'categories_missing':'دسته‌بندی فعالی در سرور وجود ندارد. ابتدا آن را در پایگاه داده فعال کنید.',
      'connection_error':'اتصال به سرور برقرار نشد.','retry':'تلاش دوباره','backend_title':'سرور متصل نیست',
      'backend_body':'برای بخش مدیریت، نشانی و کلید عمومی Supabase لازم است.'
    },
    'en': {
      'admin_panel':'News management','admin_sign_in':'Administrator sign in','admin_sign_in_note':'Only approved administrators and editors can enter this area.',
      'email':'Email','password':'Password','valid_email':'Enter a valid email address.','password_too_short':'Password must be at least 8 characters.',
      'sign_in':'Sign in','admin_security_note':'The account must exist in the NAVA backend and have an administrator or editor role.',
      'sign_out':'Sign out','no_admin_access':'No management access','no_admin_access_body':'This account has reader access. A trusted administrator must assign the administrator or editor role.',
      'role':'Your role','admin_role':'Administrator','editor_role':'Editor','new_article':'New article','manage_articles':'Articles and drafts',
      'no_articles_admin':'No articles yet','create_first_article':'Use the button below to write the first article.',
      'published':'Published','archived':'Archived','draft':'Draft','article_actions':'Article actions','edit':'Edit','publish':'Publish',
      'move_to_draft':'Move to draft','archive':'Archive','refresh':'Refresh','saved':'Changes saved.',
      'edit_article':'Edit article','article_title':'Article headline','category':'Category','article_summary':'Summary (optional)',
      'article_body':'Full article text','cover_image':'Cover image','image_too_large':'The image must be smaller than 15 MB.',
      'choose_image':'Choose image from device','image_url_optional':'Or image URL (optional)','video_url_optional':'Video URL (optional)',
      'mark_breaking':'Mark as breaking news','mark_featured':'Mark as featured',
      'editor_security_note':'Only published articles are visible to public readers. Drafts and archived articles remain private.',
      'save_draft':'Save draft','required_field':'This field is required.',
      'categories_missing':'No active categories exist on the server. Enable categories in the database first.',
      'connection_error':'Could not connect to the server.','retry':'Try again','backend_title':'Server not connected',
      'backend_body':'The Supabase URL and public key are required for the management area.'
    },
    'ar': {
      'admin_panel':'إدارة الأخبار','admin_sign_in':'دخول المدير','admin_sign_in_note':'يمكن للمديرين والمحررين المعتمدين فقط الدخول إلى هذه الصفحة.',
      'email':'البريد الإلكتروني','password':'كلمة المرور','valid_email':'أدخل عنوان بريد صحيحاً.','password_too_short':'يجب أن تتكون كلمة المرور من ٨ أحرف على الأقل.',
      'sign_in':'دخول','admin_security_note':'يجب إنشاء الحساب في خادم NAVA ومنحه دور المدير أو المحرر.',
      'sign_out':'تسجيل الخروج','no_admin_access':'لا تملك صلاحية الإدارة','no_admin_access_body':'هذا الحساب مخصص للقراءة. يجب على مدير موثوق منحه دور المدير أو المحرر.',
      'role':'دورك','admin_role':'مدير','editor_role':'محرر','new_article':'خبر جديد','manage_articles':'الأخبار والمسودات',
      'no_articles_admin':'لا توجد أخبار بعد','create_first_article':'استخدم الزر أدناه لكتابة أول خبر.',
      'published':'منشور','archived':'مؤرشف','draft':'مسودة','article_actions':'إجراءات الخبر','edit':'تعديل','publish':'نشر',
      'move_to_draft':'إعادة إلى المسودة','archive':'أرشفة','refresh':'تحديث','saved':'تم حفظ التغييرات.',
      'edit_article':'تعديل الخبر','article_title':'عنوان الخبر','category':'التصنيف','article_summary':'ملخص (اختياري)',
      'article_body':'النص الكامل للخبر','cover_image':'صورة الخبر','image_too_large':'يجب أن يكون حجم الصورة أقل من ١٥ ميغابايت.',
      'choose_image':'اختيار صورة من الجهاز','image_url_optional':'أو رابط الصورة (اختياري)','video_url_optional':'رابط الفيديو (اختياري)',
      'mark_breaking':'تحديد كخبر عاجل','mark_featured':'تحديد كخبر مميز',
      'editor_security_note':'الأخبار المنشورة فقط تظهر للقراء. تبقى المسودات والأخبار المؤرشفة غير عامة.',
      'save_draft':'حفظ المسودة','required_field':'هذا الحقل مطلوب.',
      'categories_missing':'لا توجد تصنيفات نشطة على الخادم. فعّل التصنيفات في قاعدة البيانات أولاً.',
      'connection_error':'تعذر الاتصال بالخادم.','retry':'إعادة المحاولة','backend_title':'الخادم غير متصل',
      'backend_body':'يلزم إدخال رابط Supabase والمفتاح العام لاستخدام إدارة الأخبار.'
    }
  };

  @override
  String get(String key) => _admin[languageCode]?[key] ?? super.get(key);
}
