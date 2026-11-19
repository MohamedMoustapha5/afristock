import '../notifications/notifications_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'stock_repository.dart';

/// Critères de recherche de la liste des produits.
class FiltreProduits {
  const FiltreProduits({this.q = '', this.etat, this.categorieId, this.archives = false});

  final String q;

  /// `null` (tous), `alerte`, `bas` ou `rupture`.
  final String? etat;
  final int? categorieId;
  final bool archives;

  FiltreProduits copie({String? q, Object? etat = _inchange, Object? categorieId = _inchange, bool? archives}) =>
      FiltreProduits(
        q: q ?? this.q,
        etat: identical(etat, _inchange) ? this.etat : etat as String?,
        categorieId: identical(categorieId, _inchange) ? this.categorieId : categorieId as int?,
        archives: archives ?? this.archives,
      );
}

const Object _inchange = Object();

class FiltreProduitsNotifier extends Notifier<FiltreProduits> {
  @override
  FiltreProduits build() => const FiltreProduits();

  void definir(FiltreProduits filtre) => state = filtre;
}

final filtreProduitsProvider =
    NotifierProvider<FiltreProduitsNotifier, FiltreProduits>(FiltreProduitsNotifier.new);

/// Pages de produits déjà chargées (défilement infini).
class ListeProduits {
  const ListeProduits(this.items, {required this.page, required this.derniere});

  final List<Produit> items;
  final int page;
  final int derniere;

  bool get aSuite => page < derniere;
}

class ProduitsNotifier extends AutoDisposeAsyncNotifier<ListeProduits> {
  @override
  Future<ListeProduits> build() async {
    final f = ref.watch(filtreProduitsProvider);
    final p = await _charger(f, 1);
    return ListeProduits(p.items, page: p.page, derniere: p.derniere);
  }

  Future<Resultats<Produit>> _charger(FiltreProduits f, int page) => ref.read(stockRepositoryProvider).produits(
        q: f.q,
        etat: f.etat,
        categorieId: f.categorieId,
        archives: f.archives,
        page: page,
      );

  Future<void> chargerPlus() async {
    final actuel = state.valueOrNull;
    if (actuel == null || !actuel.aSuite) return;
    final suite = await _charger(ref.read(filtreProduitsProvider), actuel.page + 1);
    state = AsyncData(ListeProduits([...actuel.items, ...suite.items], page: suite.page, derniere: suite.derniere));
  }
}

final produitsProvider =
    AsyncNotifierProvider.autoDispose<ProduitsNotifier, ListeProduits>(ProduitsNotifier.new);

final categoriesProvider = FutureProvider.autoDispose<List<Categorie>>(
  (ref) => ref.watch(stockRepositoryProvider).categories(),
);

final alertesProvider = FutureProvider.autoDispose<Alertes>(
  (ref) => ref.watch(stockRepositoryProvider).alertes(),
);

final produitProvider = FutureProvider.autoDispose.family<Produit, int>(
  (ref, id) => ref.watch(stockRepositoryProvider).produit(id),
);

final mouvementsProvider = FutureProvider.autoDispose.family<Resultats<Mouvement>, int>(
  (ref, produitId) => ref.watch(stockRepositoryProvider).mouvements(produitId: produitId),
);

/// À appeler après toute opération qui change un produit ou son stock.
void actualiserStock(WidgetRef ref, {int? produitId}) {
  ref.invalidate(produitsProvider);
  ref.invalidate(alertesProvider);
  ref.invalidate(compteurNotificationsProvider); // un mouvement de stock peut créer une alerte
  if (produitId != null) {
    ref.invalidate(produitProvider(produitId));
    ref.invalidate(mouvementsProvider(produitId));
  }
}

/// Recherche libre de produits (feuille « Entrée de stock »).
final produitsRechercheProvider = FutureProvider.autoDispose.family<Resultats<Produit>, String>(
  (ref, q) => ref.watch(stockRepositoryProvider).produits(q: q),
);
