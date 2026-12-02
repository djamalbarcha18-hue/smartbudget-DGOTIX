import 'package:flutter/widgets.dart';

import 'package:smartbudget/features/digital_store/presentation/digital_store_page.dart';
import 'package:smartbudget/features/digital_store/prints/presentation/prints_studio_page.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_cards_page.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_studio_page.dart';

/// The Digital Store's pages, in one library so the router loads them (and
/// the PDF code behind them) only when the store is first opened.
enum StorePage { home, jarCards, jarStudio, prints }

Widget storePage(StorePage page, {String id = 'new'}) => switch (page) {
      StorePage.home => const DigitalStorePage(),
      StorePage.jarCards => const JarCardsPage(),
      StorePage.jarStudio => JarStudioPage(key: ValueKey<String>(id), cardId: id),
      StorePage.prints => const PrintsStudioPage(),
    };
