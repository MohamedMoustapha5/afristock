// Test d'intégration des ventes contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_ventes_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
// (la base doit être migrée et seedée ; le test crée une entreprise de démonstration).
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
  test('vente comptant, vente à crédit, facture PDF, encaissements et annulation avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '67${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Ventes Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final stock = ApiStockRepository(dio);
    final ventes = ApiVentesRepository(dio);

    final riz = await stock.creerProduit(const ProduitDraft(
      nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, seuilAlerte: 5, stockInitial: 10,
    ));
    final sucre = await stock.creerProduit(const ProduitDraft(
      nom: 'Sucre', unite: 'kg', prixAchat: 600, prixVente: 800, stockInitial: 10,
    ));

    // --- Vente comptant : 2 sacs + 2,5 kg, remise globale, rendu de monnaie géré côté écran.
    final lignes = [LignePanier(produit: riz, quantite: 2), LignePanier(produit: sucre, quantite: 2.5)];
    final comptant = await ventes.creer(
      uuid: const Uuid().v4(),
      lignes: lignes,
      remise: 1000,
      paiements: const [PaiementSaisi(ModePaiement.mtnMomo, 28000, reference: 'MP-0001')],
    );
    expect(comptant.numero, 'FAC-00001');
    expect(comptant.total, 28000); // 27 000 + 2 000 − 1 000
    expect(comptant.statut, StatutVente.soldee);
    expect(comptant.tva, 4520); // 28 000 × 19,25 / 119,25 = 4 519,9
    expect(comptant.paiements.single.reference, 'MP-0001');
    expect((await stock.produit(riz.id)).stockActuel, 8);
    expect((await stock.produit(sucre.id)).stockActuel, 7.5);

    // --- Rejeu de la même vente (coupure réseau) : aucun doublon.
    final rejeu = await ventes.creer(
      uuid: comptant.uuid, lignes: lignes, remise: 1000,
      paiements: const [PaiementSaisi(ModePaiement.mtnMomo, 28000, reference: 'MP-0001')],
    );
    expect(rejeu.id, comptant.id);
    expect((await stock.produit(riz.id)).stockActuel, 8);

    // --- Vente à crédit : exige un client.
    await expectLater(
      ventes.creer(uuid: const Uuid().v4(), lignes: [LignePanier(produit: riz, quantite: 1)], paiements: const []),
      throwsA(isA<ApiException>().having((e) => e.fieldErrors.containsKey('client_id'), 'client_id', isTrue)),
    );
    final clients = ApiClientsRepository(dio);
    final client = await clients.creer(nom: 'Chantier Bonabéri', telephone: '699 00 11 22');
    expect(client.telephone, '699001122');

    final credit = await ventes.creer(
      uuid: const Uuid().v4(),
      clientId: client.id,
      lignes: [LignePanier(produit: riz, quantite: 3)],
      paiements: const [PaiementSaisi(ModePaiement.especes, 10000)],
    );
    expect(credit.statut, StatutVente.partielle);
    expect(credit.resteAPayer, 30500);
    expect((await clients.clients(q: 'chantier')).items.single.soldeDette, 30500);

    // --- Stock insuffisant : refusé, rien n'est enregistré.
    await expectLater(
      ventes.creer(uuid: const Uuid().v4(), lignes: [LignePanier(produit: riz, quantite: 99)], paiements: const [PaiementSaisi(ModePaiement.especes, 1)]),
      throwsA(isA<ApiException>()),
    );
    expect((await stock.produit(riz.id)).stockActuel, 5);

    // --- Facture PDF.
    final pdf = await ventes.pdf(credit.id);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(pdf.length, greaterThan(2000));

    // --- Encaissements du jour : 28 000 (MoMo) + 10 000 (espèces).
    final enc = await ventes.encaissements(du: DateTime.now(), au: DateTime.now());
    expect(enc.total, 38000);
    expect(enc.parMode[ModePaiement.mtnMomo], 28000);
    expect(enc.parMode[ModePaiement.especes], 10000);

    // --- Annulation : stock remis, dette annulée.
    final annulee = await ventes.annuler(credit.id, 'Client a changé d\'avis');
    expect(annulee.statut, StatutVente.annulee);
    expect(annulee.resteAPayer, 0);
    expect((await stock.produit(riz.id)).stockActuel, 8);
    expect((await clients.clients(q: 'chantier')).items.single.soldeDette, 0);
    expect((await ventes.encaissements(du: DateTime.now(), au: DateTime.now())).total, 28000);
    await expectLater(ventes.annuler(credit.id, 'Encore'), throwsA(isA<ApiException>()));

    // --- Liste et filtres.
    expect((await ventes.ventes()).items, hasLength(2));
    expect((await ventes.ventes(statut: 'annulee')).items.single.numero, 'FAC-00002');
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
