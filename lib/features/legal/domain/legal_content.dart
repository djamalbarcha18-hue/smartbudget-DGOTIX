import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';

/// Which legal document to render.
enum LegalDoc { privacy, terms }

/// One titled paragraph of a legal document.
class LegalSection {
  const LegalSection(this.heading, this.body);
  final String heading;
  final String body;
}

/// Plain-language legal content that accurately reflects how the app actually
/// handles data (local-first, optional cloud sync, optional AI, optional paid
/// subscriptions). Kept here as long-form prose rather than in the ARB files,
/// and easy for the operator to review/customize before launch.
///
/// This is a plain-language template, not legal advice — the operator should
/// have it reviewed for their jurisdiction before relying on it.
abstract final class LegalContent {
  /// Bump when the wording changes materially (shown as "last updated").
  static const String lastUpdated = '2026-12-13';

  static String get _app => AppConfig.appName;
  static String get _brand => AppConfig.parentBrand;

  /// How to reach us, phrased to finish a sentence ("contact us …"). Uses the
  /// support email once one is configured, otherwise the in-app Help page — a
  /// placeholder address is never shown.
  static String get _reachEn => AppConfig.hasSupportEmail
      ? 'at ${AppConfig.supportEmail}'
      : 'through the Help & Support page in the app';
  static String get _reachAr => AppConfig.hasSupportEmail
      ? 'على ${AppConfig.supportEmail}'
      : 'عبر صفحة المساعدة والدعم في التطبيق';

  static String get _reachFr => AppConfig.hasSupportEmail
      ? 'à ${AppConfig.supportEmail}'
      : 'via la page Aide et assistance de l\'application';

  static String get _reachId => AppConfig.hasSupportEmail
      ? 'di ${AppConfig.supportEmail}'
      : 'melalui halaman Bantuan & Dukungan di aplikasi';

  static String get _reachEs => AppConfig.hasSupportEmail
      ? 'en ${AppConfig.supportEmail}'
      : 'desde la página Ayuda y soporte de la app';

  static String get _reachTr => AppConfig.hasSupportEmail
      ? '${AppConfig.supportEmail} adresinden'
      : 'uygulamadaki Yardım ve destek sayfasından';

  static String get _reachMs => AppConfig.hasSupportEmail
      ? 'di ${AppConfig.supportEmail}'
      : 'melalui halaman Bantuan & sokongan dalam aplikasi';

  static String get _reachUr => AppConfig.hasSupportEmail
      ? '${AppConfig.supportEmail} پر'
      : 'ایپ میں مدد اور سپورٹ کے صفحے کے ذریعے';

  static String get _reachDe => AppConfig.hasSupportEmail
      ? 'unter ${AppConfig.supportEmail}'
      : 'über die Seite Hilfe & Support in der App';

  static String get _reachPt => AppConfig.hasSupportEmail
      ? 'pelo e-mail ${AppConfig.supportEmail}'
      : 'pela página Ajuda e suporte do app';

  static String get _reachIt => AppConfig.hasSupportEmail
      ? 'all\'indirizzo ${AppConfig.supportEmail}'
      : 'dalla pagina Aiuto e supporto dell\'app';

  static String get _reachNl => AppConfig.hasSupportEmail
      ? 'via ${AppConfig.supportEmail}'
      : 'via de pagina Hulp en support in de app';

  static String get _reachBs => AppConfig.hasSupportEmail
      ? 'na ${AppConfig.supportEmail}'
      : 'preko stranice Pomoć i podrška u aplikaciji';

  static String get _reachSq => AppConfig.hasSupportEmail
      ? 'në ${AppConfig.supportEmail}'
      : 'nga faqja Ndihmë dhe mbështetje në aplikacion';

  static String get _reachRu => AppConfig.hasSupportEmail
      ? 'по адресу ${AppConfig.supportEmail}'
      : 'через страницу «Помощь и поддержка» в приложении';

  static String get _reachSw => AppConfig.hasSupportEmail
      ? 'kupitia ${AppConfig.supportEmail}'
      : 'kupitia ukurasa wa Msaada kwenye programu';

  static String get _reachHa => AppConfig.hasSupportEmail
      ? 'ta ${AppConfig.supportEmail}'
      : 'ta shafin Taimako a cikin manhajar';

  static String get _reachAf => AppConfig.hasSupportEmail
      ? 'via ${AppConfig.supportEmail}'
      : 'via die Hulp en ondersteuning-bladsy in die app';

  static String get _reachFa => AppConfig.hasSupportEmail
      ? 'از طریق ${AppConfig.supportEmail}'
      : 'از طریق صفحه راهنما و پشتیبانی در برنامه';

  static String get _reachHi => AppConfig.hasSupportEmail
      ? '${AppConfig.supportEmail} पर'
      : 'ऐप के मदद और सहायता पेज से';

  static String get _reachZh => AppConfig.hasSupportEmail
      ? '通过 ${AppConfig.supportEmail} '
      : '通过应用的“帮助与支持”页面';

  static String get _reachJa => AppConfig.hasSupportEmail
      ? '${AppConfig.supportEmail} まで'
      : 'アプリの「ヘルプとサポート」ページから';

  static String get _reachKo => AppConfig.hasSupportEmail
      ? '${AppConfig.supportEmail}(으)로'
      : '앱의 “도움말과 지원” 페이지에서';

  /// The anonymous error-report paragraph, in the languages offered (a hidden
  /// language falls back to English). Added to the privacy policy only while
  /// [AppEnv.errorReports] is on.
  /// Shown while anonymous error reports are on.
  static Map<AppLang, LegalSection> get _errorReports => <AppLang, LegalSection>{
    AppLang.en: LegalSection('Error reports', 'If the app meets an unexpected error, it may send only the type of error, the app version and the platform — never your data, your account or anything you typed — so we can fix it. You can turn this off in Settings → Security and privacy.'),
    AppLang.ar: LegalSection('تقارير الأخطاء', 'إذا واجه التطبيق خطأً غير متوقع، قد يرسل نوع الخطأ وإصدار التطبيق والمنصّة فقط — دون بياناتك أو حسابك أو أي شيء كتبته — لنتمكّن من إصلاحه. يمكنك إيقاف ذلك من الإعدادات ← الأمان والخصوصية.'),
    AppLang.fr: LegalSection('Rapports d\'erreur', 'Si l\'application rencontre une erreur inattendue, elle peut envoyer seulement le type d\'erreur, la version de l\'application et la plateforme — jamais vos données, votre compte ni ce que vous avez saisi — pour que nous puissions la corriger. Vous pouvez le désactiver dans Paramètres → Sécurité et confidentialité.'),
    AppLang.es: LegalSection('Informes de errores', 'Si la app encuentra un error inesperado, puede enviar solo el tipo de error, la versión de la app y la plataforma — nunca tus datos, tu cuenta ni lo que escribiste — para que podamos corregirlo. Puedes desactivarlo en Ajustes → Seguridad y privacidad.'),
    AppLang.de: LegalSection('Fehlerberichte', 'Trifft die App auf einen unerwarteten Fehler, kann sie nur die Fehlerart, die App-Version und die Plattform senden — nie Ihre Daten, Ihr Konto oder Ihre Eingaben —, damit wir ihn beheben können. Sie können das in Einstellungen → Sicherheit und Datenschutz ausschalten.'),
    AppLang.it: LegalSection('Segnalazioni di errore', 'Se l\'app incontra un errore imprevisto, può inviare solo il tipo di errore, la versione dell\'app e la piattaforma — mai i tuoi dati, l\'account o ciò che hai scritto — per permetterci di correggerlo. Puoi disattivarlo in Impostazioni → Sicurezza e privacy.'),
    AppLang.pt: LegalSection('Relatórios de erros', 'Se a app encontrar um erro inesperado, pode enviar só o tipo de erro, a versão da app e a plataforma — nunca os seus dados, a conta ou o que escreveu — para o podermos corrigir. Pode desligar isto em Configurações → Segurança e privacidade.'),
    AppLang.nl: LegalSection('Foutrapporten', 'Als de app een onverwachte fout tegenkomt, kan hij alleen het soort fout, de appversie en het platform sturen — nooit je gegevens, je account of wat je typte — zodat we het kunnen oplossen. Je kunt dit uitzetten in Instellingen → Beveiliging en privacy.'),
    AppLang.tr: LegalSection('Hata raporları', 'Uygulama beklenmedik bir hatayla karşılaşırsa, düzeltebilmemiz için yalnızca hatanın türünü, uygulama sürümünü ve platformu gönderebilir — verilerinizi, hesabınızı veya yazdıklarınızı asla. Bunu Ayarlar → Güvenlik ve gizlilik bölümünden kapatabilirsiniz.'),
    AppLang.id: LegalSection('Laporan error', 'Jika aplikasi mengalami error tak terduga, aplikasi dapat mengirim hanya jenis error, versi aplikasi, dan platform — tidak pernah data, akun, atau apa pun yang Anda ketik — agar kami bisa memperbaikinya. Anda dapat mematikannya di Pengaturan → Keamanan dan privasi.'),
    AppLang.ms: LegalSection('Laporan ralat', 'Jika aplikasi menghadapi ralat tidak dijangka, ia boleh menghantar hanya jenis ralat, versi aplikasi dan platform — tidak pernah data, akaun atau apa yang anda taip — supaya kami boleh membetulkannya. Anda boleh mematikannya di Tetapan → Keselamatan dan privasi.'),
    AppLang.ur: LegalSection('خرابی کی رپورٹس', 'اگر ایپ کو غیر متوقع خرابی پیش آئے تو وہ صرف خرابی کی قسم، ایپ کا ورژن اور پلیٹ فارم بھیج سکتی ہے — کبھی آپ کا ڈیٹا، اکاؤنٹ یا لکھا ہوا کچھ نہیں — تاکہ ہم اسے ٹھیک کر سکیں۔ آپ اسے سیٹنگز ← سیکیورٹی اور رازداری میں بند کر سکتے ہیں۔'),
    AppLang.fa: LegalSection('گزارش خطا', 'اگر برنامه با خطای غیرمنتظره‌ای روبه‌رو شود، ممکن است فقط نوع خطا، نسخهٔ برنامه و سکو را بفرستد — هرگز داده‌ها، حساب یا آنچه نوشته‌اید — تا بتوانیم آن را رفع کنیم. می‌توانید آن را در تنظیمات ← امنیت و حریم خصوصی خاموش کنید.'),
    AppLang.hi: LegalSection('त्रुटि रिपोर्ट', 'यदि ऐप में कोई अप्रत्याशित त्रुटि आए, तो वह केवल त्रुटि का प्रकार, ऐप संस्करण और प्लेटफ़ॉर्म भेज सकता है — कभी आपका डेटा, खाता या लिखा हुआ कुछ नहीं — ताकि हम उसे ठीक कर सकें। आप इसे सेटिंग्स → सुरक्षा और गोपनीयता में बंद कर सकते हैं।'),
    AppLang.ru: LegalSection('Отчёты об ошибках', 'Если в приложении произошла непредвиденная ошибка, оно может отправить только тип ошибки, версию приложения и платформу — никогда ваши данные, аккаунт или введённое вами, — чтобы мы могли её исправить. Это можно отключить в Настройки → Безопасность и конфиденциальность.'),
    AppLang.zh: LegalSection('错误报告', '若应用遇到意外错误，它可能只发送错误类型、应用版本和平台——绝不包含你的数据、账户或你输入的内容——以便我们修复。你可以在 设置 → 安全和隐私 中关闭。'),
    AppLang.ja: LegalSection('エラー報告', '予期しないエラーが起きた場合、修正のためにエラーの種類、アプリのバージョン、プラットフォームのみを送信することがあります。データ、アカウント、入力内容は送りません。設定 → セキュリティとプライバシー でオフにできます。'),
    AppLang.ko: LegalSection('오류 보고', '예상치 못한 오류가 생기면 수정을 위해 오류 종류, 앱 버전, 플랫폼만 보낼 수 있습니다. 데이터, 계정, 입력한 내용은 절대 보내지 않습니다. 설정 → 보안 및 개인정보에서 끌 수 있습니다.'),
    AppLang.bs: LegalSection('Izvještaji o greškama', 'Ako aplikacija naiđe na neočekivanu grešku, može poslati samo vrstu greške, verziju aplikacije i platformu — nikad tvoje podatke, račun ili ono što si unio — da bismo je popravili. To možeš isključiti u Postavke → Sigurnost i privatnost.'),
    AppLang.sq: LegalSection('Raportet e gabimeve', 'Nëse aplikacioni has një gabim të papritur, mund të dërgojë vetëm llojin e gabimit, versionin e aplikacionit dhe platformën — kurrë të dhënat, llogarinë ose atë që ke shkruar — që ta rregullojmë. Mund ta fikësh te Cilësimet → Siguria dhe privatësia.'),
    AppLang.sw: LegalSection('Ripoti za hitilafu', 'Programu ikikutana na hitilafu isiyotarajiwa, inaweza kutuma aina ya hitilafu, toleo la programu na jukwaa tu — kamwe si data yako, akaunti au ulichoandika — ili tuirekebishe. Unaweza kuzima hili kwenye Mipangilio → Usalama na faragha.'),
    AppLang.ha: LegalSection('Rahoton kurakurai', 'Idan manhajar ta gamu da kuskuren da ba a zata ba, tana iya aika nau\'in kuskuren, sigar manhajar da dandali kawai — ba bayananka, asusunka ko abin da ka rubuta ba — don mu gyara shi. Za ka iya kashe wannan a Saituna → Tsaro da sirri.'),
    AppLang.af: LegalSection('Foutverslae', 'As die app ’n onverwagte fout teëkom, kan dit net die soort fout, die app-weergawe en die platform stuur — nooit jou data, rekening of wat jy getik het nie — sodat ons dit kan regmaak. Jy kan dit in Instellings → Sekuriteit en privaatheid afskakel.'),
  };

  /// Shown while the anonymous trip counts are on (trips are SmartTrip only).
  static Map<AppLang, LegalSection> get _anonCounts => <AppLang, LegalSection>{
    AppLang.en: LegalSection('Anonymous counts', 'When you create a trip, the app only adds one to that day\'s count of planned trips — nothing that identifies you, your device or your trip. You can turn this off in Settings → Security and privacy.'),
    AppLang.ar: LegalSection('إحصاءات مجهولة', 'عند إنشاء رحلة يضيف التطبيق واحدًا فقط إلى عدد الرحلات المخطّطة في ذلك اليوم — دون أي شيء يعرّف بك أو بجهازك أو برحلتك. يمكنك إيقاف ذلك من الإعدادات ← الأمان والخصوصية.'),
    AppLang.fr: LegalSection('Comptages anonymes', 'Quand vous créez un voyage, l\'application ajoute seulement un au nombre de voyages prévus ce jour-là — rien qui vous identifie, ni votre appareil ni votre voyage. Vous pouvez le désactiver dans Paramètres → Sécurité et confidentialité.'),
    AppLang.es: LegalSection('Recuentos anónimos', 'Al crear un viaje, la app solo suma uno al recuento de viajes planificados de ese día — nada que te identifique a ti, tu dispositivo o tu viaje. Puedes desactivarlo en Ajustes → Seguridad y privacidad.'),
    AppLang.de: LegalSection('Anonyme Zählungen', 'Wenn Sie eine Reise anlegen, zählt die App nur eins zur Zahl der an diesem Tag geplanten Reisen hinzu — nichts, was Sie, Ihr Gerät oder Ihre Reise erkennbar macht. Sie können das in Einstellungen → Sicherheit und Datenschutz ausschalten.'),
    AppLang.it: LegalSection('Conteggi anonimi', 'Quando crei un viaggio, l\'app aggiunge solo uno al numero di viaggi pianificati quel giorno — nulla che identifichi te, il dispositivo o il viaggio. Puoi disattivarlo in Impostazioni → Sicurezza e privacy.'),
    AppLang.pt: LegalSection('Contagens anónimas', 'Ao criar uma viagem, a app só soma um à contagem de viagens planeadas nesse dia — nada que o identifique, nem o dispositivo nem a viagem. Pode desligar isto em Configurações → Segurança e privacidade.'),
    AppLang.nl: LegalSection('Anonieme tellingen', 'Als je een reis aanmaakt, telt de app alleen één op bij het aantal geplande reizen van die dag — niets wat jou, je apparaat of je reis herkenbaar maakt. Je kunt dit uitzetten in Instellingen → Beveiliging en privacy.'),
    AppLang.tr: LegalSection('Anonim sayımlar', 'Bir seyahat oluşturduğunuzda uygulama yalnızca o günün planlanan seyahat sayısına bir ekler — sizi, cihazınızı veya seyahatinizi tanıtan hiçbir şey yoktur. Bunu Ayarlar → Güvenlik ve gizlilik bölümünden kapatabilirsiniz.'),
    AppLang.id: LegalSection('Hitungan anonim', 'Saat Anda membuat perjalanan, aplikasi hanya menambah satu ke jumlah perjalanan yang direncanakan hari itu — tanpa apa pun yang mengenali Anda, perangkat, atau perjalanan Anda. Anda dapat mematikannya di Pengaturan → Keamanan dan privasi.'),
    AppLang.ms: LegalSection('Kiraan tanpa nama', 'Apabila anda mencipta perjalanan, aplikasi hanya menambah satu kepada kiraan perjalanan dirancang hari itu — tiada apa yang mengenal pasti anda, peranti atau perjalanan anda. Anda boleh mematikannya di Tetapan → Keselamatan dan privasi.'),
    AppLang.ur: LegalSection('گمنام گنتی', 'سفر بنانے پر ایپ صرف اس دن کے منصوبہ بند سفروں کی گنتی میں ایک کا اضافہ کرتی ہے — آپ، آپ کے آلے یا سفر کی کوئی پہچان نہیں۔ آپ اسے سیٹنگز ← سیکیورٹی اور رازداری میں بند کر سکتے ہیں۔'),
    AppLang.fa: LegalSection('شمارش ناشناس', 'وقتی سفری می‌سازید، برنامه فقط یکی به شمار سفرهای برنامه‌ریزی‌شدهٔ آن روز می‌افزاید — بدون چیزی که شما، دستگاه یا سفرتان را شناسایی کند. می‌توانید آن را در تنظیمات ← امنیت و حریم خصوصی خاموش کنید.'),
    AppLang.hi: LegalSection('गुमनाम गणना', 'यात्रा बनाने पर ऐप केवल उस दिन की नियोजित यात्राओं की गिनती में एक जोड़ता है — आपकी, आपके डिवाइस या यात्रा की कोई पहचान नहीं। आप इसे सेटिंग्स → सुरक्षा और गोपनीयता में बंद कर सकते हैं।'),
    AppLang.ru: LegalSection('Анонимные подсчёты', 'Когда вы создаёте поездку, приложение лишь добавляет единицу к числу запланированных в этот день поездок — ничего, что указывает на вас, устройство или поездку. Это можно отключить в Настройки → Безопасность и конфиденциальность.'),
    AppLang.zh: LegalSection('匿名计数', '当你创建旅行时，应用只会把当天计划旅行的数量加一——不含任何能识别你、你的设备或旅行的信息。你可以在 设置 → 安全和隐私 中关闭。'),
    AppLang.ja: LegalSection('匿名の集計', '旅行を作成すると、アプリはその日の計画済み旅行数に 1 を加えるだけです。あなた・端末・旅行を特定する情報は含みません。設定 → セキュリティとプライバシー でオフにできます。'),
    AppLang.ko: LegalSection('익명 집계', '여행을 만들면 앱은 그날 계획된 여행 수에 1만 더합니다. 당신, 기기, 여행을 알아볼 수 있는 정보는 없습니다. 설정 → 보안 및 개인정보에서 끌 수 있습니다.'),
    AppLang.bs: LegalSection('Anonimna brojanja', 'Kad napraviš putovanje, aplikacija samo dodaje jedan broju planiranih putovanja tog dana — ništa što otkriva tebe, uređaj ili putovanje. To možeš isključiti u Postavke → Sigurnost i privatnost.'),
    AppLang.sq: LegalSection('Numërime anonime', 'Kur krijon një udhëtim, aplikacioni vetëm shton një te numri i udhëtimeve të planifikuara atë ditë — asgjë që të identifikon ty, pajisjen ose udhëtimin. Mund ta fikësh te Cilësimet → Siguria dhe privatësia.'),
    AppLang.sw: LegalSection('Hesabu zisizo na jina', 'Unapounda safari, programu huongeza moja tu kwenye idadi ya safari zilizopangwa siku hiyo — hakuna kinachokutambulisha wewe, kifaa au safari yako. Unaweza kuzima hili kwenye Mipangilio → Usalama na faragha.'),
    AppLang.ha: LegalSection('Ƙididdigar da ba suna', 'Idan ka ƙirƙiri tafiya, manhajar tana ƙara ɗaya ne kawai ga adadin tafiye-tafiyen da aka tsara a ranar — babu abin da zai gane ka, na\'urarka ko tafiyarka. Za ka iya kashe wannan a Saituna → Tsaro da sirri.'),
    AppLang.af: LegalSection('Anonieme tellings', 'As jy ’n reis skep, tel die app net een by die getal reise wat daardie dag beplan is — niks wat jou, jou toestel of jou reis uitken nie. Jy kan dit in Instellings → Sekuriteit en privaatheid afskakel.'),
  };

  static List<LegalSection> sections(LegalDoc doc, {required AppLang lang}) {
    final List<LegalSection> base = _sections(doc, lang: lang);
    if (doc != LegalDoc.privacy) return base;
    return <LegalSection>[
      ...base,
      if (AppEnv.anonStats && AppEnv.smartTrip)
        _anonCounts[lang] ?? _anonCounts[AppLang.en]!,
      if (AppEnv.errorReports)
        _errorReports[lang] ?? _errorReports[AppLang.en]!,
    ];
  }

  static List<LegalSection> _sections(LegalDoc doc, {required AppLang lang}) =>
      switch (doc) {
        LegalDoc.privacy => lang.pick(_privacyAr, _privacyEn,
            fr: _privacyFr,
            id: _privacyId,
            es: _privacyEs,
            tr: _privacyTr,
            ms: _privacyMs,
            ur: _privacyUr,
            de: _privacyDe,
            pt: _privacyPt,
            it: _privacyIt,
            nl: _privacyNl,
            bs: _privacyBs,
            sq: _privacySq,
            ru: _privacyRu,
            sw: _privacySw,
            ha: _privacyHa,
            af: _privacyAf,
            fa: _privacyFa,
            hi: _privacyHi,
            zh: _privacyZh,
            ja: _privacyJa,
            ko: _privacyKo),
        LegalDoc.terms => lang.pick(_termsAr, _termsEn,
            fr: _termsFr,
            id: _termsId,
            es: _termsEs,
            tr: _termsTr,
            ms: _termsMs,
            ur: _termsUr,
            de: _termsDe,
            pt: _termsPt,
            it: _termsIt,
            nl: _termsNl,
            bs: _termsBs,
            sq: _termsSq,
            ru: _termsRu,
            sw: _termsSw,
            ha: _termsHa,
            af: _termsAf,
            fa: _termsFa,
            hi: _termsHi,
            zh: _termsZh,
            ja: _termsJa,
            ko: _termsKo),
      };

  // ---- Privacy (English) ----
  static List<LegalSection> get _privacyEn => <LegalSection>[
        LegalSection(
          'Overview',
          'This policy explains, in short, what ${_app} by ${_brand} keeps and the choices you have. Your financial data is yours: it is saved on your device first, and we never sell it, show you ads or track you. A few optional features send specific data only when you use them, as described below.',
        ),
        LegalSection(
          'What we collect',
          'What you enter: income, expenses, budgets, goals, debts, wallets, categories and your preferences. With an account, also your email address, your plan and how much of DGOTIX AI and receipt scanning you have used, so your plan\'s limits apply. We do not keep your questions to DGOTIX AI or your receipt images; if you report an AI answer, we keep that answer and your note to review it.',
        ),
        LegalSection(
          'Where your data is stored',
          'On your device first, so the app works without an account or a connection. If you sign in, a copy syncs to our secure cloud so you find your data on your other devices; it is linked to your account and only you can access it. You can turn sync off in Settings and keep your data on this device only.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI is optional. When you ask a question, the question and a summary of your figures (totals by month and category, budgets, balances and goals — amounts and dates only, never your notes, descriptions or the names you give things) are sent through our server to an AI provider (Google, OpenAI or Anthropic) to write the answer. Your data is not used to train AI models and we do not keep your question. Answers are automatic: check important figures before you act on them.',
        ),
        LegalSection(
          'Receipts',
          'Receipts can be read on your device. Cloud scanning sends the receipt image to an AI provider only to read it; the image is not kept.',
        ),
        LegalSection(
          'Voice entry',
          'Voice entry in ${_app} is optional. With voice entry, your device\'s speech service turns your words into text under its maker\'s policy; we receive only the text and keep no recording.',
        ),
        LegalSection(
          'Who receives your data',
          'Only what a feature needs, and only when you use it: our cloud hosting and email providers (accounts, sync and sign-in emails); a bot-protection check at sign-in; the AI providers above (DGOTIX AI and cloud receipt scanning); and Whop or PayPal if you buy a plan — they collect your billing details under their own privacy policies, and we never see your card. Live rates and prices are fetched without any of your personal data.',
        ),
        LegalSection(
          'Security',
          'Connections are encrypted, each account\'s data is kept separate so that only its owner can read it, and you can lock the app with a PIN or your fingerprint.',
        ),
        LegalSection(
          'What we never do',
          'We do not sell or rent your data, show advertising, or track your financial activity for analytics.',
        ),
        LegalSection(
          'How long we keep data',
          'Data on your device stays until you delete it or remove the app. Your account and synced data are kept while your account exists, and erased when you delete it. Payment providers keep the billing records the law requires.',
        ),
        LegalSection(
          'Your rights',
          'You can see, correct and export your data in the app at any time, turn sync off and delete your account. For any other request about your personal data (access, correction, deletion or objection), contact us ${_reachEn}; we answer promptly.',
        ),
        LegalSection(
          'Deleting your account',
          'Settings → Security and privacy → Delete my account. This erases your account and everything stored for it on our servers, and the data on that device. Cancel any paid plan first, and export a backup if you may want your data later: deletion cannot be undone.',
        ),
        LegalSection(
          'Age',
          '${_app} is for people aged 16 and over. If you believe a child has created an account, contact us ${_reachEn} and we will delete it.',
        ),
        LegalSection(
          'Changes and contact',
          'We may update this policy; the date above shows the latest version. For any privacy question, contact us ${_reachEn}.',
        ),
      ];

  // ---- Privacy (Arabic) ----
  static List<LegalSection> get _privacyAr => <LegalSection>[
        LegalSection(
          'نظرة عامة',
          'توضّح هذه السياسة باختصار ما يحتفظ به ${_app} من ${_brand} والخيارات المتاحة لك. بياناتك المالية ملكك: تُحفظ على جهازك أولًا، ولا نبيعها ولا نعرض لك إعلانات ولا نتتبّعك. بعض الميزات الاختيارية ترسل بيانات محددة فقط عندما تستخدمها، كما هو موضّح أدناه.',
        ),
        LegalSection(
          'ما الذي نجمعه',
          'ما تُدخله أنت: المداخيل والمصروفات والميزانيات والأهداف والديون والمحافظ والفئات وتفضيلاتك. وعند إنشاء حساب: بريدك الإلكتروني وخطتك ومقدار استخدامك لـ DGOTIX AI ومسح الإيصالات، لتطبيق حدود خطتك. لا نحتفظ بأسئلتك إلى DGOTIX AI ولا بصور إيصالاتك؛ وإذا أبلغت عن إجابة، نحتفظ بها وبملاحظتك لمراجعتها.',
        ),
        LegalSection(
          'أين تُحفظ بياناتك',
          'على جهازك أولًا، فيعمل التطبيق دون حساب ودون اتصال. وعند تسجيل الدخول تُزامَن نسخة في سحابتنا الآمنة لتجد بياناتك على أجهزتك الأخرى؛ وهي مرتبطة بحسابك ولا يصل إليها غيرك. يمكنك إيقاف المزامنة من الإعدادات وإبقاء بياناتك على هذا الجهاز فقط.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI اختياري. عندما تطرح سؤالًا يُرسَل السؤال وملخّص لأرقامك (المجاميع حسب الشهر والفئة، والميزانيات والأرصدة والأهداف — مبالغ وتواريخ فقط، دون ملاحظاتك أو أوصافك أو الأسماء التي تختارها) عبر خادمنا إلى مزوّد ذكاء اصطناعي (Google أو OpenAI أو Anthropic) لكتابة الإجابة. لا تُستخدم بياناتك لتدريب نماذج الذكاء الاصطناعي، ولا نحتفظ بسؤالك. الإجابات آلية، فتحقّق من الأرقام المهمة قبل أن تعتمد عليها.',
        ),
        LegalSection(
          'الإيصالات',
          'يمكن قراءة الإيصالات على جهازك. أما المسح السحابي فيرسل صورة الإيصال إلى مزوّد ذكاء اصطناعي لقراءتها فقط، ولا تُحفظ الصورة.',
        ),
        LegalSection(
          'الإدخال الصوتي',
          'الإدخال الصوتي في ${_app} اختياري. وفي الإدخال الصوتي تحوّل خدمة الكلام في جهازك كلامك إلى نص وفق سياسة الشركة المصنّعة؛ ولا نستلم إلا النص، ولا نحتفظ بأي تسجيل.',
        ),
        LegalSection(
          'من يستلم بياناتك',
          'ما تحتاجه الميزة فقط، وعند استخدامها فقط: مزوّدو الاستضافة السحابية والبريد (الحسابات والمزامنة ورسائل الدخول)؛ وفحص الحماية من الروبوتات عند الدخول؛ ومزوّدو الذكاء الاصطناعي المذكورون أعلاه (DGOTIX AI والمسح السحابي)؛ وWhop أو PayPal إن اشتركت في خطة — فهما يجمعان بيانات الدفع وفق سياستهما، ولا نرى بطاقتك أبدًا. أما الأسعار المباشرة فتُجلب دون أي بيانات شخصية عنك.',
        ),
        LegalSection(
          'الأمان',
          'الاتصالات مشفّرة، وبيانات كل حساب منفصلة فلا يقرؤها إلا صاحبها، ويمكنك قفل التطبيق برمز أو ببصمتك.',
        ),
        LegalSection(
          'ما لا نفعله أبدًا',
          'لا نبيع بياناتك ولا نؤجّرها، ولا نعرض إعلانات، ولا نتتبّع نشاطك المالي لأغراض التحليل.',
        ),
        LegalSection(
          'مدة الاحتفاظ بالبيانات',
          'تبقى البيانات على جهازك حتى تحذفها أو تزيل التطبيق. ويُحتفظ بحسابك وبياناتك المُزامَنة ما دام الحساب قائمًا، وتُمحى عند حذفه. ويحتفظ مزوّدو الدفع بسجلات الفواتير التي يفرضها القانون.',
        ),
        LegalSection(
          'حقوقك',
          'يمكنك في أي وقت عرض بياناتك وتصحيحها وتصديرها من التطبيق، وإيقاف المزامنة، وحذف حسابك. ولأي طلب آخر بشأن بياناتك الشخصية (الاطلاع أو التصحيح أو الحذف أو الاعتراض)، تواصل معنا ${_reachAr} وسنردّ سريعًا.',
        ),
        LegalSection(
          'حذف حسابك',
          'الإعدادات ← الأمان والخصوصية ← حذف حسابي. يمحو ذلك حسابك وكل ما خُزّن له على خوادمنا، والبيانات على ذلك الجهاز. ألغِ أي خطة مدفوعة أولًا، وصدّر نسخة احتياطية إن كنت قد تحتاج بياناتك لاحقًا: الحذف لا يمكن التراجع عنه.',
        ),
        LegalSection(
          'العمر',
          '${_app} مخصّص لمن هم في سن 16 عامًا فأكثر. إن اعتقدت أن طفلًا أنشأ حسابًا، تواصل معنا ${_reachAr} وسنحذفه.',
        ),
        LegalSection(
          'التغييرات والتواصل',
          'قد نحدّث هذه السياسة؛ ويُظهر التاريخ أعلاه آخر نسخة. لأي سؤال عن الخصوصية، تواصل معنا ${_reachAr}.',
        ),
      ];

  // ---- Terms (English) ----
  static List<LegalSection> get _termsEn => <LegalSection>[
        LegalSection(
          'Acceptance',
          'By using $_app you agree to these terms. If you do not agree, '
              'please do not use the app.',
        ),
        LegalSection(
          'Who can use it',
          'You must be at least 16 years old to use $_app. If you create an '
              'account, keep your sign-in details safe; you are responsible for '
              'activity on your account.',
        ),
        const LegalSection(
          'What the service is',
          'A personal budgeting and planning tool for tracking income, '
              'expenses, budgets, goals and related insights, with optional AI '
              'help, receipt scanning, sync across devices and paid plans.',
        ),
        const LegalSection(
          'Planning tools, not professional advice',
          'Budgets, projections, the Zakat calculation and DGOTIX AI\'s '
              'answers are planning tools to help you decide. They are not '
              'professional financial, tax or religious advice. For religious '
              'obligations such as Zakat, confirm with a qualified scholar; for '
              'major financial decisions, consult a qualified advisor.',
        ),
        const LegalSection(
          'AI features',
          'DGOTIX AI and cloud receipt scanning produce automated results to '
              'save you time; review important figures before acting on them. '
              'These features are included within fair-use limits that depend on '
              'your plan, and may be adjusted to keep the service fast and '
              'reliable for everyone.',
        ),
        const LegalSection(
          'Subscriptions, billing and renewals',
          'The core app is free. Paid plans (Pro) unlock higher '
              'limits and extra features at the prices shown in the app. A paid '
              'plan renews automatically each billing period (monthly or '
              'yearly) until you cancel. Payments are processed by Whop, our '
              'payment provider (or by PayPal if you choose it); applicable '
              'taxes may be added and are always shown at checkout before you '
              'pay. You can cancel at any time and keep access until the end of '
              'the period you already paid for. If prices or plan features '
              'change, the current terms are always shown before you subscribe.',
        ),
        const LegalSection(
          'Our payment provider: Whop',
          'SmartBudget is sold by DGOTIX. Checkout and billing are handled '
              'by Whop (whop.com), which processes the payment on its secure '
              'checkout, shows the full price including any taxes before you '
              'pay, and sends your receipt. You can manage or cancel your '
              'subscription from the app (Plans → Manage).',
        ),
        LegalSection(
          'Refund policy',
          'You can ask for a full refund within 7 days of any charge, for any reason: contact us $_reachEn'
              ' and we refund it through Whop (or PayPal). After 7 days, payments are generally non-refundable, except where the law requires otherwise, since you keep access until the end of the period you paid for. You can cancel at any time to stop future renewals.',
        ),
        const LegalSection(
          'Promotional codes',
          'Coupons and discount codes are optional and change only the price '
              'of a checkout (or grant a trial). Each code has its own conditions'
              ' (validity period, usage limits, one per customer) and may be '
              'withdrawn or expire. They hold no cash value and cannot be '
              'combined unless stated.',
        ),
        const LegalSection(
          'Your data and backups',
          'You are responsible for the accuracy of the data you enter. To '
              'keep your data safe across devices, sign in to sync it, or export '
              'a backup regularly from Settings.',
        ),
        LegalSection(
          'Availability',
          'We work to keep $_app available and reliable. To the extent '
              'permitted by law, the app is provided "as is", without warranties '
              'of any kind. Live market data, AI and payments rely on third-party'
              ' services and may occasionally be delayed or unavailable; such an '
              'interruption never stops you from using the core budgeting tools, '
              'which also work offline. Features may evolve over time.',
        ),
        const LegalSection(
          'Limitation of liability',
          'To the extent permitted by law, we are not liable for indirect or '
              'consequential losses, or for decisions you make based on the '
              'app\'s figures. Nothing in these terms limits rights you have '
              'under consumer law that cannot be waived.',
        ),
        const LegalSection(
          'Acceptable use',
          'Do not misuse the service, attempt to break or bypass its security'
              ' or plan limits, or use it for any unlawful purpose.',
        ),
        LegalSection(
          'Ending your use',
          'You can stop using $_app and delete your account at any time. We '
              'may suspend an account that breaks these terms or puts the service'
              ' or other users at risk.',
        ),
        LegalSection(
          'Intellectual property',
          '$_brand, $_app and their names, logos and visual identities, together with those of any future $_brand product, are trademarks (™) of $_brand. The software, source code, technical architecture, original features and algorithms, designs, interfaces, icons, graphics, texts and documentation are owned by $_brand or used under the necessary licences. You may not copy, republish, distribute, commercially exploit or reproduce them, or use the trademarks in any way that suggests affiliation with or endorsement by $_brand, without prior written permission, except as applicable law allows. Your personal data, financial records and original content remain yours. Third-party libraries, services, fonts and APIs remain subject to their owners\' licences and rights. Using the app grants no licence to, or transfer of, any intellectual property rights except as expressly stated. To report a suspected infringement, contact us $_reachEn. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Changes and contact',
          'We may update these terms and show the date of the latest version;'
              ' continued use after an update means you accept the revised terms.'
              ' For questions, contact us $_reachEn.',
        ),
      ];

  // ---- Terms (Arabic) ----
  static List<LegalSection> get _termsAr => <LegalSection>[
        LegalSection(
          'القبول',
          'باستخدامك $_app فإنك توافق على هذه الشروط. وإن لم توافق عليها '
              'فيُرجى عدم استخدام التطبيق.',
        ),
        LegalSection(
          'من يمكنه الاستخدام',
          'يجب أن يكون عمرك 16 سنة على الأقل لاستخدام $_app. وإذا أنشأت '
              'حساباً فحافظ على سرّية بيانات دخولك؛ فأنت مسؤول عن النشاط الذي يتم'
              ' عبر حسابك.',
        ),
        const LegalSection(
          'ما هي الخدمة',
          'أداة شخصية لإعداد الميزانية والتخطيط، لتتبّع المداخيل والمصاريف '
              'والميزانيات والأهداف والرؤى المرتبطة بها، مع مساعدة اختيارية '
              'بالذكاء الاصطناعي، ومسح الإيصالات، والمزامنة بين الأجهزة، والباقات'
              ' المدفوعة.',
        ),
        const LegalSection(
          'أدوات تخطيط لا استشارة مهنية',
          'الميزانيات والتوقعات وحساب الزكاة وإجابات DGOTIX AI أدوات تخطيط '
              'تساعدك على اتخاذ قرارك، وليست استشارة مالية أو ضريبية أو دينية '
              'مهنية. وللالتزامات الدينية كالزكاة تأكّد من عالم مؤهّل، وللقرارات '
              'المالية الكبيرة استشر مختصاً مؤهّلاً.',
        ),
        const LegalSection(
          'ميزات الذكاء الاصطناعي',
          'يقدّم DGOTIX AI ومسح الإيصالات السحابي نتائج آلية توفّر وقتك؛ '
              'فراجع الأرقام المهمة قبل التصرّف بناءً عليها. وهذه الميزات مشمولة '
              'ضمن حدود استخدام عادل تعتمد على باقتك، وقد تُعدَّل للحفاظ على سرعة'
              ' الخدمة وموثوقيتها للجميع.',
        ),
        const LegalSection(
          'الاشتراكات والفوترة والتجديد',
          'التطبيق الأساسي مجاني. وتفتح الباقات المدفوعة (الاحترافية) '
              'حدوداً أعلى وميزات إضافية بالأسعار المعروضة في '
              'التطبيق. وتتجدّد الباقة المدفوعة تلقائياً في كل فترة فوترة '
              '(شهرياً أو سنوياً) حتى تُلغيها. تُعالَج المدفوعات عبر Whop، '
              'مزوّد الدفع لدينا (أو عبر PayPal إن اخترته)؛ وقد تُضاف ضرائب '
              'مطبّقة تُعرض دائماً في صفحة الدفع قبل أن تدفع. ويمكنك الإلغاء في '
              'أي وقت مع الاحتفاظ بالوصول حتى نهاية الفترة المدفوعة. وإذا '
              'تغيّرت الأسعار أو ميزات الباقات فستُعرض الشروط الحالية دائماً '
              'قبل اشتراكك.',
        ),
        const LegalSection(
          'مزوّد الدفع لدينا: Whop',
          'تبيع DGOTIX تطبيق SmartBudget. ويتولّى Whop (whop.com) الدفع '
              'والفوترة: يعالج الدفع عبر صفحته الآمنة، ويعرض السعر الكامل '
              'شاملاً أي ضرائب قبل أن تدفع، ويرسل إليك الإيصال. ويمكنك إدارة '
              'اشتراكك أو إلغاؤه من التطبيق (الباقات ← إدارة).',
        ),
        LegalSection(
          'سياسة الاسترجاع',
          'يمكنك طلب استرداد كامل خلال 7 أيام من أي عملية دفع ولأي سبب: تواصل معنا $_reachAr'
              ' وسنردّ المبلغ عبر Whop (أو PayPal). وبعد 7 أيام تكون المدفوعات عموماً غير قابلة للاسترداد، إلا حيث يوجب القانون خلاف ذلك، لأنك تحتفظ بالوصول حتى نهاية الفترة المدفوعة. ويمكنك الإلغاء في أي وقت لإيقاف التجديدات القادمة.',
        ),
        const LegalSection(
          'الأكواد الترويجية',
          'الكوبونات وأكواد الخصم اختيارية وتغيّر سعر الدفع فقط (أو تمنح فترة'
              ' تجريبية). ولكل كود شروطه الخاصة (مدة الصلاحية، وحدود الاستخدام، '
              'وواحد لكل عميل) وقد يُسحب أو تنتهي صلاحيته. ولا قيمة نقدية له ولا '
              'يُجمع مع غيره ما لم يُذكر ذلك.',
        ),
        const LegalSection(
          'بياناتك ونسخك الاحتياطية',
          'أنت مسؤول عن دقّة البيانات التي تُدخلها. ولتبقى بياناتك في أمان '
              'بين أجهزتك، سجّل الدخول لمزامنتها، أو صدّر نسخة احتياطية بانتظام '
              'من الإعدادات.',
        ),
        LegalSection(
          'التوافر',
          'نعمل على أن يبقى $_app متاحاً وموثوقاً. وفي الحدود التي يسمح بها '
              'القانون، يُقدَّم التطبيق "كما هو" دون أي ضمانات. وتعتمد بيانات '
              'السوق الحيّة والذكاء الاصطناعي والمدفوعات على خدمات خارجية قد '
              'تتأخّر أو تتوقّف أحياناً؛ ولا يمنعك ذلك أبداً من استخدام أدوات '
              'الميزانية الأساسية، التي تعمل أيضاً دون إنترنت. وقد تتطوّر الميزات'
              ' مع الوقت.',
        ),
        const LegalSection(
          'حدود المسؤولية',
          'في الحدود التي يسمح بها القانون، لا نتحمّل المسؤولية عن الخسائر '
              'غير المباشرة أو التبعية، ولا عن القرارات التي تتخذها بناءً على '
              'أرقام التطبيق. ولا يحدّ أي شيء في هذه الشروط من حقوقك التي يكفلها '
              'قانون حماية المستهلك ولا يجوز التنازل عنها.',
        ),
        const LegalSection(
          'الاستخدام المقبول',
          'لا تُسِئ استخدام الخدمة، ولا تحاول اختراق أمانها أو حدود باقتها أو'
              ' تجاوزها، ولا تستخدمها لأي غرض غير قانوني.',
        ),
        LegalSection(
          'إنهاء الاستخدام',
          'يمكنك التوقّف عن استخدام $_app وحذف حسابك في أي وقت. ويجوز لنا '
              'تعليق أي حساب يخالف هذه الشروط أو يعرّض الخدمة أو المستخدمين '
              'الآخرين للخطر.',
        ),
        LegalSection(
          'الملكية الفكرية',
          '$_brand و$_app وأسماؤهما وشعاراتهما وهوياتهما البصرية، وكذلك ما يخص أي منتج مستقبلي من $_brand، علامات تجارية (™) مملوكة لـ $_brand. والبرمجيات والشيفرة المصدرية والبنية التقنية والوظائف والخوارزميات الأصلية والتصاميم والواجهات والأيقونات والرسومات والنصوص والوثائق مملوكة لـ $_brand أو مستخدمة بموجب التراخيص اللازمة. ولا يجوز نسخها أو إعادة نشرها أو توزيعها أو استغلالها تجارياً أو إعادة إنتاجها، ولا استخدام العلامات التجارية بطريقة توحي بارتباط بـ $_brand أو تأييد منها، دون إذن كتابي مسبق، إلا في الحدود التي يسمح بها القانون المعمول به. وتبقى بياناتك الشخصية وسجلاتك المالية ومحتواك الأصلي ملكاً لك. وتخضع المكتبات البرمجية والخدمات والخطوط وواجهات API التابعة لجهات خارجية لتراخيص أصحابها وحقوقهم. ولا يمنحك استخدام التطبيق أي ترخيص أو نقل لحقوق الملكية الفكرية إلا ما نُصّ عليه صراحةً. وللإبلاغ عن انتهاك مشتبه به تواصل معنا $_reachAr. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'التغييرات والتواصل',
          'قد نحدّث هذه الشروط ونعرض تاريخ أحدث نسخة منها؛ ويعني استمرارك في '
              'الاستخدام بعد التحديث قبولك للشروط المعدّلة. ولأي استفسار تواصل '
              'معنا $_reachAr.',
        ),
      ];

  // ---- Privacy (French) ----
  static List<LegalSection> get _privacyFr => <LegalSection>[
        LegalSection(
          'Présentation',
          'Cette politique explique, en bref, ce que ${_app} de ${_brand} conserve et les choix dont vous disposez. Vos données financières vous appartiennent : elles sont d\'abord enregistrées sur votre appareil, et nous ne les vendons jamais, n\'affichons aucune publicité et ne vous pistons pas. Quelques fonctions facultatives envoient des données précises uniquement lorsque vous les utilisez, comme décrit ci-dessous.',
        ),
        LegalSection(
          'Ce que nous collectons',
          'Ce que vous saisissez : revenus, dépenses, budgets, objectifs, dettes, portefeuilles, catégories et préférences. Avec un compte, aussi votre adresse e-mail, votre abonnement et votre utilisation de DGOTIX AI et de la lecture de tickets, pour appliquer les limites de votre formule. Nous ne conservons ni vos questions à DGOTIX AI ni les images de vos tickets ; si vous signalez une réponse, nous la gardons avec votre note pour l\'examiner.',
        ),
        LegalSection(
          'Où sont vos données',
          'D\'abord sur votre appareil : l\'application fonctionne sans compte ni connexion. Si vous vous connectez, une copie est synchronisée dans notre cloud sécurisé pour retrouver vos données sur vos autres appareils ; elle est liée à votre compte et vous seul y avez accès. Vous pouvez désactiver la synchronisation dans les Paramètres et garder vos données sur cet appareil seulement.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI est facultatif. Quand vous posez une question, la question et un résumé de vos chiffres (totaux par mois et par catégorie, budgets, soldes et objectifs — montants et dates seulement, jamais vos notes, descriptions ou les noms que vous choisissez) passent par notre serveur vers un fournisseur d\'IA (Google, OpenAI ou Anthropic) pour rédiger la réponse. Vos données ne servent pas à entraîner des modèles d\'IA et nous ne gardons pas votre question. Les réponses sont automatiques : vérifiez les chiffres importants avant d\'agir.',
        ),
        LegalSection(
          'Tickets',
          'Les tickets peuvent être lus sur votre appareil. La lecture dans le cloud envoie l\'image du ticket à un fournisseur d\'IA uniquement pour la lire ; l\'image n\'est pas conservée.',
        ),
        LegalSection(
          'Saisie vocale',
          'La saisie vocale dans ${_app} est facultative. Avec la saisie vocale, le service vocal de votre appareil transforme vos paroles en texte selon la politique de son fabricant ; nous ne recevons que le texte et ne gardons aucun enregistrement.',
        ),
        LegalSection(
          'Qui reçoit vos données',
          'Seulement ce dont une fonction a besoin, et seulement quand vous l\'utilisez : nos prestataires d\'hébergement cloud et d\'e-mail (comptes, synchronisation, e-mails de connexion) ; une vérification anti-robots à la connexion ; les fournisseurs d\'IA ci-dessus (DGOTIX AI et lecture de tickets dans le cloud) ; et Whop ou PayPal si vous achetez une formule — ils collectent vos données de paiement selon leurs propres politiques, et nous ne voyons jamais votre carte. Les cours en direct sont récupérés sans aucune donnée personnelle.',
        ),
        LegalSection(
          'Sécurité',
          'Les connexions sont chiffrées, les données de chaque compte sont séparées pour que seul leur titulaire puisse les lire, et vous pouvez verrouiller l\'application avec un code ou votre empreinte.',
        ),
        LegalSection(
          'Ce que nous ne faisons jamais',
          'Nous ne vendons ni ne louons vos données, n\'affichons pas de publicité et ne suivons pas votre activité financière à des fins d\'analyse.',
        ),
        LegalSection(
          'Durée de conservation',
          'Les données de votre appareil y restent jusqu\'à ce que vous les supprimiez ou désinstalliez l\'application. Votre compte et vos données synchronisées sont conservés tant que le compte existe, puis effacés à sa suppression. Les prestataires de paiement conservent les factures exigées par la loi.',
        ),
        LegalSection(
          'Vos droits',
          'Vous pouvez à tout moment consulter, corriger et exporter vos données dans l\'application, désactiver la synchronisation et supprimer votre compte. Pour toute autre demande sur vos données personnelles (accès, rectification, effacement ou opposition), contactez-nous ${_reachFr} ; nous répondons rapidement.',
        ),
        LegalSection(
          'Supprimer votre compte',
          'Paramètres → Sécurité et confidentialité → Supprimer mon compte. Cela efface votre compte, tout ce qui est stocké pour lui sur nos serveurs et les données de cet appareil. Résiliez d\'abord toute formule payante et exportez une sauvegarde si vous pourriez vouloir vos données plus tard : la suppression est définitive.',
        ),
        LegalSection(
          'Âge',
          '${_app} s\'adresse aux personnes de 16 ans et plus. Si vous pensez qu\'un enfant a créé un compte, contactez-nous ${_reachFr} et nous le supprimerons.',
        ),
        LegalSection(
          'Modifications et contact',
          'Nous pouvons mettre à jour cette politique ; la date ci-dessus indique la dernière version. Pour toute question sur la confidentialité, contactez-nous ${_reachFr}.',
        ),
      ];

  // ---- Terms (French) ----
  static List<LegalSection> get _termsFr => <LegalSection>[
        LegalSection(
          'Acceptation',
          'En utilisant $_app, vous acceptez les présentes conditions. Si '
              'vous ne les acceptez pas, veuillez ne pas utiliser l\'application.',
        ),
        LegalSection(
          'Qui peut l\'utiliser',
          'Vous devez avoir au moins 16 ans pour utiliser $_app. Si vous '
              'créez un compte, gardez vos identifiants en sécurité ; vous êtes '
              'responsable de l\'activité de votre compte.',
        ),
        const LegalSection(
          'Nature du service',
          'Un outil personnel de budget et de planification pour suivre les '
              'revenus, les dépenses, les budgets, les objectifs et les analyses '
              'associées, avec en option une aide par IA, le scan des tickets, la'
              ' synchronisation entre appareils et des formules payantes.',
        ),
        const LegalSection(
          'Des outils de planification, pas un conseil professionnel',
          'Les budgets, les projections, le calcul de la zakat et les '
              'réponses de DGOTIX AI sont des outils de planification pour vous '
              'aider à décider. Ils ne constituent pas un conseil professionnel '
              'financier, fiscal ou religieux. Pour les obligations religieuses '
              'comme la zakat, confirmez auprès d\'un savant qualifié ; pour les '
              'décisions financières importantes, consultez un conseiller '
              'qualifié.',
        ),
        const LegalSection(
          'Fonctionnalités d\'IA',
          'DGOTIX AI et le scan des tickets dans le cloud produisent des '
              'résultats automatisés pour vous faire gagner du temps ; vérifiez '
              'les chiffres importants avant d\'agir. Ces fonctionnalités sont '
              'incluses dans des limites d\'usage raisonnable qui dépendent de '
              'votre formule, et peuvent être ajustées pour que le service reste '
              'rapide et fiable pour tous.',
        ),
        const LegalSection(
          'Abonnements, facturation et renouvellements',
          'L\'application de base est gratuite. Les formules payantes '
              '(Pro) débloquent des limites plus élevées et des '
              'fonctionnalités supplémentaires aux prix affichés dans '
              'l\'application. Une formule payante se renouvelle '
              'automatiquement à chaque période de facturation (mensuelle ou '
              'annuelle) jusqu\'à sa résiliation. Les paiements sont traités '
              'par Whop, notre prestataire de paiement (ou par PayPal si vous '
              'le choisissez) ; les taxes applicables peuvent s\'ajouter et '
              'sont toujours affichées avant le paiement. Vous pouvez résilier '
              'à tout moment et conserver l\'accès jusqu\'à la fin de la '
              'période déjà payée. Si les prix ou les fonctionnalités changent, '
              'les conditions en vigueur sont toujours affichées avant votre '
              'abonnement.',
        ),
        const LegalSection(
          'Notre prestataire de paiement : Whop',
          'SmartBudget est vendu par DGOTIX. Le paiement et la facturation '
              'sont assurés par Whop (whop.com), qui traite le paiement sur sa '
              'page sécurisée, affiche le prix complet, taxes comprises, avant '
              'que vous payiez, et vous envoie le reçu. Vous pouvez gérer ou '
              'résilier votre abonnement depuis l\'application (Formules → '
              'Gérer).',
        ),
        LegalSection(
          'Politique de remboursement',
          'Vous pouvez demander un remboursement intégral dans les 7 jours suivant tout paiement, quel qu\'en soit le motif : écrivez-nous $_reachFr'
              ' et nous le remboursons via Whop (ou PayPal). Passé ce délai de 7 jours, les paiements ne sont en général pas remboursables, sauf si la loi en dispose autrement, puisque vous conservez l\'accès jusqu\'à la fin de la période payée. Vous pouvez résilier à tout moment pour arrêter les renouvellements futurs.',
        ),
        const LegalSection(
          'Codes promo',
          'Les coupons et codes de réduction sont facultatifs et ne modifient'
              ' que le prix d\'un paiement (ou offrent un essai). Chaque code a '
              'ses propres conditions (durée de validité, limites d\'utilisation,'
              ' un par client) et peut être retiré ou expirer. Ils n\'ont aucune '
              'valeur monétaire et ne sont pas cumulables, sauf mention '
              'contraire.',
        ),
        const LegalSection(
          'Vos données et sauvegardes',
          'Vous êtes responsable de l\'exactitude des données que vous '
              'saisissez. Pour protéger vos données d\'un appareil à l\'autre, '
              'connectez-vous pour les synchroniser, ou exportez régulièrement '
              'une sauvegarde depuis Paramètres.',
        ),
        LegalSection(
          'Disponibilité',
          'Nous faisons en sorte que $_app reste disponible et fiable. Dans '
              'la mesure permise par la loi, l\'application est fournie « en '
              'l\'état », sans garantie d\'aucune sorte. Les données de marché en'
              ' direct, l\'IA et les paiements reposent sur des services tiers et'
              ' peuvent parfois être retardés ou indisponibles ; une telle '
              'interruption ne vous empêche jamais d\'utiliser les outils de '
              'budget essentiels, qui fonctionnent aussi hors ligne. Les '
              'fonctionnalités peuvent évoluer avec le temps.',
        ),
        const LegalSection(
          'Limitation de responsabilité',
          'Dans la mesure permise par la loi, nous ne sommes pas responsables'
              ' des pertes indirectes ou consécutives, ni des décisions que vous '
              'prenez sur la base des chiffres de l\'application. Rien dans les '
              'présentes conditions ne limite les droits dont vous disposez en '
              'vertu du droit de la consommation et auxquels il ne peut être '
              'renoncé.',
        ),
        const LegalSection(
          'Utilisation acceptable',
          'N\'utilisez pas le service de manière abusive, ne tentez pas de '
              'contourner sa sécurité ou les limites des formules, et ne '
              'l\'utilisez à aucune fin illégale.',
        ),
        LegalSection(
          'Fin de l\'utilisation',
          'Vous pouvez cesser d\'utiliser $_app et supprimer votre compte à '
              'tout moment. Nous pouvons suspendre un compte qui enfreint les '
              'présentes conditions ou met en danger le service ou d\'autres '
              'utilisateurs.',
        ),
        LegalSection(
          'Propriété intellectuelle',
          '$_brand, $_app ainsi que leurs noms, logos et identités visuelles, de même que ceux de tout futur produit $_brand, sont des marques (™) de $_brand. Le logiciel, le code source, l\'architecture technique, les fonctionnalités et algorithmes originaux, les designs, interfaces, icônes, graphismes, textes et la documentation appartiennent à $_brand ou sont utilisés sous les licences nécessaires. Vous ne pouvez pas les copier, republier, distribuer, exploiter commercialement ou reproduire, ni utiliser les marques d\'une manière qui suggère une affiliation avec $_brand ou son approbation, sans autorisation écrite préalable, sauf dans la mesure permise par la loi applicable. Vos données personnelles, vos relevés financiers et votre contenu original restent les vôtres. Les bibliothèques, services, polices et API de tiers restent soumis aux licences et droits de leurs titulaires. L\'utilisation de l\'application n\'accorde aucune licence ni aucun transfert de droits de propriété intellectuelle, sauf mention expresse. Pour signaler une atteinte présumée, contactez-nous $_reachFr. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Modifications et contact',
          'Nous pouvons mettre à jour ces conditions et indiquer la date de '
              'la dernière version ; continuer à utiliser l\'application après '
              'une mise à jour vaut acceptation des conditions révisées. Pour '
              'toute question, contactez-nous $_reachFr.',
        ),
      ];

  // ---- Privacy (Indonesian) ----
  static List<LegalSection> get _privacyId => <LegalSection>[
        LegalSection(
          'Ringkasan',
          'Kebijakan ini menjelaskan secara singkat apa yang disimpan ${_app} dari ${_brand} dan pilihan yang Anda miliki. Data keuangan Anda milik Anda: disimpan di perangkat Anda terlebih dulu, dan kami tidak pernah menjualnya, menampilkan iklan, atau melacak Anda. Beberapa fitur opsional mengirim data tertentu hanya saat Anda memakainya, seperti dijelaskan di bawah.',
        ),
        LegalSection(
          'Apa yang kami kumpulkan',
          'Yang Anda masukkan: pemasukan, pengeluaran, anggaran, tujuan, utang, dompet, kategori, dan preferensi Anda. Dengan akun, juga email Anda, paket Anda, dan seberapa banyak Anda memakai DGOTIX AI dan pemindaian struk, agar batas paket berlaku. Kami tidak menyimpan pertanyaan Anda ke DGOTIX AI atau gambar struk; jika Anda melaporkan jawaban, kami menyimpannya bersama catatan Anda untuk ditinjau.',
        ),
        LegalSection(
          'Di mana data Anda',
          'Di perangkat Anda terlebih dulu, sehingga aplikasi bekerja tanpa akun atau koneksi. Jika Anda masuk, salinan disinkronkan ke cloud kami yang aman agar data ada di perangkat Anda yang lain; salinan itu terkait akun Anda dan hanya Anda yang dapat mengaksesnya. Anda dapat mematikan sinkronisasi di Pengaturan dan menyimpan data hanya di perangkat ini.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI bersifat opsional. Saat Anda bertanya, pertanyaan dan ringkasan angka Anda (total per bulan dan kategori, anggaran, saldo, dan tujuan — hanya jumlah dan tanggal, tidak pernah catatan, deskripsi, atau nama yang Anda pilih) dikirim melalui server kami ke penyedia AI (Google, OpenAI, atau Anthropic) untuk menulis jawaban. Data Anda tidak dipakai untuk melatih model AI dan kami tidak menyimpan pertanyaan Anda. Jawaban bersifat otomatis: periksa angka penting sebelum bertindak.',
        ),
        LegalSection(
          'Struk',
          'Struk dapat dibaca di perangkat Anda. Pemindaian cloud mengirim gambar struk ke penyedia AI hanya untuk membacanya; gambar tidak disimpan.',
        ),
        LegalSection(
          'Input suara',
          'Input suara di ${_app} bersifat opsional. Dengan input suara, layanan suara perangkat Anda mengubah ucapan menjadi teks sesuai kebijakan pembuatnya; kami hanya menerima teksnya dan tidak menyimpan rekaman.',
        ),
        LegalSection(
          'Siapa yang menerima data Anda',
          'Hanya yang dibutuhkan fitur, dan hanya saat Anda memakainya: penyedia hosting cloud dan email kami (akun, sinkronisasi, dan email masuk); pemeriksaan anti-bot saat masuk; penyedia AI di atas (DGOTIX AI dan pemindaian cloud); serta Whop atau PayPal jika Anda membeli paket — mereka mengumpulkan data pembayaran sesuai kebijakan mereka, dan kami tidak pernah melihat kartu Anda. Kurs langsung diambil tanpa data pribadi Anda.',
        ),
        LegalSection(
          'Keamanan',
          'Koneksi dienkripsi, data setiap akun dipisahkan agar hanya pemiliknya yang dapat membacanya, dan Anda dapat mengunci aplikasi dengan PIN atau sidik jari.',
        ),
        LegalSection(
          'Yang tidak pernah kami lakukan',
          'Kami tidak menjual atau menyewakan data Anda, tidak menampilkan iklan, dan tidak melacak aktivitas keuangan Anda untuk analitik.',
        ),
        LegalSection(
          'Berapa lama data disimpan',
          'Data di perangkat tetap ada sampai Anda menghapusnya atau menghapus aplikasi. Akun dan data tersinkron disimpan selama akun ada dan dihapus saat Anda menghapusnya. Penyedia pembayaran menyimpan catatan tagihan yang diwajibkan hukum.',
        ),
        LegalSection(
          'Hak Anda',
          'Anda dapat melihat, memperbaiki, dan mengekspor data di aplikasi kapan saja, mematikan sinkronisasi, dan menghapus akun. Untuk permintaan lain tentang data pribadi Anda (akses, perbaikan, penghapusan, atau keberatan), hubungi kami ${_reachId}; kami menjawab dengan cepat.',
        ),
        LegalSection(
          'Menghapus akun',
          'Pengaturan → Keamanan dan privasi → Hapus akun saya. Ini menghapus akun Anda, semua yang tersimpan untuknya di server kami, dan data di perangkat itu. Batalkan dulu paket berbayar dan ekspor cadangan jika mungkin butuh data nanti: penghapusan tidak dapat dibatalkan.',
        ),
        LegalSection(
          'Usia',
          '${_app} ditujukan untuk usia 16 tahun ke atas. Jika Anda yakin seorang anak membuat akun, hubungi kami ${_reachId} dan kami akan menghapusnya.',
        ),
        LegalSection(
          'Perubahan dan kontak',
          'Kami dapat memperbarui kebijakan ini; tanggal di atas menunjukkan versi terbaru. Untuk pertanyaan privasi, hubungi kami ${_reachId}.',
        ),
      ];

  // ---- Terms (Indonesian) ----
  static List<LegalSection> get _termsId => <LegalSection>[
        LegalSection(
          'Persetujuan',
          'Dengan memakai $_app, Anda menyetujui ketentuan ini. Jika tidak '
              'setuju, mohon tidak memakai aplikasi.',
        ),
        LegalSection(
          'Siapa yang boleh memakai',
          'Anda harus berusia minimal 16 tahun untuk memakai $_app. Jika Anda'
              ' membuat akun, jaga keamanan data masuk Anda; Anda bertanggung '
              'jawab atas aktivitas di akun Anda.',
        ),
        const LegalSection(
          'Apa layanan ini',
          'Alat anggaran dan perencanaan pribadi untuk mencatat pemasukan, '
              'pengeluaran, anggaran, target, dan wawasan terkait, dengan bantuan'
              ' AI opsional, pemindaian struk, sinkron antarperangkat, dan paket '
              'berbayar.',
        ),
        const LegalSection(
          'Alat perencanaan, bukan nasihat profesional',
          'Anggaran, proyeksi, perhitungan zakat, dan jawaban DGOTIX AI '
              'adalah alat perencanaan untuk membantu Anda memutuskan. Itu bukan '
              'nasihat profesional di bidang keuangan, pajak, atau agama. Untuk '
              'kewajiban agama seperti zakat, pastikan kepada ulama yang '
              'berkompeten; untuk keputusan keuangan besar, konsultasikan dengan '
              'penasihat yang berkompeten.',
        ),
        const LegalSection(
          'Fitur AI',
          'DGOTIX AI dan pemindaian struk cloud memberi hasil otomatis untuk '
              'menghemat waktu Anda; periksa angka penting sebelum bertindak. '
              'Fitur ini disertakan dalam batas pemakaian wajar sesuai paket '
              'Anda, dan dapat disesuaikan agar layanan tetap cepat dan andal '
              'untuk semua.',
        ),
        const LegalSection(
          'Langganan, penagihan, dan perpanjangan',
          'Aplikasi inti gratis. Paket berbayar (Pro) membuka '
              'batas lebih tinggi dan fitur tambahan dengan harga yang tertera '
              'di aplikasi. Paket berbayar diperpanjang otomatis setiap periode '
              'penagihan (bulanan atau tahunan) sampai Anda membatalkannya. '
              'Pembayaran diproses oleh Whop, penyedia pembayaran kami (atau '
              'oleh PayPal jika Anda memilihnya); pajak yang berlaku dapat '
              'ditambahkan dan selalu ditampilkan sebelum Anda membayar. Anda '
              'bisa membatalkan kapan saja dan tetap punya akses sampai akhir '
              'periode yang sudah dibayar. Jika harga atau fitur paket berubah, '
              'ketentuan terbaru selalu ditampilkan sebelum Anda berlangganan.',
        ),
        const LegalSection(
          'Penyedia pembayaran kami: Whop',
          'SmartBudget dijual oleh DGOTIX. Pembayaran dan penagihan '
              'ditangani oleh Whop (whop.com), yang memproses pembayaran di '
              'halaman amannya, menampilkan harga lengkap termasuk pajak '
              'sebelum Anda membayar, dan mengirimkan tanda terima. Anda dapat '
              'mengelola atau membatalkan langganan dari aplikasi (Paket → '
              'Kelola).',
        ),
        LegalSection(
          'Kebijakan pengembalian dana',
          'Anda dapat meminta pengembalian dana penuh dalam 7 hari setelah pembayaran apa pun, dengan alasan apa pun: hubungi kami $_reachId'
              ' dan kami akan mengembalikannya melalui Whop (atau PayPal). Setelah 7 hari, pembayaran pada umumnya tidak dapat dikembalikan, kecuali jika hukum menentukan lain, karena Anda tetap memiliki akses hingga akhir periode yang dibayar. Anda dapat membatalkan kapan saja untuk menghentikan perpanjangan berikutnya.',
        ),
        const LegalSection(
          'Kode promo',
          'Kupon dan kode diskon bersifat opsional dan hanya mengubah harga '
              'pembayaran (atau memberi masa uji coba). Setiap kode punya '
              'syaratnya sendiri (masa berlaku, batas pemakaian, satu per '
              'pelanggan) dan dapat ditarik atau kedaluwarsa. Kode tidak bernilai'
              ' tunai dan tidak dapat digabung kecuali disebutkan.',
        ),
        const LegalSection(
          'Data dan cadangan Anda',
          'Anda bertanggung jawab atas ketepatan data yang Anda masukkan. '
              'Agar data aman antarperangkat, masuk untuk menyinkronkannya, atau '
              'ekspor cadangan secara rutin dari Pengaturan.',
        ),
        LegalSection(
          'Ketersediaan',
          'Kami berupaya menjaga $_app tetap tersedia dan andal. Sejauh '
              'diizinkan hukum, aplikasi disediakan "sebagaimana adanya", tanpa '
              'jaminan apa pun. Data pasar langsung, AI, dan pembayaran '
              'bergantung pada layanan pihak ketiga dan sesekali bisa tertunda '
              'atau tidak tersedia; gangguan itu tidak pernah menghalangi Anda '
              'memakai fitur anggaran inti, yang juga berjalan offline. Fitur '
              'dapat berkembang dari waktu ke waktu.',
        ),
        const LegalSection(
          'Batasan tanggung jawab',
          'Sejauh diizinkan hukum, kami tidak bertanggung jawab atas kerugian'
              ' tidak langsung atau konsekuensial, atau atas keputusan yang Anda '
              'ambil berdasarkan angka di aplikasi. Tidak ada dalam ketentuan ini'
              ' yang membatasi hak Anda berdasarkan hukum perlindungan konsumen '
              'yang tidak dapat dikesampingkan.',
        ),
        const LegalSection(
          'Penggunaan yang wajar',
          'Jangan menyalahgunakan layanan, mencoba membobol atau mengakali '
              'keamanannya atau batas paket, atau memakainya untuk tujuan yang '
              'melanggar hukum.',
        ),
        LegalSection(
          'Mengakhiri penggunaan',
          'Anda bisa berhenti memakai $_app dan menghapus akun kapan saja. '
              'Kami dapat menangguhkan akun yang melanggar ketentuan ini atau '
              'membahayakan layanan atau pengguna lain.',
        ),
        LegalSection(
          'Kekayaan intelektual',
          '$_brand, $_app beserta nama, logo, dan identitas visualnya, juga milik produk $_brand di masa mendatang, adalah merek dagang (™) milik $_brand. Perangkat lunak, kode sumber, arsitektur teknis, fitur dan algoritma orisinal, desain, antarmuka, ikon, grafis, teks, dan dokumentasi dimiliki oleh $_brand atau digunakan berdasarkan lisensi yang diperlukan. Anda tidak boleh menyalin, menerbitkan ulang, mendistribusikan, memanfaatkan secara komersial, atau memperbanyaknya, atau menggunakan merek dagang dengan cara yang menyiratkan afiliasi dengan atau dukungan dari $_brand, tanpa izin tertulis sebelumnya, kecuali sejauh diizinkan oleh hukum yang berlaku. Data pribadi, catatan keuangan, dan konten orisinal Anda tetap milik Anda. Pustaka, layanan, font, dan API pihak ketiga tunduk pada lisensi dan hak pemiliknya. Menggunakan aplikasi tidak memberikan lisensi atau pengalihan hak kekayaan intelektual apa pun kecuali dinyatakan secara tegas. Untuk melaporkan dugaan pelanggaran, hubungi kami $_reachId. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Perubahan dan kontak',
          'Kami dapat memperbarui ketentuan ini dan menampilkan tanggal versi'
              ' terbarunya; terus memakai aplikasi setelah pembaruan berarti Anda'
              ' menerima ketentuan yang direvisi. Untuk pertanyaan, hubungi kami '
              '$_reachId.',
        ),
      ];

  // ---- Privacy (Spanish) ----
  static List<LegalSection> get _privacyEs => <LegalSection>[
        LegalSection(
          'Resumen',
          'Esta política explica, en breve, qué guarda ${_app} de ${_brand} y qué opciones tienes. Tus datos financieros son tuyos: se guardan primero en tu dispositivo, y nunca los vendemos, no mostramos anuncios ni te rastreamos. Algunas funciones opcionales envían datos concretos solo cuando las usas, como se describe abajo.',
        ),
        LegalSection(
          'Qué recopilamos',
          'Lo que introduces: ingresos, gastos, presupuestos, metas, deudas, carteras, categorías y tus preferencias. Con una cuenta, también tu correo, tu plan y cuánto has usado DGOTIX AI y el escaneo de recibos, para aplicar los límites de tu plan. No guardamos tus preguntas a DGOTIX AI ni las imágenes de tus recibos; si reportas una respuesta, la guardamos con tu nota para revisarla.',
        ),
        LegalSection(
          'Dónde se guardan tus datos',
          'Primero en tu dispositivo, así la app funciona sin cuenta ni conexión. Si inicias sesión, una copia se sincroniza en nuestra nube segura para que veas tus datos en tus otros dispositivos; está vinculada a tu cuenta y solo tú puedes acceder. Puedes desactivar la sincronización en Ajustes y mantener tus datos solo en este dispositivo.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI es opcional. Al hacer una pregunta, la pregunta y un resumen de tus cifras (totales por mes y categoría, presupuestos, saldos y metas — solo importes y fechas, nunca tus notas, descripciones ni los nombres que eliges) pasan por nuestro servidor a un proveedor de IA (Google, OpenAI o Anthropic) para redactar la respuesta. Tus datos no se usan para entrenar modelos de IA y no guardamos tu pregunta. Las respuestas son automáticas: revisa las cifras importantes antes de actuar.',
        ),
        LegalSection(
          'Recibos',
          'Los recibos pueden leerse en tu dispositivo. El escaneo en la nube envía la imagen del recibo a un proveedor de IA solo para leerla; la imagen no se guarda.',
        ),
        LegalSection(
          'Entrada por voz',
          'La entrada por voz en ${_app} es opcional. Con la entrada por voz, el servicio de voz de tu dispositivo convierte tus palabras en texto según la política de su fabricante; solo recibimos el texto y no guardamos ninguna grabación.',
        ),
        LegalSection(
          'Quién recibe tus datos',
          'Solo lo que una función necesita, y solo cuando la usas: nuestros proveedores de alojamiento en la nube y de correo (cuentas, sincronización y correos de acceso); una comprobación antibots al iniciar sesión; los proveedores de IA anteriores (DGOTIX AI y escaneo en la nube); y Whop o PayPal si compras un plan — recogen tus datos de pago según sus propias políticas, y nunca vemos tu tarjeta. Las cotizaciones en vivo se obtienen sin ningún dato personal tuyo.',
        ),
        LegalSection(
          'Seguridad',
          'Las conexiones están cifradas, los datos de cada cuenta están separados para que solo su titular pueda leerlos, y puedes bloquear la app con un PIN o tu huella.',
        ),
        LegalSection(
          'Lo que nunca hacemos',
          'No vendemos ni alquilamos tus datos, no mostramos publicidad ni seguimos tu actividad financiera para análisis.',
        ),
        LegalSection(
          'Cuánto tiempo guardamos los datos',
          'Los datos de tu dispositivo permanecen hasta que los borres o desinstales la app. Tu cuenta y tus datos sincronizados se guardan mientras exista la cuenta y se borran al eliminarla. Los proveedores de pago conservan los registros de facturación que exige la ley.',
        ),
        LegalSection(
          'Tus derechos',
          'Puedes ver, corregir y exportar tus datos en la app en cualquier momento, desactivar la sincronización y eliminar tu cuenta. Para cualquier otra solicitud sobre tus datos personales (acceso, rectificación, supresión u oposición), contáctanos ${_reachEs}; respondemos pronto.',
        ),
        LegalSection(
          'Eliminar tu cuenta',
          'Ajustes → Seguridad y privacidad → Eliminar mi cuenta. Esto borra tu cuenta y todo lo guardado para ella en nuestros servidores, y los datos de ese dispositivo. Cancela antes cualquier plan de pago y exporta una copia si puedes necesitar tus datos: la eliminación no se puede deshacer.',
        ),
        LegalSection(
          'Edad',
          '${_app} es para personas de 16 años o más. Si crees que un menor ha creado una cuenta, contáctanos ${_reachEs} y la eliminaremos.',
        ),
        LegalSection(
          'Cambios y contacto',
          'Podemos actualizar esta política; la fecha de arriba indica la última versión. Para cualquier duda sobre privacidad, contáctanos ${_reachEs}.',
        ),
      ];

  // ---- Terms (Spanish) ----
  static List<LegalSection> get _termsEs => <LegalSection>[
        LegalSection(
          'Aceptación',
          'Al usar $_app aceptas estos términos. Si no estás de acuerdo, no '
              'uses la app.',
        ),
        LegalSection(
          'Quién puede usarla',
          'Debes tener al menos 16 años para usar $_app. Si creas una cuenta,'
              ' guarda bien tus datos de acceso; eres responsable de la actividad'
              ' de tu cuenta.',
        ),
        const LegalSection(
          'Qué es el servicio',
          'Una herramienta personal de presupuesto y planificación para '
              'seguir ingresos, gastos, presupuestos, metas y análisis '
              'relacionados, con ayuda opcional de IA, escaneo de tickets, '
              'sincronización entre dispositivos y planes de pago.',
        ),
        const LegalSection(
          'Herramientas de planificación, no asesoramiento profesional',
          'Los presupuestos, las proyecciones, el cálculo de la zakat y las '
              'respuestas de DGOTIX AI son herramientas de planificación para '
              'ayudarte a decidir. No son asesoramiento profesional financiero, '
              'fiscal ni religioso. Para obligaciones religiosas como la zakat, '
              'confírmalo con un erudito cualificado; para decisiones financieras'
              ' importantes, consulta a un asesor cualificado.',
        ),
        const LegalSection(
          'Funciones de IA',
          'DGOTIX AI y el escaneo de tickets en la nube ofrecen resultados '
              'automáticos para ahorrarte tiempo; revisa las cifras importantes '
              'antes de actuar. Estas funciones se incluyen con límites de uso '
              'razonable según tu plan, y pueden ajustarse para que el servicio '
              'siga siendo rápido y fiable para todos.',
        ),
        const LegalSection(
          'Suscripciones, facturación y renovaciones',
          'La app básica es gratis. Los planes de pago (Pro) '
              'desbloquean límites mayores y funciones extra a los precios que '
              'muestra la app. Un plan de pago se renueva automáticamente en '
              'cada periodo de facturación (mensual o anual) hasta que lo '
              'canceles. Los pagos los procesa Whop, nuestro proveedor de pagos '
              '(o PayPal si lo eliges); pueden añadirse los impuestos '
              'aplicables, que siempre se muestran antes de pagar. Puedes '
              'cancelar cuando quieras y conservar el acceso hasta el final del '
              'periodo ya pagado. Si cambian los precios o las funciones, los '
              'términos vigentes siempre se muestran antes de suscribirte.',
        ),
        const LegalSection(
          'Nuestro proveedor de pagos: Whop',
          'SmartBudget lo vende DGOTIX. El pago y la facturación los '
              'gestiona Whop (whop.com), que procesa el pago en su página '
              'segura, muestra el precio completo con los impuestos antes de '
              'que pagues y te envía el recibo. Puedes gestionar o cancelar tu '
              'suscripción desde la app (Planes → Gestionar).',
        ),
        LegalSection(
          'Política de reembolso',
          'Puedes pedir un reembolso completo dentro de los 7 días siguientes a cualquier cobro, por el motivo que sea: escríbenos $_reachEs'
              ' y te lo devolvemos a través de Whop (o PayPal). Pasados los 7 días, los pagos generalmente no son reembolsables, salvo que la ley disponga otra cosa, ya que conservas el acceso hasta el final del periodo pagado. Puedes cancelar en cualquier momento para detener las renovaciones futuras.',
        ),
        const LegalSection(
          'Códigos promocionales',
          'Los cupones y códigos de descuento son opcionales y solo cambian '
              'el precio de un pago (o dan una prueba). Cada código tiene sus '
              'propias condiciones (vigencia, límites de uso, uno por cliente) y '
              'puede retirarse o caducar. No tienen valor en efectivo y no se '
              'pueden combinar salvo que se indique.',
        ),
        const LegalSection(
          'Tus datos y copias de seguridad',
          'Eres responsable de la exactitud de los datos que introduces. Para'
              ' proteger tus datos entre dispositivos, inicia sesión para '
              'sincronizarlos o exporta con regularidad una copia desde Ajustes.',
        ),
        LegalSection(
          'Disponibilidad',
          'Trabajamos para que $_app esté disponible y sea fiable. En la '
              'medida en que lo permita la ley, la app se ofrece "tal cual", sin '
              'garantías de ningún tipo. Los datos de mercado en directo, la IA y'
              ' los pagos dependen de servicios de terceros y a veces pueden '
              'retrasarse o no estar disponibles; esa interrupción nunca te '
              'impide usar las herramientas básicas de presupuesto, que también '
              'funcionan sin conexión. Las funciones pueden evolucionar con el '
              'tiempo.',
        ),
        const LegalSection(
          'Limitación de responsabilidad',
          'En la medida en que lo permita la ley, no somos responsables de '
              'pérdidas indirectas o consecuentes, ni de las decisiones que tomes'
              ' basándote en las cifras de la app. Nada en estos términos limita '
              'los derechos que te reconoce la normativa de consumo y a los que '
              'no se puede renunciar.',
        ),
        const LegalSection(
          'Uso aceptable',
          'No hagas un mal uso del servicio, no intentes romper ni saltarte '
              'su seguridad o los límites de los planes, ni lo uses para fines '
              'ilegales.',
        ),
        LegalSection(
          'Fin del uso',
          'Puedes dejar de usar $_app y eliminar tu cuenta cuando quieras. '
              'Podemos suspender una cuenta que incumpla estos términos o ponga '
              'en riesgo el servicio o a otros usuarios.',
        ),
        LegalSection(
          'Propiedad intelectual',
          '$_brand, $_app y sus nombres, logotipos e identidades visuales, así como los de cualquier futuro producto de $_brand, son marcas (™) de $_brand. El software, el código fuente, la arquitectura técnica, las funciones y algoritmos originales, los diseños, interfaces, iconos, gráficos, textos y la documentación pertenecen a $_brand o se usan con las licencias necesarias. No puedes copiarlos, volver a publicarlos, distribuirlos, explotarlos comercialmente ni reproducirlos, ni usar las marcas de forma que sugiera una afiliación con $_brand o su respaldo, sin permiso previo por escrito, salvo en la medida en que lo permita la ley aplicable. Tus datos personales, registros financieros y contenido original siguen siendo tuyos. Las bibliotecas, servicios, fuentes y API de terceros están sujetos a las licencias y derechos de sus titulares. Usar la app no concede ninguna licencia ni transferencia de derechos de propiedad intelectual, salvo que se indique expresamente. Para informar de una posible infracción, contáctanos $_reachEs. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Cambios y contacto',
          'Podemos actualizar estos términos e indicar la fecha de la última '
              'versión; seguir usando la app tras una actualización supone '
              'aceptar los términos revisados. Para cualquier duda, escríbenos '
              '$_reachEs.',
        ),
      ];

  // ---- Privacy (Turkish) ----
  static List<LegalSection> get _privacyTr => <LegalSection>[
        LegalSection(
          'Genel bakış',
          'Bu politika, ${_brand} tarafından sunulan ${_app} uygulamasının neyi sakladığını ve seçeneklerinizi kısaca açıklar. Finansal verileriniz sizindir: önce cihazınıza kaydedilir; onları asla satmayız, reklam göstermeyiz ve sizi izlemeyiz. Bazı isteğe bağlı özellikler, aşağıda açıklandığı gibi, yalnızca kullandığınızda belirli verileri gönderir.',
        ),
        LegalSection(
          'Ne topluyoruz',
          'Girdikleriniz: gelirler, giderler, bütçeler, hedefler, borçlar, cüzdanlar, kategoriler ve tercihleriniz. Hesapla ayrıca e-posta adresiniz, planınız ve DGOTIX AI ile fiş taramayı ne kadar kullandığınız, planınızın sınırları uygulansın diye. DGOTIX AI\'a sorularınızı ve fiş görsellerinizi saklamayız; bir yanıtı bildirirseniz, incelemek için onu notunuzla birlikte saklarız.',
        ),
        LegalSection(
          'Verileriniz nerede',
          'Önce cihazınızda; böylece uygulama hesap ve bağlantı olmadan çalışır. Giriş yaparsanız bir kopya güvenli bulutumuzla eşitlenir ve verilerinizi diğer cihazlarınızda bulursunuz; hesabınıza bağlıdır ve yalnızca siz erişebilirsiniz. Eşitlemeyi Ayarlar\'dan kapatıp verilerinizi yalnızca bu cihazda tutabilirsiniz.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI isteğe bağlıdır. Bir soru sorduğunuzda soru ve rakamlarınızın bir özeti (ay ve kategoriye göre toplamlar, bütçeler, bakiyeler ve hedefler — yalnızca tutarlar ve tarihler; notlarınız, açıklamalarınız veya verdiğiniz adlar asla) yanıtı yazması için sunucumuz üzerinden bir yapay zekâ sağlayıcısına (Google, OpenAI veya Anthropic) gönderilir. Verileriniz yapay zekâ modellerini eğitmek için kullanılmaz ve sorunuzu saklamayız. Yanıtlar otomatiktir: önemli rakamları harekete geçmeden kontrol edin.',
        ),
        LegalSection(
          'Fişler',
          'Fişler cihazınızda okunabilir. Bulutta tarama, fiş görselini yalnızca okumak için bir yapay zekâ sağlayıcısına gönderir; görsel saklanmaz.',
        ),
        LegalSection(
          'Sesle giriş',
          '${_app} içinde sesle giriş isteğe bağlıdır. Sesle girişte cihazınızın ses hizmeti, üreticisinin politikasına göre sözlerinizi metne çevirir; biz yalnızca metni alırız ve kayıt saklamayız.',
        ),
        LegalSection(
          'Verilerinizi kimler alır',
          'Yalnızca bir özelliğin ihtiyacı olanı ve yalnızca kullandığınızda: bulut barındırma ve e-posta sağlayıcılarımız (hesaplar, eşitleme ve giriş e-postaları); girişte bot koruma kontrolü; yukarıdaki yapay zekâ sağlayıcıları (DGOTIX AI ve bulutta fiş tarama); ve plan satın alırsanız Whop veya PayPal — ödeme bilgilerinizi kendi politikalarına göre toplarlar, kartınızı asla görmeyiz. Canlı kurlar hiçbir kişisel veriniz olmadan alınır.',
        ),
        LegalSection(
          'Güvenlik',
          'Bağlantılar şifrelidir, her hesabın verileri ayrı tutulur ve yalnızca sahibi okuyabilir; uygulamayı PIN veya parmak izinizle kilitleyebilirsiniz.',
        ),
        LegalSection(
          'Asla yapmadıklarımız',
          'Verilerinizi satmayız veya kiralamayız, reklam göstermeyiz ve finansal etkinliğinizi analiz için izlemeyiz.',
        ),
        LegalSection(
          'Verileri ne kadar saklarız',
          'Cihazınızdaki veriler, siz silene veya uygulamayı kaldırana kadar kalır. Hesabınız ve eşitlenmiş verileriniz hesap var olduğu sürece saklanır ve hesabı sildiğinizde silinir. Ödeme sağlayıcıları yasanın gerektirdiği fatura kayıtlarını tutar.',
        ),
        LegalSection(
          'Haklarınız',
          'Verilerinizi uygulamada istediğiniz zaman görebilir, düzeltebilir ve dışa aktarabilir, eşitlemeyi kapatabilir ve hesabınızı silebilirsiniz. Kişisel verilerinizle ilgili başka her talep (erişim, düzeltme, silme veya itiraz) için bize ${_reachTr} ulaşın; hızla yanıt veririz.',
        ),
        LegalSection(
          'Hesabınızı silmek',
          'Ayarlar → Güvenlik ve gizlilik → Hesabımı sil. Bu işlem hesabınızı, onun için sunucularımızda saklanan her şeyi ve o cihazdaki verileri siler. Önce ücretli planınızı iptal edin ve verilerinize daha sonra ihtiyaç duyabilirseniz bir yedek alın: silme geri alınamaz.',
        ),
        LegalSection(
          'Yaş',
          '${_app} 16 yaş ve üzeri içindir. Bir çocuğun hesap oluşturduğunu düşünüyorsanız bize ${_reachTr} ulaşın, hesabı sileriz.',
        ),
        LegalSection(
          'Değişiklikler ve iletişim',
          'Bu politikayı güncelleyebiliriz; yukarıdaki tarih en son sürümü gösterir. Gizlilikle ilgili her soru için bize ${_reachTr} ulaşın.',
        ),
      ];

  // ---- Terms (Turkish) ----
  static List<LegalSection> get _termsTr => <LegalSection>[
        LegalSection(
          'Kabul',
          '$_app uygulamasını kullanarak bu koşulları kabul etmiş olursun. '
              'Kabul etmiyorsan lütfen uygulamayı kullanma.',
        ),
        LegalSection(
          'Kimler kullanabilir',
          '$_app uygulamasını kullanmak için en az 16 yaşında olmalısın. Bir '
              'hesap oluşturursan giriş bilgilerini güvende tut; hesabındaki '
              'etkinlikten sen sorumlusun.',
        ),
        const LegalSection(
          'Hizmet nedir',
          'Gelir, gider, bütçe, hedef ve ilgili içgörüleri takip etmek için '
              'kişisel bir bütçe ve planlama aracı; isteğe bağlı yapay zekâ '
              'yardımı, fiş tarama, cihazlar arası senkronizasyon ve ücretli '
              'planlarla.',
        ),
        const LegalSection(
          'Planlama araçları, profesyonel tavsiye değil',
          'Bütçeler, projeksiyonlar, zekât hesabı ve DGOTIX AI yanıtları '
              'karar vermene yardımcı olan planlama araçlarıdır. Profesyonel '
              'finansal, vergi veya dinî tavsiye değildir. Zekât gibi dinî '
              'yükümlülükler için yetkin bir âlimle teyit et; büyük finansal '
              'kararlar için yetkin bir danışmana başvur.',
        ),
        const LegalSection(
          'Yapay zekâ özellikleri',
          'DGOTIX AI ve bulutta fiş tarama, sana zaman kazandırmak için '
              'otomatik sonuçlar üretir; harekete geçmeden önce önemli rakamları '
              'gözden geçir. Bu özellikler planına bağlı adil kullanım sınırları '
              'içinde sunulur ve hizmeti herkes için hızlı ve güvenilir tutmak '
              'amacıyla ayarlanabilir.',
        ),
        const LegalSection(
          'Abonelikler, faturalandırma ve yenilemeler',
          'Temel uygulama ücretsizdir. Ücretli planlar (Pro), '
              'uygulamada gösterilen fiyatlarla daha yüksek sınırların ve ek '
              'özelliklerin kilidini açar. Ücretli bir plan, iptal edene kadar '
              'her faturalandırma döneminde (aylık veya yıllık) otomatik olarak '
              'yenilenir. Ödemeler ödeme sağlayıcımız Whop (ya da seçersen '
              'PayPal) tarafından işlenir; geçerli vergiler eklenebilir ve '
              'ödemeden önce her zaman gösterilir. İstediğin zaman iptal '
              'edebilir ve ödediğin dönemin sonuna kadar erişimini '
              'koruyabilirsin. Fiyatlar veya plan özellikleri değişirse, güncel '
              'koşullar abone olmadan önce her zaman gösterilir.',
        ),
        const LegalSection(
          'Ödeme sağlayıcımız: Whop',
          'SmartBudget\'ı DGOTIX satar. Ödeme ve faturalandırmayı Whop '
              '(whop.com) yürütür: ödemeyi güvenli sayfasında işler, ödemeden '
              'önce vergiler dahil tam fiyatı gösterir ve makbuzunu gönderir. '
              'Aboneliğini uygulamadan yönetebilir veya iptal edebilirsin '
              '(Planlar → Yönet).',
        ),
        LegalSection(
          'İade politikası',
          'Herhangi bir ödemeden sonraki 7 gün içinde, herhangi bir nedenle tam iade isteyebilirsiniz: bize $_reachTr'
              ' yazın, tutarı Whop (veya PayPal) üzerinden iade edelim. 7 günden sonra, yasanın aksini gerektirdiği durumlar dışında ödemeler genellikle iade edilmez; çünkü ödediğiniz dönemin sonuna kadar erişiminizi korursunuz. Sonraki yenilemeleri durdurmak için istediğiniz zaman iptal edebilirsiniz.',
        ),
        const LegalSection(
          'Promosyon kodları',
          'Kuponlar ve indirim kodları isteğe bağlıdır ve yalnızca bir '
              'ödemenin fiyatını değiştirir (veya deneme süresi verir). Her kodun'
              ' kendi koşulları vardır (geçerlilik süresi, kullanım sınırları, '
              'müşteri başına bir) ve geri çekilebilir veya süresi dolabilir. '
              'Nakit değeri yoktur ve belirtilmedikçe birleştirilemez.',
        ),
        const LegalSection(
          'Verilerin ve yedeklerin',
          'Girdiğin verilerin doğruluğundan sen sorumlusun. Verilerini '
              'cihazlar arasında güvende tutmak için senkronize etmek üzere giriş'
              ' yap veya Ayarlar\'dan düzenli olarak yedek dışa aktar.',
        ),
        LegalSection(
          'Erişilebilirlik',
          '$_app uygulamasını erişilebilir ve güvenilir tutmak için '
              'çalışıyoruz. Yasanın izin verdiği ölçüde uygulama, hiçbir türde '
              'garanti olmaksızın "olduğu gibi" sunulur. Canlı piyasa verileri, '
              'yapay zekâ ve ödemeler üçüncü taraf hizmetlere dayanır ve zaman '
              'zaman gecikebilir veya kullanılamayabilir; böyle bir kesinti, '
              'çevrimdışı da çalışan temel bütçe araçlarını kullanmanı asla '
              'engellemez. Özellikler zamanla gelişebilir.',
        ),
        const LegalSection(
          'Sorumluluğun sınırlandırılması',
          'Yasanın izin verdiği ölçüde, dolaylı veya sonuç olarak ortaya '
              'çıkan kayıplardan ya da uygulamanın rakamlarına dayanarak verdiğin'
              ' kararlardan sorumlu değiliz. Bu koşullardaki hiçbir şey, tüketici'
              ' hukuku kapsamında feragat edilemeyen haklarını sınırlamaz.',
        ),
        const LegalSection(
          'Kabul edilebilir kullanım',
          'Hizmeti kötüye kullanma, güvenliğini veya plan sınırlarını kırmaya'
              ' ya da aşmaya çalışma veya hukuka aykırı herhangi bir amaçla '
              'kullanma.',
        ),
        LegalSection(
          'Kullanımı sonlandırma',
          '$_app uygulamasını kullanmayı istediğin zaman bırakabilir ve '
              'hesabını silebilirsin. Bu koşulları ihlal eden veya hizmeti ya da '
              'diğer kullanıcıları riske atan bir hesabı askıya alabiliriz.',
        ),
        LegalSection(
          'Fikri mülkiyet',
          '$_brand, $_app ve bunların adları, logoları ve görsel kimlikleri ile gelecekteki her $_brand ürününe ait olanlar, $_brand şirketinin ticari markalarıdır (™). Yazılım, kaynak kodu, teknik mimari, özgün özellikler ve algoritmalar, tasarımlar, arayüzler, simgeler, grafikler, metinler ve belgeler $_brand şirketine aittir veya gerekli lisanslar kapsamında kullanılır. Yürürlükteki hukukun izin verdiği durumlar dışında, önceden yazılı izin olmadan bunları kopyalayamaz, yeniden yayımlayamaz, dağıtamaz, ticari olarak kullanamaz veya çoğaltamazsınız; ticari markaları da $_brand ile bağlantı veya onun onayını ima edecek şekilde kullanamazsınız. Kişisel verileriniz, finansal kayıtlarınız ve özgün içeriğiniz size ait kalır. Üçüncü taraf kütüphaneler, hizmetler, yazı tipleri ve API\'ler sahiplerinin lisans ve haklarına tabidir. Uygulamayı kullanmak, açıkça belirtilmedikçe hiçbir fikri mülkiyet hakkı için lisans vermez veya devretmez. Şüpheli bir ihlali bildirmek için bize $_reachTr ulaşın. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Değişiklikler ve iletişim',
          'Bu koşulları güncelleyebilir ve en son sürümün tarihini '
              'gösterebiliriz; bir güncellemeden sonra kullanmaya devam etmek, '
              'revize edilmiş koşulları kabul ettiğin anlamına gelir. Soruların '
              'için bize $_reachTr ulaş.',
        ),
      ];

  // ---- Privacy (Malay) ----
  static List<LegalSection> get _privacyMs => <LegalSection>[
        LegalSection(
          'Gambaran keseluruhan',
          'Dasar ini menerangkan secara ringkas apa yang disimpan ${_app} daripada ${_brand} dan pilihan yang anda ada. Data kewangan anda milik anda: disimpan dahulu pada peranti anda, dan kami tidak pernah menjualnya, memaparkan iklan atau menjejak anda. Beberapa ciri pilihan menghantar data tertentu hanya apabila anda menggunakannya, seperti diterangkan di bawah.',
        ),
        LegalSection(
          'Apa yang kami kumpul',
          'Apa yang anda masukkan: pendapatan, perbelanjaan, bajet, matlamat, hutang, dompet, kategori dan pilihan anda. Dengan akaun, juga e-mel anda, pelan anda dan berapa banyak anda menggunakan DGOTIX AI dan imbasan resit, supaya had pelan dikenakan. Kami tidak menyimpan soalan anda kepada DGOTIX AI atau imej resit; jika anda melaporkan jawapan, kami menyimpannya bersama nota anda untuk disemak.',
        ),
        LegalSection(
          'Di mana data anda',
          'Dahulu pada peranti anda, jadi aplikasi berfungsi tanpa akaun atau sambungan. Jika anda log masuk, salinan disegerakkan ke awan kami yang selamat supaya data ada pada peranti anda yang lain; ia dipautkan kepada akaun anda dan hanya anda boleh mengaksesnya. Anda boleh mematikan penyegerakan di Tetapan dan menyimpan data pada peranti ini sahaja.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI adalah pilihan. Apabila anda bertanya, soalan dan ringkasan angka anda (jumlah mengikut bulan dan kategori, bajet, baki dan matlamat — hanya amaun dan tarikh, tidak pernah nota, keterangan atau nama yang anda pilih) dihantar melalui pelayan kami kepada penyedia AI (Google, OpenAI atau Anthropic) untuk menulis jawapan. Data anda tidak digunakan untuk melatih model AI dan kami tidak menyimpan soalan anda. Jawapan adalah automatik: semak angka penting sebelum bertindak.',
        ),
        LegalSection(
          'Resit',
          'Resit boleh dibaca pada peranti anda. Imbasan awan menghantar imej resit kepada penyedia AI hanya untuk membacanya; imej tidak disimpan.',
        ),
        LegalSection(
          'Input suara',
          'Input suara dalam ${_app} adalah pilihan. Dengan input suara, perkhidmatan suara peranti anda menukar kata-kata kepada teks mengikut dasar pembuatnya; kami hanya menerima teks dan tidak menyimpan rakaman.',
        ),
        LegalSection(
          'Siapa yang menerima data anda',
          'Hanya apa yang diperlukan sesuatu ciri, dan hanya apabila anda menggunakannya: penyedia pengehosan awan dan e-mel kami (akaun, penyegerakan dan e-mel log masuk); semakan anti-bot semasa log masuk; penyedia AI di atas (DGOTIX AI dan imbasan awan); dan Whop atau PayPal jika anda membeli pelan — mereka mengumpul butiran pembayaran mengikut dasar mereka, dan kami tidak pernah melihat kad anda. Kadar langsung diambil tanpa sebarang data peribadi anda.',
        ),
        LegalSection(
          'Keselamatan',
          'Sambungan disulitkan, data setiap akaun diasingkan supaya hanya pemiliknya boleh membacanya, dan anda boleh mengunci aplikasi dengan PIN atau cap jari.',
        ),
        LegalSection(
          'Apa yang kami tidak pernah lakukan',
          'Kami tidak menjual atau menyewakan data anda, tidak memaparkan iklan dan tidak menjejak aktiviti kewangan anda untuk analitik.',
        ),
        LegalSection(
          'Berapa lama data disimpan',
          'Data pada peranti kekal sehingga anda memadamnya atau membuang aplikasi. Akaun dan data disegerakkan disimpan selagi akaun wujud dan dipadam apabila anda memadamnya. Penyedia pembayaran menyimpan rekod bil yang diwajibkan undang-undang.',
        ),
        LegalSection(
          'Hak anda',
          'Anda boleh melihat, membetulkan dan mengeksport data dalam aplikasi pada bila-bila masa, mematikan penyegerakan dan memadam akaun. Untuk sebarang permintaan lain tentang data peribadi anda (akses, pembetulan, pemadaman atau bantahan), hubungi kami ${_reachMs}; kami menjawab dengan segera.',
        ),
        LegalSection(
          'Memadam akaun',
          'Tetapan → Keselamatan dan privasi → Padam akaun saya. Ini memadam akaun anda, semua yang disimpan untuknya di pelayan kami dan data pada peranti itu. Batalkan dahulu pelan berbayar dan eksport sandaran jika anda mungkin perlukan data kemudian: pemadaman tidak boleh dibuat asal.',
        ),
        LegalSection(
          'Umur',
          '${_app} untuk mereka berumur 16 tahun ke atas. Jika anda percaya seorang kanak-kanak telah mencipta akaun, hubungi kami ${_reachMs} dan kami akan memadamnya.',
        ),
        LegalSection(
          'Perubahan dan hubungan',
          'Kami mungkin mengemas kini dasar ini; tarikh di atas menunjukkan versi terkini. Untuk soalan privasi, hubungi kami ${_reachMs}.',
        ),
      ];

  // ---- Terms (Malay) ----
  static List<LegalSection> get _termsMs => <LegalSection>[
        LegalSection(
          'Penerimaan',
          'Dengan menggunakan $_app anda bersetuju dengan terma ini. Jika '
              'anda tidak bersetuju, sila jangan gunakan aplikasi ini.',
        ),
        LegalSection(
          'Siapa boleh menggunakannya',
          'Anda mesti berumur sekurang-kurangnya 16 tahun untuk menggunakan '
              '$_app. Jika anda mencipta akaun, pastikan butiran log masuk anda '
              'selamat; anda bertanggungjawab atas aktiviti pada akaun anda.',
        ),
        const LegalSection(
          'Apakah perkhidmatan ini',
          'Alat bajet dan perancangan peribadi untuk menjejak pendapatan, '
              'perbelanjaan, bajet, matlamat dan wawasan berkaitan, dengan '
              'bantuan AI pilihan, imbasan resit, penyelarasan merentas peranti '
              'dan pelan berbayar.',
        ),
        const LegalSection(
          'Alat perancangan, bukan nasihat profesional',
          'Bajet, unjuran, pengiraan zakat dan jawapan DGOTIX AI ialah alat '
              'perancangan untuk membantu anda membuat keputusan. Ia bukan '
              'nasihat kewangan, cukai atau agama profesional. Untuk kewajipan '
              'agama seperti zakat, sahkan dengan ilmuwan yang bertauliah; untuk '
              'keputusan kewangan besar, rujuk penasihat yang bertauliah.',
        ),
        const LegalSection(
          'Ciri AI',
          'DGOTIX AI dan imbasan resit awan menghasilkan keputusan automatik '
              'untuk menjimatkan masa anda; semak angka penting sebelum '
              'bertindak. Ciri ini disediakan dalam had penggunaan saksama yang '
              'bergantung pada pelan anda, dan mungkin dilaraskan untuk '
              'memastikan perkhidmatan pantas dan boleh dipercayai untuk semua.',
        ),
        const LegalSection(
          'Langganan, pengebilan dan pembaharuan',
          'Aplikasi teras adalah percuma. Pelan berbayar (Pro) '
              'membuka had yang lebih tinggi dan ciri tambahan pada harga yang '
              'ditunjukkan dalam aplikasi. Pelan berbayar diperbaharui secara '
              'automatik setiap tempoh pengebilan (bulanan atau tahunan) '
              'sehingga anda membatalkannya. Bayaran diproses oleh Whop, '
              'penyedia pembayaran kami (atau oleh PayPal jika anda '
              'memilihnya); cukai yang berkenaan mungkin ditambah dan sentiasa '
              'ditunjukkan sebelum anda membayar. Anda boleh membatalkan pada '
              'bila-bila masa dan mengekalkan akses sehingga akhir tempoh yang '
              'telah anda bayar. Jika harga atau ciri pelan berubah, terma '
              'semasa sentiasa ditunjukkan sebelum anda melanggan.',
        ),
        const LegalSection(
          'Penyedia pembayaran kami: Whop',
          'SmartBudget dijual oleh DGOTIX. Pembayaran dan pengebilan '
              'dikendalikan oleh Whop (whop.com), yang memproses bayaran di '
              'halaman selamatnya, menunjukkan harga penuh termasuk cukai '
              'sebelum anda membayar, dan menghantar resit anda. Anda boleh '
              'mengurus atau membatalkan langganan dari aplikasi (Pelan → '
              'Urus).',
        ),
        LegalSection(
          'Dasar bayaran balik',
          'Anda boleh meminta bayaran balik penuh dalam masa 7 hari selepas sebarang pembayaran, atas apa-apa sebab: hubungi kami $_reachMs'
              ' dan kami akan memulangkannya melalui Whop (atau PayPal). Selepas 7 hari, pembayaran pada amnya tidak boleh dipulangkan, kecuali jika undang-undang menetapkan sebaliknya, kerana anda masih mempunyai akses sehingga akhir tempoh yang dibayar. Anda boleh membatalkan pada bila-bila masa untuk menghentikan pembaharuan seterusnya.',
        ),
        const LegalSection(
          'Kod promosi',
          'Kupon dan kod diskaun adalah pilihan dan hanya mengubah harga '
              'pembayaran (atau memberi tempoh percubaan). Setiap kod mempunyai '
              'syaratnya sendiri (tempoh sah, had penggunaan, satu bagi setiap '
              'pelanggan) dan mungkin ditarik balik atau tamat tempoh. Ia tidak '
              'mempunyai nilai tunai dan tidak boleh digabungkan melainkan '
              'dinyatakan.',
        ),
        const LegalSection(
          'Data dan sandaran anda',
          'Anda bertanggungjawab atas ketepatan data yang anda masukkan. '
              'Untuk memastikan data anda selamat merentas peranti, log masuk '
              'untuk menyelaraskannya, atau eksport sandaran secara berkala dari '
              'Tetapan.',
        ),
        LegalSection(
          'Ketersediaan',
          'Kami berusaha memastikan $_app tersedia dan boleh dipercayai. '
              'Setakat yang dibenarkan oleh undang-undang, aplikasi disediakan '
              '"seadanya", tanpa sebarang jaminan. Data pasaran langsung, AI dan '
              'bayaran bergantung pada perkhidmatan pihak ketiga dan kadangkala '
              'mungkin tertunda atau tidak tersedia; gangguan sedemikian tidak '
              'pernah menghalang anda daripada menggunakan alat bajet teras, yang'
              ' juga berfungsi di luar talian. Ciri mungkin berkembang dari '
              'semasa ke semasa.',
        ),
        const LegalSection(
          'Had liabiliti',
          'Setakat yang dibenarkan oleh undang-undang, kami tidak '
              'bertanggungjawab atas kerugian tidak langsung atau berbangkit, '
              'atau atas keputusan yang anda buat berdasarkan angka aplikasi. '
              'Tiada apa-apa dalam terma ini mengehadkan hak anda di bawah '
              'undang-undang pengguna yang tidak boleh diketepikan.',
        ),
        const LegalSection(
          'Penggunaan yang dibenarkan',
          'Jangan menyalahgunakan perkhidmatan, cuba memecahkan atau memintas'
              ' keselamatan atau had pelannya, atau menggunakannya untuk sebarang'
              ' tujuan yang menyalahi undang-undang.',
        ),
        LegalSection(
          'Menamatkan penggunaan',
          'Anda boleh berhenti menggunakan $_app dan memadam akaun anda pada '
              'bila-bila masa. Kami mungkin menggantung akaun yang melanggar '
              'terma ini atau membahayakan perkhidmatan atau pengguna lain.',
        ),
        LegalSection(
          'Harta intelek',
          '$_brand, $_app serta nama, logo dan identiti visualnya, termasuk bagi mana-mana produk $_brand pada masa hadapan, ialah tanda dagangan (™) milik $_brand. Perisian, kod sumber, seni bina teknikal, ciri dan algoritma asli, reka bentuk, antara muka, ikon, grafik, teks dan dokumentasi dimiliki oleh $_brand atau digunakan di bawah lesen yang diperlukan. Anda tidak boleh menyalin, menerbitkan semula, mengedar, mengeksploitasi secara komersial atau mengeluarkan semula bahan tersebut, atau menggunakan tanda dagangan dengan cara yang membayangkan gabungan dengan atau sokongan daripada $_brand, tanpa kebenaran bertulis terlebih dahulu, kecuali sebagaimana dibenarkan oleh undang-undang yang terpakai. Data peribadi, rekod kewangan dan kandungan asli anda kekal milik anda. Pustaka, perkhidmatan, fon dan API pihak ketiga tertakluk kepada lesen dan hak pemiliknya. Penggunaan aplikasi tidak memberikan sebarang lesen atau pemindahan hak harta intelek kecuali dinyatakan dengan jelas. Untuk melaporkan sebarang pelanggaran yang disyaki, hubungi kami $_reachMs. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Perubahan dan hubungan',
          'Kami mungkin mengemas kini terma ini dan menunjukkan tarikh versi '
              'terkini; penggunaan berterusan selepas kemas kini bermakna anda '
              'menerima terma yang disemak. Untuk soalan, hubungi kami $_reachMs.',
        ),
      ];

  // ---- Privacy (Urdu) ----
  static List<LegalSection> get _privacyUr => <LegalSection>[
        LegalSection(
          'جائزہ',
          'یہ پالیسی مختصراً بتاتی ہے کہ ${_brand} کی ${_app} کیا محفوظ رکھتی ہے اور آپ کے پاس کیا اختیارات ہیں۔ آپ کا مالی ڈیٹا آپ کا ہے: یہ پہلے آپ کے آلے پر محفوظ ہوتا ہے، اور ہم اسے کبھی نہیں بیچتے، اشتہار نہیں دکھاتے اور آپ کو ٹریک نہیں کرتے۔ کچھ اختیاری خصوصیات صرف استعمال کرنے پر مخصوص ڈیٹا بھیجتی ہیں، جیسا کہ نیچے بیان ہے۔',
        ),
        LegalSection(
          'ہم کیا جمع کرتے ہیں',
          'جو آپ درج کرتے ہیں: آمدنی، اخراجات، بجٹ، اہداف، قرض، بٹوے، زمرے اور آپ کی ترجیحات۔ اکاؤنٹ کے ساتھ آپ کا ای میل، آپ کا پلان اور DGOTIX AI و رسید اسکیننگ کا استعمال بھی، تاکہ پلان کی حدیں لاگو ہوں۔ ہم DGOTIX AI سے آپ کے سوالات اور رسیدوں کی تصاویر نہیں رکھتے؛ اگر آپ کسی جواب کی شکایت کریں تو جائزے کے لیے اسے آپ کے نوٹ کے ساتھ رکھتے ہیں۔',
        ),
        LegalSection(
          'آپ کا ڈیٹا کہاں ہے',
          'پہلے آپ کے آلے پر، اس لیے ایپ اکاؤنٹ اور کنکشن کے بغیر کام کرتی ہے۔ سائن ان کرنے پر ایک نقل ہمارے محفوظ کلاؤڈ میں ہم آہنگ ہوتی ہے تاکہ ڈیٹا دوسرے آلات پر ملے؛ یہ آپ کے اکاؤنٹ سے منسلک ہے اور صرف آپ اس تک پہنچ سکتے ہیں۔ آپ ترتیبات میں ہم آہنگی بند کر کے ڈیٹا صرف اسی آلے پر رکھ سکتے ہیں۔',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI اختیاری ہے۔ سوال پوچھنے پر سوال اور آپ کے اعداد کا خلاصہ (ماہ اور زمرے کے لحاظ سے مجموعے، بجٹ، بیلنس اور اہداف — صرف رقمیں اور تاریخیں، کبھی آپ کے نوٹس، تفصیلات یا رکھے گئے نام نہیں) ہمارے سرور کے ذریعے ایک AI فراہم کنندہ (Google، OpenAI یا Anthropic) کو جواب لکھنے کے لیے بھیجا جاتا ہے۔ آپ کا ڈیٹا AI ماڈلز کی تربیت میں استعمال نہیں ہوتا اور ہم آپ کا سوال نہیں رکھتے۔ جوابات خودکار ہیں: عمل سے پہلے اہم اعداد جانچ لیں۔',
        ),
        LegalSection(
          'رسیدیں',
          'رسیدیں آپ کے آلے پر پڑھی جا سکتی ہیں۔ کلاؤڈ اسکیننگ رسید کی تصویر صرف پڑھنے کے لیے AI فراہم کنندہ کو بھیجتی ہے؛ تصویر محفوظ نہیں ہوتی۔',
        ),
        LegalSection(
          'آواز سے اندراج',
          '${_app} میں آواز سے اندراج اختیاری ہے۔ آواز سے اندراج میں آپ کے آلے کی آواز کی سروس، اپنے بنانے والے کی پالیسی کے مطابق، آپ کے الفاظ کو متن میں بدلتی ہے؛ ہمیں صرف متن ملتا ہے اور کوئی ریکارڈنگ نہیں رکھی جاتی۔',
        ),
        LegalSection(
          'آپ کا ڈیٹا کسے ملتا ہے',
          'صرف وہ جو کسی خصوصیت کو درکار ہو، اور صرف استعمال کے وقت: ہمارے کلاؤڈ ہوسٹنگ اور ای میل فراہم کنندگان (اکاؤنٹس، ہم آہنگی اور سائن ان ای میلز)؛ سائن ان پر بوٹ سے حفاظت کی جانچ؛ اوپر بیان کردہ AI فراہم کنندگان (DGOTIX AI اور کلاؤڈ اسکیننگ)؛ اور پلان خریدنے پر Whop یا PayPal — وہ ادائیگی کی تفصیلات اپنی پالیسیوں کے تحت جمع کرتے ہیں، ہم آپ کا کارڈ کبھی نہیں دیکھتے۔ براہ راست شرحیں آپ کے کسی ذاتی ڈیٹا کے بغیر حاصل ہوتی ہیں۔',
        ),
        LegalSection(
          'سیکیورٹی',
          'کنکشن خفیہ کاری شدہ ہیں، ہر اکاؤنٹ کا ڈیٹا الگ ہے تاکہ صرف مالک پڑھ سکے، اور آپ ایپ کو PIN یا فنگر پرنٹ سے لاک کر سکتے ہیں۔',
        ),
        LegalSection(
          'ہم کبھی کیا نہیں کرتے',
          'ہم آپ کا ڈیٹا نہیں بیچتے یا کرائے پر نہیں دیتے، اشتہار نہیں دکھاتے اور تجزیے کے لیے آپ کی مالی سرگرمی ٹریک نہیں کرتے۔',
        ),
        LegalSection(
          'ڈیٹا کتنی دیر رکھا جاتا ہے',
          'آلے پر ڈیٹا تب تک رہتا ہے جب تک آپ اسے حذف نہ کریں یا ایپ نہ ہٹائیں۔ آپ کا اکاؤنٹ اور ہم آہنگ ڈیٹا اکاؤنٹ کے رہنے تک رکھا جاتا ہے اور حذف کرنے پر مٹا دیا جاتا ہے۔ ادائیگی فراہم کنندگان قانون کے مطابق بلنگ ریکارڈ رکھتے ہیں۔',
        ),
        LegalSection(
          'آپ کے حقوق',
          'آپ ایپ میں کسی بھی وقت اپنا ڈیٹا دیکھ، درست اور برآمد کر سکتے ہیں، ہم آہنگی بند کر سکتے ہیں اور اکاؤنٹ حذف کر سکتے ہیں۔ اپنے ذاتی ڈیٹا کے بارے میں کسی اور درخواست (رسائی، درستی، حذف یا اعتراض) کے لیے ہم سے ${_reachUr} رابطہ کریں؛ ہم جلد جواب دیتے ہیں۔',
        ),
        LegalSection(
          'اکاؤنٹ حذف کرنا',
          'سیٹنگز ← سیکیورٹی اور رازداری ← میرا اکاؤنٹ حذف کریں۔ اس سے آپ کا اکاؤنٹ، ہمارے سرورز پر اس کے لیے محفوظ سب کچھ اور اس آلے کا ڈیٹا مٹ جاتا ہے۔ پہلے کوئی بھی ادا شدہ پلان منسوخ کریں اور اگر بعد میں ڈیٹا چاہیے ہو تو بیک اپ برآمد کریں: حذف واپس نہیں ہوتا۔',
        ),
        LegalSection(
          'عمر',
          '${_app} سولہ سال اور اس سے زائد عمر کے لیے ہے۔ اگر آپ کو لگے کہ کسی بچے نے اکاؤنٹ بنایا ہے تو ہم سے ${_reachUr} رابطہ کریں، ہم اسے حذف کر دیں گے۔',
        ),
        LegalSection(
          'تبدیلیاں اور رابطہ',
          'ہم یہ پالیسی اپ ڈیٹ کر سکتے ہیں؛ اوپر کی تاریخ تازہ ترین ورژن دکھاتی ہے۔ رازداری کے کسی سوال کے لیے ہم سے ${_reachUr} رابطہ کریں۔',
        ),
      ];

  // ---- Terms (Urdu) ----
  static List<LegalSection> get _termsUr => <LegalSection>[
        LegalSection(
          'قبولیت',
          '$_app استعمال کر کے آپ ان شرائط سے اتفاق کرتے ہیں۔ اگر آپ متفق '
              'نہیں تو براہ کرم ایپ استعمال نہ کریں۔',
        ),
        LegalSection(
          'کون استعمال کر سکتا ہے',
          '$_app استعمال کرنے کے لیے آپ کی عمر کم از کم 16 سال ہونی چاہیے۔ '
              'اگر آپ اکاؤنٹ بنائیں تو اپنی سائن ان تفصیلات محفوظ رکھیں؛ آپ اپنے '
              'اکاؤنٹ کی سرگرمی کے ذمہ دار ہیں۔',
        ),
        const LegalSection(
          'یہ سروس کیا ہے',
          'آمدنی، اخراجات، بجٹ، اہداف اور متعلقہ جائزوں کا حساب رکھنے کے لیے '
              'ایک ذاتی بجٹ اور منصوبہ بندی کا ٹول، اختیاری AI مدد، رسید اسکیننگ،'
              ' ڈیوائسز کے درمیان ہم آہنگی اور ادا شدہ پلانز کے ساتھ۔',
        ),
        const LegalSection(
          'منصوبہ بندی کے ٹولز، پیشہ ورانہ مشورہ نہیں',
          'بجٹ، تخمینے، زکوٰۃ کا حساب اور DGOTIX AI کے جوابات فیصلہ کرنے میں '
              'مدد کے لیے منصوبہ بندی کے ٹولز ہیں۔ یہ پیشہ ورانہ مالی، ٹیکس یا '
              'مذہبی مشورہ نہیں۔ زکوٰۃ جیسی مذہبی ذمہ داریوں کے لیے کسی مستند '
              'عالم سے تصدیق کریں؛ بڑے مالی فیصلوں کے لیے کسی مستند مشیر سے رجوع '
              'کریں۔',
        ),
        const LegalSection(
          'AI فیچرز',
          'DGOTIX AI اور کلاؤڈ رسید اسکیننگ آپ کا وقت بچانے کے لیے خودکار '
              'نتائج دیتے ہیں؛ عمل سے پہلے اہم اعداد کا جائزہ لیں۔ یہ فیچرز آپ کے'
              ' پلان پر منحصر منصفانہ استعمال کی حدوں میں شامل ہیں، اور سب کے لیے'
              ' سروس کو تیز اور قابلِ اعتماد رکھنے کے لیے ان میں تبدیلی ہو سکتی '
              'ہے۔',
        ),
        const LegalSection(
          'سبسکرپشنز، بلنگ اور تجدید',
          'بنیادی ایپ مفت ہے۔ ادا شدہ پلانز (Pro) ایپ میں دکھائی '
              'گئی قیمتوں پر زیادہ حدیں اور اضافی فیچرز کھولتے ہیں۔ ادا شدہ '
              'پلان ہر بلنگ مدت (ماہانہ یا سالانہ) پر خود بخود تجدید ہوتا ہے جب '
              'تک آپ منسوخ نہ کریں۔ ادائیگیاں ہمارے ادائیگی فراہم کنندہ Whop '
              '(یا آپ کی پسند پر PayPal) کے ذریعے پروسیس ہوتی ہیں؛ قابلِ اطلاق '
              'ٹیکس شامل ہو سکتے ہیں اور ادائیگی سے پہلے ہمیشہ دکھائے جاتے ہیں۔ '
              'آپ کسی بھی وقت منسوخ کر سکتے ہیں اور ادا شدہ مدت کے اختتام تک '
              'رسائی برقرار رکھ سکتے ہیں۔ اگر قیمتیں یا پلان کے فیچرز بدلیں تو '
              'موجودہ شرائط ہمیشہ سبسکرائب کرنے سے پہلے دکھائی جاتی ہیں۔',
        ),
        const LegalSection(
          'ہمارا ادائیگی فراہم کنندہ: Whop',
          'SmartBudget کو DGOTIX فروخت کرتا ہے۔ ادائیگی اور بلنگ Whop '
              '(whop.com) سنبھالتا ہے، جو اپنے محفوظ صفحے پر ادائیگی پروسیس '
              'کرتا ہے، ادائیگی سے پہلے ٹیکس سمیت پوری قیمت دکھاتا ہے اور آپ کو '
              'رسید بھیجتا ہے۔ آپ اپنی سبسکرپشن ایپ سے منظم یا منسوخ کر سکتے '
              'ہیں (پلانز ← منظم کریں)۔',
        ),
        LegalSection(
          'رقم کی واپسی کی پالیسی',
          'آپ کسی بھی ادائیگی کے 7 دن کے اندر، کسی بھی وجہ سے، مکمل رقم کی واپسی مانگ سکتے ہیں: ہم سے $_reachUr'
              ' رابطہ کریں اور ہم Whop (یا PayPal) کے ذریعے رقم واپس کر دیں گے۔ 7 دن کے بعد ادائیگیاں عموماً واپس نہیں ہوتیں، سوائے اس کے کہ قانون کچھ اور تقاضا کرے، کیونکہ آپ کی ادا کی ہوئی مدت کے اختتام تک رسائی برقرار رہتی ہے۔ آئندہ تجدید روکنے کے لیے آپ کسی بھی وقت منسوخ کر سکتے ہیں۔',
        ),
        const LegalSection(
          'پروموشنل کوڈز',
          'کوپن اور رعایتی کوڈز اختیاری ہیں اور صرف ادائیگی کی قیمت بدلتے ہیں'
              ' (یا آزمائشی مدت دیتے ہیں)۔ ہر کوڈ کی اپنی شرائط ہیں (مدتِ اعتبار،'
              ' استعمال کی حدیں، فی صارف ایک) اور اسے واپس لیا جا سکتا ہے یا اس '
              'کی میعاد ختم ہو سکتی ہے۔ ان کی کوئی نقد قیمت نہیں اور بیان کیے '
              'بغیر انہیں ملایا نہیں جا سکتا۔',
        ),
        const LegalSection(
          'آپ کا ڈیٹا اور بیک اپ',
          'آپ اپنے درج کردہ ڈیٹا کی درستی کے ذمہ دار ہیں۔ ڈیوائسز میں اپنا '
              'ڈیٹا محفوظ رکھنے کے لیے اسے ہم آہنگ کرنے کے لیے سائن ان کریں، یا '
              'سیٹنگز سے باقاعدگی سے بیک اپ ایکسپورٹ کریں۔',
        ),
        LegalSection(
          'دستیابی',
          'ہم $_app کو دستیاب اور قابلِ اعتماد رکھنے کے لیے کام کرتے ہیں۔ '
              'قانون کی اجازت کی حد تک ایپ کسی بھی قسم کی ضمانت کے بغیر "جیسی ہے"'
              ' کی بنیاد پر فراہم کی جاتی ہے۔ لائیو مارکیٹ ڈیٹا، AI اور ادائیگیاں'
              ' تیسرے فریق کی سروسز پر منحصر ہیں اور کبھی کبھار تاخیر یا عدم '
              'دستیابی ہو سکتی ہے؛ ایسی رکاوٹ آپ کو بجٹ کے بنیادی ٹولز استعمال '
              'کرنے سے کبھی نہیں روکتی، جو آف لائن بھی کام کرتے ہیں۔ فیچرز وقت کے'
              ' ساتھ بدل سکتے ہیں۔',
        ),
        const LegalSection(
          'ذمہ داری کی حد',
          'قانون کی اجازت کی حد تک ہم بالواسطہ یا نتیجتاً ہونے والے نقصانات، '
              'یا ایپ کے اعداد کی بنیاد پر آپ کے فیصلوں کے ذمہ دار نہیں۔ ان شرائط'
              ' میں کچھ بھی صارف قانون کے تحت آپ کے ان حقوق کو محدود نہیں کرتا جن'
              ' سے دستبردار نہیں ہوا جا سکتا۔',
        ),
        const LegalSection(
          'قابلِ قبول استعمال',
          'سروس کا غلط استعمال نہ کریں، اس کی سیکیورٹی یا پلان کی حدوں کو '
              'توڑنے یا ان سے بچنے کی کوشش نہ کریں، اور اسے کسی غیر قانونی مقصد '
              'کے لیے استعمال نہ کریں۔',
        ),
        LegalSection(
          'استعمال ختم کرنا',
          'آپ کسی بھی وقت $_app کا استعمال بند کر کے اپنا اکاؤنٹ حذف کر سکتے '
              'ہیں۔ ہم ایسا اکاؤنٹ معطل کر سکتے ہیں جو ان شرائط کی خلاف ورزی کرے '
              'یا سروس یا دوسرے صارفین کو خطرے میں ڈالے۔',
        ),
        LegalSection(
          'دانشورانہ ملکیت',
          '$_brand، $_app اور ان کے نام، لوگو اور بصری شناخت، نیز $_brand کی کسی بھی آئندہ پروڈکٹ کے، $_brand کے ٹریڈ مارکس (™) ہیں۔ سافٹ ویئر، سورس کوڈ، تکنیکی ڈھانچہ، اصل فیچرز اور الگورتھمز، ڈیزائن، انٹرفیس، آئیکنز، گرافکس، تحریریں اور دستاویزات $_brand کی ملکیت ہیں یا ضروری لائسنسوں کے تحت استعمال ہوتے ہیں۔ قابلِ اطلاق قانون کی اجازت کے سوا، پیشگی تحریری اجازت کے بغیر آپ انہیں نقل، دوبارہ شائع، تقسیم، تجارتی طور پر استعمال یا دوبارہ تیار نہیں کر سکتے، اور نہ ہی ٹریڈ مارکس کو اس طرح استعمال کر سکتے ہیں جس سے $_brand سے وابستگی یا اس کی تائید ظاہر ہو۔ آپ کا ذاتی ڈیٹا، مالی ریکارڈ اور اصل مواد آپ ہی کا رہتا ہے۔ تیسرے فریق کی لائبریریاں، سروسز، فونٹس اور APIs اپنے مالکان کے لائسنسوں اور حقوق کے تابع ہیں۔ ایپ کا استعمال کسی بھی دانشورانہ ملکیت کے حق کا لائسنس یا منتقلی نہیں دیتا، سوائے اس کے جو صراحتاً بیان ہو۔ کسی مشتبہ خلاف ورزی کی اطلاع کے لیے ہم سے $_reachUr رابطہ کریں۔ © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'تبدیلیاں اور رابطہ',
          'ہم ان شرائط کو اپ ڈیٹ کر سکتے ہیں اور تازہ ترین ورژن کی تاریخ دکھا'
              ' سکتے ہیں؛ اپ ڈیٹ کے بعد استعمال جاری رکھنے کا مطلب ہے کہ آپ '
              'نظرثانی شدہ شرائط قبول کرتے ہیں۔ سوالات کے لیے ہم سے $_reachUr '
              'رابطہ کریں۔',
        ),
      ];

  // ---- Privacy (German) ----
  static List<LegalSection> get _privacyDe => <LegalSection>[
        LegalSection(
          'Überblick',
          'Diese Erklärung zeigt kurz, was ${_app} von ${_brand} speichert und welche Wahl Sie haben. Ihre Finanzdaten gehören Ihnen: Sie werden zuerst auf Ihrem Gerät gespeichert, und wir verkaufen sie nie, zeigen keine Werbung und verfolgen Sie nicht. Einige optionale Funktionen senden bestimmte Daten nur, wenn Sie sie nutzen, wie unten beschrieben.',
        ),
        LegalSection(
          'Was wir erfassen',
          'Was Sie eingeben: Einnahmen, Ausgaben, Budgets, Ziele, Schulden, Konten, Kategorien und Ihre Einstellungen. Mit einem Konto außerdem Ihre E-Mail-Adresse, Ihren Plan und Ihre Nutzung von DGOTIX AI und der Belegerkennung, damit die Grenzen Ihres Plans gelten. Ihre Fragen an DGOTIX AI und Ihre Belegbilder speichern wir nicht; melden Sie eine Antwort, behalten wir sie mit Ihrer Notiz zur Prüfung.',
        ),
        LegalSection(
          'Wo Ihre Daten liegen',
          'Zuerst auf Ihrem Gerät, sodass die App ohne Konto und ohne Verbindung funktioniert. Wenn Sie sich anmelden, wird eine Kopie in unserer sicheren Cloud synchronisiert, damit Sie Ihre Daten auf anderen Geräten finden; sie gehört zu Ihrem Konto und nur Sie haben Zugriff. Sie können die Synchronisierung in den Einstellungen ausschalten und Ihre Daten nur auf diesem Gerät behalten.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI ist optional. Wenn Sie eine Frage stellen, werden die Frage und eine Zusammenfassung Ihrer Zahlen (Summen nach Monat und Kategorie, Budgets, Salden und Ziele — nur Beträge und Daten, nie Ihre Notizen, Beschreibungen oder selbst gewählte Namen) über unseren Server an einen KI-Anbieter (Google, OpenAI oder Anthropic) gesendet, um die Antwort zu schreiben. Ihre Daten werden nicht zum Training von KI-Modellen genutzt und wir speichern Ihre Frage nicht. Antworten sind automatisch: Prüfen Sie wichtige Zahlen, bevor Sie handeln.',
        ),
        LegalSection(
          'Belege',
          'Belege können auf Ihrem Gerät gelesen werden. Die Cloud-Erkennung sendet das Belegbild nur zum Auslesen an einen KI-Anbieter; das Bild wird nicht gespeichert.',
        ),
        LegalSection(
          'Spracheingabe',
          'Die Spracheingabe in ${_app} ist optional. Bei der Spracheingabe wandelt der Sprachdienst Ihres Geräts Ihre Worte nach der Richtlinie seines Herstellers in Text um; wir erhalten nur den Text und speichern keine Aufnahme.',
        ),
        LegalSection(
          'Wer Ihre Daten erhält',
          'Nur was eine Funktion braucht, und nur wenn Sie sie nutzen: unsere Cloud-Hosting- und E-Mail-Dienstleister (Konten, Synchronisierung, Anmelde-E-Mails); eine Bot-Schutzprüfung bei der Anmeldung; die oben genannten KI-Anbieter (DGOTIX AI und Cloud-Belegerkennung); und Whop oder PayPal, wenn Sie einen Plan kaufen — sie erheben Ihre Zahlungsdaten nach eigenen Richtlinien, und wir sehen Ihre Karte nie. Live-Kurse werden ohne jegliche personenbezogenen Daten abgerufen.',
        ),
        LegalSection(
          'Sicherheit',
          'Verbindungen sind verschlüsselt, die Daten jedes Kontos sind getrennt, sodass nur der Inhaber sie lesen kann, und Sie können die App mit PIN oder Fingerabdruck sperren.',
        ),
        LegalSection(
          'Was wir nie tun',
          'Wir verkaufen oder vermieten Ihre Daten nicht, zeigen keine Werbung und verfolgen Ihre Finanzaktivität nicht zu Analysezwecken.',
        ),
        LegalSection(
          'Speicherdauer',
          'Daten auf Ihrem Gerät bleiben, bis Sie sie löschen oder die App entfernen. Ihr Konto und Ihre synchronisierten Daten bleiben, solange das Konto besteht, und werden beim Löschen entfernt. Zahlungsanbieter bewahren die gesetzlich vorgeschriebenen Abrechnungsunterlagen auf.',
        ),
        LegalSection(
          'Ihre Rechte',
          'Sie können Ihre Daten jederzeit in der App einsehen, berichtigen und exportieren, die Synchronisierung ausschalten und Ihr Konto löschen. Für jede andere Anfrage zu Ihren personenbezogenen Daten (Auskunft, Berichtigung, Löschung oder Widerspruch) kontaktieren Sie uns ${_reachDe}; wir antworten zügig.',
        ),
        LegalSection(
          'Ihr Konto löschen',
          'Einstellungen → Sicherheit und Datenschutz → Mein Konto löschen. Dies löscht Ihr Konto, alles, was dafür auf unseren Servern gespeichert ist, und die Daten auf diesem Gerät. Kündigen Sie zuerst einen bezahlten Plan und exportieren Sie eine Sicherung, falls Sie Ihre Daten später brauchen: Das Löschen ist endgültig.',
        ),
        LegalSection(
          'Alter',
          '${_app} ist für Personen ab 16 Jahren. Wenn Sie glauben, dass ein Kind ein Konto erstellt hat, kontaktieren Sie uns ${_reachDe}; wir löschen es.',
        ),
        LegalSection(
          'Änderungen und Kontakt',
          'Wir können diese Erklärung aktualisieren; das Datum oben zeigt die neueste Fassung. Bei Fragen zum Datenschutz kontaktieren Sie uns ${_reachDe}.',
        ),
      ];

  // ---- Terms (German) ----
  static List<LegalSection> get _termsDe => <LegalSection>[
        LegalSection(
          'Zustimmung',
          'Mit der Nutzung von $_app stimmst du diesen Bedingungen zu. Wenn du '
              'nicht zustimmst, nutze die App bitte nicht.',
        ),
        LegalSection(
          'Wer sie nutzen darf',
          'Du musst mindestens 16 Jahre alt sein, um $_app zu nutzen. Wenn du '
              'ein Konto erstellst, bewahre deine Anmeldedaten sicher auf; du '
              'bist für die Aktivitäten in deinem Konto verantwortlich.',
        ),
        const LegalSection(
          'Was der Dienst ist',
          'Ein persönliches Werkzeug für Budget und Planung, um Einnahmen, '
              'Ausgaben, Budgets, Ziele und zugehörige Einblicke zu verfolgen, mit'
              ' optionaler KI-Hilfe, Belegscan, Synchronisierung zwischen Geräten '
              'und bezahlten Tarifen.',
        ),
        const LegalSection(
          'Planungswerkzeuge, keine fachliche Beratung',
          'Budgets, Prognosen, die Zakat-Berechnung und die Antworten von '
              'DGOTIX AI sind Planungswerkzeuge, die dir bei Entscheidungen helfen.'
              ' Sie sind keine fachliche Finanz-, Steuer- oder religiöse Beratung.'
              ' Lass religiöse Pflichten wie die Zakat von einem qualifizierten '
              'Gelehrten bestätigen; bei großen finanziellen Entscheidungen wende '
              'dich an eine qualifizierte Beratung.',
        ),
        const LegalSection(
          'KI-Funktionen',
          'DGOTIX AI und der Belegscan in der Cloud liefern automatische '
              'Ergebnisse, um dir Zeit zu sparen; prüfe wichtige Zahlen, bevor du '
              'danach handelst. Diese Funktionen sind innerhalb von '
              'Fair-Use-Grenzen enthalten, die von deinem Tarif abhängen, und '
              'können angepasst werden, damit der Dienst für alle schnell und '
              'zuverlässig bleibt.',
        ),
        const LegalSection(
          'Abos, Abrechnung und Verlängerung',
          'Die Kern-App ist kostenlos. Bezahlte Tarife (Pro) schalten höhere '
              'Limits und zusätzliche Funktionen zu den in der App angezeigten '
              'Preisen frei. Ein bezahlter Tarif verlängert sich automatisch um '
              'jeden Abrechnungszeitraum (monatlich oder jährlich), bis du '
              'kündigst. Zahlungen wickelt Whop ab, unser Zahlungsanbieter (oder '
              'PayPal, wenn du das wählst); anfallende Steuern können hinzukommen '
              'und werden vor dem Bezahlen immer angezeigt. Du kannst jederzeit '
              'kündigen und behältst den Zugang bis zum Ende des bereits bezahlten'
              ' Zeitraums. Wenn sich Preise oder Leistungen ändern, werden dir die'
              ' aktuellen Bedingungen immer vor dem Abschluss angezeigt.',
        ),
        const LegalSection(
          'Unser Zahlungsanbieter: Whop',
          'SmartBudget wird von DGOTIX verkauft. Bezahlvorgang und Abrechnung '
              'übernimmt Whop (whop.com): Whop wickelt die Zahlung über den '
              'eigenen sicheren Bezahlvorgang ab, zeigt vor dem Bezahlen den '
              'vollen Preis einschließlich Steuern und sendet dir die Quittung. '
              'Du kannst dein Abo in der App verwalten oder kündigen (Tarife → '
              'Verwalten).',
        ),
        LegalSection(
          'Erstattungen',
          'Du kannst innerhalb von 7 Tagen nach jeder Abbuchung aus beliebigem Grund eine vollständige Erstattung verlangen: Kontaktiere uns $_reachDe'
              ', und wir erstatten den Betrag über Whop (oder PayPal). Nach 7 Tagen sind Zahlungen in der Regel nicht erstattungsfähig, soweit das Gesetz nichts anderes vorschreibt, da du den Zugang bis zum Ende des bezahlten Zeitraums behältst. Du kannst jederzeit kündigen, um künftige Verlängerungen zu beenden.',
        ),
        const LegalSection(
          'Aktionscodes',
          'Gutscheine und Rabattcodes sind optional und ändern nur den Preis '
              'eines Bezahlvorgangs (oder gewähren eine Testphase). Jeder Code hat'
              ' eigene Bedingungen (Gültigkeitszeitraum, Nutzungsgrenzen, einer '
              'pro Kunde) und kann zurückgezogen werden oder ablaufen. Sie haben '
              'keinen Barwert und lassen sich nur kombinieren, wenn das angegeben '
              'ist.',
        ),
        const LegalSection(
          'Deine Daten und Sicherungen',
          'Du bist für die Richtigkeit der eingegebenen Daten verantwortlich. '
              'Um deine Daten geräteübergreifend zu schützen, melde dich an, um '
              'sie zu synchronisieren, oder exportiere regelmäßig eine Sicherung '
              'in den Einstellungen.',
        ),
        LegalSection(
          'Verfügbarkeit',
          'Wir arbeiten daran, dass $_app verfügbar und zuverlässig bleibt. '
              'Soweit gesetzlich zulässig, wird die App „wie besehen“ und ohne '
              'Gewährleistung jeglicher Art bereitgestellt. Aktuelle Marktdaten, '
              'KI und Zahlungen hängen von Diensten Dritter ab und können '
              'gelegentlich verzögert oder nicht verfügbar sein; eine solche '
              'Unterbrechung hindert dich nie an der Nutzung der grundlegenden '
              'Budgetwerkzeuge, die auch offline funktionieren. Funktionen können '
              'sich mit der Zeit weiterentwickeln.',
        ),
        const LegalSection(
          'Haftungsbeschränkung',
          'Soweit gesetzlich zulässig, haften wir nicht für mittelbare Schäden '
              'oder Folgeschäden oder für Entscheidungen, die du auf Grundlage der'
              ' Zahlen der App triffst. Nichts in diesen Bedingungen schränkt '
              'Rechte ein, die dir nach zwingendem Verbraucherrecht zustehen.',
        ),
        const LegalSection(
          'Zulässige Nutzung',
          'Missbrauche den Dienst nicht, versuche nicht, seine Sicherheit oder '
              'die Tarifgrenzen zu umgehen oder zu brechen, und nutze ihn nicht '
              'für rechtswidrige Zwecke.',
        ),
        LegalSection(
          'Ende der Nutzung',
          'Du kannst $_app jederzeit nicht mehr nutzen und dein Konto löschen. '
              'Wir können ein Konto sperren, das gegen diese Bedingungen verstößt '
              'oder den Dienst oder andere Nutzer gefährdet.',
        ),
        LegalSection(
          'Geistiges Eigentum',
          '$_brand, $_app sowie ihre Namen, Logos und visuellen Identitäten, ebenso die jedes künftigen $_brand-Produkts, sind Marken (™) von $_brand. Software, Quellcode, technische Architektur, eigene Funktionen und Algorithmen, Designs, Oberflächen, Symbole, Grafiken, Texte und Dokumentation gehören $_brand oder werden unter den erforderlichen Lizenzen genutzt. Ohne vorherige schriftliche Genehmigung dürfen Sie sie weder kopieren, erneut veröffentlichen, verbreiten, kommerziell verwerten noch vervielfältigen oder die Marken so verwenden, dass eine Verbindung zu $_brand oder eine Billigung durch $_brand nahegelegt wird, soweit das geltende Recht nichts anderes erlaubt. Ihre persönlichen Daten, Finanzaufzeichnungen und eigenen Inhalte bleiben Ihre. Bibliotheken, Dienste, Schriftarten und APIs Dritter unterliegen den Lizenzen und Rechten ihrer Inhaber. Die Nutzung der App gewährt keine Lizenz an und keine Übertragung von Rechten des geistigen Eigentums, sofern nicht ausdrücklich angegeben. Um eine vermutete Verletzung zu melden, kontaktieren Sie uns $_reachDe. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Änderungen und Kontakt',
          'Wir können diese Bedingungen aktualisieren und das Datum der '
              'neuesten Fassung anzeigen; wenn du die App nach einer '
              'Aktualisierung weiter nutzt, akzeptierst du die geänderten '
              'Bedingungen. Bei Fragen kontaktiere uns $_reachDe.',
        ),
      ];

  // ---- Privacy (Portuguese) ----
  static List<LegalSection> get _privacyPt => <LegalSection>[
        LegalSection(
          'Visão geral',
          'Esta política explica, em resumo, o que ${_app} da ${_brand} guarda e as escolhas que tem. Os seus dados financeiros são seus: ficam primeiro no seu dispositivo, e nunca os vendemos, não mostramos anúncios nem o seguimos. Algumas funções opcionais enviam dados específicos só quando as usa, como descrito abaixo.',
        ),
        LegalSection(
          'O que recolhemos',
          'O que introduz: rendimentos, gastos, orçamentos, objetivos, dívidas, carteiras, categorias e preferências. Com uma conta, também o seu e-mail, o seu plano e o uso do DGOTIX AI e da leitura de recibos, para aplicar os limites do plano. Não guardamos as suas perguntas ao DGOTIX AI nem as imagens dos recibos; se reportar uma resposta, guardamo-la com a sua nota para a rever.',
        ),
        LegalSection(
          'Onde ficam os seus dados',
          'Primeiro no seu dispositivo, para a app funcionar sem conta nem ligação. Se iniciar sessão, uma cópia é sincronizada na nossa nuvem segura para encontrar os dados nos outros dispositivos; está ligada à sua conta e só o utilizador tem acesso. Pode desligar a sincronização nas Definições e manter os dados só neste dispositivo.',
        ),
        LegalSection(
          'DGOTIX AI',
          'O DGOTIX AI é opcional. Ao fazer uma pergunta, a pergunta e um resumo dos seus números (totais por mês e categoria, orçamentos, saldos e objetivos — só valores e datas, nunca notas, descrições ou nomes que escolhe) passam pelo nosso servidor para um fornecedor de IA (Google, OpenAI ou Anthropic) para escrever a resposta. Os seus dados não treinam modelos de IA e não guardamos a pergunta. As respostas são automáticas: confirme os números importantes antes de agir.',
        ),
        LegalSection(
          'Recibos',
          'Os recibos podem ser lidos no dispositivo. A leitura na nuvem envia a imagem do recibo a um fornecedor de IA só para a ler; a imagem não é guardada.',
        ),
        LegalSection(
          'Entrada por voz',
          'A entrada por voz no ${_app} é opcional. Na entrada por voz, o serviço de voz do dispositivo transforma as suas palavras em texto segundo a política do fabricante; recebemos só o texto e não guardamos gravações.',
        ),
        LegalSection(
          'Quem recebe os seus dados',
          'Só o que uma função precisa, e só quando a usa: os nossos fornecedores de alojamento na nuvem e de e-mail (contas, sincronização e e-mails de acesso); uma verificação anti-robôs no início de sessão; os fornecedores de IA acima (DGOTIX AI e leitura na nuvem); e a Whop ou o PayPal se comprar um plano — recolhem os dados de pagamento segundo as suas políticas, e nunca vemos o seu cartão. As cotações em direto são obtidas sem qualquer dado pessoal.',
        ),
        LegalSection(
          'Segurança',
          'As ligações são cifradas, os dados de cada conta estão separados para que só o titular os leia, e pode bloquear a app com um PIN ou a impressão digital.',
        ),
        LegalSection(
          'O que nunca fazemos',
          'Não vendemos nem alugamos os seus dados, não mostramos publicidade e não seguimos a sua atividade financeira para análise.',
        ),
        LegalSection(
          'Quanto tempo guardamos os dados',
          'Os dados no dispositivo ficam até os apagar ou remover a app. A sua conta e os dados sincronizados ficam enquanto a conta existir e são apagados quando a eliminar. Os fornecedores de pagamento guardam os registos de faturação exigidos por lei.',
        ),
        LegalSection(
          'Os seus direitos',
          'Pode ver, corrigir e exportar os seus dados na app a qualquer momento, desligar a sincronização e eliminar a conta. Para qualquer outro pedido sobre os seus dados pessoais (acesso, retificação, apagamento ou oposição), contacte-nos ${_reachPt}; respondemos rapidamente.',
        ),
        LegalSection(
          'Eliminar a conta',
          'Configurações → Segurança e privacidade → Excluir minha conta. Isto apaga a sua conta, tudo o que está guardado para ela nos nossos servidores e os dados desse dispositivo. Cancele antes qualquer plano pago e exporte uma cópia se puder precisar dos dados: a eliminação não pode ser desfeita.',
        ),
        LegalSection(
          'Idade',
          '${_app} destina-se a pessoas com 16 anos ou mais. Se achar que uma criança criou uma conta, contacte-nos ${_reachPt} e eliminá-la-emos.',
        ),
        LegalSection(
          'Alterações e contacto',
          'Podemos atualizar esta política; a data acima indica a versão mais recente. Para questões de privacidade, contacte-nos ${_reachPt}.',
        ),
      ];

  // ---- Terms (Portuguese) ----
  static List<LegalSection> get _termsPt => <LegalSection>[
        LegalSection(
          'Aceitação',
          'Ao usar o $_app, você concorda com estes termos. Se não concordar, '
              'não use o app.',
        ),
        LegalSection(
          'Quem pode usar',
          'Você precisa ter pelo menos 16 anos para usar o $_app. Se criar uma '
              'conta, mantenha seus dados de acesso em segurança; você é '
              'responsável pela atividade na sua conta.',
        ),
        const LegalSection(
          'O que é o serviço',
          'Uma ferramenta pessoal de orçamento e planejamento para acompanhar '
              'receitas, despesas, orçamentos, metas e análises relacionadas, com'
              ' ajuda opcional de IA, leitura de recibos, sincronização entre '
              'aparelhos e planos pagos.',
        ),
        const LegalSection(
          'Ferramentas de planejamento, não aconselhamento profissional',
          'Orçamentos, projeções, o cálculo do Zakat e as respostas da DGOTIX '
              'AI são ferramentas de planejamento para ajudar você a decidir. Não'
              ' são aconselhamento profissional financeiro, tributário ou '
              'religioso. Para obrigações religiosas como o Zakat, confirme com '
              'um estudioso qualificado; para decisões financeiras importantes, '
              'consulte um profissional qualificado.',
        ),
        const LegalSection(
          'Recursos de IA',
          'A DGOTIX AI e a leitura de recibos na nuvem geram resultados '
              'automáticos para poupar seu tempo; confira os números importantes '
              'antes de agir. Esses recursos estão incluídos dentro de limites de'
              ' uso justo que dependem do seu plano e podem ser ajustados para '
              'manter o serviço rápido e confiável para todos.',
        ),
        const LegalSection(
          'Assinaturas, cobrança e renovação',
          'O app básico é gratuito. Os planos pagos (Pro) liberam limites '
              'maiores e recursos extras pelos preços mostrados no app. Um plano '
              'pago renova automaticamente a cada período de cobrança (mensal ou '
              'anual) até você cancelar. Os pagamentos são processados pela Whop,'
              ' nosso provedor de pagamentos (ou pelo PayPal, se você escolher); '
              'impostos aplicáveis podem ser acrescentados e sempre aparecem no '
              'checkout antes de você pagar. Você pode cancelar a qualquer momento'
              ' e manter o acesso até o fim do período já pago. Se os preços ou '
              'os recursos do plano mudarem, os termos atuais sempre aparecem '
              'antes de você assinar.',
        ),
        const LegalSection(
          'Nosso provedor de pagamentos: Whop',
          'O SmartBudget é vendido pela DGOTIX. O checkout e a cobrança são '
              'feitos pela Whop (whop.com), que processa o pagamento no próprio '
              'checkout seguro, mostra o preço completo com impostos antes de '
              'você pagar e envia seu recibo. Você pode gerenciar ou cancelar sua'
              ' assinatura no app (Planos → Gerenciar).',
        ),
        LegalSection(
          'Política de reembolso',
          'Você pode pedir o reembolso integral em até 7 dias após qualquer cobrança, por qualquer motivo: fale conosco $_reachPt'
              ' e devolvemos o valor pela Whop (ou pelo PayPal). Após 7 dias, os pagamentos geralmente não são reembolsáveis, salvo quando a lei exigir de outra forma, pois você mantém o acesso até o fim do período pago. Você pode cancelar a qualquer momento para interromper as renovações futuras.',
        ),
        const LegalSection(
          'Códigos promocionais',
          'Cupons e códigos de desconto são opcionais e mudam só o preço de um'
              ' checkout (ou concedem um período de teste). Cada código tem suas '
              'próprias condições (validade, limites de uso, um por cliente) e '
              'pode ser retirado ou expirar. Eles não têm valor em dinheiro e não'
              ' podem ser combinados, salvo indicação.',
        ),
        const LegalSection(
          'Seus dados e backups',
          'Você é responsável pela exatidão dos dados que informa. Para manter'
              ' seus dados seguros entre aparelhos, entre na sua conta para '
              'sincronizá-los ou exporte um backup regularmente em Configurações.',
        ),
        LegalSection(
          'Disponibilidade',
          'Trabalhamos para manter o $_app disponível e confiável. Na medida '
              'permitida pela lei, o app é fornecido “no estado em que se '
              'encontra”, sem garantias de qualquer tipo. Dados de mercado ao '
              'vivo, IA e pagamentos dependem de serviços de terceiros e podem '
              'atrasar ou ficar indisponíveis de vez em quando; essa interrupção '
              'nunca impede você de usar as ferramentas básicas de orçamento, que'
              ' também funcionam offline. Os recursos podem evoluir com o tempo.',
        ),
        const LegalSection(
          'Limitação de responsabilidade',
          'Na medida permitida pela lei, não respondemos por perdas indiretas '
              'ou consequentes, nem por decisões que você tome com base nos '
              'números do app. Nada nestes termos limita direitos que você tem '
              'pela lei do consumidor e que não podem ser renunciados.',
        ),
        const LegalSection(
          'Uso aceitável',
          'Não faça mau uso do serviço, não tente quebrar ou contornar a '
              'segurança ou os limites dos planos, nem use o serviço para fins '
              'ilegais.',
        ),
        LegalSection(
          'Encerrar o uso',
          'Você pode parar de usar o $_app e excluir sua conta a qualquer '
              'momento. Podemos suspender uma conta que viole estes termos ou '
              'coloque em risco o serviço ou outros usuários.',
        ),
        LegalSection(
          'Propriedade intelectual',
          '$_brand, $_app e os seus nomes, logotipos e identidades visuais, bem como os de qualquer futuro produto $_brand, são marcas (™) da $_brand. O software, o código-fonte, a arquitetura técnica, as funcionalidades e algoritmos originais, os designs, interfaces, ícones, gráficos, textos e a documentação pertencem à $_brand ou são usados sob as licenças necessárias. Você não pode copiá-los, republicá-los, distribuí-los, explorá-los comercialmente ou reproduzi-los, nem usar as marcas de forma que sugira afiliação com a $_brand ou endosso dela, sem permissão prévia por escrito, exceto na medida permitida pela lei aplicável. Seus dados pessoais, registros financeiros e conteúdo original continuam sendo seus. Bibliotecas, serviços, fontes e APIs de terceiros estão sujeitos às licenças e direitos dos seus titulares. Usar o app não concede nenhuma licença nem transferência de direitos de propriedade intelectual, salvo indicação expressa. Para denunciar uma suspeita de violação, fale conosco $_reachPt. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Alterações e contato',
          'Podemos atualizar estes termos e mostrar a data da versão mais '
              'recente; continuar usando o app depois de uma atualização '
              'significa aceitar os termos revisados. Para dúvidas, fale conosco '
              '$_reachPt.',
        ),
      ];

  // ---- Privacy (Italian) ----
  static List<LegalSection> get _privacyIt => <LegalSection>[
        LegalSection(
          'Panoramica',
          'Questa informativa spiega, in breve, cosa conserva ${_app} di ${_brand} e quali scelte hai. I tuoi dati finanziari sono tuoi: vengono salvati prima sul tuo dispositivo, e non li vendiamo mai, non mostriamo pubblicità né ti tracciamo. Alcune funzioni facoltative inviano dati specifici solo quando le usi, come descritto sotto.',
        ),
        LegalSection(
          'Cosa raccogliamo',
          'Ciò che inserisci: entrate, spese, budget, obiettivi, debiti, portafogli, categorie e preferenze. Con un account, anche la tua email, il tuo piano e quanto hai usato DGOTIX AI e la scansione degli scontrini, per applicare i limiti del piano. Non conserviamo le tue domande a DGOTIX AI né le immagini degli scontrini; se segnali una risposta, la conserviamo con la tua nota per esaminarla.',
        ),
        LegalSection(
          'Dove sono i tuoi dati',
          'Prima sul tuo dispositivo, così l\'app funziona senza account né connessione. Se accedi, una copia si sincronizza nel nostro cloud sicuro per ritrovare i dati sugli altri dispositivi; è legata al tuo account e solo tu puoi accedervi. Puoi disattivare la sincronizzazione nelle Impostazioni e tenere i dati solo su questo dispositivo.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI è facoltativo. Quando fai una domanda, la domanda e un riepilogo delle tue cifre (totali per mese e categoria, budget, saldi e obiettivi — solo importi e date, mai note, descrizioni o nomi che scegli) passano dal nostro server a un fornitore di IA (Google, OpenAI o Anthropic) per scrivere la risposta. I tuoi dati non servono ad addestrare modelli di IA e non conserviamo la tua domanda. Le risposte sono automatiche: verifica le cifre importanti prima di agire.',
        ),
        LegalSection(
          'Scontrini',
          'Gli scontrini possono essere letti sul tuo dispositivo. La scansione nel cloud invia l\'immagine a un fornitore di IA solo per leggerla; l\'immagine non viene conservata.',
        ),
        LegalSection(
          'Inserimento vocale',
          'L\'inserimento vocale in ${_app} è facoltativo. Con l\'inserimento vocale, il servizio vocale del dispositivo trasforma le tue parole in testo secondo la politica del produttore; riceviamo solo il testo e non conserviamo registrazioni.',
        ),
        LegalSection(
          'Chi riceve i tuoi dati',
          'Solo ciò che serve a una funzione, e solo quando la usi: i nostri fornitori di hosting cloud ed email (account, sincronizzazione, email di accesso); un controllo anti-bot all\'accesso; i fornitori di IA sopra indicati (DGOTIX AI e scansione nel cloud); e Whop o PayPal se acquisti un piano — raccolgono i dati di pagamento secondo le proprie politiche, e non vediamo mai la tua carta. I cambi in tempo reale si ottengono senza alcun dato personale.',
        ),
        LegalSection(
          'Sicurezza',
          'Le connessioni sono cifrate, i dati di ogni account sono separati così che solo il titolare possa leggerli, e puoi bloccare l\'app con un PIN o l\'impronta.',
        ),
        LegalSection(
          'Cosa non facciamo mai',
          'Non vendiamo né affittiamo i tuoi dati, non mostriamo pubblicità e non tracciamo la tua attività finanziaria per analisi.',
        ),
        LegalSection(
          'Per quanto conserviamo i dati',
          'I dati sul dispositivo restano finché non li elimini o disinstalli l\'app. Il tuo account e i dati sincronizzati restano finché l\'account esiste e vengono cancellati quando lo elimini. I fornitori di pagamento conservano i dati di fatturazione richiesti dalla legge.',
        ),
        LegalSection(
          'I tuoi diritti',
          'Puoi vedere, correggere ed esportare i tuoi dati nell\'app in qualsiasi momento, disattivare la sincronizzazione ed eliminare l\'account. Per ogni altra richiesta sui tuoi dati personali (accesso, rettifica, cancellazione od opposizione), contattaci ${_reachIt}; rispondiamo rapidamente.',
        ),
        LegalSection(
          'Eliminare l\'account',
          'Impostazioni → Sicurezza e privacy → Elimina il mio account. Così cancelli l\'account, tutto ciò che è salvato per esso sui nostri server e i dati su quel dispositivo. Annulla prima un eventuale piano a pagamento ed esporta un backup se potresti volere i dati in seguito: l\'eliminazione è definitiva.',
        ),
        LegalSection(
          'Età',
          '${_app} è per persone dai 16 anni in su. Se pensi che un minore abbia creato un account, contattaci ${_reachIt} e lo elimineremo.',
        ),
        LegalSection(
          'Modifiche e contatti',
          'Possiamo aggiornare questa informativa; la data in alto indica l\'ultima versione. Per domande sulla privacy, contattaci ${_reachIt}.',
        ),
      ];

  // ---- Terms (Italian) ----
  static List<LegalSection> get _termsIt => <LegalSection>[
        LegalSection(
          'Accettazione',
          'Usando $_app accetti questi termini. Se non li accetti, non usare '
              'l\'app.',
        ),
        LegalSection(
          'Chi può usarla',
          'Devi avere almeno 16 anni per usare $_app. Se crei un account, '
              'custodisci i dati di accesso; sei responsabile dell\'attività sul '
              'tuo account.',
        ),
        const LegalSection(
          'Cos\'è il servizio',
          'Uno strumento personale di budget e pianificazione per seguire '
              'entrate, spese, budget, obiettivi e relative analisi, con aiuto '
              'facoltativo dell\'IA, scansione degli scontrini, sincronizzazione '
              'tra dispositivi e piani a pagamento.',
        ),
        const LegalSection(
          'Strumenti di pianificazione, non consulenza professionale',
          'Budget, proiezioni, il calcolo della Zakat e le risposte di DGOTIX '
              'AI sono strumenti di pianificazione per aiutarti a decidere. Non '
              'sono consulenza professionale finanziaria, fiscale o religiosa. '
              'Per gli obblighi religiosi come la Zakat, verifica con un sapiente'
              ' qualificato; per le decisioni finanziarie importanti, rivolgiti a'
              ' un consulente qualificato.',
        ),
        const LegalSection(
          'Funzioni di IA',
          'DGOTIX AI e la scansione cloud degli scontrini producono risultati '
              'automatici per farti risparmiare tempo; verifica le cifre '
              'importanti prima di agire. Queste funzioni sono incluse entro '
              'limiti di uso corretto che dipendono dal tuo piano e possono essere'
              ' adeguati per mantenere il servizio veloce e affidabile per tutti.',
        ),
        const LegalSection(
          'Abbonamenti, fatturazione e rinnovi',
          'L\'app di base è gratuita. I piani a pagamento (Pro) sbloccano '
              'limiti più alti e funzioni extra ai prezzi indicati nell\'app. Un'
              ' piano a pagamento si rinnova automaticamente a ogni periodo di '
              'fatturazione (mensile o annuale) finché non lo annulli. I '
              'pagamenti sono gestiti da Whop, il nostro fornitore di pagamenti '
              '(o da PayPal se lo scegli); eventuali imposte applicabili possono '
              'essere aggiunte e sono sempre mostrate al checkout prima di '
              'pagare. Puoi annullare in qualsiasi momento e mantenere l\'accesso'
              ' fino alla fine del periodo già pagato. Se prezzi o funzioni del '
              'piano cambiano, i termini aggiornati sono sempre mostrati prima '
              'dell\'abbonamento.',
        ),
        const LegalSection(
          'Il nostro fornitore di pagamenti: Whop',
          'SmartBudget è venduto da DGOTIX. Checkout e fatturazione sono '
              'gestiti da Whop (whop.com), che elabora il pagamento sul proprio '
              'checkout sicuro, mostra il prezzo completo di imposte prima del '
              'pagamento e invia la ricevuta. Puoi gestire o annullare '
              'l\'abbonamento dall\'app (Piani → Gestisci).',
        ),
        LegalSection(
          'Politica di rimborso',
          'Puoi chiedere il rimborso completo entro 7 giorni da qualsiasi addebito, per qualsiasi motivo: scrivici $_reachIt'
              ' e lo rimborsiamo tramite Whop (o PayPal). Dopo 7 giorni i pagamenti non sono in genere rimborsabili, salvo che la legge disponga diversamente, perché mantieni l\'accesso fino alla fine del periodo pagato. Puoi annullare in qualsiasi momento per interrompere i rinnovi futuri.',
        ),
        const LegalSection(
          'Codici promozionali',
          'Coupon e codici sconto sono facoltativi e cambiano solo il prezzo di'
              ' un checkout (o danno un periodo di prova). Ogni codice ha le sue '
              'condizioni (validità, limiti di utilizzo, uno per cliente) e può '
              'essere ritirato o scadere. Non hanno valore in denaro e non sono '
              'cumulabili, salvo diversa indicazione.',
        ),
        const LegalSection(
          'I tuoi dati e i backup',
          'Sei responsabile dell\'esattezza dei dati che inserisci. Per '
              'mantenere i tuoi dati al sicuro tra dispositivi, accedi per '
              'sincronizzarli o esporta regolarmente un backup dalle '
              'Impostazioni.',
        ),
        LegalSection(
          'Disponibilità',
          'Lavoriamo per mantenere $_app disponibile e affidabile. Nei limiti '
              'consentiti dalla legge, l\'app è fornita “così com\'è”, senza '
              'garanzie di alcun tipo. Dati di mercato in tempo reale, IA e '
              'pagamenti dipendono da servizi di terzi e possono a volte essere '
              'in ritardo o non disponibili; un\'interruzione del genere non ti '
              'impedisce mai di usare gli strumenti di budget di base, che '
              'funzionano anche offline. Le funzioni possono evolvere nel tempo.',
        ),
        const LegalSection(
          'Limitazione di responsabilità',
          'Nei limiti consentiti dalla legge, non rispondiamo di perdite '
              'indirette o consequenziali, né delle decisioni che prendi in base '
              'alle cifre dell\'app. Nulla in questi termini limita i diritti che'
              ' ti spettano per legge come consumatore e a cui non si può '
              'rinunciare.',
        ),
        const LegalSection(
          'Uso consentito',
          'Non abusare del servizio, non tentare di violarne o aggirarne la '
              'sicurezza o i limiti dei piani e non usarlo per scopi illeciti.',
        ),
        LegalSection(
          'Fine dell\'utilizzo',
          'Puoi smettere di usare $_app ed eliminare il tuo account in '
              'qualsiasi momento. Possiamo sospendere un account che viola questi'
              ' termini o mette a rischio il servizio o altri utenti.',
        ),
        LegalSection(
          'Proprietà intellettuale',
          '$_brand, $_app e i relativi nomi, loghi e identità visive, così come quelli di qualsiasi futuro prodotto $_brand, sono marchi (™) di $_brand. Il software, il codice sorgente, l\'architettura tecnica, le funzionalità e gli algoritmi originali, i design, le interfacce, le icone, la grafica, i testi e la documentazione appartengono a $_brand o sono utilizzati con le licenze necessarie. Non è consentito copiarli, ripubblicarli, distribuirli, sfruttarli commercialmente o riprodurli, né usare i marchi in modo da suggerire un\'affiliazione con $_brand o un suo avallo, senza previa autorizzazione scritta, salvo quanto consentito dalla legge applicabile. I tuoi dati personali, i registri finanziari e i contenuti originali restano tuoi. Librerie, servizi, font e API di terzi restano soggetti alle licenze e ai diritti dei rispettivi titolari. L\'uso dell\'app non concede alcuna licenza né trasferimento di diritti di proprietà intellettuale, salvo quanto espressamente indicato. Per segnalare una presunta violazione, contattaci $_reachIt. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Modifiche e contatti',
          'Possiamo aggiornare questi termini e mostrare la data dell\'ultima '
              'versione; continuare a usare l\'app dopo un aggiornamento significa'
              ' accettare i termini rivisti. Per domande, contattaci $_reachIt.',
        ),
      ];

  // ---- Privacy (Dutch) ----
  static List<LegalSection> get _privacyNl => <LegalSection>[
        LegalSection(
          'Overzicht',
          'Dit beleid legt kort uit wat ${_app} van ${_brand} bewaart en welke keuzes je hebt. Je financiële gegevens zijn van jou: ze worden eerst op je apparaat opgeslagen, en we verkopen ze nooit, tonen geen advertenties en volgen je niet. Enkele optionele functies sturen bepaalde gegevens alleen als je ze gebruikt, zoals hieronder beschreven.',
        ),
        LegalSection(
          'Wat we verzamelen',
          'Wat je invoert: inkomsten, uitgaven, budgetten, doelen, schulden, portemonnees, categorieën en voorkeuren. Met een account ook je e-mailadres, je abonnement en hoeveel je DGOTIX AI en het scannen van bonnen hebt gebruikt, zodat de limieten van je abonnement gelden. We bewaren je vragen aan DGOTIX AI en je bonfoto\'s niet; meld je een antwoord, dan bewaren we het met je notitie om het te bekijken.',
        ),
        LegalSection(
          'Waar je gegevens staan',
          'Eerst op je apparaat, zodat de app werkt zonder account of verbinding. Als je inlogt, wordt een kopie gesynchroniseerd in onze beveiligde cloud zodat je je gegevens op je andere apparaten vindt; die hoort bij je account en alleen jij hebt toegang. Je kunt synchronisatie uitzetten in Instellingen en je gegevens alleen op dit apparaat houden.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI is optioneel. Als je een vraag stelt, gaan de vraag en een samenvatting van je cijfers (totalen per maand en categorie, budgetten, saldi en doelen — alleen bedragen en datums, nooit je notities, omschrijvingen of zelfgekozen namen) via onze server naar een AI-aanbieder (Google, OpenAI of Anthropic) om het antwoord te schrijven. Je gegevens worden niet gebruikt om AI-modellen te trainen en we bewaren je vraag niet. Antwoorden zijn automatisch: controleer belangrijke cijfers voor je handelt.',
        ),
        LegalSection(
          'Bonnen',
          'Bonnen kunnen op je apparaat worden gelezen. Scannen in de cloud stuurt de bonfoto naar een AI-aanbieder alleen om die te lezen; de foto wordt niet bewaard.',
        ),
        LegalSection(
          'Spraakinvoer',
          'Spraakinvoer in ${_app} is optioneel. Bij spraakinvoer zet de spraakdienst van je apparaat je woorden om in tekst volgens het beleid van de maker; wij krijgen alleen de tekst en bewaren geen opname.',
        ),
        LegalSection(
          'Wie je gegevens ontvangt',
          'Alleen wat een functie nodig heeft, en alleen als je die gebruikt: onze cloudhosting- en e-mailaanbieders (accounts, synchronisatie en inlogmails); een botcontrole bij het inloggen; de AI-aanbieders hierboven (DGOTIX AI en scannen in de cloud); en Whop of PayPal als je een abonnement koopt — zij verzamelen je betaalgegevens volgens hun eigen beleid, en wij zien je kaart nooit. Actuele koersen worden opgehaald zonder persoonsgegevens.',
        ),
        LegalSection(
          'Beveiliging',
          'Verbindingen zijn versleuteld, de gegevens van elk account zijn gescheiden zodat alleen de eigenaar ze kan lezen, en je kunt de app vergrendelen met een pincode of vingerafdruk.',
        ),
        LegalSection(
          'Wat we nooit doen',
          'We verkopen of verhuren je gegevens niet, tonen geen advertenties en volgen je financiële activiteit niet voor analyse.',
        ),
        LegalSection(
          'Hoe lang we gegevens bewaren',
          'Gegevens op je apparaat blijven tot je ze verwijdert of de app verwijdert. Je account en gesynchroniseerde gegevens blijven zolang het account bestaat en worden gewist als je het verwijdert. Betaalaanbieders bewaren de wettelijk verplichte factuurgegevens.',
        ),
        LegalSection(
          'Je rechten',
          'Je kunt je gegevens altijd in de app bekijken, corrigeren en exporteren, synchronisatie uitzetten en je account verwijderen. Voor elk ander verzoek over je persoonsgegevens (inzage, correctie, verwijdering of bezwaar) neem je contact met ons op ${_reachNl}; we antwoorden snel.',
        ),
        LegalSection(
          'Je account verwijderen',
          'Instellingen → Beveiliging en privacy → Mijn account verwijderen. Dit wist je account, alles wat ervoor op onze servers staat en de gegevens op dat apparaat. Zeg eerst een betaald abonnement op en exporteer een back-up als je je gegevens later wilt: verwijderen is definitief.',
        ),
        LegalSection(
          'Leeftijd',
          '${_app} is voor mensen van 16 jaar en ouder. Denk je dat een kind een account heeft aangemaakt, neem dan contact op ${_reachNl} en we verwijderen het.',
        ),
        LegalSection(
          'Wijzigingen en contact',
          'We kunnen dit beleid bijwerken; de datum hierboven toont de nieuwste versie. Voor privacyvragen neem je contact met ons op ${_reachNl}.',
        ),
      ];

  // ---- Terms (Dutch) ----
  static List<LegalSection> get _termsNl => <LegalSection>[
        LegalSection(
          'Aanvaarding',
          'Door $_app te gebruiken ga je akkoord met deze voorwaarden. Als je '
              'niet akkoord gaat, gebruik de app dan niet.',
        ),
        LegalSection(
          'Wie het mag gebruiken',
          'Je moet minstens 16 jaar oud zijn om $_app te gebruiken. Als je een '
              'account aanmaakt, houd je inloggegevens veilig; je bent '
              'verantwoordelijk voor wat er met je account gebeurt.',
        ),
        const LegalSection(
          'Wat de dienst is',
          'Een persoonlijk hulpmiddel voor budget en planning om inkomsten, '
              'uitgaven, budgetten, doelen en bijbehorende inzichten bij te houden,'
              ' met optionele AI-hulp, bonnen scannen, synchronisatie tussen '
              'apparaten en betaalde abonnementen.',
        ),
        const LegalSection(
          'Planningshulpmiddelen, geen professioneel advies',
          'Budgetten, prognoses, de zakat-berekening en de antwoorden van '
              'DGOTIX AI zijn planningshulpmiddelen die je helpen beslissen. Ze '
              'zijn geen professioneel financieel, fiscaal of religieus advies. '
              'Laat religieuze verplichtingen zoals zakat bevestigen door een '
              'bevoegde geleerde; raadpleeg voor grote financiële beslissingen '
              'een bevoegde adviseur.',
        ),
        const LegalSection(
          'AI-functies',
          'DGOTIX AI en het scannen van bonnen in de cloud geven automatische '
              'resultaten om je tijd te besparen; controleer belangrijke cijfers '
              'voordat je ernaar handelt. Deze functies zijn inbegrepen binnen '
              'redelijke gebruiksgrenzen die van je abonnement afhangen, en '
              'kunnen worden aangepast om de dienst snel en betrouwbaar te houden '
              'voor iedereen.',
        ),
        const LegalSection(
          'Abonnementen, facturering en verlenging',
          'De basisapp is gratis. Betaalde abonnementen (Pro) ontgrendelen '
              'hogere limieten en extra functies tegen de prijzen die in de app '
              'staan. Een betaald abonnement wordt elke factuurperiode (maandelijks'
              ' of jaarlijks) automatisch verlengd tot je opzegt. Betalingen '
              'worden verwerkt door Whop, onze betaalpartner (of door PayPal als '
              'je dat kiest); eventuele belastingen kunnen worden toegevoegd en '
              'worden altijd bij het afrekenen getoond voordat je betaalt. Je kunt'
              ' op elk moment opzeggen en houdt toegang tot het einde van de '
              'periode die je al betaald hebt. Als prijzen of functies '
              'veranderen, worden de actuele voorwaarden altijd getoond voordat '
              'je je abonneert.',
        ),
        const LegalSection(
          'Onze betaalpartner: Whop',
          'SmartBudget wordt verkocht door DGOTIX. Afrekenen en facturering '
              'worden verzorgd door Whop (whop.com), dat de betaling via de eigen '
              'beveiligde checkout verwerkt, vóór het betalen de volledige prijs '
              'inclusief belastingen toont en je de kwitantie stuurt. Je kunt je '
              'abonnement in de app beheren of opzeggen (Abonnementen → '
              'Beheren).',
        ),
        LegalSection(
          'Terugbetalingsbeleid',
          'Je kunt binnen 7 dagen na elke afschrijving om welke reden dan ook om volledige terugbetaling vragen: neem contact met ons op $_reachNl'
              ' en wij betalen het terug via Whop (of PayPal). Na 7 dagen zijn betalingen in het algemeen niet terugbetaalbaar, tenzij de wet anders bepaalt, omdat je toegang houdt tot het einde van de betaalde periode. Je kunt op elk moment opzeggen om toekomstige verlengingen te stoppen.',
        ),
        const LegalSection(
          'Kortingscodes',
          'Kortingscodes zijn optioneel en veranderen alleen de prijs bij het '
              'afrekenen (of geven een proefperiode). Elke code heeft eigen '
              'voorwaarden (geldigheid, gebruikslimieten, één per klant) en kan '
              'worden ingetrokken of verlopen. Ze hebben geen geldwaarde en zijn '
              'niet te combineren, tenzij anders vermeld.',
        ),
        const LegalSection(
          'Je gegevens en back-ups',
          'Je bent verantwoordelijk voor de juistheid van de gegevens die je '
              'invult. Om je gegevens veilig te houden tussen apparaten, log je in'
              ' om ze te synchroniseren, of exporteer je regelmatig een back-up '
              'via Instellingen.',
        ),
        LegalSection(
          'Beschikbaarheid',
          'We werken eraan om $_app beschikbaar en betrouwbaar te houden. Voor '
              'zover de wet dat toestaat, wordt de app geleverd “zoals hij is”, '
              'zonder garanties van welke aard ook. Actuele marktgegevens, AI en '
              'betalingen hangen af van diensten van derden en kunnen soms '
              'vertraagd of niet beschikbaar zijn; zo\'n onderbreking houdt je '
              'nooit tegen bij het gebruik van de basisbudgettools, die ook '
              'offline werken. Functies kunnen in de loop van de tijd '
              'veranderen.',
        ),
        const LegalSection(
          'Beperking van aansprakelijkheid',
          'Voor zover de wet dat toestaat, zijn we niet aansprakelijk voor '
              'indirecte schade of gevolgschade, of voor beslissingen die je '
              'neemt op basis van de cijfers in de app. Niets in deze voorwaarden'
              ' beperkt rechten die je als consument hebt en waarvan niet kan '
              'worden afgeweken.',
        ),
        const LegalSection(
          'Toegestaan gebruik',
          'Misbruik de dienst niet, probeer de beveiliging of '
              'abonnementslimieten niet te breken of te omzeilen, en gebruik hem '
              'niet voor onwettige doeleinden.',
        ),
        LegalSection(
          'Stoppen met gebruik',
          'Je kunt op elk moment stoppen met $_app en je account verwijderen. '
              'We kunnen een account schorsen dat deze voorwaarden schendt of de '
              'dienst of andere gebruikers in gevaar brengt.',
        ),
        LegalSection(
          'Intellectueel eigendom',
          '$_brand, $_app en hun namen, logo\'s en visuele identiteiten, evenals die van elk toekomstig $_brand-product, zijn handelsmerken (™) van $_brand. De software, broncode, technische architectuur, originele functies en algoritmen, ontwerpen, interfaces, pictogrammen, afbeeldingen, teksten en documentatie zijn eigendom van $_brand of worden gebruikt onder de nodige licenties. U mag ze niet kopiëren, opnieuw publiceren, verspreiden, commercieel exploiteren of reproduceren, noch de handelsmerken gebruiken op een manier die een band met of goedkeuring door $_brand suggereert, zonder voorafgaande schriftelijke toestemming, behalve voor zover het toepasselijke recht dat toestaat. Uw persoonsgegevens, financiële gegevens en originele inhoud blijven van u. Bibliotheken, diensten, lettertypen en API\'s van derden blijven onderworpen aan de licenties en rechten van hun eigenaars. Het gebruik van de app verleent geen licentie op en geen overdracht van intellectuele-eigendomsrechten, tenzij uitdrukkelijk vermeld. Om een vermoedelijke inbreuk te melden, neem contact met ons op $_reachNl. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Wijzigingen en contact',
          'We kunnen deze voorwaarden bijwerken en de datum van de nieuwste '
              'versie tonen; als je de app na een update blijft gebruiken, ga je '
              'akkoord met de herziene voorwaarden. Neem voor vragen contact op '
              '$_reachNl.',
        ),
      ];

  // ---- Privacy (Bosnian) ----
  static List<LegalSection> get _privacyBs => <LegalSection>[
        LegalSection(
          'Pregled',
          'Ova politika ukratko objašnjava šta ${_app} kompanije ${_brand} čuva i koje izbore imaš. Tvoji finansijski podaci su tvoji: prvo se čuvaju na tvom uređaju, i nikad ih ne prodajemo, ne prikazujemo reklame niti te pratimo. Neke opcionalne funkcije šalju određene podatke samo kad ih koristiš, kako je opisano ispod.',
        ),
        LegalSection(
          'Šta prikupljamo',
          'Ono što uneseš: prihode, troškove, budžete, ciljeve, dugove, novčanike, kategorije i postavke. Uz račun, i tvoj e-mail, paket i koliko si koristio DGOTIX AI i skeniranje računa, da bi važila ograničenja paketa. Ne čuvamo tvoja pitanja DGOTIX AI-ju ni slike računa; ako prijaviš odgovor, čuvamo ga s tvojom bilješkom radi provjere.',
        ),
        LegalSection(
          'Gdje su tvoji podaci',
          'Prvo na tvom uređaju, pa aplikacija radi bez računa i veze. Ako se prijaviš, kopija se sinhronizuje u naš sigurni oblak da bi podatke imao na drugim uređajima; vezana je za tvoj račun i samo ti joj pristupaš. Sinhronizaciju možeš isključiti u Postavkama i držati podatke samo na ovom uređaju.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI je opcionalan. Kad postaviš pitanje, pitanje i sažetak tvojih brojki (zbirovi po mjesecu i kategoriji, budžeti, stanja i ciljevi — samo iznosi i datumi, nikad tvoje bilješke, opisi ili nazivi koje daješ) šalju se preko našeg servera AI pružaocu (Google, OpenAI ili Anthropic) da napiše odgovor. Tvoji podaci se ne koriste za treniranje AI modela i ne čuvamo tvoje pitanje. Odgovori su automatski: provjeri važne brojke prije nego što djeluješ.',
        ),
        LegalSection(
          'Računi',
          'Računi se mogu pročitati na tvom uređaju. Skeniranje u oblaku šalje sliku računa AI pružaocu samo radi čitanja; slika se ne čuva.',
        ),
        LegalSection(
          'Glasovni unos',
          'Glasovni unos u ${_app} je opcionalan. Kod glasovnog unosa, govorna usluga uređaja pretvara riječi u tekst prema pravilima proizvođača; mi primamo samo tekst i ne čuvamo snimak.',
        ),
        LegalSection(
          'Ko prima tvoje podatke',
          'Samo ono što funkciji treba, i samo kad je koristiš: naši pružaoci cloud hostinga i e-maila (računi, sinhronizacija i e-mailovi za prijavu); provjera protiv botova pri prijavi; gore navedeni AI pružaoci (DGOTIX AI i skeniranje u oblaku); i Whop ili PayPal ako kupiš paket — oni prikupljaju podatke o plaćanju po svojim pravilima, a mi nikad ne vidimo tvoju karticu. Kursevi uživo se preuzimaju bez ikakvih tvojih ličnih podataka.',
        ),
        LegalSection(
          'Sigurnost',
          'Veze su šifrovane, podaci svakog računa su odvojeni pa ih može čitati samo vlasnik, a aplikaciju možeš zaključati PIN-om ili otiskom prsta.',
        ),
        LegalSection(
          'Šta nikad ne radimo',
          'Ne prodajemo niti iznajmljujemo tvoje podatke, ne prikazujemo reklame i ne pratimo tvoju finansijsku aktivnost radi analitike.',
        ),
        LegalSection(
          'Koliko čuvamo podatke',
          'Podaci na uređaju ostaju dok ih ne obrišeš ili ne ukloniš aplikaciju. Račun i sinhronizovani podaci čuvaju se dok račun postoji i brišu se kad ga izbrišeš. Pružaoci plaćanja čuvaju zakonski obavezne zapise o naplati.',
        ),
        LegalSection(
          'Tvoja prava',
          'U aplikaciji u svakom trenutku možeš vidjeti, ispraviti i izvesti podatke, isključiti sinhronizaciju i izbrisati račun. Za svaki drugi zahtjev o ličnim podacima (pristup, ispravka, brisanje ili prigovor) javi nam se ${_reachBs}; odgovaramo brzo.',
        ),
        LegalSection(
          'Brisanje računa',
          'Postavke → Sigurnost i privatnost → Obriši moj račun. Time se briše tvoj račun, sve što je za njega sačuvano na našim serverima i podaci na tom uređaju. Prvo otkaži plaćeni paket i izvezi sigurnosnu kopiju ako bi ti podaci kasnije mogli trebati: brisanje je nepovratno.',
        ),
        LegalSection(
          'Dob',
          '${_app} je za osobe od 16 i više godina. Ako misliš da je dijete napravilo račun, javi nam se ${_reachBs} i izbrisaćemo ga.',
        ),
        LegalSection(
          'Izmjene i kontakt',
          'Ovu politiku možemo ažurirati; datum iznad pokazuje najnoviju verziju. Za pitanja o privatnosti javi nam se ${_reachBs}.',
        ),
      ];

  // ---- Terms (Bosnian) ----
  static List<LegalSection> get _termsBs => <LegalSection>[
        LegalSection(
          'Prihvatanje',
          'Korištenjem aplikacije $_app prihvataš ove uslove. Ako se ne slažeš,'
              ' nemoj koristiti aplikaciju.',
        ),
        LegalSection(
          'Ko je može koristiti',
          'Moraš imati najmanje 16 godina da koristiš $_app. Ako napraviš '
              'račun, čuvaj podatke za prijavu; odgovoran si za aktivnosti na '
              'svom računu.',
        ),
        const LegalSection(
          'Šta je usluga',
          'Lični alat za budžet i planiranje za praćenje prihoda, troškova, '
              'budžeta, ciljeva i povezanih uvida, uz opcionalnu pomoć AI-a, '
              'skeniranje računa, sinhronizaciju između uređaja i plaćene pakete.',
        ),
        const LegalSection(
          'Alati za planiranje, ne stručni savjet',
          'Budžeti, projekcije, izračun zekata i odgovori DGOTIX AI su alati za'
              ' planiranje koji ti pomažu da odlučiš. Nisu stručni finansijski, '
              'poreski niti vjerski savjet. Za vjerske obaveze poput zekata '
              'provjeri s kvalifikovanim alimom; za velike finansijske odluke '
              'obrati se kvalifikovanom savjetniku.',
        ),
        const LegalSection(
          'AI funkcije',
          'DGOTIX AI i skeniranje računa u oblaku daju automatske rezultate da '
              'ti uštede vrijeme; provjeri važne brojke prije nego što djeluješ. '
              'Ove funkcije su uključene u granicama razumnog korištenja koje '
              'zavise od tvog paketa i mogu se prilagoditi da usluga ostane brza '
              'i pouzdana za sve.',
        ),
        const LegalSection(
          'Pretplate, naplata i obnove',
          'Osnovna aplikacija je besplatna. Plaćeni paketi (Pro) otključavaju '
              'veća ograničenja i dodatne funkcije po cijenama prikazanim u '
              'aplikaciji. Plaćeni paket se automatski obnavlja svakog perioda '
              'naplate (mjesečno ili godišnje) dok ga ne otkažeš. Plaćanja '
              'obrađuje Whop, naš pružalac plaćanja (ili PayPal ako ga '
              'izabereš); mogući porezi se mogu dodati i uvijek se prikazuju pri '
              'naplati prije plaćanja. Možeš otkazati bilo kada i zadržati '
              'pristup do kraja već plaćenog perioda. Ako se cijene ili funkcije '
              'paketa promijene, aktuelni uslovi se uvijek prikazuju prije '
              'pretplate.',
        ),
        const LegalSection(
          'Naš pružalac plaćanja: Whop',
          'SmartBudget prodaje DGOTIX. Naplatu i fakturisanje obavlja Whop '
              '(whop.com), koji obrađuje plaćanje na svojoj sigurnoj naplati, '
              'prije plaćanja prikazuje punu cijenu s porezima i šalje ti '
              'potvrdu. Pretplatom možeš upravljati ili je otkazati u aplikaciji '
              '(Paketi → Upravljaj).',
        ),
        LegalSection(
          'Politika povrata novca',
          'Možete zatražiti potpuni povrat novca u roku od 7 dana od bilo koje naplate, iz bilo kojeg razloga: obratite nam se $_reachBs'
              ' i vratit ćemo novac putem Whopa (ili PayPala). Nakon 7 dana uplate se općenito ne vraćaju, osim kad zakon nalaže drugačije, jer pristup zadržavate do kraja plaćenog razdoblja. Možete otkazati u bilo kojem trenutku kako biste zaustavili buduće obnove.',
        ),
        const LegalSection(
          'Promotivni kodovi',
          'Kuponi i kodovi za popust su opcionalni i mijenjaju samo cijenu '
              'pri naplati (ili daju probni period). Svaki kod ima vlastite '
              'uslove (rok važenja, ograničenja korištenja, jedan po kupcu) i '
              'može biti povučen ili isteći. Nemaju novčanu vrijednost i ne mogu '
              'se kombinovati, osim ako je navedeno.',
        ),
        const LegalSection(
          'Tvoji podaci i backup',
          'Odgovoran si za tačnost podataka koje uneseš. Da tvoji podaci budu '
              'sigurni na svim uređajima, prijavi se da ih sinhronizuješ ili '
              'redovno izvozi backup iz Postavki.',
        ),
        LegalSection(
          'Dostupnost',
          'Radimo na tome da $_app bude dostupan i pouzdan. U mjeri koju '
              'zakon dozvoljava, aplikacija se pruža „kakva jeste“, bez ikakvih '
              'garancija. Tržišni podaci uživo, AI i plaćanja zavise od usluga '
              'trećih strana i ponekad mogu kasniti ili biti nedostupni; takav '
              'prekid te nikad ne sprečava da koristiš osnovne alate za budžet, '
              'koji rade i bez interneta. Funkcije se vremenom mogu mijenjati.',
        ),
        const LegalSection(
          'Ograničenje odgovornosti',
          'U mjeri koju zakon dozvoljava, ne odgovaramo za indirektne ili '
              'posljedične gubitke, niti za odluke koje doneseš na osnovu brojki '
              'u aplikaciji. Ništa u ovim uslovima ne ograničava prava koja imaš '
              'kao potrošač i kojih se ne možeš odreći.',
        ),
        const LegalSection(
          'Dozvoljeno korištenje',
          'Ne zloupotrebljavaj uslugu, ne pokušavaj probiti ili zaobići njenu '
              'sigurnost ili ograničenja paketa i ne koristi je u nezakonite '
              'svrhe.',
        ),
        LegalSection(
          'Prestanak korištenja',
          'Možeš prestati koristiti $_app i obrisati račun bilo kada. Možemo '
              'suspendovati račun koji krši ove uslove ili ugrožava uslugu ili '
              'druge korisnike.',
        ),
        LegalSection(
          'Intelektualno vlasništvo',
          '$_brand, $_app i njihovi nazivi, logotipi i vizuelni identiteti, kao i oni svakog budućeg $_brand proizvoda, žigovi su (™) kompanije $_brand. Softver, izvorni kod, tehnička arhitektura, originalne funkcije i algoritmi, dizajn, interfejsi, ikone, grafika, tekstovi i dokumentacija vlasništvo su kompanije $_brand ili se koriste uz potrebne licence. Bez prethodne pisane dozvole ne smijete ih kopirati, ponovo objavljivati, distribuirati, komercijalno iskorištavati niti reproducirati, niti koristiti žigove na način koji upućuje na povezanost sa $_brand ili njenu podršku, osim u mjeri u kojoj to dozvoljava važeći zakon. Vaši lični podaci, finansijska evidencija i originalni sadržaj ostaju vaši. Biblioteke, usluge, fontovi i API-ji trećih strana podliježu licencama i pravima njihovih vlasnika. Korištenje aplikacije ne daje nikakvu licencu niti prijenos prava intelektualnog vlasništva, osim ako je izričito navedeno. Da prijavite sumnju na povredu, kontaktirajte nas $_reachBs. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Izmjene i kontakt',
          'Ove uslove možemo ažurirati i prikazati datum najnovije verzije; '
              'nastavak korištenja nakon ažuriranja znači da prihvataš izmijenjene'
              ' uslove. Za pitanja kontaktiraj nas $_reachBs.',
        ),
      ];

  // ---- Privacy (Albanian) ----
  static List<LegalSection> get _privacySq => <LegalSection>[
        LegalSection(
          'Përmbledhje',
          'Kjo politikë shpjegon shkurt çfarë ruan ${_app} e ${_brand} dhe cilat zgjedhje ke. Të dhënat e tua financiare janë të tuat: ruhen fillimisht në pajisjen tënde, dhe ne nuk i shesim kurrë, nuk shfaqim reklama dhe nuk të gjurmojmë. Disa veçori opsionale dërgojnë të dhëna të caktuara vetëm kur i përdor, siç përshkruhet më poshtë.',
        ),
        LegalSection(
          'Çfarë mbledhim',
          'Atë që fut ti: të ardhura, shpenzime, buxhete, qëllime, borxhe, portofola, kategori dhe preferencat. Me llogari, edhe emailin, planin dhe sa ke përdorur DGOTIX AI dhe skanimin e faturave, që të zbatohen kufijtë e planit. Nuk ruajmë pyetjet e tua për DGOTIX AI as imazhet e faturave; nëse raporton një përgjigje, e ruajmë me shënimin tënd për ta shqyrtuar.',
        ),
        LegalSection(
          'Ku janë të dhënat e tua',
          'Fillimisht në pajisjen tënde, ndaj aplikacioni punon pa llogari dhe pa lidhje. Nëse hyn, një kopje sinkronizohet në renë tonë të sigurt që t\'i gjesh të dhënat në pajisjet e tjera; është e lidhur me llogarinë tënde dhe vetëm ti ke qasje. Sinkronizimin mund ta fikësh te Cilësimet dhe t\'i mbash të dhënat vetëm në këtë pajisje.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI është opsional. Kur bën një pyetje, pyetja dhe një përmbledhje e shifrave të tua (totale sipas muajit dhe kategorisë, buxhete, bilance dhe qëllime — vetëm shuma dhe data, kurrë shënimet, përshkrimet ose emrat që zgjedh) dërgohen përmes serverit tonë te një ofrues AI (Google, OpenAI ose Anthropic) për të shkruar përgjigjen. Të dhënat e tua nuk përdoren për të trajnuar modele AI dhe nuk e ruajmë pyetjen. Përgjigjet janë automatike: kontrollo shifrat e rëndësishme para se të veprosh.',
        ),
        LegalSection(
          'Faturat',
          'Faturat mund të lexohen në pajisjen tënde. Skanimi në re dërgon imazhin e faturës te një ofrues AI vetëm për ta lexuar; imazhi nuk ruhet.',
        ),
        LegalSection(
          'Hyrja me zë',
          'Hyrja me zë në ${_app} është opsionale. Me hyrjen me zë, shërbimi i të folurit i pajisjes i kthen fjalët në tekst sipas politikës së prodhuesit; ne marrim vetëm tekstin dhe nuk ruajmë regjistrim.',
        ),
        LegalSection(
          'Kush i merr të dhënat e tua',
          'Vetëm atë që i duhet një veçorie, dhe vetëm kur e përdor: ofruesit tanë të strehimit në re dhe të emailit (llogari, sinkronizim dhe emaile hyrjeje); një kontroll kundër robotëve gjatë hyrjes; ofruesit AI më sipër (DGOTIX AI dhe skanimi në re); dhe Whop ose PayPal nëse blen një plan — ata mbledhin të dhënat e pagesës sipas politikave të tyre, dhe ne nuk e shohim kurrë kartën tënde. Kurset e drejtpërdrejta merren pa asnjë të dhënë personale.',
        ),
        LegalSection(
          'Siguria',
          'Lidhjet janë të koduara, të dhënat e çdo llogarie mbahen të ndara që t\'i lexojë vetëm pronari, dhe aplikacionin mund ta kyçësh me PIN ose gjurmë gishti.',
        ),
        LegalSection(
          'Çfarë nuk bëjmë kurrë',
          'Nuk i shesim apo japim me qira të dhënat e tua, nuk shfaqim reklama dhe nuk ndjekim aktivitetin tënd financiar për analiza.',
        ),
        LegalSection(
          'Sa kohë i ruajmë të dhënat',
          'Të dhënat në pajisje mbeten derisa t\'i fshish ose të heqësh aplikacionin. Llogaria dhe të dhënat e sinkronizuara ruhen sa ekziston llogaria dhe fshihen kur e fshin. Ofruesit e pagesave ruajnë regjistrat e faturimit që kërkon ligji.',
        ),
        LegalSection(
          'Të drejtat e tua',
          'Në aplikacion mund t\'i shohësh, korrigjosh dhe eksportosh të dhënat në çdo kohë, të fikësh sinkronizimin dhe të fshish llogarinë. Për çdo kërkesë tjetër për të dhënat personale (qasje, korrigjim, fshirje ose kundërshtim), na kontakto ${_reachSq}; përgjigjemi shpejt.',
        ),
        LegalSection(
          'Fshirja e llogarisë',
          'Cilësimet → Siguria dhe privatësia → Fshi llogarinë time. Kjo fshin llogarinë, gjithçka të ruajtur për të në serverët tanë dhe të dhënat në atë pajisje. Anulo fillimisht planin me pagesë dhe eksporto një kopje rezervë nëse mund të të duhen të dhënat më vonë: fshirja nuk kthehet.',
        ),
        LegalSection(
          'Mosha',
          '${_app} është për persona 16 vjeç e lart. Nëse mendon se një fëmijë ka krijuar llogari, na kontakto ${_reachSq} dhe do ta fshijmë.',
        ),
        LegalSection(
          'Ndryshimet dhe kontakti',
          'Mund ta përditësojmë këtë politikë; data më sipër tregon versionin e fundit. Për pyetje mbi privatësinë, na kontakto ${_reachSq}.',
        ),
      ];

  // ---- Terms (Albanian) ----
  static List<LegalSection> get _termsSq => <LegalSection>[
        LegalSection(
          'Pranimi',
          'Duke përdorur $_app, pranon këto kushte. Nëse nuk pajtohesh, mos e '
              'përdor aplikacionin.',
        ),
        LegalSection(
          'Kush mund ta përdorë',
          'Duhet të jesh të paktën 16 vjeç për të përdorur $_app. Nëse krijon '
              'llogari, mbaji të sigurta të dhënat e hyrjes; je përgjegjës për '
              'aktivitetin në llogarinë tënde.',
        ),
        const LegalSection(
          'Çfarë është shërbimi',
          'Një mjet personal buxheti dhe planifikimi për të ndjekur të ardhurat,'
              ' shpenzimet, buxhetet, qëllimet dhe vështrimet përkatëse, me '
              'ndihmë opsionale nga AI, skanim faturash, sinkronizim mes '
              'pajisjeve dhe paketa me pagesë.',
        ),
        const LegalSection(
          'Mjete planifikimi, jo këshillë profesionale',
          'Buxhetet, parashikimet, llogaritja e zekatit dhe përgjigjet e DGOTIX'
              ' AI janë mjete planifikimi që të ndihmojnë të vendosësh. Nuk janë '
              'këshillë profesionale financiare, tatimore apo fetare. Për '
              'detyrime fetare si zekati, konfirmo me një dijetar të kualifikuar;'
              ' për vendime të mëdha financiare, konsultohu me një këshilltar të '
              'kualifikuar.',
        ),
        const LegalSection(
          'Funksionet AI',
          'DGOTIX AI dhe skanimi i faturave në cloud japin rezultate automatike'
              ' për të të kursyer kohë; kontrollo shifrat e rëndësishme para se '
              'të veprosh. Këto funksione përfshihen brenda kufijve të përdorimit'
              ' të arsyeshëm që varen nga paketa jote dhe mund të përshtaten për '
              'ta mbajtur shërbimin të shpejtë dhe të besueshëm për të gjithë.',
        ),
        const LegalSection(
          'Abonimet, faturimi dhe rinovimet',
          'Aplikacioni bazë është falas. Paketat me pagesë (Pro) zhbllokojnë '
              'kufij më të lartë dhe funksione shtesë me çmimet e shfaqura në '
              'aplikacion. Një paketë me pagesë rinovohet automatikisht çdo '
              'periudhë faturimi (mujore ose vjetore) derisa ta anulosh. Pagesat '
              'përpunohen nga Whop, ofruesi ynë i pagesave (ose nga PayPal nëse e'
              ' zgjedh); taksat e zbatueshme mund të shtohen dhe shfaqen gjithmonë'
              ' në arkë para se të paguash. Mund ta anulosh në çdo kohë dhe e '
              'mban aksesin deri në fund të periudhës së paguar. Nëse çmimet ose '
              'funksionet e paketës ndryshojnë, kushtet aktuale shfaqen gjithmonë'
              ' para se të abonohesh.',
        ),
        const LegalSection(
          'Ofruesi ynë i pagesave: Whop',
          'SmartBudget shitet nga DGOTIX. Arka dhe faturimi kryhen nga Whop '
              '(whop.com), i cili e përpunon pagesën në arkën e vet të sigurt, '
              'shfaq çmimin e plotë me taksat para pagesës dhe të dërgon '
              'faturën. Mund ta menaxhosh ose ta anulosh abonimin nga '
              'aplikacioni (Paketat → Menaxho).',
        ),
        LegalSection(
          'Politika e rimbursimit',
          'Mund të kërkosh rimbursim të plotë brenda 7 ditëve nga çdo tarifim, për çfarëdo arsye: na kontakto $_reachSq'
              ' dhe ta rimbursojmë përmes Whop (ose PayPal). Pas 7 ditësh, pagesat në përgjithësi nuk rimbursohen, përveç kur ligji e kërkon ndryshe, sepse e ruan qasjen deri në fund të periudhës së paguar. Mund ta anulosh në çdo kohë për të ndaluar rinovimet e ardhshme.',
        ),
        const LegalSection(
          'Kodet promocionale',
          'Kuponët dhe kodet e zbritjes janë opsionale dhe ndryshojnë vetëm '
              'çmimin në arkë (ose japin një periudhë prove). Çdo kod ka kushtet e'
              ' veta (vlefshmëria, kufijtë e përdorimit, një për klient) dhe mund '
              'të tërhiqet ose të skadojë. Nuk kanë vlerë në para dhe nuk mund të'
              ' kombinohen, përveç kur thuhet ndryshe.',
        ),
        const LegalSection(
          'Të dhënat dhe kopjet rezervë',
          'Je përgjegjës për saktësinë e të dhënave që fut. Për t\'i mbajtur të'
              ' sigurta mes pajisjeve, hyr për t\'i sinkronizuar ose eksporto '
              'rregullisht një kopje rezervë nga Cilësimet.',
        ),
        LegalSection(
          'Disponueshmëria',
          'Punojmë që $_app të jetë i disponueshëm dhe i besueshëm. Në masën që'
              ' e lejon ligji, aplikacioni ofrohet “siç është”, pa garanci të '
              'asnjë lloji. Të dhënat e tregut në kohë reale, AI dhe pagesat '
              'varen nga shërbime të palëve të treta dhe ndonjëherë mund të '
              'vonohen ose të mos jenë të disponueshme; një ndërprerje e tillë '
              'nuk të pengon kurrë të përdorësh mjetet bazë të buxhetit, që '
              'funksionojnë edhe offline. Funksionet mund të ndryshojnë me kohën.',
        ),
        const LegalSection(
          'Kufizimi i përgjegjësisë',
          'Në masën që e lejon ligji, nuk mbajmë përgjegjësi për humbje '
              'indirekte ose pasuese, as për vendimet që merr bazuar në shifrat e'
              ' aplikacionit. Asgjë në këto kushte nuk kufizon të drejtat që ke '
              'si konsumator dhe që nuk mund t\'i heqësh dorë.',
        ),
        const LegalSection(
          'Përdorimi i lejuar',
          'Mos e keqpërdor shërbimin, mos provo të thyesh apo të anashkalosh '
              'sigurinë ose kufijtë e paketave dhe mos e përdor për qëllime të '
              'paligjshme.',
        ),
        LegalSection(
          'Ndërprerja e përdorimit',
          'Mund ta ndalosh përdorimin e $_app dhe ta fshish llogarinë në çdo '
              'kohë. Mund ta pezullojmë një llogari që shkel këto kushte ose që '
              'rrezikon shërbimin apo përdoruesit e tjerë.',
        ),
        LegalSection(
          'Pronësia intelektuale',
          '$_brand, $_app dhe emrat, logot dhe identitetet e tyre vizuale, si dhe ato të çdo produkti të ardhshëm të $_brand, janë marka tregtare (™) të $_brand. Softueri, kodi burimor, arkitektura teknike, veçoritë dhe algoritmet origjinale, dizajnet, ndërfaqet, ikonat, grafikat, tekstet dhe dokumentacioni janë pronë e $_brand ose përdoren me licencat e nevojshme. Pa leje paraprake me shkrim nuk lejohet t\'i kopjoni, ripublikoni, shpërndani, shfrytëzoni tregtarisht ose riprodhoni, as të përdorni markat në një mënyrë që sugjeron lidhje me $_brand ose miratim prej saj, përveçse kur e lejon ligji në fuqi. Të dhënat tuaja personale, regjistrat financiarë dhe përmbajtja juaj origjinale mbeten tuajat. Bibliotekat, shërbimet, shkronjat dhe API-të e palëve të treta u nënshtrohen licencave dhe të drejtave të pronarëve të tyre. Përdorimi i aplikacionit nuk jep asnjë licencë apo transferim të drejtash të pronësisë intelektuale, përveç kur shprehet qartë. Për të raportuar një shkelje të dyshuar, na kontaktoni $_reachSq. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Ndryshimet dhe kontakti',
          'Mund t\'i përditësojmë këto kushte dhe të shfaqim datën e versionit '
              'më të fundit; përdorimi i vazhduar pas një përditësimi do të thotë'
              ' se pranon kushtet e rishikuara. Për pyetje, na kontakto $_reachSq.',
        ),
      ];

  // ---- Privacy (Russian) ----
  static List<LegalSection> get _privacyRu => <LegalSection>[
        LegalSection(
          'Обзор',
          'Эта политика кратко объясняет, что хранит ${_app} от ${_brand} и какой у вас выбор. Ваши финансовые данные принадлежат вам: сначала они сохраняются на вашем устройстве, и мы никогда их не продаём, не показываем рекламу и не отслеживаем вас. Некоторые дополнительные функции отправляют определённые данные только при их использовании, как описано ниже.',
        ),
        LegalSection(
          'Что мы собираем',
          'То, что вы вводите: доходы, расходы, бюджеты, цели, долги, кошельки, категории и настройки. С аккаунтом — также ваш e-mail, тариф и объём использования DGOTIX AI и сканирования чеков, чтобы действовали лимиты тарифа. Мы не храним ваши вопросы к DGOTIX AI и изображения чеков; если вы пожалуетесь на ответ, мы сохраним его с вашей заметкой для проверки.',
        ),
        LegalSection(
          'Где ваши данные',
          'Сначала на вашем устройстве, поэтому приложение работает без аккаунта и связи. Если вы войдёте, копия синхронизируется с нашим защищённым облаком, чтобы данные были на других устройствах; она привязана к вашему аккаунту, и доступ есть только у вас. Синхронизацию можно отключить в Настройках и хранить данные только на этом устройстве.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI — по желанию. Когда вы задаёте вопрос, вопрос и сводка ваших цифр (итоги по месяцам и категориям, бюджеты, остатки и цели — только суммы и даты, никогда ваши заметки, описания или выбранные вами названия) передаются через наш сервер поставщику ИИ (Google, OpenAI или Anthropic) для ответа. Ваши данные не используются для обучения моделей ИИ, и мы не храним ваш вопрос. Ответы автоматические: проверяйте важные цифры, прежде чем действовать.',
        ),
        LegalSection(
          'Чеки',
          'Чеки можно распознавать на устройстве. Облачное сканирование отправляет изображение чека поставщику ИИ только для распознавания; изображение не хранится.',
        ),
        LegalSection(
          'Голосовой ввод',
          'Голосовой ввод в ${_app} — по желанию. При голосовом вводе речевой сервис устройства превращает слова в текст по политике своего производителя; мы получаем только текст и не храним записей.',
        ),
        LegalSection(
          'Кто получает ваши данные',
          'Только то, что нужно функции, и только когда вы ею пользуетесь: наши поставщики облачного хостинга и почты (аккаунты, синхронизация, письма для входа); проверка от ботов при входе; указанные выше поставщики ИИ (DGOTIX AI и облачное сканирование); и Whop или PayPal при покупке тарифа — они собирают платёжные данные по своим политикам, а мы никогда не видим вашу карту. Курсы в реальном времени запрашиваются без ваших персональных данных.',
        ),
        LegalSection(
          'Безопасность',
          'Соединения зашифрованы, данные каждого аккаунта разделены, чтобы прочесть их мог только владелец, а приложение можно заблокировать PIN-кодом или отпечатком.',
        ),
        LegalSection(
          'Чего мы никогда не делаем',
          'Мы не продаём и не сдаём ваши данные, не показываем рекламу и не отслеживаем вашу финансовую активность для аналитики.',
        ),
        LegalSection(
          'Сколько мы храним данные',
          'Данные на устройстве хранятся, пока вы их не удалите или не удалите приложение. Аккаунт и синхронизированные данные хранятся, пока существует аккаунт, и стираются при его удалении. Платёжные поставщики хранят счета, требуемые законом.',
        ),
        LegalSection(
          'Ваши права',
          'Вы можете в любой момент просматривать, исправлять и экспортировать данные в приложении, отключать синхронизацию и удалять аккаунт. По любому другому запросу о ваших персональных данных (доступ, исправление, удаление или возражение) свяжитесь с нами ${_reachRu}; мы ответим быстро.',
        ),
        LegalSection(
          'Удаление аккаунта',
          'Настройки → Безопасность и конфиденциальность → Удалить мой аккаунт. Это стирает ваш аккаунт, всё, что хранится для него на наших серверах, и данные на этом устройстве. Сначала отмените платный тариф и экспортируйте резервную копию, если данные могут понадобиться: удаление необратимо.',
        ),
        LegalSection(
          'Возраст',
          '${_app} предназначен для лиц от 16 лет. Если вы считаете, что аккаунт создал ребёнок, свяжитесь с нами ${_reachRu}, и мы его удалим.',
        ),
        LegalSection(
          'Изменения и контакты',
          'Мы можем обновлять эту политику; дата выше показывает последнюю версию. По любым вопросам конфиденциальности свяжитесь с нами ${_reachRu}.',
        ),
      ];

  // ---- Terms (Russian) ----
  static List<LegalSection> get _termsRu => <LegalSection>[
        LegalSection(
          'Принятие условий',
          'Пользуясь $_app, вы соглашаетесь с этими условиями. Если вы не '
              'согласны, пожалуйста, не пользуйтесь приложением.',
        ),
        LegalSection(
          'Кто может пользоваться',
          'Чтобы пользоваться $_app, вам должно быть не менее 16 лет. Если вы '
              'создаёте аккаунт, храните данные для входа в безопасности; вы '
              'отвечаете за действия в своём аккаунте.',
        ),
        const LegalSection(
          'Что представляет собой сервис',
          'Инструмент личного бюджета и планирования для учёта доходов, '
              'расходов, бюджетов, целей и связанной аналитики, с '
              'необязательной помощью ИИ, сканированием чеков, синхронизацией '
              'между устройствами и платными тарифами.',
        ),
        const LegalSection(
          'Инструменты планирования, а не профессиональный совет',
          'Бюджеты, прогнозы, расчёт закята и ответы DGOTIX AI — это '
              'инструменты планирования, помогающие принимать решения. Они не '
              'являются профессиональной финансовой, налоговой или религиозной '
              'консультацией. Религиозные обязанности, такие как закят, '
              'уточняйте у знающего учёного; по крупным финансовым решениям '
              'консультируйтесь с квалифицированным специалистом.',
        ),
        const LegalSection(
          'Функции ИИ',
          'DGOTIX AI и облачное сканирование чеков дают автоматические '
              'результаты, чтобы сэкономить ваше время; проверяйте важные цифры, '
              'прежде чем действовать. Эти функции доступны в пределах '
              'разумного использования, которые зависят от вашего тарифа и могут'
              ' меняться, чтобы сервис оставался быстрым и надёжным для всех.',
        ),
        const LegalSection(
          'Подписки, оплата и продление',
          'Основное приложение бесплатно. Платные тарифы (Pro) открывают более '
              'высокие лимиты и дополнительные функции по ценам, указанным в '
              'приложении. Платный тариф автоматически продлевается каждый '
              'расчётный период (месяц или год), пока вы его не отмените. '
              'Платежи обрабатывает Whop, наш платёжный провайдер (или PayPal, '
              'если вы выберете его); могут добавляться применимые налоги, и они'
              ' всегда показываются на странице оплаты до платежа. Вы можете '
              'отменить подписку в любой момент и сохранить доступ до конца уже '
              'оплаченного периода. Если цены или состав тарифов меняются, '
              'актуальные условия всегда показываются до оформления подписки.',
        ),
        const LegalSection(
          'Наш платёжный провайдер: Whop',
          'SmartBudget продаёт DGOTIX. Оплату и выставление счетов '
              'обеспечивает Whop (whop.com): он проводит платёж на своей '
              'защищённой странице, показывает полную цену с учётом налогов до '
              'оплаты и отправляет вам чек. Управлять подпиской или отменить её '
              'можно в приложении («Тарифы» → «Управление»).',
        ),
        LegalSection(
          'Политика возврата',
          'Вы можете запросить полный возврат в течение 7 дней после любого списания, по любой причине: напишите нам $_reachRu'
              ', и мы вернём деньги через Whop (или PayPal). После 7 дней платежи, как правило, не возвращаются, если иное не требует закон, поскольку доступ сохраняется до конца оплаченного периода. Вы можете отменить подписку в любой момент, чтобы остановить будущие продления.',
        ),
        const LegalSection(
          'Промокоды',
          'Купоны и коды скидок необязательны и меняют только цену оплаты (или'
              ' дают пробный период). У каждого кода свои условия (срок действия,'
              ' лимит использований, один на клиента), и он может быть отозван '
              'или истечь. Они не имеют денежной стоимости и не суммируются, '
              'если не указано иное.',
        ),
        const LegalSection(
          'Ваши данные и резервные копии',
          'Вы отвечаете за точность вводимых данных. Чтобы данные были в '
              'безопасности на всех устройствах, войдите в аккаунт для '
              'синхронизации или регулярно экспортируйте резервную копию в '
              'настройках.',
        ),
        LegalSection(
          'Доступность',
          'Мы стараемся, чтобы $_app было доступным и надёжным. В пределах, '
              'допускаемых законом, приложение предоставляется «как есть», без '
              'каких-либо гарантий. Актуальные рыночные данные, ИИ и платежи '
              'зависят от сторонних сервисов и иногда могут задерживаться или '
              'быть недоступны; такой перебой никогда не мешает пользоваться '
              'основными инструментами бюджета, которые работают и без сети. '
              'Функции могут со временем меняться.',
        ),
        const LegalSection(
          'Ограничение ответственности',
          'В пределах, допускаемых законом, мы не несём ответственности за '
              'косвенные убытки или за решения, принятые вами на основе цифр '
              'приложения. Ничто в этих условиях не ограничивает права, которые '
              'дают вам законы о защите прав потребителей и от которых нельзя '
              'отказаться.',
        ),
        const LegalSection(
          'Допустимое использование',
          'Не злоупотребляйте сервисом, не пытайтесь взломать или обойти его '
              'защиту или лимиты тарифов и не используйте его в незаконных '
              'целях.',
        ),
        LegalSection(
          'Прекращение использования',
          'Вы можете перестать пользоваться $_app и удалить аккаунт в любой '
              'момент. Мы можем приостановить аккаунт, который нарушает эти '
              'условия или подвергает риску сервис или других пользователей.',
        ),
        LegalSection(
          'Интеллектуальная собственность',
          '$_brand, $_app и их названия, логотипы и фирменный стиль, а также всех будущих продуктов $_brand, являются товарными знаками (™) $_brand. Программное обеспечение, исходный код, техническая архитектура, оригинальные функции и алгоритмы, дизайн, интерфейсы, значки, графика, тексты и документация принадлежат $_brand или используются по необходимым лицензиям. Без предварительного письменного разрешения запрещается копировать, повторно публиковать, распространять, коммерчески использовать или воспроизводить их, а также использовать товарные знаки так, чтобы это намекало на связь с $_brand или её одобрение, кроме случаев, разрешённых применимым законодательством. Ваши личные данные, финансовые записи и собственный контент остаются вашими. Сторонние библиотеки, сервисы, шрифты и API подчиняются лицензиям и правам их владельцев. Использование приложения не предоставляет лицензии и не передаёт права интеллектуальной собственности, если прямо не указано иное. Чтобы сообщить о предполагаемом нарушении, свяжитесь с нами $_reachRu. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Изменения и контакты',
          'Мы можем обновлять эти условия и указывать дату последней версии; '
              'продолжение использования после обновления означает согласие с '
              'новыми условиями. По вопросам свяжитесь с нами $_reachRu.',
        ),
      ];

  // ---- Privacy (Swahili) ----
  static List<LegalSection> get _privacySw => <LegalSection>[
        LegalSection(
          'Muhtasari',
          'Sera hii inaeleza kwa ufupi kile ${_app} ya ${_brand} huhifadhi na chaguo ulizonazo. Data yako ya fedha ni yako: huhifadhiwa kwanza kwenye kifaa chako, na hatuiuzi kamwe, hatuonyeshi matangazo wala hatukufuatilii. Baadhi ya vipengele vya hiari hutuma data mahususi tu unapovitumia, kama ilivyoelezwa hapa chini.',
        ),
        LegalSection(
          'Tunachokusanya',
          'Unachoingiza: mapato, matumizi, bajeti, malengo, madeni, pochi, makundi na mapendeleo yako. Ukiwa na akaunti, pia barua pepe yako, mpango wako na kiasi ulichotumia DGOTIX AI na uchanganuzi wa risiti, ili mipaka ya mpango itumike. Hatuhifadhi maswali yako kwa DGOTIX AI wala picha za risiti; ukiripoti jibu, tunalihifadhi pamoja na dokezo lako ili kulikagua.',
        ),
        LegalSection(
          'Data yako iko wapi',
          'Kwanza kwenye kifaa chako, hivyo programu hufanya kazi bila akaunti wala mtandao. Ukiingia, nakala husawazishwa kwenye wingu letu salama ili upate data kwenye vifaa vingine; imeunganishwa na akaunti yako na ni wewe tu unayeweza kuifikia. Unaweza kuzima usawazishaji kwenye Mipangilio na kuweka data kwenye kifaa hiki tu.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI ni ya hiari. Unapouliza swali, swali na muhtasari wa takwimu zako (jumla kwa mwezi na kundi, bajeti, salio na malengo — kiasi na tarehe tu, kamwe si madokezo, maelezo au majina unayochagua) hutumwa kupitia seva yetu kwa mtoa huduma wa AI (Google, OpenAI au Anthropic) ili kuandika jibu. Data yako haitumiki kufunza miundo ya AI na hatuhifadhi swali lako. Majibu ni ya kiotomatiki: kagua takwimu muhimu kabla ya kuchukua hatua.',
        ),
        LegalSection(
          'Risiti',
          'Risiti zinaweza kusomwa kwenye kifaa chako. Uchanganuzi wa wingu hutuma picha ya risiti kwa mtoa huduma wa AI ili kuisoma tu; picha haihifadhiwi.',
        ),
        LegalSection(
          'Uingizaji wa sauti',
          'Uingizaji wa sauti katika ${_app} ni wa hiari. Kwa uingizaji wa sauti, huduma ya sauti ya kifaa chako hubadilisha maneno kuwa maandishi kulingana na sera ya mtengenezaji; tunapokea maandishi tu na hatuhifadhi rekodi.',
        ),
        LegalSection(
          'Nani hupokea data yako',
          'Kile kipengele kinachohitaji tu, na unapokitumia tu: watoa huduma wetu wa kuhifadhi wingu na barua pepe (akaunti, usawazishaji na barua pepe za kuingia); ukaguzi wa kuzuia roboti unapoingia; watoa huduma wa AI walio juu (DGOTIX AI na uchanganuzi wa wingu); na Whop au PayPal ukinunua mpango — hukusanya maelezo ya malipo kwa sera zao, na hatuoni kadi yako kamwe. Viwango vya moja kwa moja hupatikana bila data yako yoyote binafsi.',
        ),
        LegalSection(
          'Usalama',
          'Miunganisho imesimbwa, data ya kila akaunti imetenganishwa ili mwenyewe tu aweze kuisoma, na unaweza kufunga programu kwa PIN au alama ya kidole.',
        ),
        LegalSection(
          'Tusichofanya kamwe',
          'Hatuuzi wala kukodisha data yako, hatuonyeshi matangazo na hatufuatilii shughuli zako za fedha kwa uchambuzi.',
        ),
        LegalSection(
          'Muda wa kuhifadhi data',
          'Data kwenye kifaa hubaki hadi uifute au uondoe programu. Akaunti na data iliyosawazishwa huhifadhiwa wakati akaunti ipo na hufutwa unapoifuta. Watoa huduma wa malipo huhifadhi rekodi za bili zinazotakiwa na sheria.',
        ),
        LegalSection(
          'Haki zako',
          'Unaweza kuona, kusahihisha na kuhamisha data yako kwenye programu wakati wowote, kuzima usawazishaji na kufuta akaunti. Kwa ombi lingine lolote kuhusu data yako binafsi (kufikia, kusahihisha, kufuta au kupinga), wasiliana nasi ${_reachSw}; tunajibu haraka.',
        ),
        LegalSection(
          'Kufuta akaunti',
          'Mipangilio → Usalama na faragha → Futa akaunti yangu. Hii hufuta akaunti yako, kila kitu kilichohifadhiwa kwa ajili yake kwenye seva zetu na data kwenye kifaa hicho. Ghairi kwanza mpango wa kulipia na hamisha nakala rudufu ikiwa huenda ukahitaji data baadaye: kufuta hakurudishwi.',
        ),
        LegalSection(
          'Umri',
          '${_app} ni kwa watu wenye umri wa miaka 16 na zaidi. Ukiamini mtoto ameunda akaunti, wasiliana nasi ${_reachSw} nasi tutaifuta.',
        ),
        LegalSection(
          'Mabadiliko na mawasiliano',
          'Tunaweza kusasisha sera hii; tarehe iliyo juu inaonyesha toleo jipya zaidi. Kwa swali lolote la faragha, wasiliana nasi ${_reachSw}.',
        ),
      ];

  // ---- Terms (Swahili) ----
  static List<LegalSection> get _termsSw => <LegalSection>[
        LegalSection(
          'Kukubali',
          'Kwa kutumia $_app unakubali masharti haya. Ikiwa hukubali, tafadhali '
              'usitumie programu.',
        ),
        LegalSection(
          'Nani anaweza kuitumia',
          'Lazima uwe na umri wa angalau miaka 16 kutumia $_app. Ukifungua '
              'akaunti, linda taarifa zako za kuingia; unawajibika kwa shughuli '
              'kwenye akaunti yako.',
        ),
        const LegalSection(
          'Huduma ni nini',
          'Zana ya bajeti binafsi na upangaji kwa kufuatilia mapato, matumizi, '
              'bajeti, malengo na maarifa yanayohusiana, pamoja na msaada wa AI '
              'wa hiari, uchanganuzi wa risiti, ulinganishaji kati ya vifaa na '
              'vifurushi vya kulipia.',
        ),
        const LegalSection(
          'Zana za kupanga, si ushauri wa kitaalamu',
          'Bajeti, makadirio, kukokotoa Zaka na majibu ya DGOTIX AI ni zana za '
              'kupanga zinazokusaidia kuamua. Si ushauri wa kitaalamu wa fedha, '
              'kodi au dini. Kwa wajibu wa kidini kama Zaka, thibitisha na '
              'mwanazuoni mwenye sifa; kwa maamuzi makubwa ya fedha, shauriana na'
              ' mshauri mwenye sifa.',
        ),
        const LegalSection(
          'Vipengele vya AI',
          'DGOTIX AI na uchanganuzi wa risiti mtandaoni vinatoa matokeo ya '
              'kiotomatiki ili kukuokolea muda; kagua tarakimu muhimu kabla ya '
              'kuchukua hatua. Vipengele hivi vimejumuishwa ndani ya vikomo vya '
              'matumizi ya haki vinavyotegemea kifurushi chako, na vinaweza '
              'kurekebishwa ili huduma ibaki ya haraka na ya kuaminika kwa wote.',
        ),
        const LegalSection(
          'Usajili, malipo na kujirudia',
          'Programu ya msingi ni bure. Vifurushi vya kulipia (Pro) vinafungua '
              'vikomo vikubwa zaidi na vipengele vya ziada kwa bei zinazoonyeshwa'
              ' kwenye programu. Kifurushi cha kulipia kinajirudia chenyewe kila '
              'kipindi (mwezi au mwaka) hadi ukighairi. Malipo yanashughulikiwa '
              'na Whop, mtoa huduma wetu wa malipo (au PayPal ukiichagua); kodi '
              'zinazohusika zinaweza kuongezwa na zinaonyeshwa daima kwenye '
              'ukurasa wa malipo kabla ya kulipa. Unaweza kughairi wakati wowote '
              'na kubaki na ufikiaji hadi mwisho wa kipindi ulichokwisha lipia. '
              'Bei au vipengele vya vifurushi vikibadilika, masharti ya sasa '
              'yanaonyeshwa daima kabla ya kujisajili.',
        ),
        const LegalSection(
          'Mtoa huduma wetu wa malipo: Whop',
          'SmartBudget inauzwa na DGOTIX. Malipo na ankara yanashughulikiwa na '
              'Whop (whop.com), inayoshughulikia malipo kwenye ukurasa wake salama,'
              ' inaonyesha bei kamili pamoja na kodi kabla ya kulipa, na kukutumia'
              ' risiti. Unaweza kusimamia au kughairi usajili wako kutoka kwenye '
              'programu (Vifurushi → Simamia).',
        ),
        LegalSection(
          'Sera ya kurejesha pesa',
          'Unaweza kuomba kurejeshewa pesa zote ndani ya siku 7 baada ya malipo yoyote, kwa sababu yoyote: wasiliana nasi $_reachSw'
              ' nasi tutarejesha kupitia Whop (au PayPal). Baada ya siku 7, malipo kwa kawaida hayarejeshwi, isipokuwa pale sheria inapohitaji vinginevyo, kwa sababu unaendelea kupata huduma hadi mwisho wa kipindi ulicholipia. Unaweza kughairi wakati wowote ili kusimamisha usasishaji ujao.',
        ),
        const LegalSection(
          'Misimbo ya ofa',
          'Kuponi na misimbo ya punguzo ni za hiari na zinabadilisha bei ya '
              'malipo tu (au kutoa kipindi cha majaribio). Kila msimbo una '
              'masharti yake (muda wa uhalali, vikomo vya matumizi, mmoja kwa kila'
              ' mteja) na unaweza kuondolewa au kuisha muda. Hazina thamani ya '
              'pesa taslimu na haziwezi kuunganishwa isipokuwa imeelezwa.',
        ),
        const LegalSection(
          'Data yako na nakala',
          'Unawajibika kwa usahihi wa data unayoandika. Ili kuweka data yako '
              'salama kwenye vifaa vyote, ingia ili kuilinganisha, au chukua '
              'nakala mara kwa mara kutoka Mipangilio.',
        ),
        LegalSection(
          'Upatikanaji',
          'Tunajitahidi kuweka $_app ikipatikana na ya kuaminika. Kwa kiwango '
              'kinachoruhusiwa na sheria, programu inatolewa "kama ilivyo", bila '
              'dhamana za aina yoyote. Data za soko za sasa, AI na malipo '
              'vinategemea huduma za wahusika wengine na mara chache vinaweza '
              'kuchelewa au kutopatikana; usumbufu kama huo hautakuzuia kamwe '
              'kutumia zana za msingi za bajeti, ambazo pia zinafanya kazi bila '
              'mtandao. Vipengele vinaweza kubadilika kadiri muda unavyokwenda.',
        ),
        const LegalSection(
          'Ukomo wa dhima',
          'Kwa kiwango kinachoruhusiwa na sheria, hatuwajibiki kwa hasara '
              'zisizo za moja kwa moja au zinazotokana, wala kwa maamuzi '
              'unayofanya kulingana na tarakimu za programu. Hakuna chochote '
              'katika masharti haya kinachopunguza haki ulizonazo chini ya sheria'
              ' ya walaji ambazo haziwezi kuondolewa.',
        ),
        const LegalSection(
          'Matumizi yanayokubalika',
          'Usitumie huduma vibaya, usijaribu kuvunja au kukwepa usalama wake au '
              'vikomo vya vifurushi, wala kuitumia kwa madhumuni yoyote '
              'yasiyo halali.',
        ),
        LegalSection(
          'Kuacha kutumia',
          'Unaweza kuacha kutumia $_app na kufuta akaunti yako wakati wowote. '
              'Tunaweza kusimamisha akaunti inayovunja masharti haya au '
              'inayohatarisha huduma au watumiaji wengine.',
        ),
        LegalSection(
          'Haki miliki',
          '$_brand, $_app pamoja na majina, nembo na utambulisho wao wa kuona, pamoja na vile vya bidhaa yoyote ya baadaye ya $_brand, ni alama za biashara (™) za $_brand. Programu, msimbo chanzo, muundo wa kiufundi, vipengele na algoriti asilia, miundo, violesura, aikoni, michoro, maandishi na nyaraka ni mali ya $_brand au hutumiwa chini ya leseni zinazohitajika. Huruhusiwi kuvinakili, kuvichapisha upya, kuvisambaza, kuvitumia kibiashara au kuvizalisha upya, wala kutumia alama za biashara kwa namna inayoashiria uhusiano na $_brand au uidhinishaji wake, bila ruhusa ya maandishi ya awali, isipokuwa kwa kadiri sheria inayotumika inavyoruhusu. Data yako binafsi, kumbukumbu za kifedha na maudhui yako asilia yanabaki kuwa yako. Maktaba, huduma, fonti na API za wahusika wengine ziko chini ya leseni na haki za wamiliki wao. Kutumia programu hakukupi leseni wala uhamisho wa haki zozote za haki miliki isipokuwa kama imeelezwa wazi. Kuripoti ukiukaji unaoshukiwa, wasiliana nasi $_reachSw. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Mabadiliko na mawasiliano',
          'Tunaweza kusasisha masharti haya na kuonyesha tarehe ya toleo la '
              'karibuni; kuendelea kutumia baada ya sasisho kunamaanisha '
              'unakubali masharti yaliyorekebishwa. Kwa maswali, wasiliana nasi '
              '$_reachSw.',
        ),
      ];

  // ---- Privacy (Hausa) ----
  static List<LegalSection> get _privacyHa => <LegalSection>[
        LegalSection(
          'Taƙaitawa',
          'Wannan manufar ta bayyana a taƙaice abin da ${_app} na ${_brand} ke adanawa da zaɓuɓɓukan da kake da su. Bayananka na kuɗi naka ne: ana fara adana su a na\'urarka, kuma ba za mu taɓa sayar da su ba, ba ma nuna talla, kuma ba ma bin diddiginka. Wasu fasaloli na zaɓi suna aika takamaiman bayanai ne kawai idan ka yi amfani da su, kamar yadda aka bayyana a ƙasa.',
        ),
        LegalSection(
          'Abin da muke tattarawa',
          'Abin da ka shigar: kuɗin shiga, kashe-kashe, kasafi, buri, basussuka, walat, rukunai da abubuwan da ka fi so. Tare da asusu, har da imel ɗinka, tsarinka da yawan amfani da DGOTIX AI da duba rasit, don iyakokin tsarin su yi aiki. Ba ma adana tambayoyinka ga DGOTIX AI ko hotunan rasit; idan ka kai rahoton amsa, muna adana ta tare da bayaninka don dubawa.',
        ),
        LegalSection(
          'Ina bayananka suke',
          'Da farko a na\'urarka, don haka manhajar tana aiki ba tare da asusu ko haɗin intanet ba. Idan ka shiga, ana daidaita kwafi a cikin girgijen mu mai tsaro don ka samu bayananka a sauran na\'urori; an haɗa shi da asusunka kuma kai kaɗai ke iya shiga. Za ka iya kashe daidaitawa a Saituna ka bar bayananka a wannan na\'urar kaɗai.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI na zaɓi ne. Idan ka yi tambaya, ana aika tambayar da taƙaitaccen lambobinka (jimla bisa wata da rukuni, kasafi, ma\'auni da buri — adadi da kwanan wata kawai, ba bayanan kula ko bayani ko sunayen da ka zaɓa ba) ta sabar mu zuwa mai samar da AI (Google, OpenAI ko Anthropic) don rubuta amsa. Ba a amfani da bayananka wajen horar da samfuran AI kuma ba ma adana tambayarka. Amsoshin na atomatik ne: duba muhimman lambobi kafin ka ɗauki mataki.',
        ),
        LegalSection(
          'Rasit',
          'Ana iya karanta rasit a na\'urarka. Duba ta girgije yana aika hoton rasit zuwa mai samar da AI don karantawa kawai; ba a adana hoton.',
        ),
        LegalSection(
          'Shigar da murya',
          'Shigar da murya a ${_app} na zaɓi ne. Wajen shigar da murya, sabis ɗin magana na na\'urarka yana mayar da kalmominka rubutu bisa manufar mai yin sa; muna karɓar rubutun kawai kuma ba ma adana rikodi.',
        ),
        LegalSection(
          'Wa ke karɓar bayananka',
          'Abin da fasali ke buƙata kawai, kuma lokacin da ka yi amfani da shi kawai: masu samar mana da ajiyar girgije da imel (asusu, daidaitawa da imel na shiga); binciken hana na\'urar bot a lokacin shiga; masu samar da AI da aka ambata a sama (DGOTIX AI da duba ta girgije); da Whop ko PayPal idan ka sayi tsari — suna tattara bayanan biyan kuɗi bisa manufofinsu, kuma ba za mu taɓa ganin katinka ba. Ana samun farashin kai tsaye ba tare da wani bayaninka na sirri ba.',
        ),
        LegalSection(
          'Tsaro',
          'Haɗin suna rufe da ɓoyayyiyar lamba, bayanan kowane asusu an raba su domin mai shi kaɗai ya karanta, kuma za ka iya kulle manhajar da PIN ko zanen yatsa.',
        ),
        LegalSection(
          'Abin da ba za mu taɓa yi ba',
          'Ba ma sayar ko ba da hayar bayananka, ba ma nuna talla, kuma ba ma bin ayyukanka na kuɗi don nazari.',
        ),
        LegalSection(
          'Tsawon lokacin adana bayanai',
          'Bayanai a na\'urarka suna nan har sai ka goge su ko ka cire manhajar. Ana adana asusunka da bayanan da aka daidaita muddin asusun yana nan, kuma ana goge su idan ka share shi. Masu biyan kuɗi suna adana bayanan biya da doka ta buƙata.',
        ),
        LegalSection(
          'Haƙƙoƙinka',
          'Za ka iya gani, gyara da fitar da bayananka a manhajar kowane lokaci, kashe daidaitawa da share asusunka. Don duk wani buƙata game da bayananka na sirri (samun dama, gyara, gogewa ko ƙin yarda), tuntuɓe mu ${_reachHa}; muna amsawa da sauri.',
        ),
        LegalSection(
          'Share asusunka',
          'Saituna → Tsaro da sirri → Share asusuna. Wannan yana goge asusunka, duk abin da aka adana masa a sabar mu da bayanan da ke wannan na\'urar. Soke duk wani tsari na biya da farko, ka fitar da ajiya idan za ka iya buƙatar bayananka nan gaba: share ba ya dawowa.',
        ),
        LegalSection(
          'Shekaru',
          '${_app} na mutane masu shekaru 16 zuwa sama ne. Idan kana ganin yaro ya ƙirƙiri asusu, tuntuɓe mu ${_reachHa} za mu share shi.',
        ),
        LegalSection(
          'Canje-canje da tuntuɓa',
          'Muna iya sabunta wannan manufar; kwanan watan da ke sama yana nuna sabon sigar. Don kowace tambaya game da sirri, tuntuɓe mu ${_reachHa}.',
        ),
      ];

  // ---- Terms (Hausa) ----
  static List<LegalSection> get _termsHa => <LegalSection>[
        LegalSection(
          'Amincewa',
          'Ta amfani da $_app ka amince da waɗannan sharuɗɗa. Idan ba ka '
              'amince ba, da fatan kada ka yi amfani da manhajar.',
        ),
        LegalSection(
          'Wa zai iya amfani da ita',
          'Dole ka kasance aƙalla shekaru 16 don amfani da $_app. Idan ka buɗe '
              'asusu, kare bayanan shigarka; kai ne ke da alhakin ayyuka a '
              'asusunka.',
        ),
        const LegalSection(
          'Menene sabis ɗin',
          'Kayan aikin kasafi da tsari na kai don bin kuɗin shiga, kashe kuɗi, '
              'kasafi, buri da bayanai masu alaƙa, tare da taimakon AI na zaɓi, '
              'karatun rasit, daidaitawa tsakanin na\'urori da tsare-tsaren biya.',
        ),
        const LegalSection(
          'Kayan aikin tsari, ba shawarar ƙwararru ba',
          'Kasafi, hasashe, lissafin Zakka da amsoshin DGOTIX AI kayan aikin '
              'tsari ne don taimaka maka yanke shawara. Ba shawarar ƙwararru ta '
              'kuɗi, haraji ko addini ba ne. Don wajibai na addini kamar Zakka, '
              'tabbatar da malami mai ilimi; don manyan shawarwarin kuɗi, '
              'tuntuɓi ƙwararren mai ba da shawara.',
        ),
        const LegalSection(
          'Fasalolin AI',
          'DGOTIX AI da karatun rasit a intanet suna ba da sakamako kai tsaye '
              'don adana maka lokaci; duba muhimman lambobi kafin ka ɗauki mataki.'
              ' Waɗannan fasaloli suna cikin iyakokin amfani na adalci da suka '
              'dogara da tsarinka, kuma ana iya daidaita su don sabis ya kasance '
              'mai sauri da aminci ga kowa.',
        ),
        const LegalSection(
          'Biyan kuɗi, biya da sabuntawa',
          'Manhajar asali kyauta ce. Tsare-tsaren biya (Pro) suna buɗe iyakoki '
              'mafi girma da ƙarin fasaloli a farashin da aka nuna a manhajar. '
              'Tsarin biya yana sabunta kansa a kowane lokaci (wata ko shekara) '
              'har sai ka soke shi. Whop ne ke sarrafa biya, mai ba mu sabis na '
              'biya (ko PayPal idan ka zaɓe shi); ana iya ƙara harajin da ya '
              'dace kuma ana nuna shi koyaushe a shafin biya kafin ka biya. Za ka'
              ' iya soke a kowane lokaci ka ci gaba da samun dama har ƙarshen '
              'lokacin da ka riga ka biya. Idan farashi ko fasalolin tsari sun '
              'canza, ana nuna sharuɗɗan yanzu koyaushe kafin ka yi rajista.',
        ),
        const LegalSection(
          'Mai ba mu sabis na biya: Whop',
          'DGOTIX ne ke sayar da SmartBudget. Whop (whop.com) ne ke kula da biya '
              'da takardun kuɗi: yana sarrafa biya a shafinsa mai tsaro, yana '
              'nuna cikakken farashi tare da haraji kafin ka biya, kuma yana aiko'
              ' maka da rasit. Za ka iya sarrafa ko soke biyan kuɗinka daga '
              'manhajar (Tsare-tsare → Sarrafa).',
        ),
        LegalSection(
          'Manufar mayar da kuɗi',
          'Za ka iya neman a mayar maka da cikakken kuɗinka cikin kwanaki 7 bayan kowane biyan kuɗi, saboda kowane dalili: tuntuɓe mu $_reachHa'
              ' kuma za mu mayar ta Whop (ko PayPal). Bayan kwanaki 7, ba a saba mayar da biyan kuɗi ba, sai dai inda doka ta buƙaci akasin haka, domin kana ci gaba da samun damar har zuwa ƙarshen lokacin da ka biya. Za ka iya soke a kowane lokaci don dakatar da sabuntawa na gaba.',
        ),
        const LegalSection(
          'Lambobin tayi',
          'Kuponi da lambobin rangwame zaɓi ne kuma suna canza farashin biya '
              'kawai (ko ba da lokacin gwaji). Kowace lamba tana da sharuɗɗanta '
              '(wa\'adin aiki, iyakar amfani, ɗaya ga kowane abokin ciniki) kuma '
              'ana iya janye ta ko wa\'adinta ya ƙare. Ba su da ƙimar tsabar kuɗi '
              'kuma ba za a haɗa su ba sai an faɗa.',
        ),
        const LegalSection(
          'Bayananka da kwafi',
          'Kai ne ke da alhakin daidaiton bayanan da kake rubutawa. Don kiyaye '
              'bayananka a duk na\'urori, shiga don daidaita su, ko ka riƙa '
              'fitar da kwafi daga Saituna.',
        ),
        LegalSection(
          'Samuwa',
          'Muna ƙoƙari don $_app ta kasance a samu kuma mai aminci. Gwargwadon '
              'yadda doka ta ba da dama, ana ba da manhajar "yadda take", ba '
              'tare da kowace irin garanti ba. Bayanan kasuwa na yanzu, AI da '
              'biya sun dogara da ayyukan wasu kuma lokaci-lokaci suna iya '
              'jinkiri ko rashin samuwa; irin wannan katsewa ba ta taɓa hana ka '
              'amfani da kayan aikin kasafi na asali, waɗanda ke aiki ko ba '
              'intanet. Fasaloli na iya canzawa a tsawon lokaci.',
        ),
        const LegalSection(
          'Iyakance alhaki',
          'Gwargwadon yadda doka ta ba da dama, ba mu da alhakin asarar da ba '
              'kai tsaye ba ko wadda ta biyo baya, ko shawarwarin da ka yanke '
              'bisa lambobin manhajar. Babu wani abu a waɗannan sharuɗɗa da ke '
              'iyakance haƙƙoƙin da kake da su ƙarƙashin dokar masu sayayya da '
              'ba za a iya yafe su ba.',
        ),
        const LegalSection(
          'Amfani mai karɓuwa',
          'Kada ka yi amfani da sabis ba daidai ba, kada ka yi ƙoƙarin karya ko '
              'tsallake tsaronsa ko iyakokin tsare-tsare, ko amfani da shi don '
              'wata manufa da ta saɓa wa doka.',
        ),
        LegalSection(
          'Daina amfani',
          'Za ka iya daina amfani da $_app ka share asusunka a kowane lokaci. '
              'Za mu iya dakatar da asusun da ya karya waɗannan sharuɗɗa ko ya '
              'jefa sabis ko sauran masu amfani cikin haɗari.',
        ),
        LegalSection(
          'Haƙƙin mallakar fasaha',
          '$_brand, $_app da sunayensu, tambarinsu da kamanninsu, tare da na duk wani samfurin $_brand na nan gaba, alamomin kasuwanci ne (™) na $_brand. Manhajar, lambar tushe, tsarin fasaha, siffofi da algorithms na asali, zane-zane, fuskoki, gumaka, hotuna, rubuce-rubuce da takardu mallakar $_brand ne ko kuma ana amfani da su ƙarƙashin lasisin da ake buƙata. Ba a yarda ka kwafe su, sake wallafa su, rarraba su, yi kasuwanci da su ko sake samar da su ba, kuma ba a yarda ka yi amfani da alamomin kasuwanci ta hanyar da ke nuna alaƙa da $_brand ko amincewarta ba, ba tare da izinin rubutu a gaba ba, sai dai inda doka ta ba da dama. Bayananka na kanka, bayanan kuɗinka da abubuwan da ka ƙirƙira suna nan mallakarka. Laburare, ayyuka, haruffa da APIs na wasu kamfanoni suna ƙarƙashin lasisi da haƙƙoƙin masu su. Amfani da manhajar ba ya ba ka wani lasisi ko canja haƙƙin mallakar fasaha sai dai inda aka faɗa a sarari. Don ba da rahoton keta haƙƙi da ake zargi, tuntuɓe mu $_reachHa. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Canje-canje da tuntuɓa',
          'Za mu iya sabunta waɗannan sharuɗɗa mu nuna kwanan watan sigar '
              'ƙarshe; ci gaba da amfani bayan sabuntawa yana nufin ka amince da '
              'sharuɗɗan da aka gyara. Don tambayoyi, tuntuɓe mu $_reachHa.',
        ),
      ];

  // ---- Privacy (Afrikaans) ----
  static List<LegalSection> get _privacyAf => <LegalSection>[
        LegalSection(
          'Oorsig',
          'Hierdie beleid verduidelik kortliks wat ${_app} van ${_brand} bewaar en watter keuses jy het. Jou finansiële data is joune: dit word eers op jou toestel gestoor, en ons verkoop dit nooit, wys geen advertensies nie en volg jou nie. ’n Paar opsionele kenmerke stuur bepaalde data net wanneer jy hulle gebruik, soos hieronder beskryf.',
        ),
        LegalSection(
          'Wat ons insamel',
          'Wat jy invoer: inkomste, uitgawes, begrotings, doelwitte, skuld, beursies, kategorieë en jou voorkeure. Met ’n rekening ook jou e-posadres, jou plan en hoeveel jy DGOTIX AI en strokieskandering gebruik het, sodat jou plan se limiete geld. Ons bewaar nie jou vrae aan DGOTIX AI of jou strokiebeelde nie; as jy ’n antwoord rapporteer, bewaar ons dit met jou nota om dit na te gaan.',
        ),
        LegalSection(
          'Waar jou data is',
          'Eers op jou toestel, sodat die app sonder rekening of verbinding werk. As jy aanmeld, word ’n kopie na ons veilige wolk gesinkroniseer sodat jy jou data op ander toestelle kry; dit is aan jou rekening gekoppel en net jy het toegang. Jy kan sinkronisering in Instellings afskakel en jou data net op hierdie toestel hou.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI is opsioneel. As jy ’n vraag vra, word die vraag en ’n opsomming van jou syfers (totale per maand en kategorie, begrotings, saldo’s en doelwitte — net bedrae en datums, nooit jou notas, beskrywings of name wat jy kies nie) deur ons bediener na ’n KI-verskaffer (Google, OpenAI of Anthropic) gestuur om die antwoord te skryf. Jou data word nie gebruik om KI-modelle op te lei nie en ons bewaar nie jou vraag nie. Antwoorde is outomaties: kyk belangrike syfers na voor jy optree.',
        ),
        LegalSection(
          'Strokies',
          'Strokies kan op jou toestel gelees word. Wolkskandering stuur die strokiebeeld net na ’n KI-verskaffer om dit te lees; die beeld word nie bewaar nie.',
        ),
        LegalSection(
          'Steminvoer',
          'Steminvoer in ${_app} is opsioneel. Met steminvoer verander jou toestel se spraakdiens jou woorde in teks volgens sy vervaardiger se beleid; ons ontvang net die teks en bewaar geen opname nie.',
        ),
        LegalSection(
          'Wie jou data ontvang',
          'Net wat ’n kenmerk nodig het, en net wanneer jy dit gebruik: ons wolkgasheer- en e-posverskaffers (rekeninge, sinkronisering en aanmeld-e-posse); ’n bot-beskermingstoets by aanmelding; die KI-verskaffers hierbo (DGOTIX AI en wolkskandering); en Whop of PayPal as jy ’n plan koop — hulle samel jou betaalbesonderhede volgens hul eie beleide in, en ons sien nooit jou kaart nie. Lewendige koerse word sonder enige persoonlike data van jou gehaal.',
        ),
        LegalSection(
          'Sekuriteit',
          'Verbindings is geënkripteer, elke rekening se data word apart gehou sodat net die eienaar dit kan lees, en jy kan die app met ’n PIN of vingerafdruk sluit.',
        ),
        LegalSection(
          'Wat ons nooit doen nie',
          'Ons verkoop of verhuur nie jou data nie, wys nie advertensies nie en volg nie jou finansiële aktiwiteit vir ontleding nie.',
        ),
        LegalSection(
          'Hoe lank ons data bewaar',
          'Data op jou toestel bly tot jy dit uitvee of die app verwyder. Jou rekening en gesinkroniseerde data word bewaar solank die rekening bestaan en uitgevee wanneer jy dit skrap. Betaalverskaffers bewaar die faktuurrekords wat die wet vereis.',
        ),
        LegalSection(
          'Jou regte',
          'Jy kan jou data enige tyd in die app sien, regstel en uitvoer, sinkronisering afskakel en jou rekening skrap. Vir enige ander versoek oor jou persoonlike data (toegang, regstelling, uitvee of beswaar), kontak ons ${_reachAf}; ons antwoord vinnig.',
        ),
        LegalSection(
          'Jou rekening skrap',
          'Instellings → Sekuriteit en privaatheid → Skrap my rekening. Dit vee jou rekening uit, alles wat daarvoor op ons bedieners gestoor is, en die data op daardie toestel. Kanselleer eers ’n betaalde plan en voer ’n rugsteun uit as jy jou data later dalk wil hê: skrap kan nie ongedaan gemaak word nie.',
        ),
        LegalSection(
          'Ouderdom',
          '${_app} is vir mense van 16 jaar en ouer. As jy glo ’n kind het ’n rekening geskep, kontak ons ${_reachAf} en ons skrap dit.',
        ),
        LegalSection(
          'Veranderinge en kontak',
          'Ons kan hierdie beleid bywerk; die datum hierbo toon die nuutste weergawe. Vir enige privaatheidsvraag, kontak ons ${_reachAf}.',
        ),
      ];

  // ---- Terms (Afrikaans) ----
  static List<LegalSection> get _termsAf => <LegalSection>[
        LegalSection(
          'Aanvaarding',
          'Deur $_app te gebruik, stem jy in tot hierdie bepalings. As jy nie '
              'instem nie, moet asseblief nie die app gebruik nie.',
        ),
        LegalSection(
          'Wie dit mag gebruik',
          'Jy moet ten minste 16 jaar oud wees om $_app te gebruik. As jy \'n '
              'rekening skep, hou jou aanmeldbesonderhede veilig; jy is '
              'verantwoordelik vir wat met jou rekening gebeur.',
        ),
        const LegalSection(
          'Wat die diens is',
          '\'n Persoonlike hulpmiddel vir begroting en beplanning om inkomste, '
              'uitgawes, begrotings, doelwitte en verwante insigte te volg, met '
              'opsionele KI-hulp, strokie-skandering, sinchronisasie tussen '
              'toestelle en betaalde planne.',
        ),
        const LegalSection(
          'Beplanningshulpmiddels, nie professionele advies nie',
          'Begrotings, vooruitskattings, die zakat-berekening en die antwoorde '
              'van DGOTIX AI is beplanningshulpmiddels om jou te help besluit. '
              'Hulle is nie professionele finansiële, belasting- of godsdienstige '
              'advies nie. Laat godsdienstige verpligtinge soos zakat deur \'n '
              'gekwalifiseerde geleerde bevestig; raadpleeg \'n gekwalifiseerde '
              'adviseur vir groot finansiële besluite.',
        ),
        const LegalSection(
          'KI-funksies',
          'DGOTIX AI en strokie-skandering in die wolk gee outomatiese '
              'resultate om jou tyd te spaar; kontroleer belangrike syfers voordat'
              ' jy daarvolgens optree. Hierdie funksies is ingesluit binne '
              'redelike gebruiksperke wat van jou plan afhang, en kan aangepas '
              'word om die diens vinnig en betroubaar vir almal te hou.',
        ),
        const LegalSection(
          'Planne, fakturering en hernuwing',
          'Die basiese app is gratis. Betaalde planne (Pro) ontsluit hoër perke '
              'en ekstra funksies teen die pryse wat in die app gewys word. \'n '
              'Betaalde plan hernu outomaties elke faktuurtydperk (maandeliks of '
              'jaarliks) totdat jy kanselleer. Betalings word verwerk deur Whop, '
              'ons betaalvennoot (of deur PayPal as jy dit kies); enige toepaslike'
              ' belasting kan bygevoeg word en word altyd by die betaalblad gewys '
              'voordat jy betaal. Jy kan enige tyd kanselleer en behou toegang '
              'tot die einde van die tydperk wat jy reeds betaal het. As pryse of '
              'funksies verander, word die huidige bepalings altyd gewys voordat '
              'jy inteken.',
        ),
        const LegalSection(
          'Ons betaalvennoot: Whop',
          'SmartBudget word deur DGOTIX verkoop. Betaling en fakturering word '
              'deur Whop (whop.com) hanteer, wat die betaling via sy eie '
              'beveiligde betaalblad verwerk, die volle prys insluitend belasting '
              'wys voordat jy betaal, en vir jou die kwitansie stuur. Jy kan jou '
              'intekening in die app bestuur of kanselleer (Planne → Bestuur).',
        ),
        LegalSection(
          'Terugbetalingsbeleid',
          'Jy kan binne 7 dae ná enige betaling om enige rede volle terugbetaling vra: kontak ons $_reachAf'
              ' en ons betaal dit terug deur Whop (of PayPal). Ná 7 dae is betalings oor die algemeen nie terugbetaalbaar nie, tensy die wet anders vereis, aangesien jy toegang behou tot die einde van die betaalde tydperk. Jy kan enige tyd kanselleer om toekomstige hernuwings te stop.',
        ),
        const LegalSection(
          'Koepons',
          'Koepons is opsioneel en verander slegs die prys by betaling (of gee '
              '\'n proeftydperk). Elke kode het sy eie voorwaardes (geldigheid, '
              'gebruiksperke, een per klant) en kan teruggetrek word of verval. '
              'Hulle het geen kontantwaarde nie en kan nie gekombineer word nie, '
              'tensy anders vermeld.',
        ),
        const LegalSection(
          'Jou data en rugsteun',
          'Jy is verantwoordelik vir die akkuraatheid van die data wat jy '
              'invoer. Om jou data veilig tussen toestelle te hou, meld aan om dit'
              ' te sinchroniseer, of voer gereeld \'n rugsteun vanuit Instellings '
              'uit.',
        ),
        LegalSection(
          'Beskikbaarheid',
          'Ons werk daaraan om $_app beskikbaar en betroubaar te hou. Sover die '
              'wet dit toelaat, word die app “soos dit is” verskaf, sonder enige '
              'waarborge. Lewendige markdata, KI en betalings hang af van dienste '
              'van derde partye en kan soms vertraag of onbeskikbaar wees; so \'n '
              'onderbreking keer jou nooit om die basiese begrotingshulpmiddels '
              'te gebruik nie, wat ook vanlyn werk. Funksies kan mettertyd '
              'verander.',
        ),
        const LegalSection(
          'Beperking van aanspreeklikheid',
          'Sover die wet dit toelaat, is ons nie aanspreeklik vir indirekte of '
              'gevolglike skade nie, of vir besluite wat jy neem op grond van die '
              'syfers in die app nie. Niks in hierdie bepalings beperk regte wat '
              'jy as verbruiker het en waarvan nie afgewyk kan word nie.',
        ),
        const LegalSection(
          'Aanvaarbare gebruik',
          'Moenie die diens misbruik nie, moenie probeer om die sekuriteit of '
              'planperke te breek of te omseil nie, en moenie dit vir onwettige '
              'doeleindes gebruik nie.',
        ),
        LegalSection(
          'Ophou gebruik',
          'Jy kan enige tyd ophou om $_app te gebruik en jou rekening skrap. Ons'
              ' kan \'n rekening opskort wat hierdie bepalings oortree of die diens'
              ' of ander gebruikers in gevaar stel.',
        ),
        LegalSection(
          'Intellektuele eiendom',
          '$_brand, $_app en hul name, logo\'s en visuele identiteite, asook dié van enige toekomstige $_brand-produk, is handelsmerke (™) van $_brand. Die sagteware, bronkode, tegniese argitektuur, oorspronklike funksies en algoritmes, ontwerpe, koppelvlakke, ikone, grafika, tekste en dokumentasie behoort aan $_brand of word onder die nodige lisensies gebruik. Jy mag dit nie sonder vooraf skriftelike toestemming kopieer, herpubliseer, versprei, kommersieel benut of reproduseer nie, en ook nie die handelsmerke gebruik op \'n manier wat \'n verbintenis met of goedkeuring deur $_brand suggereer nie, behalwe soos die toepaslike reg toelaat. Jou persoonlike data, finansiële rekords en oorspronklike inhoud bly joune. Biblioteke, dienste, lettertipes en API\'s van derde partye bly onderhewig aan die lisensies en regte van hul eienaars. Die gebruik van die app verleen geen lisensie op, of oordrag van, enige intellektuele eiendomsregte nie, tensy uitdruklik vermeld. Om \'n vermoedelike skending te rapporteer, kontak ons $_reachAf. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'Veranderinge en kontak',
          'Ons kan hierdie bepalings bywerk en die datum van die nuutste '
              'weergawe wys; as jy die app ná \'n bywerking aanhou gebruik, stem '
              'jy in tot die hersiene bepalings. Kontak ons vir vrae $_reachAf.',
        ),
      ];

  // ---- Privacy (Persian) ----
  static List<LegalSection> get _privacyFa => <LegalSection>[
        LegalSection(
          'نمای کلی',
          'این سیاست به‌طور خلاصه توضیح می‌دهد ${_app} از ${_brand} چه چیزی نگه می‌دارد و چه اختیاراتی دارید. داده‌های مالی شما متعلق به شماست: ابتدا روی دستگاهتان ذخیره می‌شود و ما هرگز آن را نمی‌فروشیم، تبلیغ نشان نمی‌دهیم و شما را ردیابی نمی‌کنیم. برخی ویژگی‌های اختیاری فقط هنگام استفاده داده‌های مشخصی می‌فرستند، چنان‌که در ادامه آمده است.',
        ),
        LegalSection(
          'چه چیزی جمع‌آوری می‌کنیم',
          'آنچه وارد می‌کنید: درآمدها، هزینه‌ها، بودجه‌ها، اهداف، بدهی‌ها، کیف‌پول‌ها، دسته‌ها و ترجیحات شما. با حساب کاربری، همچنین ایمیل، اشتراک و میزان استفاده از DGOTIX AI و اسکن رسید، تا محدودیت‌های اشتراک اعمال شود. پرسش‌های شما از DGOTIX AI و تصاویر رسیدها را نگه نمی‌داریم؛ اگر پاسخی را گزارش کنید، آن را با یادداشتتان برای بررسی نگه می‌داریم.',
        ),
        LegalSection(
          'داده‌های شما کجاست',
          'ابتدا روی دستگاه شما، پس برنامه بدون حساب و اتصال کار می‌کند. اگر وارد شوید، یک نسخه در ابر امن ما همگام می‌شود تا داده‌ها را در دستگاه‌های دیگر داشته باشید؛ به حساب شما وابسته است و فقط شما به آن دسترسی دارید. می‌توانید همگام‌سازی را در تنظیمات خاموش کنید و داده‌ها را فقط روی این دستگاه نگه دارید.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI اختیاری است. وقتی پرسشی می‌پرسید، پرسش و خلاصه‌ای از ارقام شما (مجموع‌ها بر حسب ماه و دسته، بودجه‌ها، موجودی‌ها و اهداف — فقط مبالغ و تاریخ‌ها، هرگز یادداشت‌ها، توضیحات یا نام‌هایی که می‌گذارید) از طریق سرور ما به یک ارائه‌دهندهٔ هوش مصنوعی (Google، OpenAI یا Anthropic) فرستاده می‌شود تا پاسخ نوشته شود. داده‌های شما برای آموزش مدل‌های هوش مصنوعی استفاده نمی‌شود و پرسش شما را نگه نمی‌داریم. پاسخ‌ها خودکارند: پیش از اقدام، ارقام مهم را بررسی کنید.',
        ),
        LegalSection(
          'رسیدها',
          'رسیدها می‌توانند روی دستگاه شما خوانده شوند. اسکن ابری تصویر رسید را فقط برای خواندن به یک ارائه‌دهندهٔ هوش مصنوعی می‌فرستد؛ تصویر نگه داشته نمی‌شود.',
        ),
        LegalSection(
          'ورود صوتی',
          'ورود صوتی در ${_app} اختیاری است. در ورود صوتی، سرویس گفتار دستگاه شما طبق سیاست سازنده‌اش سخنانتان را به متن تبدیل می‌کند؛ ما فقط متن را دریافت می‌کنیم و هیچ ضبطی نگه نمی‌داریم.',
        ),
        LegalSection(
          'چه کسانی داده‌های شما را دریافت می‌کنند',
          'فقط آنچه یک ویژگی نیاز دارد و فقط هنگام استفاده: ارائه‌دهندگان میزبانی ابری و ایمیل ما (حساب‌ها، همگام‌سازی و ایمیل‌های ورود)؛ بررسی ضدربات هنگام ورود؛ ارائه‌دهندگان هوش مصنوعی بالا (DGOTIX AI و اسکن ابری)؛ و Whop یا PayPal اگر اشتراک بخرید — آن‌ها اطلاعات پرداخت را طبق سیاست خود جمع می‌کنند و ما هرگز کارت شما را نمی‌بینیم. نرخ‌های زنده بدون هیچ دادهٔ شخصی دریافت می‌شوند.',
        ),
        LegalSection(
          'امنیت',
          'اتصال‌ها رمزگذاری شده‌اند، دادهٔ هر حساب جداست تا فقط صاحبش بتواند بخواند، و می‌توانید برنامه را با رمز یا اثر انگشت قفل کنید.',
        ),
        LegalSection(
          'کارهایی که هرگز نمی‌کنیم',
          'داده‌های شما را نمی‌فروشیم یا اجاره نمی‌دهیم، تبلیغ نشان نمی‌دهیم و فعالیت مالی شما را برای تحلیل ردیابی نمی‌کنیم.',
        ),
        LegalSection(
          'مدت نگهداری داده‌ها',
          'داده‌های روی دستگاه تا زمانی که آن‌ها را حذف کنید یا برنامه را پاک کنید باقی می‌مانند. حساب و داده‌های همگام‌شده تا وقتی حساب وجود دارد نگه داشته و با حذف آن پاک می‌شوند. ارائه‌دهندگان پرداخت سوابق صورت‌حسابی را که قانون لازم می‌داند نگه می‌دارند.',
        ),
        LegalSection(
          'حقوق شما',
          'می‌توانید هر زمان داده‌هایتان را در برنامه ببینید، اصلاح و صادر کنید، همگام‌سازی را خاموش کنید و حسابتان را حذف کنید. برای هر درخواست دیگری دربارهٔ داده‌های شخصی‌تان (دسترسی، اصلاح، حذف یا اعتراض) با ما ${_reachFa} تماس بگیرید؛ به‌سرعت پاسخ می‌دهیم.',
        ),
        LegalSection(
          'حذف حساب',
          'تنظیمات ← امنیت و حریم خصوصی ← حذف حساب من. این کار حساب شما، هرچه برای آن روی سرورهای ما ذخیره شده و داده‌های آن دستگاه را پاک می‌کند. ابتدا اشتراک پولی را لغو کنید و اگر ممکن است بعداً داده‌ها را بخواهید پشتیبان بگیرید: حذف بازگشت‌ناپذیر است.',
        ),
        LegalSection(
          'سن',
          '${_app} برای افراد ۱۶ سال به بالاست. اگر فکر می‌کنید کودکی حساب ساخته است، با ما ${_reachFa} تماس بگیرید تا آن را حذف کنیم.',
        ),
        LegalSection(
          'تغییرات و تماس',
          'ممکن است این سیاست را به‌روز کنیم؛ تاریخ بالا آخرین نسخه را نشان می‌دهد. برای هر پرسش دربارهٔ حریم خصوصی، با ما ${_reachFa} تماس بگیرید.',
        ),
      ];

  // ---- Terms (Persian) ----
  static List<LegalSection> get _termsFa => <LegalSection>[
        LegalSection(
          'پذیرش',
          'با استفاده از $_app این شرایط را می‌پذیرید. اگر نمی‌پذیرید، لطفاً از '
              'برنامه استفاده نکنید.',
        ),
        LegalSection(
          'چه کسی می‌تواند استفاده کند',
          'برای استفاده از $_app باید دست‌کم 16 سال داشته باشید. اگر حساب '
              'می‌سازید، اطلاعات ورود را امن نگه دارید؛ شما مسئول آنچه در حسابتان '
              'رخ می‌دهد هستید.',
        ),
        const LegalSection(
          'سرویس چیست',
          'ابزاری شخصی برای بودجه‌بندی و برنامه‌ریزی، برای پیگیری درآمد، هزینه، '
              'بودجه، اهداف و بینش‌های مرتبط، همراه با کمک اختیاری هوش مصنوعی، اسکن'
              ' رسید، همگام‌سازی بین دستگاه‌ها و طرح‌های پولی.',
        ),
        const LegalSection(
          'ابزار برنامه‌ریزی، نه مشاوره حرفه‌ای',
          'بودجه‌ها، پیش‌بینی‌ها، محاسبه زکات و پاسخ‌های DGOTIX AI ابزارهای '
              'برنامه‌ریزی برای کمک به تصمیم‌گیری شما هستند. مشاوره حرفه‌ای مالی، '
              'مالیاتی یا دینی نیستند. تکالیف دینی مانند زکات را با یک عالم آگاه '
              'تأیید کنید و برای تصمیم‌های مالی بزرگ با یک مشاور واجد شرایط مشورت '
              'کنید.',
        ),
        const LegalSection(
          'امکانات هوش مصنوعی',
          'DGOTIX AI و اسکن ابری رسید نتایج خودکار می‌دهند تا در وقت شما صرفه‌جویی'
              ' شود؛ پیش از عمل ارقام مهم را بررسی کنید. این امکانات در محدوده '
              'مصرف معقولی که به طرح شما بستگی دارد گنجانده شده‌اند و ممکن است برای'
              ' سریع و قابل اعتماد ماندن سرویس برای همه تنظیم شوند.',
        ),
        const LegalSection(
          'طرح‌ها، صورت‌حساب و تمدید',
          'برنامه پایه رایگان است. طرح‌های پولی (Pro) محدودیت‌های بالاتر و '
              'امکانات بیشتر را با قیمت‌های نمایش‌داده‌شده در برنامه باز می‌کنند. '
              'طرح پولی هر دوره صورت‌حساب (ماهانه یا سالانه) خودکار تمدید می‌شود '
              'تا وقتی لغوش کنید. پرداخت‌ها توسط Whop، همکار پرداخت ما (یا PayPal '
              'اگر انتخابش کنید)، پردازش می‌شوند؛ مالیات مربوط ممکن است اضافه شود '
              'و همیشه پیش از پرداخت در صفحه پرداخت نمایش داده می‌شود. هر زمان '
              'می‌توانید لغو کنید و تا پایان دوره‌ای که پرداخته‌اید دسترسی دارید. '
              'اگر قیمت‌ها یا امکانات تغییر کنند، شرایط فعلی همیشه پیش از اشتراک '
              'نمایش داده می‌شود.',
        ),
        const LegalSection(
          'همکار پرداخت ما: Whop',
          'SmartBudget را DGOTIX می‌فروشد. پرداخت و صورت‌حساب را Whop (whop.com)'
              ' انجام می‌دهد که پرداخت را از طریق صفحه امن خودش پردازش می‌کند، قیمت'
              ' کامل با مالیات را پیش از پرداخت نشان می‌دهد و رسید را برایتان '
              'می‌فرستد. می‌توانید اشتراک را در برنامه مدیریت یا لغو کنید (طرح‌ها '
              '← مدیریت).',
        ),
        LegalSection(
          'سیاست بازپرداخت',
          'می‌توانید ظرف ۷ روز پس از هر پرداخت، به هر دلیلی، بازپرداخت کامل بخواهید: با ما $_reachFa'
              ' تماس بگیرید و ما مبلغ را از طریق Whop (یا PayPal) بازمی‌گردانیم. پس از ۷ روز، پرداخت‌ها معمولاً بازپرداخت نمی‌شوند، مگر آنکه قانون خلاف آن را الزام کند، زیرا دسترسی شما تا پایان دوره پرداخت‌شده حفظ می‌شود. هر زمان می‌توانید لغو کنید تا تمدیدهای بعدی متوقف شود.',
        ),
        const LegalSection(
          'کدهای تخفیف',
          'کدهای تخفیف اختیاری‌اند و فقط قیمت پرداخت را تغییر می‌دهند (یا دوره '
              'آزمایشی می‌دهند). هر کد شرایط خود را دارد (اعتبار، سقف استفاده، یکی'
              ' برای هر مشتری) و ممکن است لغو یا منقضی شود. ارزش نقدی ندارند و جز '
              'در صورت ذکر، قابل ترکیب نیستند.',
        ),
        const LegalSection(
          'داده‌ها و پشتیبان شما',
          'درستی داده‌هایی که وارد می‌کنید با شماست. برای امن ماندن داده‌ها بین '
              'دستگاه‌ها وارد شوید تا همگام شوند، یا به‌طور منظم از تنظیمات پشتیبان'
              ' بگیرید.',
        ),
        LegalSection(
          'دسترس‌پذیری',
          'می‌کوشیم $_app در دسترس و قابل اعتماد بماند. تا جایی که قانون اجازه '
              'دهد، برنامه «همان‌گونه که هست» و بدون هیچ ضمانتی ارائه می‌شود. داده '
              'زنده بازار، هوش مصنوعی و پرداخت‌ها به سرویس‌های اشخاص ثالث بستگی '
              'دارند و ممکن است گاهی با تأخیر یا در دسترس نباشند؛ چنین وقفه‌ای هرگز'
              ' مانع استفاده از ابزارهای پایه بودجه نمی‌شود که آفلاین هم کار '
              'می‌کنند. امکانات ممکن است با گذشت زمان تغییر کنند.',
        ),
        const LegalSection(
          'محدودیت مسئولیت',
          'تا جایی که قانون اجازه دهد، مسئول خسارت غیرمستقیم یا تبعی، یا '
              'تصمیم‌هایی که بر اساس ارقام برنامه می‌گیرید، نیستیم. هیچ چیز در این'
              ' شرایط حقوقی را که به‌عنوان مصرف‌کننده دارید و قابل سلب نیست محدود '
              'نمی‌کند.',
        ),
        const LegalSection(
          'استفاده مجاز',
          'از سرویس سوءاستفاده نکنید، برای شکستن یا دور زدن امنیت یا محدودیت‌های'
              ' طرح تلاش نکنید و از آن برای مقاصد غیرقانونی استفاده نکنید.',
        ),
        LegalSection(
          'توقف استفاده',
          'هر زمان می‌توانید استفاده از $_app را متوقف و حساب خود را حذف کنید. '
              'ممکن است حسابی را که این شرایط را نقض کند یا سرویس یا کاربران دیگر '
              'را به خطر بیندازد تعلیق کنیم.',
        ),
        LegalSection(
          'مالکیت فکری',
          '$_brand، $_app و نام‌ها، لوگوها و هویت‌های بصری آن‌ها، و نیز هر محصول آینده $_brand، علائم تجاری (™) $_brand هستند. نرم‌افزار، کد منبع، معماری فنی، ویژگی‌ها و الگوریتم‌های اصلی، طراحی‌ها، رابط‌ها، نمادها، گرافیک‌ها، متن‌ها و مستندات متعلق به $_brand هستند یا تحت مجوزهای لازم استفاده می‌شوند. بدون اجازه کتبی قبلی نمی‌توانید آن‌ها را کپی، بازنشر، توزیع، بهره‌برداری تجاری یا بازتولید کنید، یا از علائم تجاری به گونه‌ای استفاده کنید که وابستگی به $_brand یا تأیید آن را القا کند، مگر تا حدی که قانون حاکم اجازه دهد. داده‌های شخصی، سوابق مالی و محتوای اصلی شما متعلق به خودتان باقی می‌ماند. کتابخانه‌ها، سرویس‌ها، قلم‌ها و APIهای اشخاص ثالث تابع مجوزها و حقوق صاحبانشان هستند. استفاده از برنامه هیچ مجوز یا انتقال حقوق مالکیت فکری را اعطا نمی‌کند، مگر آنچه صراحتاً ذکر شده باشد. برای گزارش نقض احتمالی، با ما $_reachFa تماس بگیرید. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'تغییرات و تماس',
          'ممکن است این شرایط را به‌روز کنیم و تاریخ آخرین نسخه را نشان دهیم؛ '
              'اگر پس از به‌روزرسانی به استفاده ادامه دهید، شرایط بازبینی‌شده را '
              'می‌پذیرید. برای پرسش $_reachFa با ما تماس بگیرید.',
        ),
      ];

  // ---- Privacy (Hindi) ----
  static List<LegalSection> get _privacyHi => <LegalSection>[
        LegalSection(
          'अवलोकन',
          'यह नीति संक्षेप में बताती है कि ${_brand} का ${_app} क्या रखता है और आपके पास क्या विकल्प हैं। आपका वित्तीय डेटा आपका है: यह पहले आपके डिवाइस पर सहेजा जाता है, और हम इसे कभी नहीं बेचते, विज्ञापन नहीं दिखाते और आपको ट्रैक नहीं करते। कुछ वैकल्पिक सुविधाएँ केवल उपयोग करने पर ही विशिष्ट डेटा भेजती हैं, जैसा नीचे बताया गया है।',
        ),
        LegalSection(
          'हम क्या एकत्र करते हैं',
          'जो आप दर्ज करते हैं: आय, खर्च, बजट, लक्ष्य, कर्ज़, वॉलेट, श्रेणियाँ और आपकी पसंद। खाते के साथ आपका ईमेल, आपका प्लान और DGOTIX AI व रसीद स्कैनिंग का उपयोग भी, ताकि प्लान की सीमाएँ लागू हों। हम DGOTIX AI से आपके प्रश्न और रसीदों की छवियाँ नहीं रखते; यदि आप किसी उत्तर की रिपोर्ट करें, तो समीक्षा के लिए उसे आपकी टिप्पणी के साथ रखते हैं।',
        ),
        LegalSection(
          'आपका डेटा कहाँ है',
          'पहले आपके डिवाइस पर, इसलिए ऐप बिना खाते और कनेक्शन के काम करता है। साइन इन करने पर एक प्रति हमारे सुरक्षित क्लाउड में सिंक होती है ताकि डेटा आपके अन्य डिवाइसों पर मिले; यह आपके खाते से जुड़ी है और केवल आप ही इसे देख सकते हैं। आप सेटिंग्स में सिंक बंद करके डेटा केवल इसी डिवाइस पर रख सकते हैं।',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI वैकल्पिक है। प्रश्न पूछने पर प्रश्न और आपके आंकड़ों का सारांश (महीने और श्रेणी के अनुसार योग, बजट, शेष राशि और लक्ष्य — केवल राशियाँ और तिथियाँ, कभी आपके नोट्स, विवरण या आपके दिए नाम नहीं) हमारे सर्वर के माध्यम से एक AI प्रदाता (Google, OpenAI या Anthropic) को उत्तर लिखने के लिए भेजा जाता है। आपका डेटा AI मॉडलों को प्रशिक्षित करने में उपयोग नहीं होता और हम आपका प्रश्न नहीं रखते। उत्तर स्वचालित हैं: कार्य करने से पहले महत्वपूर्ण आंकड़े जाँचें।',
        ),
        LegalSection(
          'रसीदें',
          'रसीदें आपके डिवाइस पर पढ़ी जा सकती हैं। क्लाउड स्कैनिंग रसीद की छवि केवल पढ़ने के लिए AI प्रदाता को भेजती है; छवि नहीं रखी जाती।',
        ),
        LegalSection(
          'आवाज़ से प्रविष्टि',
          '${_app} में आवाज़ से प्रविष्टि वैकल्पिक है। आवाज़ से प्रविष्टि में आपके डिवाइस की वाक् सेवा अपने निर्माता की नीति के अनुसार आपके शब्दों को पाठ में बदलती है; हमें केवल पाठ मिलता है और कोई रिकॉर्डिंग नहीं रखी जाती।',
        ),
        LegalSection(
          'आपका डेटा किसे मिलता है',
          'केवल वही जो किसी सुविधा को चाहिए, और केवल उपयोग करने पर: हमारे क्लाउड होस्टिंग और ईमेल प्रदाता (खाते, सिंक और साइन-इन ईमेल); साइन-इन पर बॉट-सुरक्षा जाँच; ऊपर बताए AI प्रदाता (DGOTIX AI और क्लाउड स्कैनिंग); और प्लान खरीदने पर Whop या PayPal — वे अपनी नीतियों के तहत भुगतान विवरण लेते हैं, हम आपका कार्ड कभी नहीं देखते। लाइव दरें आपके किसी व्यक्तिगत डेटा के बिना ली जाती हैं।',
        ),
        LegalSection(
          'सुरक्षा',
          'कनेक्शन एन्क्रिप्टेड हैं, हर खाते का डेटा अलग रखा जाता है ताकि केवल उसका मालिक पढ़ सके, और आप ऐप को PIN या फ़िंगरप्रिंट से लॉक कर सकते हैं।',
        ),
        LegalSection(
          'जो हम कभी नहीं करते',
          'हम आपका डेटा नहीं बेचते या किराये पर नहीं देते, विज्ञापन नहीं दिखाते और विश्लेषण के लिए आपकी वित्तीय गतिविधि ट्रैक नहीं करते।',
        ),
        LegalSection(
          'डेटा कितने समय रखा जाता है',
          'डिवाइस पर डेटा तब तक रहता है जब तक आप उसे हटाएँ या ऐप न निकालें। आपका खाता और सिंक डेटा खाता रहने तक रखा जाता है और खाता हटाने पर मिटा दिया जाता है। भुगतान प्रदाता कानून द्वारा आवश्यक बिलिंग रिकॉर्ड रखते हैं।',
        ),
        LegalSection(
          'आपके अधिकार',
          'आप ऐप में कभी भी अपना डेटा देख, सुधार और निर्यात कर सकते हैं, सिंक बंद कर सकते हैं और खाता हटा सकते हैं। अपने व्यक्तिगत डेटा के बारे में किसी अन्य अनुरोध (पहुँच, सुधार, हटाना या आपत्ति) के लिए हमसे ${_reachHi} संपर्क करें; हम जल्दी उत्तर देते हैं।',
        ),
        LegalSection(
          'खाता हटाना',
          'सेटिंग्स → सुरक्षा और गोपनीयता → मेरा खाता हटाएँ। इससे आपका खाता, हमारे सर्वरों पर उसके लिए सहेजा सब कुछ और उस डिवाइस का डेटा मिट जाता है। पहले कोई भी सशुल्क प्लान रद्द करें और यदि बाद में डेटा चाहिए हो तो बैकअप निर्यात करें: हटाना वापस नहीं होता।',
        ),
        LegalSection(
          'आयु',
          '${_app} 16 वर्ष और उससे अधिक आयु के लोगों के लिए है। यदि आपको लगे कि किसी बच्चे ने खाता बनाया है, तो हमसे ${_reachHi} संपर्क करें, हम उसे हटा देंगे।',
        ),
        LegalSection(
          'बदलाव और संपर्क',
          'हम यह नीति अपडेट कर सकते हैं; ऊपर की तिथि नवीनतम संस्करण दिखाती है। गोपनीयता के किसी प्रश्न के लिए हमसे ${_reachHi} संपर्क करें।',
        ),
      ];

  // ---- Terms (Hindi) ----
  static List<LegalSection> get _termsHi => <LegalSection>[
        LegalSection(
          'स्वीकृति',
          '$_app इस्तेमाल करके आप इन शर्तों से सहमत होते हैं। अगर सहमत नहीं हैं,'
              ' तो कृपया ऐप इस्तेमाल न करें।',
        ),
        LegalSection(
          'कौन इस्तेमाल कर सकता है',
          '$_app इस्तेमाल करने के लिए आपकी उम्र कम से कम 16 साल होनी चाहिए। अगर '
              'आप खाता बनाते हैं, तो अपनी साइन-इन जानकारी सुरक्षित रखें; आपके खाते'
              ' में जो होता है उसकी ज़िम्मेदारी आपकी है।',
        ),
        const LegalSection(
          'सेवा क्या है',
          'आमदनी, ख़र्च, बजट, लक्ष्य और उनसे जुड़ी जानकारी ट्रैक करने का एक '
              'व्यक्तिगत बजट और योजना उपकरण, वैकल्पिक AI मदद, रसीद स्कैन, '
              'डिवाइसों के बीच सिंक और भुगतान वाले प्लान के साथ।',
        ),
        const LegalSection(
          'योजना के उपकरण, पेशेवर सलाह नहीं',
          'बजट, पूर्वानुमान, ज़कात की गणना और DGOTIX AI के जवाब आपको फ़ैसला '
              'करने में मदद के लिए योजना के उपकरण हैं। ये पेशेवर वित्तीय, टैक्स या'
              ' धार्मिक सलाह नहीं हैं। ज़कात जैसे धार्मिक दायित्व किसी योग्य आलिम '
              'से पुष्ट करें; बड़े वित्तीय फ़ैसलों के लिए किसी योग्य सलाहकार से '
              'सलाह लें।',
        ),
        const LegalSection(
          'AI सुविधाएँ',
          'DGOTIX AI और क्लाउड रसीद स्कैन आपका समय बचाने के लिए स्वचालित नतीजे '
              'देते हैं; उन पर अमल से पहले ज़रूरी अंक जाँचें। ये सुविधाएँ आपके '
              'प्लान पर निर्भर उचित इस्तेमाल की सीमाओं में शामिल हैं, और सेवा को '
              'सबके लिए तेज़ और भरोसेमंद रखने के लिए बदली जा सकती हैं।',
        ),
        const LegalSection(
          'प्लान, बिलिंग और नवीनीकरण',
          'बुनियादी ऐप मुफ़्त है। भुगतान वाले प्लान (Pro) ऐप में दिखाए दामों पर '
              'ऊँची सीमाएँ और अतिरिक्त सुविधाएँ खोलते हैं। भुगतान वाला प्लान हर '
              'बिलिंग अवधि (मासिक या वार्षिक) में अपने आप नवीनीकृत होता है जब तक आप'
              ' रद्द न करें। भुगतान Whop, हमारे भुगतान साझेदार (या चुनने पर '
              'PayPal), द्वारा प्रोसेस होते हैं; लागू टैक्स जुड़ सकते हैं और भुगतान'
              ' से पहले चेकआउट पर हमेशा दिखते हैं। आप कभी भी रद्द कर सकते हैं और '
              'जिस अवधि का भुगतान कर चुके हैं उसके अंत तक पहुँच बनी रहती है। अगर '
              'दाम या सुविधाएँ बदलती हैं, तो सदस्यता से पहले मौजूदा शर्तें हमेशा '
              'दिखाई जाती हैं।',
        ),
        const LegalSection(
          'हमारा भुगतान साझेदार: Whop',
          'SmartBudget को DGOTIX बेचता है। चेकआउट और बिलिंग Whop (whop.com) संभालता'
              ' है, जो अपने सुरक्षित चेकआउट से भुगतान प्रोसेस करता है, भुगतान से '
              'पहले टैक्स सहित पूरा दाम दिखाता है और आपको रसीद भेजता है। आप ऐप में'
              ' सदस्यता प्रबंधित या रद्द कर सकते हैं (प्लान → प्रबंधन)।',
        ),
        LegalSection(
          'रिफ़ंड नीति',
          'आप किसी भी भुगतान के 7 दिनों के भीतर, किसी भी कारण से, पूरा रिफ़ंड माँग सकते हैं: हमसे $_reachHi'
              ' संपर्क करें और हम Whop (या PayPal) के ज़रिए राशि लौटा देंगे। 7 दिनों के बाद भुगतान आम तौर पर वापस नहीं होते, सिवाय इसके कि क़ानून कुछ और अपेक्षित करे, क्योंकि आपकी चुकाई गई अवधि के अंत तक आपकी पहुँच बनी रहती है। आगे के नवीनीकरण रोकने के लिए आप कभी भी रद्द कर सकते हैं।',
        ),
        const LegalSection(
          'कूपन',
          'कूपन वैकल्पिक हैं और सिर्फ़ चेकआउट का दाम बदलते हैं (या ट्रायल देते '
              'हैं)। हर कोड की अपनी शर्तें होती हैं (वैधता, इस्तेमाल की सीमा, हर '
              'ग्राहक के लिए एक) और वापस लिया या समाप्त हो सकता है। इनका कोई नक़द '
              'मूल्य नहीं और अलग से न कहा जाए तो जोड़े नहीं जा सकते।',
        ),
        const LegalSection(
          'आपका डेटा और बैकअप',
          'आप जो डेटा लिखते हैं उसकी सटीकता की ज़िम्मेदारी आपकी है। डिवाइसों के '
              'बीच डेटा सुरक्षित रखने के लिए साइन इन करके सिंक करें, या सेटिंग्स से'
              ' नियमित बैकअप निकालें।',
        ),
        LegalSection(
          'उपलब्धता',
          'हम $_app को उपलब्ध और भरोसेमंद रखने की कोशिश करते हैं। क़ानून जितनी '
              'अनुमति दे, ऐप “जैसा है” बिना किसी तरह की वारंटी के दिया जाता है। '
              'लाइव बाज़ार डेटा, AI और भुगतान तीसरे पक्ष की सेवाओं पर निर्भर हैं और'
              ' कभी देर से या अनुपलब्ध हो सकते हैं; ऐसी रुकावट आपको बुनियादी बजट '
              'उपकरण इस्तेमाल करने से कभी नहीं रोकती, जो ऑफ़लाइन भी चलते हैं। '
              'सुविधाएँ समय के साथ बदल सकती हैं।',
        ),
        const LegalSection(
          'दायित्व की सीमा',
          'क़ानून जितनी अनुमति दे, हम अप्रत्यक्ष या परिणामी नुक़सान के लिए, या ऐप'
              ' के अंकों के आधार पर लिए आपके फ़ैसलों के लिए ज़िम्मेदार नहीं हैं। इन'
              ' शर्तों में कुछ भी उपभोक्ता के रूप में आपके उन अधिकारों को सीमित नहीं'
              ' करता जिन्हें छोड़ा नहीं जा सकता।',
        ),
        const LegalSection(
          'स्वीकार्य इस्तेमाल',
          'सेवा का दुरुपयोग न करें, सुरक्षा या प्लान की सीमाएँ तोड़ने या उनसे बचने'
              ' की कोशिश न करें, और इसे ग़ैरक़ानूनी कामों के लिए इस्तेमाल न करें।',
        ),
        LegalSection(
          'इस्तेमाल बंद करना',
          'आप कभी भी $_app इस्तेमाल करना बंद करके अपना खाता हटा सकते हैं। हम ऐसा'
              ' खाता निलंबित कर सकते हैं जो इन शर्तों को तोड़े या सेवा या दूसरे '
              'उपयोगकर्ताओं को ख़तरे में डाले।',
        ),
        LegalSection(
          'बौद्धिक संपदा',
          '$_brand, $_app और उनके नाम, लोगो और विज़ुअल पहचान, साथ ही $_brand के किसी भी भावी उत्पाद के, $_brand के ट्रेडमार्क (™) हैं। सॉफ़्टवेयर, सोर्स कोड, तकनीकी संरचना, मौलिक फ़ीचर और एल्गोरिदम, डिज़ाइन, इंटरफ़ेस, आइकन, ग्राफ़िक्स, टेक्स्ट और दस्तावेज़ $_brand के स्वामित्व में हैं या आवश्यक लाइसेंस के तहत उपयोग किए जाते हैं। पूर्व लिखित अनुमति के बिना आप इन्हें कॉपी, पुनः प्रकाशित, वितरित, व्यावसायिक रूप से उपयोग या पुनरुत्पादित नहीं कर सकते, न ही ट्रेडमार्क का ऐसा उपयोग कर सकते हैं जिससे $_brand से जुड़ाव या उसका समर्थन लगे, सिवाय उसके जिसकी लागू क़ानून अनुमति देता है। आपका निजी डेटा, वित्तीय रिकॉर्ड और मौलिक सामग्री आपकी ही रहती है। तृतीय-पक्ष लाइब्रेरी, सेवाएँ, फ़ॉन्ट और API अपने मालिकों के लाइसेंस और अधिकारों के अधीन हैं। ऐप का उपयोग किसी भी बौद्धिक संपदा अधिकार का लाइसेंस या हस्तांतरण नहीं देता, सिवाय जहाँ स्पष्ट रूप से कहा गया हो। किसी संदिग्ध उल्लंघन की सूचना देने के लिए हमसे $_reachHi संपर्क करें। © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          'बदलाव और संपर्क',
          'हम ये शर्तें अपडेट कर सकते हैं और नवीनतम संस्करण की तारीख़ दिखाएँगे; '
              'अपडेट के बाद ऐप इस्तेमाल करते रहने पर आप संशोधित शर्तों से सहमत होते'
              ' हैं। सवालों के लिए $_reachHi हमसे संपर्क करें।',
        ),
      ];
  // ---- Privacy (Chinese) ----
  static List<LegalSection> get _privacyZh => <LegalSection>[
        LegalSection(
          '概述',
          '本政策简要说明 ${_brand} 的 ${_app} 会保存什么，以及你有哪些选择。你的财务数据属于你：它们首先保存在你的设备上，我们从不出售、不展示广告、也不追踪你。少数可选功能只在你使用时才发送特定数据，详见下文。',
        ),
        LegalSection(
          '我们收集什么',
          '你输入的内容：收入、支出、预算、目标、债务、钱包、分类和偏好设置。若创建账户，还包括你的邮箱、你的方案，以及 DGOTIX AI 和小票扫描的使用量，以便执行方案的限额。我们不保存你向 DGOTIX AI 提出的问题，也不保存小票图片；若你举报某个回答，我们会连同你的备注保存该回答以便审核。',
        ),
        LegalSection(
          '你的数据存放在哪里',
          '首先在你的设备上，因此无需账户或网络也能使用。登录后，一份副本会同步到我们安全的云端，让你在其他设备上找到数据；它与你的账户绑定，只有你能访问。你可以在设置中关闭同步，只把数据留在本设备上。',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI 为可选功能。当你提问时，问题和你的数字摘要（按月和分类的合计、预算、余额和目标——只有金额和日期，绝不包含你的备注、描述或你起的名字）会经由我们的服务器发送给一家 AI 服务商（Google、OpenAI 或 Anthropic）来生成回答。你的数据不会用于训练 AI 模型，我们也不保存你的问题。回答为自动生成：行动前请核对重要数字。',
        ),
        LegalSection(
          '小票',
          '小票可以在你的设备上识别。云端扫描只是为了识别，才把小票图片发送给 AI 服务商；图片不会保存。',
        ),
        LegalSection(
          '语音输入',
          '${_app} 的语音输入为可选功能。使用语音输入时，你设备的语音服务按其厂商的政策把话语转为文字；我们只收到文字，不保存任何录音。你随时可以不用麦克风，改为手动输入；在系统设置中也可以随时收回麦克风权限。只有在你点按麦克风按钮之后，应用才会开始听写；再次点按或说完后即停止。',
        ),
        LegalSection(
          '谁会收到你的数据',
          '只有功能所需的内容，并且只在你使用时：我们的云托管和邮件服务商（账户、同步和登录邮件）；登录时的防机器人验证；上述 AI 服务商（DGOTIX AI 和云端扫描）；以及你购买方案时的 Whop 或 PayPal——它们依各自政策收集付款信息，我们从不会看到你的银行卡。实时汇率和价格的获取不含任何个人数据。',
        ),
        LegalSection(
          '安全',
          '连接经过加密，每个账户的数据彼此隔离，只有本人能读取；你还可以用 PIN 或指纹锁定应用。',
        ),
        LegalSection(
          '我们绝不做的事',
          '我们不出售或出租你的数据，不展示广告，也不为分析而追踪你的财务活动。',
        ),
        LegalSection(
          '数据保留多久',
          '设备上的数据会一直保留，直到你删除它或卸载应用。你的账户和同步数据在账户存在期间保留，删除账户时一并清除。支付服务商会保留法律要求的账单记录。',
        ),
        LegalSection(
          '你的权利',
          '你随时可以在应用中查看、更正和导出数据，关闭同步并删除账户。关于个人数据的其他任何请求（访问、更正、删除或反对），请通过 ${_reachZh} 联系我们；我们会尽快回复。',
        ),
        LegalSection(
          '删除你的账户',
          '设置 → 安全和隐私 → 删除我的账户。这会清除你的账户、我们服务器上为它保存的一切，以及该设备上的数据。请先取消付费方案；如果以后可能还需要数据，请先导出备份：删除无法撤销。',
        ),
        LegalSection(
          '年龄',
          '${_app} 面向 16 岁及以上的用户。若你认为有儿童创建了账户，请通过 ${_reachZh} 联系我们，我们会将其删除。',
        ),
        LegalSection(
          '变更与联系',
          '我们可能会更新本政策；上方日期为最新版本。如有任何隐私问题，请通过 ${_reachZh} 联系我们。',
        ),
      ];

  // ---- Terms (Chinese) ----
  static List<LegalSection> get _termsZh => <LegalSection>[
        LegalSection(
          '接受条款',
          '使用 $_app 即表示你同意这些条款。如果你不同意，请不要'
              '使用本应用。',
        ),
        LegalSection(
          '谁可以使用',
          '你必须年满 16 岁才能使用 $_app。如果你创建账户，请'
              '妥善保管你的登录信息；你需要对账户中发生的一切负责。',
        ),
        const LegalSection(
          '服务内容',
          '一款个人预算和规划工具，用于跟踪收入、支出、预算、目标及相关'
              '信息，并提供可选的 AI 帮助、收据扫描、多设备同步和付费方'
              '案。',
        ),
        const LegalSection(
          '规划工具，而非专业建议',
          '预算、预测、天课计算和 DGOTIX AI 的回答都是帮助你'
              '做决定的规划工具。它们不是专业的财务、税务或宗教建议。天课等'
              '宗教义务请向合格的学者确认；重大财务决定请咨询合格的顾问。',
        ),
        const LegalSection(
          'AI 功能',
          'DGOTIX AI 和云端收据扫描提供自动化结果来节省你的时'
              '间；在据此行动前请核对重要数字。这些功能受你方案的合理使用额'
              '度限制，并可能为了让服务对所有人保持快速可靠而调整。',
        ),
        const LegalSection(
          '方案、计费与续订',
          '基础应用是免费的。付费方案（Pro）按应用中显示的价格解锁更'
              '高额度和更多功能。付费方案会在每个计费周期（每月或每年）自动'
              '续订，直到你取消为止。付款由我们的支付合作伙伴 Whop（或'
              '你选择的 PayPal）处理；可能会加收适用的税费，并且在付'
              '款前总会在结账页面显示。你可以随时取消，并在已付款周期结束前'
              '继续使用。如果价格或功能发生变化，订阅前总会显示当前条款。',
        ),
        const LegalSection(
          '我们的支付合作伙伴：Whop',
          'SmartBudget 由 DGOTIX 销售。结账和计费由'
              ' Whop（whop.com）处理，它通过自己的安全结账页面'
              '处理付款，在付款前显示含税的完整价格，并向你发送收据。你可以'
              '在应用中管理或取消订阅（方案 → 管理）。',
        ),
        LegalSection(
          '退款政策',
          '你可以在任何一笔扣款后的 7 天内，因任何原因申请全额退款：请$_reachZh'
              '联系我们，我们将通过 Whop（或 PayPal）退款。超过 7 天后，付款通常不予退款（法律另有规定的除外），因为你可在已付费的期限结束前继续使用。你可以随时取消以停止之后的续费。',
        ),
        const LegalSection(
          '优惠码',
          '优惠码是可选的，只改变结账价格（或提供试用）。每个优惠码都有'
              '自己的条件（有效期、使用次数上限、每位客户限用一次），并可能'
              '被撤回或过期。优惠码没有现金价值，除非另有说明，不能叠加使用。',
        ),
        const LegalSection(
          '你的数据和备份',
          '你需要对你输入的数据的准确性负责。为了在多台设备之间保护数据，'
              '请登录并同步，或定期在设置中导出备份。',
        ),
        LegalSection(
          '可用性',
          '我们努力让 $_app 保持可用和可靠。在法律允许的范围内，'
              '应用按“现状”提供，不附带任何形式的保证。实时市场数据、'
              'AI 和付款依赖第三方服务，有时可能延迟或不可用；这类中断绝'
              '不会妨碍你使用离线也能运行的基础预算工具。功能可能会随时间变'
              '化。',
        ),
        const LegalSection(
          '责任限制',
          '在法律允许的范围内，我们不对间接或后果性损失负责，也不对你根'
              '据应用中的数字所做的决定负责。这些条款中的任何内容都不会限制'
              '你作为消费者不可放弃的权利。',
        ),
        const LegalSection(
          '可接受的使用',
          '不得滥用服务，不得试图破坏或绕过安全措施或方案额度，也不得将'
              '其用于非法活动。',
        ),
        LegalSection(
          '停止使用',
          '你可以随时停止使用 $_app 并删除你的账户。对于违反这些'
              '条款或危及服务或其他用户的账户，我们可能会暂停其使用。',
        ),
        LegalSection(
          '知识产权',
          '$_brand、$_app 及其名称、标志和视觉形象，以及 $_brand 未来任何产品的上述要素，均为 $_brand 的商标（™）。软件、源代码、技术架构、原创功能与算法、设计、界面、图标、图形、文字和文档归 $_brand 所有，或依必要许可使用。未经事先书面许可，你不得复制、重新发布、分发、商业利用或复制再现上述内容，也不得以暗示与 $_brand 有关联或获其认可的方式使用其商标，适用法律允许的情形除外。你的个人数据、财务记录和原创内容仍归你所有。第三方库、服务、字体和 API 受其所有者的许可和权利约束。使用本应用并不授予任何知识产权许可或转让，明确说明的除外。如需举报疑似侵权，请$_reachZh联系我们。 © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          '变更与联系',
          '我们可能会更新这些条款，并显示最新版本的日期；更新后继续使用'
              '应用即表示你同意修订后的条款。如有问题，请'
              '$_reachZh联系我们。',
        ),
      ];
  // ---- Privacy (Japanese) ----
  static List<LegalSection> get _privacyJa => <LegalSection>[
        LegalSection(
          '概要',
          '本ポリシーは、${_brand} の ${_app} が何を保存し、どんな選択肢があるかを簡潔に説明します。あなたの家計データはあなたのものです。まず端末に保存され、販売・広告表示・追跡は一切しません。一部の任意機能は、使ったときだけ特定のデータを送信します（下記参照）。',
        ),
        LegalSection(
          '収集する情報',
          '入力した内容：収入、支出、予算、目標、借入、財布、カテゴリー、設定。アカウントを作成した場合は、メールアドレス、プラン、DGOTIX AI とレシート読み取りの利用量も、プランの上限を適用するために保存します。DGOTIX AI への質問やレシート画像は保存しません。回答を報告された場合は、確認のためその回答とメモを保存します。',
        ),
        LegalSection(
          'データの保存場所',
          'まず端末に保存されるため、アカウントや通信がなくても使えます。ログインすると、ほかの端末でも見られるよう、安全なクラウドにコピーが同期されます。コピーはあなたのアカウントに紐づき、あなただけがアクセスできます。設定で同期をオフにすれば、この端末だけに保存できます。',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI は任意です。質問すると、その質問と数字の要約（月別・カテゴリー別の合計、予算、残高、目標——金額と日付のみで、メモ・説明・あなたが付けた名前は含みません）が当社サーバーを通じて AI 事業者（Google、OpenAI または Anthropic）に送られ、回答が作成されます。データが AI モデルの学習に使われることはなく、質問も保存しません。回答は自動生成なので、重要な数字は行動の前に確認してください。',
        ),
        LegalSection(
          'レシート',
          'レシートは端末上で読み取れます。クラウド読み取りでは、読み取りのためだけにレシート画像を AI 事業者へ送信し、画像は保存しません。',
        ),
        LegalSection(
          '音声入力',
          '${_app} の音声入力は任意です。音声入力では、端末の音声サービスがメーカーの方針に従って話し言葉を文字にします。当社が受け取るのは文字だけで、録音は保存しません。マイクを使わずに手入力することもでき、マイクの許可は端末の設定でいつでも取り消せます。',
        ),
        LegalSection(
          'データを受け取る先',
          '機能に必要なものだけを、使ったときだけ：クラウドのホスティングとメールの事業者（アカウント、同期、ログインメール）、ログイン時のボット対策チェック、上記の AI 事業者（DGOTIX AI とクラウド読み取り）、プラン購入時の Whop または PayPal——支払い情報は各社の方針で収集され、当社がカード情報を見ることはありません。リアルタイムのレートは個人データなしで取得します。',
        ),
        LegalSection(
          'セキュリティ',
          '通信は暗号化され、各アカウントのデータは分離されて本人だけが読めます。アプリは PIN や指紋でロックできます。',
        ),
        LegalSection(
          '当社が決してしないこと',
          'データの販売や貸与、広告表示、分析目的での家計活動の追跡は行いません。',
        ),
        LegalSection(
          'データの保存期間',
          '端末のデータは、削除するかアプリを削除するまで残ります。アカウントと同期データはアカウントがある間保存され、削除時に消去されます。決済事業者は法律で求められる請求記録を保管します。',
        ),
        LegalSection(
          'あなたの権利',
          'アプリでいつでもデータの確認・修正・書き出し、同期のオフ、アカウントの削除ができます。個人データに関するその他のご依頼（開示、訂正、削除、異議）は ${_reachJa} までご連絡ください。速やかに対応します。',
        ),
        LegalSection(
          'アカウントの削除',
          '設定 → セキュリティとプライバシー → アカウントを削除。これにより、アカウント、当社サーバーに保存されたすべての情報、その端末のデータが消去されます。先に有料プランを解約し、後でデータが必要になりそうならバックアップを書き出してください。削除は取り消せません。',
        ),
        LegalSection(
          '年齢',
          '${_app} は 16 歳以上の方を対象としています。子どもがアカウントを作成したと思われる場合は ${_reachJa} までご連絡ください。削除します。',
        ),
        LegalSection(
          '変更と連絡先',
          '本ポリシーは更新されることがあります。上の日付が最新版です。プライバシーに関するご質問は ${_reachJa} までご連絡ください。',
        ),
      ];

  // ---- Terms (Japanese) ----
  static List<LegalSection> get _termsJa => <LegalSection>[
        LegalSection(
          '同意',
          '$_app を使うことで、あなたはこの規約に同意したことにな'
              'ります。同意しない場合は、アプリを使わないでください。',
        ),
        LegalSection(
          '利用できる人',
          '$_app を使うには 16 歳以上である必要があります。ア'
              'カウントを作成した場合は、ログイン情報を安全に管理してくださ'
              'い。アカウントで起きることの責任はあなたにあります。',
        ),
        const LegalSection(
          'サービスの内容',
          '収入、支出、予算、目標などを管理する個人向けの家計・計画ツー'
              'ルで、任意の AI サポート、レシートスキャン、端末間の同期、'
              '有料プランがあります。',
        ),
        const LegalSection(
          '計画のツールであり、専門的な助言ではありません',
          '予算、予測、ザカートの計算、DGOTIX AI の回答は、判'
              '断を助けるための計画ツールです。専門的な金融・税務・宗教上の'
              '助言ではありません。ザカートなどの宗教上の義務は資格のある学'
              '者に確認し、大きなお金の判断は資格のある専門家に相談してくだ'
              'さい。',
        ),
        const LegalSection(
          'AI 機能',
          'DGOTIX AI とクラウドレシートスキャンは、時間を節約'
              'するための自動の結果を提供します。行動する前に重要な数字を確'
              '認してください。これらの機能はプランに応じた適正な利用上限の'
              '範囲で提供され、すべての人にとって速く信頼できるサービスを保'
              'つため調整されることがあります。',
        ),
        const LegalSection(
          'プラン、請求、更新',
          '基本のアプリは無料です。有料プラン（Pro）は、アプリに表示'
              'される価格で、より高い上限と追加機能を利用できます。有料プラ'
              'ンは、解約しない限り請求期間（毎月または毎年）ごとに自動更新'
              'されます。支払いは決済パートナーの Whop（または選択した'
              '場合は PayPal）が処理します。該当する税金が加わる場合'
              'があり、支払い前に必ず決済ページに表示されます。いつでも解約'
              'でき、支払い済みの期間の終わりまで利用できます。価格や機能が'
              '変わる場合も、申し込み前に必ず最新の条件が表示されます。',
        ),
        const LegalSection(
          '決済パートナー：Whop',
          'SmartBudget は DGOTIX が販売しています。'
              '決済と請求は Whop（whop.com）が担当し、安全な決'
              '済ページで支払いを処理し、支払い前に税込みの総額を表示し、領'
              '収書を送ります。サブスクリプションはアプリ内で管理・解約でき'
              'ます（プラン → 管理）。',
        ),
        LegalSection(
          '返金ポリシー',
          'どのお支払いについても、7 日以内であれば理由を問わず全額返金をご依頼いただけます。$_reachJa'
              'ご連絡ください。Whop（または PayPal）を通じて返金します。7 日を過ぎたお支払いは、法律で別段の定めがある場合を除き、原則として返金できません（お支払い済みの期間の終わりまで引き続きご利用いただけるため）。今後の更新を止めるには、いつでも解約できます。',
        ),
        const LegalSection(
          'クーポン',
          'クーポンは任意で、決済時の価格を変える（またはお試し期間を付'
              'ける）だけです。各コードには独自の条件（有効期限、利用上限、'
              '1 人 1 回）があり、取り消されたり期限切れになったりする'
              'ことがあります。現金価値はなく、特に記載がない限り併用できま'
              'せん。',
        ),
        const LegalSection(
          'データとバックアップ',
          '入力したデータの正確さはあなたの責任です。端末間でデータを守'
              'るため、ログインして同期するか、設定から定期的にバックアップ'
              'を書き出してください。',
        ),
        LegalSection(
          '提供状況',
          '私たちは $_app を利用可能で信頼できる状態に保つよう努'
              'めます。法律で認められる範囲で、アプリは「現状のまま」提供さ'
              'れ、いかなる保証もありません。リアルタイムの市場データ、AI、'
              '支払いは第三者のサービスに依存しており、遅れたり利用できなか'
              'ったりすることがあります。そうした中断があっても、オフライン'
              'でも動く基本の家計ツールが使えなくなることはありません。機能'
              'は時間とともに変わることがあります。',
        ),
        const LegalSection(
          '責任の制限',
          '法律で認められる範囲で、私たちは間接的・派生的な損害や、アプ'
              'リの数字に基づくあなたの判断について責任を負いません。この規'
              '約のいかなる内容も、消費者として放棄できないあなたの権利を制'
              '限するものではありません。',
        ),
        const LegalSection(
          '適切な利用',
          'サービスを悪用したり、セキュリティやプランの上限を破ったり回'
              '避しようとしたり、違法な目的に使ったりしないでください。',
        ),
        LegalSection(
          '利用の停止',
          'いつでも $_app の利用をやめ、アカウントを削除できます。'
              'この規約に違反したり、サービスや他のユーザーを危険にさらした'
              'りするアカウントは停止することがあります。',
        ),
        LegalSection(
          '知的財産',
          '$_brand、$_app およびそれらの名称、ロゴ、ビジュアルアイデンティティ、ならびに今後の $_brand 製品のそれらは、$_brand の商標（™）です。ソフトウェア、ソースコード、技術構成、独自の機能とアルゴリズム、デザイン、インターフェース、アイコン、グラフィック、テキスト、ドキュメントは $_brand が所有するか、必要なライセンスに基づいて使用しています。適用法で認められる場合を除き、事前の書面による許可なく、これらを複製、再公開、配布、商業利用または再製すること、また $_brand との提携や $_brand による推奨を示唆する形で商標を使用することはできません。お客様の個人データ、財務記録、オリジナルのコンテンツは引き続きお客様のものです。第三者のライブラリ、サービス、フォント、API は、それぞれの権利者のライセンスと権利に従います。本アプリの利用は、明示されている場合を除き、知的財産権のライセンスや譲渡を一切与えるものではありません。侵害の疑いを報告するには、$_reachJaお問い合わせください。 © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          '変更とお問い合わせ',
          'この規約は更新されることがあり、最新版の日付を表示します。更'
              '新後もアプリを使い続けると、改訂後の規約に同意したことになり'
              'ます。ご質問は、$_reachJaお問い合わせください。',
        ),
      ];
  // ---- Privacy (Korean) ----
  static List<LegalSection> get _privacyKo => <LegalSection>[
        LegalSection(
          '개요',
          '이 방침은 ${_brand}의 ${_app}이 무엇을 보관하고 어떤 선택권이 있는지 간단히 설명합니다. 재무 데이터는 당신의 것입니다. 먼저 기기에 저장되며, 판매·광고·추적은 절대 하지 않습니다. 일부 선택 기능은 사용할 때만 특정 데이터를 보냅니다(아래 참고).',
        ),
        LegalSection(
          '수집하는 정보',
          '직접 입력한 내용: 수입, 지출, 예산, 목표, 부채, 지갑, 카테고리, 환경설정. 계정을 만들면 이메일, 요금제, DGOTIX AI와 영수증 스캔 사용량도 요금제 한도를 적용하기 위해 보관합니다. DGOTIX AI에 한 질문과 영수증 이미지는 보관하지 않으며, 답변을 신고하면 검토를 위해 그 답변과 메모를 보관합니다.',
        ),
        LegalSection(
          '데이터 보관 위치',
          '먼저 기기에 저장되므로 계정이나 연결 없이도 앱이 작동합니다. 로그인하면 다른 기기에서도 볼 수 있도록 안전한 클라우드에 사본이 동기화되며, 계정에 연결되어 본인만 접근할 수 있습니다. 설정에서 동기화를 끄고 이 기기에만 보관할 수 있습니다.',
        ),
        LegalSection(
          'DGOTIX AI',
          'DGOTIX AI는 선택 사항입니다. 질문하면 질문과 숫자 요약(월·카테고리별 합계, 예산, 잔액, 목표 — 금액과 날짜만, 메모·설명·직접 붙인 이름은 절대 포함하지 않음)이 당사 서버를 거쳐 AI 제공업체(Google, OpenAI 또는 Anthropic)로 보내져 답변이 작성됩니다. 데이터는 AI 모델 학습에 쓰이지 않으며 질문도 보관하지 않습니다. 답변은 자동 생성되므로 중요한 숫자는 행동 전에 확인하세요.',
        ),
        LegalSection(
          '영수증',
          '영수증은 기기에서 읽을 수 있습니다. 클라우드 스캔은 읽기 위해서만 영수증 이미지를 AI 제공업체에 보내며 이미지는 보관하지 않습니다.',
        ),
        LegalSection(
          '음성 입력',
          '${_app}의 음성 입력은 선택 사항입니다. 음성 입력에서는 기기의 음성 서비스가 제조사 방침에 따라 말을 텍스트로 바꾸며, 당사는 텍스트만 받고 녹음은 보관하지 않습니다. 마이크 없이 직접 입력할 수도 있으며, 마이크 권한은 기기 설정에서 언제든지 철회할 수 있습니다.',
        ),
        LegalSection(
          '데이터를 받는 곳',
          '기능에 필요한 것만, 사용할 때만: 클라우드 호스팅·이메일 제공업체(계정, 동기화, 로그인 메일), 로그인 시 봇 방지 확인, 위의 AI 제공업체(DGOTIX AI와 클라우드 스캔), 요금제 구매 시 Whop 또는 PayPal — 결제 정보는 각사의 방침에 따라 수집되며 당사는 카드 정보를 보지 않습니다. 실시간 환율과 시세는 개인 데이터 없이 가져옵니다.',
        ),
        LegalSection(
          '보안',
          '연결은 암호화되고, 각 계정의 데이터는 분리되어 본인만 읽을 수 있으며, PIN이나 지문으로 앱을 잠글 수 있습니다.',
        ),
        LegalSection(
          '절대 하지 않는 일',
          '데이터를 판매하거나 대여하지 않고, 광고를 보여 주지 않으며, 분석을 위해 재무 활동을 추적하지 않습니다.',
        ),
        LegalSection(
          '데이터 보관 기간',
          '기기의 데이터는 직접 삭제하거나 앱을 지울 때까지 남습니다. 계정과 동기화된 데이터는 계정이 있는 동안 보관되고 삭제 시 지워집니다. 결제 제공업체는 법에서 요구하는 청구 기록을 보관합니다.',
        ),
        LegalSection(
          '사용자의 권리',
          '앱에서 언제든지 데이터를 보고, 수정하고, 내보내고, 동기화를 끄고, 계정을 삭제할 수 있습니다. 개인 데이터에 관한 그 밖의 요청(열람, 정정, 삭제, 이의 제기)은 ${_reachKo} 연락해 주세요. 신속히 답변합니다.',
        ),
        LegalSection(
          '계정 삭제',
          '설정 → 보안 및 개인정보 → 계정 삭제. 계정과 당사 서버에 저장된 모든 정보, 그 기기의 데이터가 지워집니다. 먼저 유료 요금제를 해지하고, 나중에 데이터가 필요할 수 있다면 백업을 내보내세요. 삭제는 되돌릴 수 없습니다.',
        ),
        LegalSection(
          '연령',
          '${_app}은 16세 이상을 위한 앱입니다. 어린이가 계정을 만들었다고 생각되면 ${_reachKo} 연락해 주세요. 삭제하겠습니다.',
        ),
        LegalSection(
          '변경 및 연락처',
          '이 방침은 업데이트될 수 있으며, 위 날짜가 최신 버전입니다. 개인정보 관련 문의는 ${_reachKo} 연락해 주세요.',
        ),
      ];

  // ---- Terms (Korean) ----
  static List<LegalSection> get _termsKo => <LegalSection>[
        LegalSection(
          '동의',
          '$_app을 사용하면 이 약관에 동의하는 것입니다. 동'
              '의하지 않으면 앱을 사용하지 마세요.',
        ),
        LegalSection(
          '이용 대상',
          '$_app을 사용하려면 16세 이상이어야 합니다. 계정'
              '을 만들면 로그인 정보를 안전하게 관리하세요. 계정에서'
              ' 일어나는 일은 사용자의 책임입니다.',
        ),
        const LegalSection(
          '서비스 내용',
          '수입, 지출, 예산, 목표와 관련 정보를 관리하는 개인'
              ' 예산·계획 도구로, 선택적인 AI 도움, 영수증 스캔'
              ', 기기 간 동기화, 유료 플랜을 제공합니다.',
        ),
        const LegalSection(
          '전문 조언이 아닌 계획 도구',
          '예산, 예측, 자카트 계산, DGOTIX AI 답변은 '
              '결정을 돕는 계획 도구입니다. 전문적인 금융, 세무, '
              '종교 조언이 아닙니다. 자카트 같은 종교적 의무는 자격'
              ' 있는 학자에게 확인하고, 큰 재무 결정은 자격 있는 '
              '전문가와 상의하세요.',
        ),
        const LegalSection(
          'AI 기능',
          'DGOTIX AI와 클라우드 영수증 스캔은 시간을 아껴'
              ' 주는 자동 결과를 제공합니다. 행동하기 전에 중요한 '
              '숫자를 확인하세요. 이 기능은 플랜에 따른 공정 사용 '
              '한도 안에서 제공되며, 모두에게 빠르고 믿을 수 있는 '
              '서비스를 유지하기 위해 조정될 수 있습니다.',
        ),
        const LegalSection(
          '플랜, 결제, 갱신',
          '기본 앱은 무료입니다. 유료 플랜(Pro)은 앱에 표시'
              '된 가격으로 더 높은 한도와 추가 기능을 제공합니다. '
              '유료 플랜은 해지하지 않는 한 결제 주기(매월 또는 매'
              '년)마다 자동으로 갱신됩니다. 결제는 결제 파트너인 '
              'Whop(또는 선택하면 PayPal)이 처리하며, 해당'
              ' 세금이 추가될 수 있고 결제 전에 항상 결제 페이지에'
              ' 표시됩니다. 언제든 해지할 수 있으며, 결제한 기간이'
              ' 끝날 때까지 이용할 수 있습니다. 가격이나 기능이 바'
              '뀌더라도 구독 전에 항상 최신 조건이 표시됩니다.',
        ),
        const LegalSection(
          '결제 파트너: Whop',
          'SmartBudget은 DGOTIX가 판매합니다. 결제'
              '와 청구는 Whop(whop.com)이 담당하며, 안전'
              '한 결제 페이지에서 결제를 처리하고, 결제 전에 세금을'
              ' 포함한 전체 가격을 보여 주고, 영수증을 보냅니다. '
              '구독은 앱에서 관리하거나 해지할 수 있습니다(플랜 → '
              '관리).',
        ),
        LegalSection(
          '환불 정책',
          '어떤 결제든 7일 이내에는 이유를 불문하고 전액 환불을 요청할 수 있습니다. $_reachKo'
              ' 문의해 주시면 Whop(또는 PayPal)을 통해 환불해 드립니다. 7일이 지나면 법에서 달리 정한 경우를 제외하고 결제는 원칙적으로 환불되지 않습니다. 결제한 기간이 끝날 때까지 계속 이용할 수 있기 때문입니다. 이후 갱신을 중단하려면 언제든지 해지할 수 있습니다.',
        ),
        const LegalSection(
          '쿠폰',
          '쿠폰은 선택 사항이며 결제 가격만 바꿉니다(또는 체험 '
              '기간을 줍니다). 각 코드에는 자체 조건(유효 기간, '
              '사용 한도, 고객당 1회)이 있으며 철회되거나 만료될 '
              '수 있습니다. 현금 가치가 없으며, 따로 명시하지 않는'
              ' 한 함께 쓸 수 없습니다.',
        ),
        const LegalSection(
          '데이터와 백업',
          '입력한 데이터의 정확성은 사용자의 책임입니다. 기기 간'
              '에 데이터를 지키려면 로그인해서 동기화하거나, 설정에서'
              ' 정기적으로 백업을 내보내세요.',
        ),
        LegalSection(
          '서비스 제공',
          '$_app을 이용 가능하고 믿을 수 있게 유지하려고 노'
              '력합니다. 법이 허용하는 범위에서 앱은 어떠한 보증도 '
              '없이 “있는 그대로” 제공됩니다. 실시간 시장 데이터,'
              ' AI, 결제는 제3자 서비스에 의존하며 때때로 늦어지'
              '거나 이용할 수 없을 수 있습니다. 그런 중단이 있어도'
              ' 오프라인에서도 작동하는 기본 예산 도구를 쓰지 못하게'
              ' 되지는 않습니다. 기능은 시간이 지나며 바뀔 수 있습'
              '니다.',
        ),
        const LegalSection(
          '책임의 제한',
          '법이 허용하는 범위에서, 저희는 간접적이거나 결과적인 '
              '손해, 또는 앱의 숫자를 바탕으로 내린 사용자의 결정에'
              ' 대해 책임지지 않습니다. 이 약관의 어떤 내용도 소비'
              '자로서 포기할 수 없는 사용자의 권리를 제한하지 않습니'
              '다.',
        ),
        const LegalSection(
          '허용되는 사용',
          '서비스를 악용하거나, 보안이나 플랜 한도를 깨거나 우회'
              '하려 하거나, 불법적인 목적으로 사용하지 마세요.',
        ),
        LegalSection(
          '이용 중단',
          '언제든 $_app 사용을 멈추고 계정을 삭제할 수 있습'
              '니다. 이 약관을 어기거나 서비스나 다른 사용자를 위험'
              '하게 하는 계정은 정지될 수 있습니다.',
        ),
        LegalSection(
          '지식재산권',
          '$_brand, $_app 및 그 이름, 로고, 시각적 아이덴티티와 향후 모든 $_brand 제품의 해당 요소는 $_brand의 상표(™)입니다. 소프트웨어, 소스 코드, 기술 구조, 고유한 기능과 알고리즘, 디자인, 인터페이스, 아이콘, 그래픽, 텍스트 및 문서는 $_brand가 소유하거나 필요한 라이선스에 따라 사용합니다. 관련 법률이 허용하는 경우를 제외하고, 사전 서면 허가 없이 이를 복제, 재게시, 배포, 상업적으로 이용하거나 재생산할 수 없으며, $_brand와의 제휴나 $_brand의 보증을 암시하는 방식으로 상표를 사용할 수 없습니다. 개인 데이터, 금융 기록 및 원본 콘텐츠는 계속 사용자의 소유입니다. 제3자 라이브러리, 서비스, 글꼴 및 API는 해당 소유자의 라이선스와 권리를 따릅니다. 앱을 사용한다고 해서 명시적으로 밝힌 경우를 제외하고 지식재산권에 대한 라이선스나 이전이 부여되지 않습니다. 침해가 의심되면 $_reachKo 문의해 주세요. © ${AppConfig.copyrightYear} $_brand – Digital Productivity Solutions. All Rights Reserved.',
        ),
        LegalSection(
          '변경과 문의',
          '이 약관은 업데이트될 수 있으며 최신 버전의 날짜를 표'
              '시합니다. 업데이트 뒤에도 앱을 계속 쓰면 바뀐 약관에'
              ' 동의하는 것입니다. 질문은 $_reachKo 문의해 '
              '주세요.',
        ),
      ];
}
