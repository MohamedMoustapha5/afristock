// Test d'intégration clients/dettes/remboursements contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_clients_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('crédit, remboursement partiel puis total, répartition et encaissements avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '67${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Clients Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final stock = ApiStockRepository(dio);
    final ventes = ApiVentesRepository(dio);
    final clients = ApiClientsRepository(dio);

    final riz = await stock.creerProduit(const ProduitDraft(
      nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, seuilAlerte: 5, stockInitial: 20,
    ));
    final client = await clients.creer(nom: 'Chantier Bonabéri', telephone: '699 00 11 22', adresse: 'Bonabéri');

    // Deux ventes à crédit : 27 000 (payé 7 000) puis 13 500 (rien payé) => dû 33 500.
    final v1 = await ventes.creer(
      uuid: const Uuid().v4(), clientId: client.id,
      lignes: [LignePanier(produit: riz, quantite: 2)],
      paiements: const [PaiementSaisi(ModePaiement.especes, 7000)],
    );
    final v2 = await ventes.creer(
      uuid: const Uuid().v4(), clientId: client.id,
      lignes: [LignePanier(produit: riz, quantite: 1)],
      paiements: const [],
    );
    expect((await clients.resume()).totalDu, 33500);
    expect((await clients.fiche(client.id)).dettes, hasLength(2));

    // Plus que la dette : refusé.
    await expectLater(
      clients.rembourser(clientId: client.id, uuid: const Uuid().v4(), montant: 40000, mode: ModePaiement.especes),
      throwsA(isA<ApiException>()),
    );

    // Remboursement partiel : la plus ancienne dette d'abord (20 000 = tout v1).
    final uuid = const Uuid().v4();
    final r1 = await clients.rembourser(clientId: client.id, uuid: uuid, montant: 20000, mode: ModePaiement.mtnMomo, reference: 'MP-9');
    expect(r1.soldeClient, 13500);
    expect(r1.repartition.first.numero, v1.numero);
    expect(r1.repartition.first.soldee, isTrue);

    // Rejeu (coupure réseau) : aucun doublon.
    final rejeu = await clients.rembourser(clientId: client.id, uuid: uuid, montant: 20000, mode: ModePaiement.mtnMomo, reference: 'MP-9');
    expect(rejeu.soldeClient, 13500);
    expect((await clients.fiche(client.id)).remboursements, hasLength(1));

    // Solde total.
    final r2 = await clients.rembourser(clientId: client.id, uuid: const Uuid().v4(), montant: 13500, mode: ModePaiement.especes);
    expect(r2.soldeClient, 0);
    expect(r2.repartition.single.numero, v2.numero);
    expect((await clients.resume()).totalDu, 0);
    expect((await ventes.vente(v1.id)).statut, StatutVente.soldee);

    // Encaissements : 7 000 (vente) + 20 000 MoMo + 13 500 espèces de remboursements.
    final enc = await ventes.encaissements(du: DateTime.now(), au: DateTime.now());
    expect(enc.total, 40500);
    expect(enc.parMode[ModePaiement.mtnMomo], 20000);
    expect(enc.parMode[ModePaiement.especes], 20500);
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
