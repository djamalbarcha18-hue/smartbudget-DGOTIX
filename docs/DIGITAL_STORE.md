# DGOTIX Digital Store (مخفي حتى الإطلاق)

متجر صغير لمنتجات SmartBudget الرقمية المالية. أول منتج فيه: **Savings Jars** (مصمم بطاقة تحدي الادخار القابلة للطباعة).

## العزل
- مفتاح البناء `AppEnv.digitalStore` = `!STORE_BUILD && (debug || DIGITAL_STORE=true)`.
- **لا يظهر أبدًا في نسخة Google Play** (`STORE_BUILD=true`) حتى لو فُعّل المفتاح بالخطأ.
- في نسخة الويب المنشورة: مطفأ. المسارات `/store…` غير موجودة أصلًا، والعنصر غير ظاهر في القائمة ولا في البحث.
- الكود يُحمَّل عند أول فتح فقط (`deferred`)، فلا يزيد حجم التطبيق لمن لا يفتحه.

## الإطلاق (على الموقع الرسمي فقط)
أضف `--dart-define=DIGITAL_STORE=true` إلى `DEFINES` في `.github/workflows/deploy-web.yml`.
قرر حينها إن كنت تريد شارة «جديد» (`isNew: true` في `nav_destinations.dart`، مع تحديث `test/app_menu_test.dart`).

## الملفات
`lib/features/digital_store/`
- `digital_store_pages.dart`: المكتبة التي يحمّلها الموجّه عند الطلب
- `presentation/digital_store_page.dart`: واجهة المتجر
- `savings_jars/domain/`: `jar_allocator.dart` (التوزيع بالوحدات الصغرى، فالمجموع يساوي الهدف بالضبط)، `jar_card.dart`، `jar_themes.dart` (7 قوالب)، `jar_layout.dart` (شبكة مشتركة بين المعاينة والـPDF)، `jar_texts.dart`
- `savings_jars/data/`: `jar_card_pdf.dart` (PDF متجه A4/A3، عمودي/أفقي، RTL)، `jar_card_export.dart` (خطوط التقارير المضمّنة، معاينة/طباعة/تنزيل/مشاركة)
- `savings_jars/application/jar_cards_controller.dart`: الحفظ على الجهاز (`sb_jar_cards_<user>`)
- `savings_jars/presentation/`: القائمة، الاستوديو (تصميم + متابعة)، عرض البطاقة
- `prints/`: تعابير البومة (16 وضعية في `assets/brand/owl-pose-*-plain.png`، بلا شعار مرسوم داخل الصورة: الشعار الرسمي يُرسم فقط من ملفه في ملصقات العلامة وتذييل الورقة) والبومة حاملة العملة `dgotix-owl-hero.png` كتميمة المطبوعات؛ ملصقات ومطبوعات البومة (`/store/prints`): ورقة ملصقات A4 (البومة وSmartBudget، الأهداف، الأظرف، عبارات تحفيزية، الإنجاز) بخطوط قص، ملصقات الكراريس والكتب (10 في الورقة)، فواصل الكتب (3)، غلاف الكوب 21.6 × 8.9 سم (مع خيار معكوس)، ظهر الهاتف (3 مقاسات). لا شيء يُحفظ؛ الـPDF يُولَّد على الجهاز.

## الحفظ والتكلفة
- البطاقات على الجهاز فقط: لا جداول ولا تخزين في Supabase، ولا يُرفع أي PDF. الـPDF يُولَّد محليًا عند الطلب.
- المزامنة بين الأجهزة (عبر `user_backups` الحالية) غير مفعّلة بعد: مرحلة لاحقة بعد موافقة المالك.

## الاختبارات
`test/digital_store_prints_test.dart`: كل قطعة داخل الورقة وبلا تداخل، كل الصيغ بعدة لغات، كل القوالب.
`test/digital_store_savings_jars_test.dart`: الحالات العشر من الطلب (التوزيع، العملة، العدد، الحفظ وإعادة الفتح، PDF بالعربية والإنجليزية على A4 وA3).
