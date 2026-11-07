// Test d'intégration des notifications contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_notifications_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:afristock/features/notifications/notifications_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('stock bas puis rupture créent des notifications lisibles et marquables comme lues', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '67${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Notifications Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final riz = await ApiStockRepository(dio).creerProduit(const ProduitDraft(
      nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, seuilAlerte: 4, stockInitial: 10,
    ));
    final notifications = ApiNotificationsRepository(dio);
    expect((await notifications.liste()).items, isEmpty);

    final ventes = ApiVentesRepository(dio);
    Future<void> vendre(double q) => ventes.creer(
          uuid: const Uuid().v4(),
          lignes: [LignePanier(produit: riz, quantite: q)],
          paiements: [PaiementSaisi(ModePaiement.especes, (13500 * q).round())],
        );

    await vendre(7); // 3 restants : sous le seuil de 4
    await vendre(3); // 0 : rupture

    final page = await notifications.liste();
    expect(page.nonLues, 2);
    expect(page.items.map((n) => n.type), [TypeNotification.rupture, TypeNotification.stockBas]);
    expect(page.items.first.produit, 'Riz 25kg');
    expect(await notifications.compteur(), 2);

    expect(await notifications.marquerLue(page.items.first.id), 1);
    await notifications.toutesLues();
    expect(await notifications.compteur(), 0);
    expect((await notifications.liste()).items, hasLength(2));
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
