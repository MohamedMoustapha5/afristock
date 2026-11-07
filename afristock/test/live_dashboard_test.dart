// Test d'intégration du tableau de bord contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_dashboard_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/dashboard/dashboard_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('tableau de bord : chiffres du jour, série et meilleurs produits avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '67${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Dashboard Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final dashboard = ApiDashboardRepository(dio);
    final vide = await dashboard.tableauDeBord();
    expect(vide.caAujourdhui, 0);
    expect(vide.variationJour, isNull);
    expect(vide.serie, hasLength(7));

    final riz = await ApiStockRepository(dio).creerProduit(const ProduitDraft(
      nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, stockInitial: 10,
    ));
    final ventes = ApiVentesRepository(dio);
    for (final q in [1.0, 2.0]) {
      await ventes.creer(
        uuid: const Uuid().v4(),
        lignes: [LignePanier(produit: riz, quantite: q)],
        paiements: [PaiementSaisi(ModePaiement.especes, (13500 * q).round())],
      );
    }

    final t = await dashboard.tableauDeBord();
    expect(t.caAujourdhui, 40500);
    expect(t.ventesAujourdhui, 2);
    expect(t.panierMoyen, 20250);
    expect(t.serie.last.chiffreAffaires, 40500);
    expect(t.topProduits.single.designation, 'Riz 25kg');
    expect((await dashboard.tableauDeBord(jours: 30)).serie, hasLength(30));
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
