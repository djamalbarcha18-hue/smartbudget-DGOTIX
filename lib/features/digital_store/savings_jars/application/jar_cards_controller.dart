import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/storage/local_list_store.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';

/// Savings cards, kept on the device only (no Supabase, no cloud file):
/// the PDF is made again on demand from these few numbers.
final jarCardStoreProvider = Provider<LocalListStore<JarCard>>((ref) {
  final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
  final LocalListStore<JarCard> store = LocalListStore<JarCard>(
    key: 'sb_jar_cards_$userId',
    fromJson: JarCard.fromJson,
    toJson: (JarCard c) => c.toJson(),
    idOf: (JarCard c) => c.id,
    // Most recently changed first.
    compare: (JarCard a, JarCard b) => b.updatedAt.compareTo(a.updatedAt),
  );
  ref.onDispose(store.dispose);
  return store;
});

final jarCardsProvider = StreamProvider<List<JarCard>>(
    (ref) => ref.watch(jarCardStoreProvider).watchAll());

final jarCardActionsProvider =
    Provider<JarCardActions>((ref) => JarCardActions(ref));

class JarCardActions {
  JarCardActions(this._ref);
  final Ref _ref;

  LocalListStore<JarCard> get _store => _ref.read(jarCardStoreProvider);

  static String newId() => '${JarCard.idPrefix}'
      '${AppClock.now().microsecondsSinceEpoch.toRadixString(36)}';

  /// A fresh seed for a new varied layout.
  static int newSeed() =>
      AppClock.now().microsecondsSinceEpoch & 0x7fffffff;

  Future<void> save(JarCard c) => _store.upsert(c);

  Future<void> delete(String id) => _store.delete(id);

  /// Ticks a jar, or unticks it (a mistake is one tap to undo).
  Future<JarCard> toggle(JarCard c, int index) async {
    final JarCard next = c.toggle(index, AppClock.now());
    await _store.upsert(next);
    return next;
  }
}
