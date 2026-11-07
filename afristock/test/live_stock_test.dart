// Test d'intégration du stock contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_stock_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
// (la base doit être migrée et seedée ; le test crée une entreprise de démonstration).
import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('catalogue, entrées, casse, alertes et historique avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '68${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final auth = ApiAuthRepository(dio);
    final inscrit = await auth.register(
      entrepriseNom: 'Stock Flutter $stamp', nom: 'Gérant', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';
    final repo = ApiStockRepository(dio);

    final cat = await repo.creerCategorie('Céréales');
    expect((await repo.categories()).single.nom, 'Céréales');

    final riz = await repo.creerProduit(ProduitDraft(
      nom: 'Riz 25kg', reference: 'RIZ', categorieId: cat.id, unite: 'sac',
      prixAchat: 11000, prixVente: 13500, seuilAlerte: 5, stockInitial: 2.5,
    ));
    expect(riz.stockActuel, 2.5);
    expect(riz.etat, EtatStock.bas);
    expect(riz.categorieNom, 'Céréales');

    var p = await repo.entree(produitId: riz.id, quantite: 10, prixAchat: 11500, motif: 'Livraison');
    expect(p.stockActuel, 12.5);
    expect(p.prixAchat, 11500);
    expect(p.etat, EtatStock.ok);

    p = await repo.ajuster(produitId: riz.id, type: 'casse', motif: 'Sac percé', quantite: 0.75);
    expect(p.stockActuel, 11.75);

    p = await repo.ajuster(produitId: riz.id, type: 'ajustement', motif: 'Inventaire', stockConstate: 3);
    expect(p.stockActuel, 3);
    expect(p.etat, EtatStock.bas);

    await expectLater(
      repo.ajuster(produitId: riz.id, type: 'casse', motif: 'Vol', quantite: 99),
      throwsA(isA<ApiException>().having((e) => e.fieldErrors.containsKey('quantite'), 'quantite', isTrue)),
    );

    final alertes = await repo.alertes();
    expect(alertes.bas, 1);
    expect(alertes.produitsBas.single.nom, 'Riz 25kg');

    final liste = await repo.produits(q: 'riz');
    expect(liste.items.single.id, riz.id);
    expect((await repo.produits(etat: 'rupture')).items, isEmpty);

    final hist = await repo.mouvements(produitId: riz.id);
    expect(hist.items.map((m) => m.type), [
      TypeMouvement.ajustement, TypeMouvement.casse, TypeMouvement.entree, TypeMouvement.entree,
    ]);
    expect(hist.items.first.quantite, -8.75);
    expect(hist.items.first.utilisateur, 'Gérant');

    final archive = await repo.archiver(riz.id);
    expect(archive.actif, isFalse);
    expect((await repo.produits()).items, isEmpty);
    expect((await repo.produits(archives: true)).items.single.id, riz.id);
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
