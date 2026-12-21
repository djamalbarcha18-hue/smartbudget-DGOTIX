import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';

/// The words of the Ramadan page, its basket and the seasonal home card, in
/// the languages the app offers (others read as English). They speak of the
/// month's spending, never of whether the user fasts.
class RamadanText {
  const RamadanText(this._g);
  final AppLang _g;

  String get title =>
      _g.pick('ميزانية رمضان', 'Ramadan budget', fr: 'Budget du Ramadan', id: 'Anggaran Ramadan', es: 'Presupuesto de Ramadán', tr: 'Ramazan bütçesi', ms: 'Bajet Ramadan', ur: 'رمضان کا بجٹ');
  String get prepare =>
      _g.pick('جهّز ميزانيتك في دقيقة', 'Set up your budget in a minute', fr: 'Préparez votre budget en une minute', id: 'Siapkan anggaran dalam semenit', es: 'Prepara tu presupuesto en un minuto', tr: 'Bütçeni bir dakikada hazırla', ms: 'Sediakan bajet dalam seminit', ur: 'ایک منٹ میں اپنا بجٹ تیار کریں');
  String get start =>
      _g.pick('ابدأ التخطيط', 'Start planning', fr: 'Commencer', id: 'Mulai rencana', es: 'Empezar', tr: 'Planlamaya başla', ms: 'Mula merancang', ur: 'منصوبہ بندی شروع کریں');
  String get open =>
      _g.pick('افتح', 'Open', fr: 'Ouvrir', id: 'Buka', es: 'Abrir', tr: 'Aç', ms: 'Buka', ur: 'کھولیں');
  String get notNow =>
      _g.pick('ليس الآن', 'Not now', fr: 'Pas maintenant', id: 'Nanti saja', es: 'Ahora no', tr: 'Şimdi değil', ms: 'Bukan sekarang', ur: 'ابھی نہیں');
  String get availableToday =>
      _g.pick('المتاح لك اليوم', 'Available today', fr: 'Disponible aujourd’hui', id: 'Tersedia hari ini', es: 'Disponible hoy', tr: 'Bugün harcanabilir', ms: 'Boleh dibelanja hari ini', ur: 'آج دستیاب');
  String get overToday =>
      _g.pick('تجاوزت حصة اليوم بـ', 'Over today’s share by', fr: 'Part du jour dépassée de', id: 'Melebihi jatah hari ini', es: 'Hoy te pasaste por', tr: 'Bugünkü payı aştın', ms: 'Melebihi had hari ini', ur: 'آج کے حصے سے زیادہ');
  String get weekUsedUp =>
      _g.pick('نفدت ميزانية هذا الأسبوع', 'This week’s budget is used up', fr: 'Le budget de la semaine est épuisé', id: 'Anggaran minggu ini habis', es: 'El presupuesto de la semana se agotó', tr: 'Bu haftanın bütçesi bitti', ms: 'Bajet minggu ini telah habis', ur: 'اس ہفتے کا بجٹ ختم ہو گیا');
  String get adjust =>
      _g.pick('عدّل الخطة', 'Adjust the plan', fr: 'Ajuster le plan', id: 'Ubah rencana', es: 'Ajustar el plan', tr: 'Planı düzenle', ms: 'Laras pelan', ur: 'منصوبہ بدلیں');
  String get spentToday =>
      _g.pick('صرفت اليوم', 'Spent today', fr: 'Dépensé aujourd’hui', id: 'Terpakai hari ini', es: 'Gastado hoy', tr: 'Bugün harcanan', ms: 'Dibelanja hari ini', ur: 'آج کا خرچ');
  String get leftToPrepare =>
      _g.pick('المتبقي للتحضير', 'Left to prepare', fr: 'Reste pour les préparatifs', id: 'Sisa untuk persiapan', es: 'Queda para preparar', tr: 'Hazırlık için kalan', ms: 'Baki untuk persiapan', ur: 'تیاری کے لیے باقی');
  String get result =>
      _g.pick('نتيجة رمضان', 'Your Ramadan result', fr: 'Bilan de votre Ramadan', id: 'Hasil Ramadan Anda', es: 'Resultado de tu Ramadán', tr: 'Ramazan sonucun', ms: 'Hasil Ramadan anda', ur: 'رمضان کا نتیجہ');
  String get savedTotal =>
      _g.pick('وفّرت من الخطة', 'Saved from the plan', fr: 'Économisé sur le plan', id: 'Hemat dari rencana', es: 'Ahorrado del plan', tr: 'Plandan artan', ms: 'Jimat daripada pelan', ur: 'منصوبے سے بچت');
  String get overTotal =>
      _g.pick('تجاوزت الخطة بـ', 'Over the plan by', fr: 'Plan dépassé de', id: 'Melebihi rencana', es: 'Por encima del plan', tr: 'Planı aşan', ms: 'Melebihi pelan', ur: 'منصوبے سے زیادہ');
  String get seeResult =>
      _g.pick('شاهد نتيجتك', 'See your result', fr: 'Voir le bilan', id: 'Lihat hasil', es: 'Ver el resultado', tr: 'Sonucu gör', ms: 'Lihat hasil', ur: 'نتیجہ دیکھیں');
  String get nextTitle =>
      _g.pick('واصل ما بدأته في رمضان', 'Keep what you started in Ramadan', fr: 'Continuez ce que vous avez commencé', id: 'Lanjutkan yang dimulai di Ramadan', es: 'Sigue lo que empezaste en Ramadán', tr: 'Ramazan’da başladığını sürdür', ms: 'Teruskan apa yang anda mula', ur: 'رمضان میں شروع کیا ہوا جاری رکھیں');
  String get nextBody =>
      _g.pick('حوّل ما تعلّمته إلى هدف ادخار', 'Turn what you learnt into a savings goal', fr: 'Transformez-le en objectif d’épargne', id: 'Jadikan target tabungan', es: 'Conviértelo en una meta de ahorro', tr: 'Bunu bir birikim hedefine dönüştür', ms: 'Jadikan matlamat simpanan', ur: 'اسے بچت کے ہدف میں بدلیں');
  String get nextGo =>
      _g.pick('ضع هدفًا', 'Set a goal', fr: 'Créer un objectif', id: 'Buat target', es: 'Crear una meta', tr: 'Hedef koy', ms: 'Tetapkan matlamat', ur: 'ہدف بنائیں');
  String get planIt =>
      _g.pick('ابدأ التخطيط', 'Plan it', fr: 'Planifier', id: 'Rencanakan', es: 'Planificar', tr: 'Planla', ms: 'Rancang', ur: 'منصوبہ بنائیں');
  String get seasonHint =>
      _g.pick('جهّز ميزانية الموسم مبكرًا', 'Prepare its budget early', fr: 'Préparez son budget à l’avance', id: 'Siapkan anggarannya lebih awal', es: 'Prepara su presupuesto con tiempo', tr: 'Bütçesini erkenden hazırla', ms: 'Sediakan bajetnya awal', ur: 'اس کا بجٹ پہلے سے تیار کریں');
  String get total =>
      _g.pick('المبلغ الكلي لرمضان والعيد', 'Total for Ramadan and Eid', fr: 'Total pour Ramadan et l’Aïd', id: 'Total untuk Ramadan dan Idulfitri', es: 'Total para Ramadán y Eid', tr: 'Ramazan ve bayram toplamı', ms: 'Jumlah untuk Ramadan dan Aidilfitri', ur: 'رمضان اور عید کی کل رقم');
  String get countedCats =>
      _g.pick('ما الذي يُحسب؟', 'What counts?', fr: 'Que compte-t-on ?', id: 'Apa yang dihitung?', es: '¿Qué cuenta?', tr: 'Neler sayılsın?', ms: 'Apa yang dikira?', ur: 'کیا شمار ہو؟');
  String get countedHint =>
      _g.pick('اترك الكراء والفواتير خارجها', 'Leave rent and bills out', fr: 'Laissez le loyer et les factures de côté', id: 'Jangan masukkan sewa dan tagihan', es: 'Deja fuera el alquiler y las facturas', tr: 'Kira ve faturaları dışarıda bırak', ms: 'Jangan masukkan sewa dan bil', ur: 'کرایہ اور بل شامل نہ کریں');
  String get more =>
      _g.pick('المزيد', 'More', fr: 'Plus', id: 'Lainnya', es: 'Más', tr: 'Daha fazla', ms: 'Lagi', ur: 'مزید');
  String get suggested =>
      _g.pick('توزيع مقترح، اضغط لتعديله', 'Suggested split, tap to change', fr: 'Répartition proposée, touchez pour modifier', id: 'Pembagian saran, ketuk untuk mengubah', es: 'Reparto sugerido, toca para cambiar', tr: 'Önerilen dağılım, değiştirmek için dokun', ms: 'Agihan cadangan, ketik untuk ubah', ur: 'تجویز کردہ تقسیم، بدلنے کے لیے دبائیں');
  String get firstDay =>
      _g.pick('أول يوم من رمضان', 'First day of Ramadan', fr: 'Premier jour du Ramadan', id: 'Hari pertama Ramadan', es: 'Primer día de Ramadán', tr: 'Ramazan’ın ilk günü', ms: 'Hari pertama Ramadan', ur: 'رمضان کا پہلا دن');
  String get moon =>
      _g.pick('متوقع، عدّله بعد رؤية الهلال', 'Expected; adjust after the moon sighting', fr: 'Date prévue, à ajuster selon le croissant', id: 'Perkiraan; sesuaikan setelah rukyat', es: 'Previsto; ajústalo tras ver la luna', tr: 'Tahmini; hilale göre düzelt', ms: 'Jangkaan; laras selepas rukyah', ur: 'متوقع، چاند دیکھنے کے بعد درست کریں');
  String get length =>
      _g.pick('عدد الأيام', 'Number of days', fr: 'Nombre de jours', id: 'Jumlah hari', es: 'Número de días', tr: 'Gün sayısı', ms: 'Bilangan hari', ur: 'دنوں کی تعداد');
  String get stage0 =>
      _g.pick('قبل رمضان', 'Before Ramadan', fr: 'Avant Ramadan', id: 'Sebelum Ramadan', es: 'Antes de Ramadán', tr: 'Ramazan öncesi', ms: 'Sebelum Ramadan', ur: 'رمضان سے پہلے');
  String get stage1 =>
      _g.pick('الأسبوع 1', 'Week 1', fr: 'Semaine 1', id: 'Minggu 1', es: 'Semana 1', tr: '1. hafta', ms: 'Minggu 1', ur: 'ہفتہ 1');
  String get stage2 =>
      _g.pick('الأسبوع 2', 'Week 2', fr: 'Semaine 2', id: 'Minggu 2', es: 'Semana 2', tr: '2. hafta', ms: 'Minggu 2', ur: 'ہفتہ 2');
  String get stage3 =>
      _g.pick('الأسبوع 3', 'Week 3', fr: 'Semaine 3', id: 'Minggu 3', es: 'Semana 3', tr: '3. hafta', ms: 'Minggu 3', ur: 'ہفتہ 3');
  String get stage4 =>
      _g.pick('الأسبوع 4', 'Week 4', fr: 'Semaine 4', id: 'Minggu 4', es: 'Semana 4', tr: '4. hafta', ms: 'Minggu 4', ur: 'ہفتہ 4');
  String get topic0 =>
      _g.pick('المؤونة والأواني', 'Pantry and kitchenware', fr: 'Provisions et ustensiles', id: 'Stok dan perlengkapan dapur', es: 'Despensa y utensilios', tr: 'Erzak ve mutfak', ms: 'Bekalan dan kelengkapan dapur', ur: 'راشن اور برتن');
  String get topic1 =>
      _g.pick('ابدأ بهدوء', 'Start calmly', fr: 'Commencez en douceur', id: 'Mulai dengan tenang', es: 'Empieza con calma', tr: 'Sakin başla', ms: 'Mula dengan tenang', ur: 'سکون سے آغاز');
  String get topic2 =>
      _g.pick('راجع وعدّل', 'Review and adjust', fr: 'Faites le point', id: 'Tinjau dan sesuaikan', es: 'Revisa y ajusta', tr: 'Gözden geçir', ms: 'Semak dan laras', ur: 'جائزہ لیں اور بدلیں');
  String get topic3 =>
      _g.pick('ملابس العيد', 'Eid clothes', fr: 'Tenues de l’Aïd', id: 'Baju Lebaran', es: 'Ropa de Eid', tr: 'Bayramlıklar', ms: 'Baju raya', ur: 'عید کے کپڑے');
  String get topic4 =>
      _g.pick('زكاة الفطر والعيد', 'Zakat al-Fitr and Eid', fr: 'Zakat al-Fitr et Aïd', id: 'Zakat fitrah dan Idulfitri', es: 'Zakat al-Fitr y Eid', tr: 'Fitre ve bayram', ms: 'Zakat fitrah dan raya', ur: 'صدقۂ فطر اور عید');
  String get now =>
      _g.pick('الآن', 'Now', fr: 'En cours', id: 'Sekarang', es: 'Ahora', tr: 'Şimdi', ms: 'Sekarang', ur: 'ابھی');
  String get eid =>
      _g.pick('العيد', 'Eid', fr: 'Aïd', id: 'Idulfitri', es: 'Eid', tr: 'Bayram', ms: 'Raya', ur: 'عید');
  String get expenses =>
      _g.pick('المصاريف المحسوبة', 'Counted expenses', fr: 'Dépenses comptées', id: 'Pengeluaran yang dihitung', es: 'Gastos contados', tr: 'Sayılan harcamalar', ms: 'Belanja yang dikira', ur: 'شمار شدہ اخراجات');
  String get alsoMonthly =>
      _g.pick('في ميزانيتك الشهرية تظهر هذه المصاريف في سطر رمضان، لا في فئاتها', 'In your monthly budget these expenses sit on the Ramadan line, not in their categories', fr: 'Dans votre budget mensuel, ces dépenses figurent sur la ligne Ramadan, pas dans leurs catégories', id: 'Di anggaran bulanan, pengeluaran ini ada di baris Ramadan, bukan di kategorinya', es: 'En tu presupuesto mensual estos gastos van en la línea de Ramadán, no en sus categorías', tr: 'Aylık bütçende bu harcamalar kendi kategorilerinde değil, Ramazan satırında yer alır', ms: 'Dalam bajet bulanan, belanja ini berada pada baris Ramadan, bukan dalam kategorinya', ur: 'ماہانہ بجٹ میں یہ اخراجات اپنی کیٹیگری میں نہیں بلکہ رمضان کی لائن میں آتے ہیں');
  String get monthLine =>
      _g.pick('حصة هذا الشهر من خطة رمضان · مصاريفه هنا لا في فئاتها', 'This month’s share of your Ramadan plan · its expenses count here, not in their categories', fr: 'La part de ce mois dans votre plan Ramadan · ses dépenses comptent ici', id: 'Bagian bulan ini dari rencana Ramadan · pengeluarannya dihitung di sini', es: 'La parte de este mes de tu plan de Ramadán · sus gastos cuentan aquí', tr: 'Ramazan planının bu aya düşen payı · harcamaları burada sayılır', ms: 'Bahagian bulan ini daripada pelan Ramadan · belanjanya dikira di sini', ur: 'رمضان منصوبے میں اس مہینے کا حصہ · اس کے اخراجات یہاں شمار ہوتے ہیں');
  String get eidShare =>
      _g.pick('مال العيد (اختياري)', 'Eid money (optional)', fr: 'Budget de l’Aïd (facultatif)', id: 'Dana Lebaran (opsional)', es: 'Dinero del Eid (opcional)', tr: 'Bayram parası (isteğe bağlı)', ms: 'Wang Raya (pilihan)', ur: 'عید کی رقم (اختیاری)');
  String get eidShareHint =>
      _g.pick('ملابس العيد والهدايا وما يُصرف أيام العيد تُحسب هنا، ويُضاف إلى المجموع', 'Eid clothes, gifts and what you spend on the days of Eid count here, on top of the total', fr: 'Vêtements, cadeaux et dépenses des jours de l’Aïd comptent ici, en plus du total', id: 'Baju Lebaran, hadiah, dan belanja di hari raya dihitung di sini, di luar total', es: 'La ropa, los regalos y lo que gastes los días del Eid cuentan aquí, aparte del total', tr: 'Bayramlık, hediyeler ve bayram günlerindeki harcamalar burada sayılır, toplamın üstüne', ms: 'Baju raya, hadiah dan belanja hari raya dikira di sini, tambahan kepada jumlah', ur: 'عید کے کپڑے، تحفے اور عید کے دنوں کا خرچ یہاں شمار ہوتا ہے، کل رقم کے علاوہ');
  String get eidAdd =>
      _g.pick('أضف', 'Add', fr: 'Ajouter', id: 'Tambah', es: 'Añadir', tr: 'Ekle', ms: 'Tambah', ur: 'شامل کریں');
  String get eidLine =>
      _g.pick('العيد · الملابس والهدايا', 'Eid · clothes and gifts', fr: 'Aïd · vêtements et cadeaux', id: 'Lebaran · baju dan hadiah', es: 'Eid · ropa y regalos', tr: 'Bayram · kıyafet ve hediyeler', ms: 'Raya · pakaian dan hadiah', ur: 'عید · کپڑے اور تحفے');
  String get byCategory =>
      _g.pick('أين ذهب مال رمضان', 'Where Ramadan’s money went', fr: 'Où est allé l’argent du Ramadan', id: 'Ke mana uang Ramadan pergi', es: 'A dónde fue el dinero de Ramadán', tr: 'Ramazan parası nereye gitti', ms: 'Ke mana wang Ramadan pergi', ur: 'رمضان کی رقم کہاں گئی');
  String get ramadanGreeting =>
      _g.pick('رمضان مبارك', 'Ramadan Mubarak', fr: 'Ramadan Moubarak', id: 'Selamat Ramadan', es: 'Feliz Ramadán', tr: 'Hayırlı Ramazanlar', ms: 'Selamat Ramadan', ur: 'رمضان مبارک');
  String get ramadanWish =>
      _g.pick('تقبّل الله منا ومنكم الصيام والقيام', 'May Allah accept our fasting and prayers', fr: 'Qu’Allah accepte notre jeûne et nos prières', id: 'Semoga Allah menerima puasa dan ibadah kita', es: 'Que Allah acepte nuestro ayuno y nuestras oraciones', tr: 'Allah oruçlarımızı ve ibadetlerimizi kabul etsin', ms: 'Semoga Allah menerima puasa dan ibadah kita', ur: 'اللہ ہمارے روزے اور عبادات قبول فرمائے');
  String get ramadanInvite =>
      _g.pick('سيّر ميزانية شهر رمضان مع SmartBudget', 'Plan your Ramadan budget with SmartBudget', fr: 'Préparez votre budget du Ramadan avec SmartBudget', id: 'Siapkan anggaran Ramadan dengan SmartBudget', es: 'Prepara tu presupuesto de Ramadán con SmartBudget', tr: 'Ramazan bütçeni SmartBudget ile hazırla', ms: 'Sediakan bajet Ramadan dengan SmartBudget', ur: 'SmartBudget کے ساتھ رمضان کا بجٹ بنائیں');
  String get scanLantern =>
      _g.pick('امسح الفانوس واكتشف الميزات', 'Scan the lantern to discover more', fr: 'Scannez la lanterne et découvrez', id: 'Pindai lentera dan jelajahi fiturnya', es: 'Escanea el farol y descubre más', tr: 'Feneri tara, keşfet', ms: 'Imbas tanglung dan terokai cirinya', ur: 'فانوس اسکین کریں اور خصوصیات دیکھیں');
  /// The last line of the Ramadan card, with the company's site.
  String together(String site) => _g.pick(
      'مع $site رمضان يجمعنا', 'Ramadan brings us together · $site',
      fr: 'Ramadan nous réunit · $site',
      id: 'Ramadan menyatukan kita · $site',
      es: 'Ramadán nos une · $site',
      tr: 'Ramazan bizi buluşturur · $site',
      ms: 'Ramadan menyatukan kita · $site',
      ur: 'رمضان ہمیں جوڑتا ہے · $site');
  String get eidGreeting =>
      _g.pick('عيدكم مبارك', 'Eid Mubarak', fr: 'Aïd Moubarak', id: 'Selamat Idulfitri', es: 'Feliz Eid', tr: 'Bayramınız mübarek olsun', ms: 'Selamat Hari Raya', ur: 'عید مبارک');
  String get eidWish =>
      _g.pick('تقبّل الله منا ومنكم', 'May Allah accept from us and from you', fr: 'Qu’Allah accepte de nous et de vous', id: 'Mohon maaf lahir dan batin', es: 'Que Allah acepte de nosotros y de vosotros', tr: 'Nice mutlu bayramlara', ms: 'Maaf zahir dan batin', ur: 'اللہ ہم سے اور آپ سے قبول فرمائے');
  String get sendGreeting =>
      _g.pick('أرسل التهنئة', 'Send the greeting', fr: 'Envoyer les vœux', id: 'Kirim ucapan', es: 'Enviar la felicitación', tr: 'Tebriği gönder', ms: 'Hantar ucapan', ur: 'مبارکباد بھیجیں');
  String get eidCardBody =>
      _g.pick('هنّئ أحبابك ببطاقة جاهزة', 'Greet your loved ones with a ready card', fr: 'Souhaitez l’Aïd à vos proches avec une carte prête', id: 'Ucapkan selamat dengan kartu siap kirim', es: 'Felicita a los tuyos con una tarjeta lista', tr: 'Hazır kartla sevdiklerini kutla', ms: 'Ucap selamat dengan kad sedia dihantar', ur: 'تیار کارڈ سے اپنوں کو مبارکباد دیں');
  String get goodbye =>
      _g.pick('تقبّل الله طاعتكم. نلتقي في رمضان القادم إن شاء الله', 'May Allah accept your good deeds. See you next Ramadan, God willing', fr: 'Qu’Allah accepte vos bonnes actions. À l’année prochaine, si Dieu le veut', id: 'Semoga Allah menerima amal Anda. Sampai jumpa Ramadan depan, insyaallah', es: 'Que Allah acepte vuestras buenas obras. Hasta el próximo Ramadán, si Dios quiere', tr: 'Allah kabul etsin. Gelecek Ramazan’da görüşmek üzere, inşallah', ms: 'Semoga Allah menerima amalan anda. Jumpa lagi Ramadan depan, insya-Allah', ur: 'اللہ آپ کی عبادات قبول فرمائے۔ اگلے رمضان ملیں گے، ان شاء اللہ');
  String get goodbyeNext =>
      _g.pick('تبقى خطتك محفوظة. القادم: ميزانية عيد الأضحى', 'Your plan stays saved. Next: the Eid al-Adha budget', fr: 'Votre plan reste enregistré. Ensuite : le budget de l’Aïd al-Adha', id: 'Rencana Anda tetap tersimpan. Berikutnya: anggaran Iduladha', es: 'Tu plan queda guardado. Lo siguiente: el presupuesto de Eid al-Adha', tr: 'Planın kayıtlı kalır. Sırada: Kurban Bayramı bütçesi', ms: 'Pelan anda kekal disimpan. Seterusnya: bajet Aidiladha', ur: 'آپ کا منصوبہ محفوظ رہے گا۔ اگلا: عید الاضحیٰ کا بجٹ');
  String get eidToday =>
      _g.pick('أُعلن العيد اليوم؟', 'Is Eid announced for today?', fr: 'L’Aïd est annoncé pour aujourd’hui ?', id: 'Idulfitri diumumkan hari ini?', es: '¿Se anunció Eid para hoy?', tr: 'Bayram bugün mü ilan edildi?', ms: 'Aidilfitri diumumkan hari ini?', ur: 'کیا آج عید کا اعلان ہوا؟');
  String get eidTodayYes =>
      _g.pick('نعم، اليوم عيد', 'Yes, today is Eid', fr: 'Oui, c’est l’Aïd', id: 'Ya, hari ini Idulfitri', es: 'Sí, hoy es Eid', tr: 'Evet, bugün bayram', ms: 'Ya, hari ini raya', ur: 'جی، آج عید ہے');
  String get forHome =>
      _g.pick('لبيتي', 'For home', fr: 'Pour la maison', id: 'Untuk rumah', es: 'Para casa', tr: 'Evim için', ms: 'Untuk rumah', ur: 'گھر کے لیے');
  String get toGive =>
      _g.pick('للتوزيع', 'To give', fr: 'À offrir', id: 'Untuk dibagikan', es: 'Para donar', tr: 'Dağıtmak için', ms: 'Untuk diagihkan', ur: 'تقسیم کے لیے');
  String get givingBaskets =>
      _g.pick('قفف التوزيع', 'Baskets to give', fr: 'Paniers à offrir', id: 'Paket untuk dibagikan', es: 'Cestas para donar', tr: 'Dağıtılacak koliler', ms: 'Bakul untuk diagihkan', ur: 'تقسیم کے راشن پیکٹ');
  String get howMany =>
      _g.pick('كم قفة؟', 'How many?', fr: 'Combien ?', id: 'Berapa paket?', es: '¿Cuántas?', tr: 'Kaç koli?', ms: 'Berapa bakul?', ur: 'کتنے پیکٹ؟');
  String get oneBasket =>
      _g.pick('القفة الواحدة', 'One basket', fr: 'Un panier', id: 'Satu paket', es: 'Una cesta', tr: 'Bir koli', ms: 'Satu bakul', ur: 'ایک پیکٹ');
  String get allBaskets =>
      _g.pick('كل القفف', 'All of them', fr: 'Tous les paniers', id: 'Semua paket', es: 'Todas las cestas', tr: 'Tüm koliler', ms: 'Semua bakul', ur: 'تمام پیکٹ');
  String get moneyAtHand =>
      _g.pick('معي مبلغ', 'Money I have', fr: 'Mon budget', id: 'Uang yang ada', es: 'Dinero que tengo', tr: 'Elimdeki para', ms: 'Wang yang ada', ur: 'میرے پاس رقم');
  String get priceFirst =>
      _g.pick('اكتب أسعار المواد أولًا', 'Add item prices first', fr: 'Ajoutez d’abord les prix', id: 'Isi harga barang dulu', es: 'Añade primero los precios', tr: 'Önce fiyatları yaz', ms: 'Isi harga barang dahulu', ur: 'پہلے قیمتیں لکھیں');
  String get useThisNumber =>
      _g.pick('اعتمد هذا العدد', 'Use this number', fr: 'Utiliser ce nombre', id: 'Pakai jumlah ini', es: 'Usar este número', tr: 'Bu sayıyı kullan', ms: 'Guna bilangan ini', ur: 'یہ تعداد رکھیں');
  String get inOneBasket =>
      _g.pick('محتوى القفة الواحدة', 'In one basket', fr: 'Dans un panier', id: 'Isi satu paket', es: 'En una cesta', tr: 'Bir kolinin içeriği', ms: 'Isi satu bakul', ur: 'ایک پیکٹ میں');
  String get toBuyInAll =>
      _g.pick('للشراء لكل القفف', 'To buy in all', fr: 'À acheter en tout', id: 'Total dibeli', es: 'A comprar en total', tr: 'Toplam alınacak', ms: 'Jumlah untuk dibeli', ur: 'کل خریدنا ہے');
  String get addPrice =>
      _g.pick('أضف السعر', 'Add price', fr: 'Ajouter le prix', id: 'Isi harga', es: 'Añadir precio', tr: 'Fiyat ekle', ms: 'Isi harga', ur: 'قیمت لکھیں');
  String get basketsReady =>
      _g.pick('جاهزة', 'Ready', fr: 'Prêts', id: 'Siap', es: 'Listas', tr: 'Hazır', ms: 'Siap', ur: 'تیار');
  String get basketsGiven =>
      _g.pick('وُزّعت', 'Given', fr: 'Distribués', id: 'Dibagikan', es: 'Entregadas', tr: 'Dağıtıldı', ms: 'Diagihkan', ur: 'تقسیم شدہ');
  String get recordedSoFar =>
      _g.pick('سُجّل حتى الآن', 'Recorded so far', fr: 'Enregistré jusqu’ici', id: 'Tercatat sejauh ini', es: 'Registrado hasta ahora', tr: 'Şimdiye kadar kaydedilen', ms: 'Direkod setakat ini', ur: 'اب تک درج');
  String get sendShopping =>
      _g.pick('أرسل قائمة الشراء', 'Send the shopping list', fr: 'Envoyer la liste d’achats', id: 'Kirim daftar belanja', es: 'Enviar la lista de compra', tr: 'Alışveriş listesini gönder', ms: 'Hantar senarai belian', ur: 'خریداری کی فہرست بھیجیں');
  String get recordGiving =>
      _g.pick('سجّلها صدقة', 'Record as charity', fr: 'Enregistrer comme don', id: 'Catat sebagai sedekah', es: 'Registrar como donación', tr: 'Sadaka olarak kaydet', ms: 'Rekod sebagai sedekah', ur: 'صدقہ درج کریں');
  String get givingNote =>
      _g.pick('تُسجَّل صدقة في مصاريف شهرك، ولا تنقص من ميزانية رمضان لبيتك. سجّل ما دفعته أنت فقط', 'Counts as charity in your month, not against your home’s Ramadan budget. Record only what you paid yourself', fr: 'Compté comme don dans votre mois, pas dans le budget Ramadan de la maison. N’enregistrez que ce que vous avez payé', id: 'Masuk sebagai sedekah di pengeluaran bulan ini, tidak mengurangi anggaran Ramadan rumah. Catat hanya yang Anda bayar', es: 'Cuenta como donación en tu mes, no en el presupuesto de Ramadán de casa. Registra solo lo que pagaste tú', tr: 'Ayın harcamalarında sadaka sayılır, evin Ramazan bütçesinden düşmez. Yalnızca kendi ödediğini kaydet', ms: 'Dikira sebagai sedekah bulan ini, tidak mengurangkan bajet Ramadan rumah. Rekod hanya yang anda bayar', ur: 'آپ کے ماہانہ اخراجات میں صدقہ شمار ہوگا، گھر کے رمضان بجٹ سے کم نہیں ہوگا۔ صرف وہ درج کریں جو آپ نے ادا کیا');
  String get prepareBasket =>
      _g.pick('جهّز القفة وميزانيتها', 'Prepare the basket and its budget', fr: 'Préparez le panier et son budget', id: 'Siapkan belanja dan anggarannya', es: 'Prepara la cesta y su presupuesto', tr: 'Alışverişi ve bütçesini hazırla', ms: 'Sediakan barangan dan bajetnya', ur: 'خریداری اور اس کا بجٹ تیار کریں');

  /// Arabic counts baskets in its own forms.
  static String _arBaskets(int n) => n == 1
      ? 'قفة واحدة'
      : n == 2
          ? 'قفتين'
          : n % 100 >= 3 && n % 100 <= 10
              ? '$n قفف'
              : '$n قفة';

  String makesBaskets(int n) => _g.pick(
      n == 0 ? 'لا يكفي لقفة واحدة' : 'يكفي لـ ${_arBaskets(n)}',
      n == 0 ? 'Not enough for one' : 'Enough for $n',
      fr: n == 0 ? 'Insuffisant pour un panier' : 'Suffit pour $n',
      id: n == 0 ? 'Belum cukup untuk satu' : 'Cukup untuk $n',
      es: n == 0 ? 'No alcanza para una' : 'Alcanza para $n',
      tr: n == 0 ? 'Bir koliye yetmiyor' : '$n koliye yeter',
      ms: n == 0 ? 'Tidak cukup untuk satu' : 'Cukup untuk $n',
      ur: n == 0 ? 'ایک کے لیے بھی کافی نہیں' : '$n کے لیے کافی');

  String shoppingFor(int n) => _g.pick(
      'مشتريات ${_arBaskets(n)}', 'Shopping for $n baskets',
      fr: 'Achats pour $n paniers', id: 'Belanja untuk $n paket',
      es: 'Compra para $n cestas', tr: '$n koli için alışveriş',
      ms: 'Belian untuk $n bakul', ur: '$n پیکٹوں کی خریداری');
  String get expensesHint =>
      _g.pick('أزل العلامة عمّا لا يخص رمضان، أو أضف ما اشتريته قبله', 'Untick what isn’t for Ramadan, or add what you bought before it', fr: 'Décochez ce qui ne concerne pas Ramadan, ou ajoutez vos achats d’avant', id: 'Hapus centang yang bukan untuk Ramadan, atau tambahkan yang dibeli sebelumnya', es: 'Desmarca lo que no es de Ramadán o añade lo comprado antes', tr: 'Ramazan’a ait olmayanı kaldır ya da önceden aldığını ekle', ms: 'Nyahtanda yang bukan untuk Ramadan, atau tambah yang dibeli sebelumnya', ur: 'جو رمضان کا نہیں اسے ہٹائیں، یا پہلے کی خریداری شامل کریں');
  String get noExpenses =>
      _g.pick('لا مصاريف بعد', 'No expenses yet', fr: 'Aucune dépense', id: 'Belum ada pengeluaran', es: 'Aún no hay gastos', tr: 'Henüz harcama yok', ms: 'Belum ada belanja', ur: 'ابھی کوئی خرچ نہیں');
  String get daily =>
      _g.pick('يوميات رمضان', 'Daily Ramadan buys', fr: 'Achats du jour', id: 'Belanja harian Ramadan', es: 'Compras diarias', tr: 'Günlük alışveriş', ms: 'Belian harian Ramadan', ur: 'رمضان کی روزانہ خریداری');
  String get dailyHint =>
      _g.pick('ضغطة واحدة تُسجّل مصروف اليوم', 'One tap records today’s expense', fr: 'Une touche enregistre la dépense', id: 'Sekali ketuk mencatat pengeluaran hari ini', es: 'Un toque registra el gasto de hoy', tr: 'Tek dokunuşla bugünkü harcamayı kaydet', ms: 'Sekali ketik merekod belanja hari ini', ur: 'ایک ٹچ سے آج کا خرچ درج');
  String get dailySoon =>
      _g.pick('تبدأ مع أول يوم من رمضان', 'Starts on the first day of Ramadan', fr: 'Dès le premier jour du Ramadan', id: 'Mulai hari pertama Ramadan', es: 'Desde el primer día de Ramadán', tr: 'Ramazan’ın ilk günü başlar', ms: 'Bermula hari pertama Ramadan', ur: 'رمضان کے پہلے دن سے');
  String get dailyMonth =>
      _g.pick('منذ بداية رمضان', 'Since Ramadan began', fr: 'Depuis le début du Ramadan', id: 'Sejak awal Ramadan', es: 'Desde que empezó Ramadán', tr: 'Ramazan başından beri', ms: 'Sejak awal Ramadan', ur: 'رمضان کے آغاز سے');
  String get recorded =>
      _g.pick('سُجّل المصروف', 'Expense recorded', fr: 'Dépense enregistrée', id: 'Pengeluaran dicatat', es: 'Gasto registrado', tr: 'Harcama kaydedildi', ms: 'Belanja direkodkan', ur: 'خرچ درج ہو گیا');
  String get undo =>
      _g.pick('تراجع', 'Undo', fr: 'Annuler', id: 'Urungkan', es: 'Deshacer', tr: 'Geri al', ms: 'Batal', ur: 'واپس');
  String get add =>
      _g.pick('إضافة', 'Add', fr: 'Ajouter', id: 'Tambah', es: 'Añadir', tr: 'Ekle', ms: 'Tambah', ur: 'شامل کریں');
  String get itemName =>
      _g.pick('الاسم', 'Name', fr: 'Nom', id: 'Nama', es: 'Nombre', tr: 'Ad', ms: 'Nama', ur: 'نام');
  String get fitr =>
      _g.pick('زكاة الفطر', 'Zakat al-Fitr', fr: 'Zakat al-Fitr', id: 'Zakat fitrah', es: 'Zakat al-Fitr', tr: 'Fitre', ms: 'Zakat fitrah', ur: 'صدقۂ فطر');
  String get fitrHint =>
      _g.pick('اكتب المبلغ المعلن في بلدك للفرد. تُخرج قبل صلاة العيد', 'Enter the amount announced in your country per person. It is given before the Eid prayer', fr: 'Saisissez le montant annoncé dans votre pays par personne. À donner avant la prière de l’Aïd', id: 'Masukkan jumlah per orang yang diumumkan di negara Anda. Ditunaikan sebelum salat Id', es: 'Escribe el importe por persona anunciado en tu país. Se da antes de la oración de Eid', tr: 'Ülkende açıklanan kişi başı tutarı yaz. Bayram namazından önce verilir', ms: 'Masukkan kadar seorang yang diumumkan di negara anda. Ditunaikan sebelum solat Aidilfitri', ur: 'اپنے ملک میں فی کس اعلان شدہ رقم لکھیں۔ نماز عید سے پہلے ادا کی جاتی ہے');
  String get people =>
      _g.pick('عدد الأفراد', 'People', fr: 'Personnes', id: 'Jumlah orang', es: 'Personas', tr: 'Kişi sayısı', ms: 'Bilangan orang', ur: 'افراد کی تعداد');
  String get perPerson =>
      _g.pick('للفرد الواحد', 'Per person', fr: 'Par personne', id: 'Per orang', es: 'Por persona', tr: 'Kişi başı', ms: 'Seorang', ur: 'فی کس');
  String get fitrRecord =>
      _g.pick('سجّلها بعد إخراجها', 'Record it once given', fr: 'Enregistrer une fois donnée', id: 'Catat setelah ditunaikan', es: 'Regístrala al darla', tr: 'Verince kaydet', ms: 'Rekod selepas ditunaikan', ur: 'ادا کرنے کے بعد درج کریں');
  String get fitrDone =>
      _g.pick('سجّلت زكاة الفطر', 'Zakat al-Fitr recorded', fr: 'Zakat al-Fitr enregistrée', id: 'Zakat fitrah dicatat', es: 'Zakat al-Fitr registrada', tr: 'Fitre kaydedildi', ms: 'Zakat fitrah direkodkan', ur: 'صدقۂ فطر درج ہو گیا');
  String get basket =>
      _g.pick('قفة رمضان', 'Ramadan basket', fr: 'Panier du Ramadan', id: 'Belanja Ramadan', es: 'Cesta de Ramadán', tr: 'Ramazan alışverişi', ms: 'Barangan Ramadan', ur: 'رمضان کی خریداری');
  String get basketGulf =>
      _g.pick('مقاضي رمضان', 'Ramadan groceries', fr: 'Courses du Ramadan', id: 'Belanja Ramadan', es: 'Compra de Ramadán', tr: 'Ramazan alışverişi', ms: 'Barangan Ramadan', ur: 'رمضان کی خریداری');
  String get basketHint =>
      _g.pick('قائمة مشترياتك بأسعارك', 'Your shopping list, with your prices', fr: 'Votre liste, avec vos prix', id: 'Daftar belanja dengan harga Anda', es: 'Tu lista, con tus precios', tr: 'Kendi fiyatlarınla listen', ms: 'Senarai belian dengan harga anda', ur: 'آپ کی فہرست، آپ کی قیمتیں');
  String get regionCommon =>
      _g.pick('عام', 'General', fr: 'Général', id: 'Umum', es: 'General', tr: 'Genel', ms: 'Umum', ur: 'عمومی');
  String get regionAlgeria =>
      _g.pick('الجزائر', 'Algeria', fr: 'Algérie', id: 'Aljazair', es: 'Argelia', tr: 'Cezayir', ms: 'Algeria', ur: 'الجزائر');
  String get regionGulf =>
      _g.pick('الخليج', 'Gulf', fr: 'Golfe', id: 'Teluk', es: 'Golfo', tr: 'Körfez', ms: 'Teluk', ur: 'خلیج');
  String get food =>
      _g.pick('مواد غذائية', 'Food', fr: 'Alimentation', id: 'Makanan', es: 'Alimentos', tr: 'Gıda', ms: 'Makanan', ur: 'کھانے کی اشیا');
  String get home =>
      _g.pick('تنظيف ولوازم', 'Cleaning and supplies', fr: 'Entretien et ustensiles', id: 'Kebersihan dan perlengkapan', es: 'Limpieza y menaje', tr: 'Temizlik ve malzeme', ms: 'Pembersihan dan kelengkapan', ur: 'صفائی اور لوازمات');
  String get need =>
      _g.pick('أحتاجها', 'I need it', fr: 'À acheter', id: 'Perlu', es: 'Lo necesito', tr: 'Gerekli', ms: 'Perlu', ur: 'ضرورت ہے');
  String get have =>
      _g.pick('عندي في البيت', 'I have it', fr: 'J’en ai déjà', id: 'Sudah ada', es: 'Ya lo tengo', tr: 'Evde var', ms: 'Sudah ada', ur: 'گھر میں ہے');
  String get bought =>
      _g.pick('اشتريتها', 'Bought', fr: 'Acheté', id: 'Sudah dibeli', es: 'Comprado', tr: 'Alındı', ms: 'Sudah dibeli', ur: 'خرید لی');
  String get recordedTag =>
      _g.pick('مسجّلة', 'Recorded', fr: 'Enregistré', id: 'Tercatat', es: 'Registrado', tr: 'Kayıtlı', ms: 'Direkod', ur: 'درج شدہ');
  String get quantity =>
      _g.pick('الكمية', 'Quantity', fr: 'Quantité', id: 'Jumlah', es: 'Cantidad', tr: 'Miktar', ms: 'Kuantiti', ur: 'مقدار');
  String get unitPrice =>
      _g.pick('سعر الوحدة', 'Price of one', fr: 'Prix unitaire', id: 'Harga satuan', es: 'Precio unitario', tr: 'Birim fiyat', ms: 'Harga seunit', ur: 'ایک کی قیمت');
  String get lastPrice =>
      _g.pick('آخر سعر سجّلته', 'Your last price', fr: 'Votre dernier prix', id: 'Harga terakhir Anda', es: 'Tu último precio', tr: 'Son yazdığın fiyat', ms: 'Harga terakhir anda', ur: 'آپ کی آخری قیمت');
  String get sum =>
      _g.pick('المجموع', 'Total', fr: 'Total', id: 'Total', es: 'Total', tr: 'Toplam', ms: 'Jumlah', ur: 'کل');
  String get overLeft =>
      _g.pick('أكثر من المتبقي في هذه المرحلة', 'More than this stage has left', fr: 'Plus que le reste de cette étape', id: 'Melebihi sisa tahap ini', es: 'Más de lo que queda en esta etapa', tr: 'Bu aşamada kalandan fazla', ms: 'Melebihi baki peringkat ini', ur: 'اس مرحلے کے باقی سے زیادہ');
  String get record =>
      _g.pick('سجّل المشتريات', 'Record purchases', fr: 'Enregistrer les achats', id: 'Catat pembelian', es: 'Registrar compras', tr: 'Alışverişi kaydet', ms: 'Rekod pembelian', ur: 'خریداری درج کریں');
  String get recordPrices =>
      _g.pick('من أسعار المواد', 'From the item prices', fr: 'D’après les prix', id: 'Dari harga barang', es: 'Con los precios', tr: 'Ürün fiyatlarından', ms: 'Daripada harga barang', ur: 'اشیا کی قیمتوں سے');
  String get recordReceipt =>
      _g.pick('من مجموع الوصل', 'From the receipt total', fr: 'D’après le total du ticket', id: 'Dari total struk', es: 'Con el total del recibo', tr: 'Fiş toplamından', ms: 'Daripada jumlah resit', ur: 'رسید کی کل رقم سے');
  String get receiptTotal =>
      _g.pick('مجموع الوصل', 'Receipt total', fr: 'Total du ticket', id: 'Total struk', es: 'Total del recibo', tr: 'Fiş toplamı', ms: 'Jumlah resit', ur: 'رسید کی کل رقم');
  String get nothingToRecord =>
      _g.pick('علّم ما اشتريته أولًا', 'Mark what you bought first', fr: 'Cochez d’abord vos achats', id: 'Tandai yang sudah dibeli dulu', es: 'Marca primero lo comprado', tr: 'Önce aldıklarını işaretle', ms: 'Tanda yang dibeli dahulu', ur: 'پہلے خریدی ہوئی اشیا پر نشان لگائیں');
  String get allRecorded =>
      _g.pick('كل المشتريات مسجّلة', 'All purchases are recorded', fr: 'Tous les achats sont enregistrés', id: 'Semua pembelian sudah dicatat', es: 'Todas las compras están registradas', tr: 'Tüm alışverişler kaydedildi', ms: 'Semua pembelian sudah direkod', ur: 'تمام خریداری درج ہو چکی');
  String get paid =>
      _g.pick('اشتريت بـ', 'You bought for', fr: 'Achats faits', id: 'Sudah dibelanjakan', es: 'Has comprado por', tr: 'Alışveriş tutarı', ms: 'Sudah dibelanjakan', ur: 'خریداری کی رقم');
  String get next =>
      _g.pick('التالي', 'Next', fr: 'Suivant', id: 'Berikutnya', es: 'Siguiente', tr: 'Sonraki', ms: 'Seterusnya', ur: 'اگلا');

  /// "Bought (12)", "I have it (3)": the title of a folded part.
  String folded(String name, int count) => '$name ($count)';
  String get boughtPart =>
      _g.pick('تم شراؤه', 'Bought', fr: 'Déjà acheté', id: 'Sudah dibeli', es: 'Ya comprado', tr: 'Alınanlar', ms: 'Sudah dibeli', ur: 'خرید لیا');
  String get renewFresh =>
      _g.pick('أسبوع جديد: جدّد المواد الطازجة', 'New week: renew fresh items', fr: 'Nouvelle semaine : produits frais', id: 'Minggu baru: perbarui bahan segar', es: 'Semana nueva: renovar frescos', tr: 'Yeni hafta: tazeleri yenile', ms: 'Minggu baharu: bahan segar', ur: 'نیا ہفتہ: تازہ اشیا دوبارہ');
  String get newList =>
      _g.pick('ابدأ قائمة جديدة', 'Start a new list', fr: 'Nouvelle liste', id: 'Mulai daftar baru', es: 'Empezar lista nueva', tr: 'Yeni liste', ms: 'Senarai baharu', ur: 'نئی فہرست شروع کریں');
  String get newListAsk =>
      _g.pick('تبقى المواد وآخر أسعارها، وتعود كلها إلى الشراء.', 'Items and their last prices stay; everything goes back to buy.', fr: 'Les articles et derniers prix restent ; tout revient à acheter.', id: 'Barang dan harga terakhir tetap; semua kembali ke daftar beli.', es: 'Se conservan los artículos y últimos precios; todo vuelve a la lista.', tr: 'Ürünler ve son fiyatlar kalır; hepsi yeniden alınacak olur.', ms: 'Barang dan harga terakhir kekal; semua kembali untuk dibeli.', ur: 'اشیا اور آخری قیمتیں رہیں گی؛ سب دوبارہ خریدنی ہوں گی۔');
  String get unrecordedAsk =>
      _g.pick('لم تسجّل بعض مشترياتك بعد. هل تتابع دون تسجيلها؟', 'Some purchases aren’t recorded yet. Continue without them?', fr: 'Certains achats ne sont pas enregistrés. Continuer ?', id: 'Sebagian pembelian belum dicatat. Lanjutkan?', es: 'Hay compras sin registrar. ¿Continuar?', tr: 'Bazı alışverişler kaydedilmedi. Devam edilsin mi?', ms: 'Sesetengah belian belum direkod. Teruskan?', ur: 'کچھ خریداری درج نہیں ہوئی۔ جاری رکھیں؟');
  String get send =>
      _g.pick('أرسل القفة للعائلة', 'Send the list to family', fr: 'Envoyer la liste à la famille', id: 'Kirim daftar ke keluarga', es: 'Enviar la lista a la familia', tr: 'Listeyi aileye gönder', ms: 'Hantar senarai kepada keluarga', ur: 'فہرست گھر والوں کو بھیجیں');
  String get showPrices =>
      _g.pick('إظهار الأسعار', 'Show prices', fr: 'Afficher les prix', id: 'Tampilkan harga', es: 'Mostrar precios', tr: 'Fiyatları göster', ms: 'Papar harga', ur: 'قیمتیں دکھائیں');
  String get sendImage =>
      _g.pick('إرسال كصورة', 'Send as image', fr: 'Envoyer en image', id: 'Kirim gambar', es: 'Enviar imagen', tr: 'Resim gönder', ms: 'Hantar imej', ur: 'تصویر بھیجیں');
  String get sendText =>
      _g.pick('إرسال كنص', 'Send as text', fr: 'Envoyer en texte', id: 'Kirim teks', es: 'Enviar texto', tr: 'Metin gönder', ms: 'Hantar teks', ur: 'متن بھیجیں');
  String get sendList =>
      _g.pick('إرسال كقائمة', 'Send as a list', fr: 'Envoyer en liste', id: 'Kirim sebagai daftar', es: 'Enviar como lista', tr: 'Liste olarak gönder', ms: 'Hantar sebagai senarai', ur: 'فہرست کے طور پر بھیجیں');
  String get sendListHint =>
      _g.pick('رابط يفتحه المستلم ويعلّم ما يشتريه، بلا حساب. من لديه الرابط يرى القائمة', 'A link the receiver opens to tick what they buy, no account needed. Anyone with the link sees the list', fr: 'Un lien à ouvrir pour cocher ses achats, sans compte. Qui a le lien voit la liste', id: 'Tautan untuk dibuka dan dicentang penerima, tanpa akun. Siapa pun yang punya tautan bisa melihat daftar', es: 'Un enlace para abrir y marcar lo comprado, sin cuenta. Quien tenga el enlace ve la lista', tr: 'Alıcının açıp aldıklarını işaretlediği bir bağlantı, hesap gerekmez. Bağlantıya sahip olan listeyi görür', ms: 'Pautan untuk dibuka dan ditanda penerima, tanpa akaun. Sesiapa yang ada pautan nampak senarai', ur: 'ایک لنک جسے وصول کنندہ کھول کر خریدی چیزوں پر نشان لگائے، اکاؤنٹ کے بغیر۔ جس کے پاس لنک ہو وہ فہرست دیکھ سکتا ہے');
  String get openAndTick =>
      _g.pick('افتحها وعلّم ما تشتريه', 'Open it and tick as you shop', fr: 'Ouvrez-la et cochez vos achats', id: 'Buka dan centang saat belanja', es: 'Ábrela y marca lo que compres', tr: 'Aç ve aldıklarını işaretle', ms: 'Buka dan tanda semasa membeli', ur: 'اسے کھولیں اور خریدتے ہوئے نشان لگائیں');
  String get nothingToSend =>
      _g.pick('لا شيء في القفة لإرساله', 'Nothing in the list to send', fr: 'Rien à envoyer dans la liste', id: 'Tidak ada yang bisa dikirim dalam daftar', es: 'No hay nada que enviar en la lista', tr: 'Listede gönderilecek bir şey yok', ms: 'Tiada apa untuk dihantar dalam senarai', ur: 'فہرست میں بھیجنے کو کچھ نہیں');

  /// After the list's name, when everything on it is bought.
  String get boughtTag =>
      _g.pick('تم الشراء', 'all bought', fr: 'tout est acheté', id: 'semua sudah dibeli', es: 'todo comprado', tr: 'hepsi alındı', ms: 'semua sudah dibeli', ur: 'سب خرید لیا');
  String get shareFailed =>
      _g.pick('تعذّر الإرسال', 'Could not send', fr: 'Envoi impossible', id: 'Gagal mengirim', es: 'No se pudo enviar', tr: 'Gönderilemedi', ms: 'Gagal dihantar', ur: 'بھیجا نہ جا سکا');
  String get makeYours =>
      _g.pick('جهّز قائمتك مجانًا', 'Make your list for free', fr: 'Faites votre liste gratuitement', id: 'Buat daftar Anda gratis', es: 'Haz tu lista gratis', tr: 'Listeni ücretsiz hazırla', ms: 'Buat senarai anda percuma', ur: 'اپنی فہرست مفت بنائیں');
  String get sharesTooHigh =>
      _g.pick('المبلغ أكبر من المتبقي في الخطة', 'That is more than the plan has left', fr: 'C’est plus que le reste du plan', id: 'Melebihi sisa rencana', es: 'Es más de lo que queda en el plan', tr: 'Planda kalandan fazla', ms: 'Melebihi baki pelan', ur: 'یہ منصوبے کے باقی سے زیادہ ہے');
  String get chooseCats =>
      _g.pick('اختر فئة واحدة على الأقل', 'Choose at least one category', fr: 'Choisissez au moins une catégorie', id: 'Pilih minimal satu kategori', es: 'Elige al menos una categoría', tr: 'En az bir kategori seç', ms: 'Pilih sekurang-kurangnya satu kategori', ur: 'کم از کم ایک زمرہ منتخب کریں');

  String stage(int i) =>
      <String>[stage0, stage1, stage2, stage3, stage4][i];
  String topic(int i) =>
      <String>[topic0, topic1, topic2, topic3, topic4][i];

  /// With Eid money set, Eid clothes leave the weeks: week 3 is the home's
  /// shopping and the last week Zakat al-Fitr.
  String topicWith(int i, {required bool eid}) => !eid || i < 3
      ? topic(i)
      : i == 3
          ? topic3NoEid
          : topic4NoEid;
  String get topic3NoEid =>
      _g.pick('مشتريات البيت', 'Home shopping', fr: 'Courses de la maison', id: 'Belanja rumah', es: 'Compras de casa', tr: 'Ev alışverişi', ms: 'Belian rumah', ur: 'گھر کی خریداری');
  String get topic4NoEid =>
      _g.pick('زكاة الفطر', 'Zakat al-Fitr', fr: 'Zakat al-Fitr', id: 'Zakat fitrah', es: 'Zakat al-Fitr', tr: 'Fitre', ms: 'Zakat fitrah', ur: 'صدقۂ فطر');

  /// "Ramadan in 21 days" (Arabic counts days in its own forms).
  String startsIn(String season, int days) => days <= 0
      ? season
      : _g.pick(
          days == 1
              ? '$season غدًا'
              : days == 2
                  ? '$season بعد يومين'
                  : '$season بعد $days ${days <= 10 ? 'أيام' : 'يومًا'}',
          days == 1 ? '$season tomorrow' : '$season in $days days',
          fr: days == 1 ? '$season demain' : '$season dans $days jours',
          id: days == 1 ? '$season besok' : '$season $days hari lagi',
          es: days == 1 ? '$season mañana' : '$season en $days días',
          tr: days == 1 ? '$season yarın' : '$season: $days gün kaldı',
          ms: days == 1 ? '$season esok' : '$season dalam $days hari',
          ur: days == 1 ? '$season کل' : '$season میں $days دن باقی');

  String get month => _g.pick('رمضان', 'Ramadan',
      fr: 'Ramadan', id: 'Ramadan', es: 'Ramadán', tr: 'Ramazan',
      ms: 'Ramadan', ur: 'رمضان');

  String dayOf(int day) => _g.pick('اليوم $day من رمضان', 'Day $day of Ramadan',
      fr: 'Jour $day du Ramadan', id: 'Hari ke-$day Ramadan',
      es: 'Día $day de Ramadán', tr: 'Ramazan’ın $day. günü',
      ms: 'Hari ke-$day Ramadan', ur: 'رمضان کا دن $day');

  String of(String a, String b) => _g.pick('$a من $b', '$a of $b',
      fr: '$a sur $b', id: '$a dari $b', es: '$a de $b', tr: '$a / $b',
      ms: '$a daripada $b', ur: '$b میں سے $a');

  /// A total that some items without a price are missing from says so.
  String sumOf(int priced, int all) =>
      priced == all ? sum : '$sum (${of('$priced', '$all')})';

  String basketTitle(BasketRegion r) =>
      r == BasketRegion.gulf ? basketGulf : basket;

  String region(BasketRegion r) => switch (r) {
        BasketRegion.common => regionCommon,
        BasketRegion.algeria => regionAlgeria,
        BasketRegion.gulf => regionGulf,
      };

  String group(BasketGroup g) => g == BasketGroup.food ? food : home;

  String state(BasketState s) => switch (s) {
        BasketState.need => need,
        BasketState.have => have,
        BasketState.bought => bought,
      };

  String item(BasketItem i) => i.name.isNotEmpty ? i.name : name(i.key);

  /// The name of a ready-made basket item or daily buy.
  String name(String key) => switch (key) {
        'dates' => _g.pick('تمر', 'Dates', fr: 'Dattes', id: 'Kurma', es: 'Dátiles', tr: 'Hurma', ms: 'Kurma', ur: 'کھجور'),
        'rice' => _g.pick('أرز', 'Rice', fr: 'Riz', id: 'Beras', es: 'Arroz', tr: 'Pirinç', ms: 'Beras', ur: 'چاول'),
        'flour' => _g.pick('دقيق', 'Flour', fr: 'Farine', id: 'Tepung', es: 'Harina', tr: 'Un', ms: 'Tepung', ur: 'آٹا'),
        'oil' => _g.pick('زيت', 'Oil', fr: 'Huile', id: 'Minyak', es: 'Aceite', tr: 'Yağ', ms: 'Minyak', ur: 'تیل'),
        'sugar' => _g.pick('سكر', 'Sugar', fr: 'Sucre', id: 'Gula', es: 'Azúcar', tr: 'Şeker', ms: 'Gula', ur: 'چینی'),
        'tea' => _g.pick('شاي', 'Tea', fr: 'Thé', id: 'Teh', es: 'Té', tr: 'Çay', ms: 'Teh', ur: 'چائے'),
        'coffee' => _g.pick('قهوة', 'Coffee', fr: 'Café', id: 'Kopi', es: 'Café', tr: 'Kahve', ms: 'Kopi', ur: 'کافی'),
        'lentils' => _g.pick('عدس', 'Lentils', fr: 'Lentilles', id: 'Lentil', es: 'Lentejas', tr: 'Mercimek', ms: 'Lentil', ur: 'مسور'),
        'chickpeas' => _g.pick('حمص', 'Chickpeas', fr: 'Pois chiches', id: 'Kacang arab', es: 'Garbanzos', tr: 'Nohut', ms: 'Kacang kuda', ur: 'چنے'),
        'tomato' => _g.pick('معجون طماطم', 'Tomato paste', fr: 'Concentré de tomate', id: 'Pasta tomat', es: 'Tomate concentrado', tr: 'Domates salçası', ms: 'Pes tomato', ur: 'ٹماٹر پیسٹ'),
        'spices' => _g.pick('توابل', 'Spices', fr: 'Épices', id: 'Rempah', es: 'Especias', tr: 'Baharat', ms: 'Rempah', ur: 'مصالحے'),
        'nuts' => _g.pick('مكسرات', 'Nuts', fr: 'Fruits secs', id: 'Kacang-kacangan', es: 'Frutos secos', tr: 'Kuruyemiş', ms: 'Kekacang', ur: 'خشک میوے'),
        'meat' => _g.pick('لحم ودجاج', 'Meat and chicken', fr: 'Viande et poulet', id: 'Daging dan ayam', es: 'Carne y pollo', tr: 'Et ve tavuk', ms: 'Daging dan ayam', ur: 'گوشت اور مرغی'),
        'milk' => _g.pick('حليب وبيض', 'Milk and eggs', fr: 'Lait et œufs', id: 'Susu dan telur', es: 'Leche y huevos', tr: 'Süt ve yumurta', ms: 'Susu dan telur', ur: 'دودھ اور انڈے'),
        'veg' => _g.pick('خضر وفواكه', 'Vegetables and fruit', fr: 'Légumes et fruits', id: 'Sayur dan buah', es: 'Verduras y fruta', tr: 'Sebze ve meyve', ms: 'Sayur dan buah', ur: 'سبزیاں اور پھل'),
        'dish' => _g.pick('سائل الأواني', 'Dish soap', fr: 'Liquide vaisselle', id: 'Sabun cuci piring', es: 'Lavavajillas', tr: 'Bulaşık deterjanı', ms: 'Sabun pinggan', ur: 'برتن دھونے کا صابن'),
        'laundry' => _g.pick('مسحوق الغسيل', 'Laundry powder', fr: 'Lessive', id: 'Deterjen', es: 'Detergente', tr: 'Çamaşır deterjanı', ms: 'Serbuk pencuci', ur: 'کپڑے دھونے کا پاؤڈر'),
        'floor' => _g.pick('منظف الأرضيات', 'Floor cleaner', fr: 'Nettoyant sol', id: 'Pembersih lantai', es: 'Limpiasuelos', tr: 'Yer temizleyici', ms: 'Pencuci lantai', ur: 'فرش کلینر'),
        'bags' => _g.pick('أكياس ومناديل', 'Bags and tissues', fr: 'Sacs et mouchoirs', id: 'Kantong dan tisu', es: 'Bolsas y pañuelos', tr: 'Poşet ve mendil', ms: 'Beg dan tisu', ur: 'تھیلے اور ٹشو'),
        'boxes' => _g.pick('علب حفظ وورق ألمنيوم', 'Food boxes and foil', fr: 'Boîtes et aluminium', id: 'Wadah dan aluminium foil', es: 'Recipientes y aluminio', tr: 'Saklama kabı ve folyo', ms: 'Bekas dan kerajang', ur: 'ڈبے اور فوائل'),
        'frik' => _g.pick('فريك', 'Frik (green wheat)', fr: 'Frik'),
        'diouls' => _g.pick('ديول', 'Diouls (brick sheets)', fr: 'Diouls'),
        'semolina' => _g.pick('سميد', 'Semolina', fr: 'Semoule'),
        'prunes' => _g.pick('برقوق مجفف', 'Prunes', fr: 'Pruneaux'),
        'blossom' => _g.pick('ماء زهر', 'Orange blossom water', fr: 'Eau de fleur d’oranger'),
        'raselhanout' => _g.pick('رأس الحانوت', 'Ras el hanout', fr: 'Ras el hanout'),
        'cardamom' => _g.pick('هيل', 'Cardamom', fr: 'Cardamome'),
        'samosa' => _g.pick('رقائق السمبوسة', 'Samosa sheets', fr: 'Feuilles à samoussa'),
        'harees' => _g.pick('هريس', 'Harees', fr: 'Harees'),
        'jareesh' => _g.pick('جريش', 'Jareesh', fr: 'Jareesh'),
        'laban' => _g.pick('لبن', 'Laban', fr: 'Laban'),
        'bread' => _g.pick('خبز', 'Bread', fr: 'Pain', id: 'Roti', es: 'Pan', tr: 'Ekmek', ms: 'Roti', ur: 'روٹی'),
        'milk1' => _g.pick('حليب', 'Milk', fr: 'Lait', id: 'Susu', es: 'Leche', tr: 'Süt', ms: 'Susu', ur: 'دودھ'),
        'flan' => _g.pick('فلان', 'Flan', fr: 'Flan'),
        'qalb' => _g.pick('قلب اللوز', 'Qalb el louz', fr: 'Qalb el louz'),
        'zlabia' => _g.pick('زلابية', 'Zlabia', fr: 'Zlabia'),
        'juice' => _g.pick('عصير', 'Juice', fr: 'Jus', id: 'Jus', es: 'Zumo', tr: 'Meyve suyu', ms: 'Jus', ur: 'جوس'),
        'laban1' => _g.pick('لبن', 'Laban', fr: 'Laban'),
        'samosa1' => _g.pick('سمبوسة', 'Samosas', fr: 'Samoussas'),
        'luqaimat' => _g.pick('لقيمات', 'Luqaimat', fr: 'Luqaimat'),
        'sweets' => _g.pick('حلويات', 'Sweets', fr: 'Pâtisseries', id: 'Kue manis', es: 'Dulces', tr: 'Tatlı', ms: 'Kuih', ur: 'مٹھائی'),
        _ => key,
      };
}
