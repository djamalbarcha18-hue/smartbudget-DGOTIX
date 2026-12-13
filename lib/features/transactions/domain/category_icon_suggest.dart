import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// Picks an icon for a category the user names, from the name alone: a
/// fixed word list in Arabic (with Algerian words), French and English. No
/// network, no AI, nothing stored: the same name always gives the same icon.
///
/// Keys are those of `pickableCategoryIcons`; a test keeps them in step.

/// The icons in the order the full picker shows them, in groups. Income
/// categories see the income group first.
const List<List<String>> categoryIconGroups = <List<String>>[
  <String>[
    'cart', 'food', 'coffee', 'home', 'car', 'bus', 'health', 'school', //
    'child', 'gift', 'shirt', 'phone', 'wifi', 'bolt', 'water', 'fitness',
    'movie', 'game', 'book', 'pets', 'plane', 'tools', 'work', 'star',
  ],
  <String>['fuel', 'carRepair', 'parking', 'taxi'],
  <String>['vegetables', 'bread', 'fish', 'snacks', 'sweets'],
  <String>[
    'gasBottle', 'furniture', 'renovation', 'cleaning', 'laundry', 'garden', //
  ],
  <String>['pharmacy', 'barber', 'beauty', 'sports', 'emergency'],
  <String>['celebration', 'flowers', 'mosque', 'charity'],
  <String>['loan', 'insurance', 'savings', 'subscription'],
  <String>['hotel', 'luggage'],
  _incomeGroup,
];

const List<String> _incomeGroup = <String>[
  'salary', 'business', 'freelance', 'rent', 'invest', 'bonus', 'sell', //
];

List<List<String>> categoryIconGroupsFor(TransactionType type) =>
    type == TransactionType.income
        ? <List<String>>[
            _incomeGroup,
            ...categoryIconGroups.where((List<String> g) => g != _incomeGroup),
          ]
        : categoryIconGroups;

/// Shown before anything is typed (or when nothing matches).
List<String> defaultCategoryIcons(TransactionType type) =>
    type == TransactionType.income
        ? const <String>['salary', 'business', 'freelance', 'rent', 'invest']
        : const <String>['cart', 'food', 'home', 'car', 'health'];

/// The colour family that goes with an icon, so a category gets a sensible
/// colour without asking. Names are `CategoryFamily` names.
String familyForIcon(String key, TransactionType type) {
  if (type == TransactionType.income) {
    return switch (key) {
      'rent' || 'invest' || 'sell' || 'savings' || 'home' => 'incomePassive',
      'business' || 'freelance' || 'work' || 'tools' || 'phone' => 'incomeWork',
      'gift' || 'charity' || 'bonus' || 'celebration' || 'flowers' =>
        'incomeGift',
      _ => 'income',
    };
  }
  return _expenseFamily[key] ?? 'commitments';
}

const Map<String, String> _expenseFamily = <String, String>{
  'cart': 'food', 'food': 'food', 'coffee': 'food', 'vegetables': 'food', //
  'bread': 'food', 'fish': 'food', 'snacks': 'food', 'sweets': 'food',
  'car': 'mobility', 'bus': 'mobility', 'plane': 'mobility', //
  'fuel': 'mobility', 'carRepair': 'mobility', 'parking': 'mobility',
  'taxi': 'mobility', 'hotel': 'mobility', 'luggage': 'mobility',
  'home': 'basics', 'bolt': 'basics', 'water': 'basics', 'wifi': 'basics', //
  'phone': 'basics', 'tools': 'basics', 'gasBottle': 'basics',
  'furniture': 'basics', 'renovation': 'basics', 'cleaning': 'basics',
  'laundry': 'basics', 'garden': 'basics',
  'health': 'lifestyle', 'child': 'lifestyle', 'gift': 'lifestyle', //
  'shirt': 'lifestyle', 'fitness': 'lifestyle', 'movie': 'lifestyle',
  'game': 'lifestyle', 'pets': 'lifestyle', 'pharmacy': 'lifestyle',
  'barber': 'lifestyle', 'beauty': 'lifestyle', 'sports': 'lifestyle',
  'celebration': 'lifestyle', 'flowers': 'lifestyle', 'star': 'lifestyle',
};

/// Up to [max] icon keys for [name], best first; empty when nothing fits.
List<String> suggestCategoryIcons(String name, {int max = 3}) {
  final String n = normalizeCategoryWord(name);
  if (n.length < 2) return const <String>[];
  final List<String> tokens = n.split(' ');
  final Map<String, int> score = <String, int>{};
  _keywords.forEach((String key, List<String> words) {
    for (final String raw in words) {
      final String w = normalizeCategoryWord(raw);
      final bool latin = w.codeUnits.every((int u) => u < 0x80);
      // Latin words match from the start of a word ("carb" is not "car");
      // Arabic ones anywhere, so prefixes like ال / و / ب still match.
      final bool hit = latin
          ? tokens.any((String t) => t.startsWith(w))
          : n.contains(w);
      if (hit && w.length > (score[key] ?? 0)) score[key] = w.length;
    }
  });
  final List<String> keys = score.keys.toList()
    ..sort((String a, String b) => score[b]!.compareTo(score[a]!));
  return keys.take(max).toList();
}

/// Lower case, no accents or Arabic vowel marks, one spelling for the
/// letters people write in several ways (أ إ آ → ا, ة → ه, ى → ي).
String normalizeCategoryWord(String s) {
  final StringBuffer b = StringBuffer();
  for (final int r in s.toLowerCase().trim().runes) {
    if (r >= 0x064B && r <= 0x0652 || r == 0x0640) continue; // marks, tatweel
    b.write(switch (r) {
      0x0623 || 0x0625 || 0x0622 => 'ا',
      0x0629 => 'ه',
      0x0649 => 'ي',
      0x00E0 || 0x00E2 || 0x00E4 => 'a',
      0x00E7 => 'c',
      0x00E8 || 0x00E9 || 0x00EA || 0x00EB => 'e',
      0x00EE || 0x00EF => 'i',
      0x00F4 || 0x00F6 => 'o',
      0x00F9 || 0x00FB || 0x00FC => 'u',
      0x0153 => 'oe',
      _ => String.fromCharCode(r),
    });
  }
  return b.toString().replaceAll(RegExp(r'[\s\-_/.,]+'), ' ').trim();
}

const Map<String, List<String>> _keywords = <String, List<String>>{
  'cart': <String>['تسوق', 'مشتريات', 'سوبر', 'ماركت', 'حانوت', 'courses',
      'shopping', 'grocer', 'supermarch', 'epicerie'],
  'food': <String>['طعام', 'غداء', 'عشاء', 'مطعم', 'ماكله', 'repas',
      'restau', 'food', 'meal', 'lunch', 'dinner'],
  'coffee': <String>['قهوه', 'مقهى', 'كافي', 'قهاوي', 'cafe', 'coffee'],
  'home': <String>['سكن', 'بيت', 'منزل', 'logement', 'maison',
      'house', 'home'],
  'car': <String>['سياره', 'طوموبيل', 'لوطو', 'voiture', 'auto', 'car'],
  'bus': <String>['حافله', 'نقل', 'ترامواي', 'ميترو', 'قطار', 'transport',
      'bus', 'train', 'metro', 'tram'],
  'health': <String>['صحه', 'طبيب', 'دكتور', 'مستشفى', 'عياده', 'تحاليل',
      'sante', 'medecin', 'docteur', 'clinique', 'health', 'doctor'],
  'school': <String>['مدرسه', 'تعليم', 'دراسه', 'جامعه', 'دروس', 'ecole',
      'etude', 'universite', 'school', 'tuition'],
  'child': <String>['اطفال', 'طفل', 'اولاد', 'رضيع', 'حفاظات', 'enfant',
      'bebe', 'couche', 'child', 'kids', 'baby'],
  'gift': <String>['هديه', 'هدايا', 'cadeau', 'gift'],
  'shirt': <String>['ملابس', 'لباس', 'حوايج', 'احذيه', 'vetement', 'habit',
      'chaussure', 'clothes', 'shoes'],
  'phone': <String>['هاتف', 'تلفون', 'جوال', 'فليكسي', 'رصيد', 'telephone',
      'mobile', 'flexy', 'phone'],
  'wifi': <String>['انترنت', 'ويفي', 'internet', 'wifi', 'fibre', 'adsl'],
  'bolt': <String>['كهرباء', 'ضو', 'سونلغاز', 'electricite', 'sonelgaz',
      'electric', 'power'],
  'water': <String>['ماء', 'مياه', 'eau', 'water'],
  'fitness': <String>['جيم', 'لياقه', 'قاعه رياضه', 'gym', 'fitness',
      'musculation'],
  'movie': <String>['سينما', 'ترفيه', 'افلام', 'cinema', 'film', 'movie',
      'loisir'],
  'game': <String>['العاب', 'لعبه', 'بلايستيشن', 'jeu', 'game', 'gaming',
      'playstation'],
  'book': <String>['كتب', 'كتاب', 'مكتبه', 'ادوات مدرسيه', 'livre',
      'librairie', 'book'],
  'pets': <String>['حيوان', 'كلب', 'بيطري', 'animal', 'chat', 'chien',
      'veterinaire', 'pet', 'cat', 'dog'],
  'plane': <String>['سفر', 'طيران', 'تذكره', 'رحله', 'voyage', 'avion',
      'travel', 'flight', 'trip'],
  'tools': <String>['صيانه', 'تصليح', 'اصلاح', 'سباك', 'entretien',
      'reparation', 'plombier', 'repair', 'maintenance'],
  'work': <String>['عمل', 'خدمه', 'شغل', 'مكتب', 'travail', 'bureau', 'work',
      'office'],
  'fuel': <String>['وقود', 'بنزين', 'مازوت', 'ليصونص', 'محطه', 'essence',
      'carburant', 'gasoil', 'diesel', 'fuel', 'petrol', 'gas station'],
  'carRepair': <String>['ميكانيك', 'عجلات', 'لاروا', 'فيدونج', 'زيت محرك',
      'garage', 'mecanique', 'pneu', 'vidange', 'mechanic', 'tyre', 'tire'],
  'parking': <String>['موقف', 'باركينغ', 'حظيره', 'parking', 'stationnement'],
  'taxi': <String>['تاكسي', 'طاكسي', 'كلونديستان', 'يسير', 'taxi', 'uber',
      'yassir'],
  'vegetables': <String>['خضر', 'خضار', 'فواكه', 'فاكهه', 'غلال', 'legume',
      'fruit', 'vegetable', 'veggie'],
  'bread': <String>['خبز', 'مخبزه', 'كسره', 'boulang',
      'pain', 'bread', 'bakery'],
  'fish': <String>['سمك', 'حوت', 'سردين', 'poisson', 'sardine', 'fish',
      'seafood'],
  'snacks': <String>['وجبات', 'سريعه', 'بيتزا', 'كرانتيكا', 'سندويتش', 'فاست',
      'snack', 'pizza', 'sandwich', 'fast food', 'burger'],
  'sweets': <String>['حلويات', 'حلوى', 'كيك', 'قاطو', 'patisserie', 'gateau',
      'dessert', 'sweet', 'cake'],
  'gasBottle': <String>['قارور', 'بوطه', 'غاز', 'قاز', 'butane', 'bouteille',
      'propane', 'gas bottle'],
  'furniture': <String>['اثاث', 'فرش', 'meuble', 'furniture'],
  'renovation': <String>['ترميم', 'بناء', 'اشغال', 'دهان', 'renovation',
      'construction', 'travaux', 'peinture', 'building'],
  'cleaning': <String>['تنظيف', 'منظفات', 'صابون', 'menage', 'nettoyage',
      'cleaning', 'detergent'],
  'laundry': <String>['غسيل', 'مصبنه', 'pressing', 'lessive', 'laverie',
      'laundry'],
  'garden': <String>['حديقه', 'جنان', 'نباتات', 'jardin', 'plante', 'garden',
      'plant'],
  'pharmacy': <String>['صيدليه', 'دواء', 'ادويه', 'pharmacie', 'medicament',
      'pharmacy', 'medicine'],
  'barber': <String>['حلاق', 'حلاقه', 'coiffeur', 'barbier', 'barber',
      'haircut'],
  'beauty': <String>['تجميل', 'عنايه', 'عطور', 'حمام', 'beaute', 'cosmetique',
      'parfum', 'hammam', 'beauty', 'care', 'spa'],
  'sports': <String>['رياضه', 'ملعب', 'نادي', 'sport', 'foot', 'club'],
  'emergency': <String>['طوارئ', 'طارئ', 'urgence', 'emergency'],
  'celebration': <String>['مناسبه', 'مناسبات', 'عرس', 'زفاف', 'عيد', 'حفله',
      'ختان', 'mariage', 'fete', 'wedding', 'party', 'eid'],
  'flowers': <String>['زهور', 'ورود', 'fleur', 'flower'],
  'mosque': <String>['مسجد', 'جامع', 'عمره', 'mosquee', 'hajj', 'omra',
      'umrah', 'mosque'],
  'charity': <String>['صدقه', 'تبرع', 'زكاه', 'خير', 'don', 'charite',
      'zakat', 'charity', 'donation'],
  'loan': <String>['قرض', 'ديون', 'قسط', 'اقساط', 'كريدي', 'credit',
      'pret', 'dette', 'loan', 'debt'],
  'insurance': <String>['تامين', 'assurance', 'insurance'],
  'savings': <String>['ادخار', 'توفير', 'تحويش', 'epargne', 'saving'],
  'subscription': <String>['اشتراك', 'نتفليكس', 'abonnement', 'netflix',
      'spotify', 'subscription'],
  'hotel': <String>['فندق', 'نزل', 'اقامه', 'hotel', 'airbnb'],
  'luggage': <String>['حقائب', 'حقيبه', 'امتعه', 'valise', 'bagage',
      'luggage', 'suitcase'],
  'salary': <String>['راتب', 'اجر', 'شهريه', 'خلاص', 'مرتب', 'salaire',
      'paie', 'salary', 'wage', 'payroll'],
  'business': <String>['تجاره', 'محل', 'متجر', 'مشروع', 'commerce',
      'boutique', 'magasin', 'business', 'shop', 'store'],
  'freelance': <String>['عمل حر', 'فريلانس', 'مستقل', 'برمجه', 'تصميم',
      'freelance', 'independant', 'design', 'coding'],
  'rent': <String>['ايجار', 'كراء', 'كرا', 'loyer', 'location', 'rent'],
  'invest': <String>['استثمار', 'اسهم', 'بورصه', 'ارباح', 'investissement',
      'bourse', 'dividende', 'invest', 'stock', 'dividend'],
  'bonus': <String>['مكافاه', 'منحه', 'حوافز', 'بريم', 'prime', 'bonus',
      'reward'],
  'sell': <String>['مبيعات', 'بيوع', 'vente', 'vendre', 'sale', 'sell'],
};
