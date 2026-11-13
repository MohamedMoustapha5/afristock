// RECETTE de bout en bout contre une vraie API AfriStock : une journée complète de commerce, avec plusieurs rôles,
// et surtout des VÉRIFICATIONS CROISÉES (le même chiffre doit être identique partout où il apparaît).
// Ignoré par défaut. Lancer :
//   flutter test test/live_recette_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
// (le test crée sa propre entreprise « Recette Flutter ... », à supprimer ensuite de la base de développement).
import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/dashboard/dashboard_repository.dart';
import 'package:afristock/features/equipe/equipe_repository.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:afristock/features/notifications/notifications_repository.dart';
import 'package:afristock/features/rapports/rapports_models.dart';
import 'package:afristock/features/rapports/rapports_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

const _live = String.fromEnvironment('API_LIVE');

Dio _dio([String? token, String langue = 'fr']) => Dio(BaseOptions(
      baseUrl: _live,
      headers: {'Accept': 'application/json', 'Accept-Language': langue, if (token != null) 'Authorization': 'Bearer $token'},
    ));

Future<void> _refus(Future<Object?> appel, int status, {String? code}) => expectLater(
      appel,
      throwsA(isA<ApiException>().having((e) => e.status, 'status', status).having((e) => e.code, 'code', code ?? isA<Object?>())),
    );

void main() {
  test('journée complète : propriétaire, vendeur, comptable, magasinier, avec contrôles croisés', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '66${stamp % 10000000}'.padRight(9, '0').substring(0, 9);
    final jour = PeriodeRapport.aujourdhui();
    const uuid = Uuid();

    // ───────────── 1. Le propriétaire crée son entreprise, son catalogue et son vendeur
    final auth = ApiAuthRepository(_dio());
    final inscrit = await auth.register(entrepriseNom: 'Recette Flutter $stamp', nom: 'Mama', identifiant: tel, password: 'secret1234');
    final proprio = _dio(inscrit.token);
    expect(inscrit.session.roleCode, 'proprietaire');

    final stock = ApiStockRepository(proprio);
    final riz = await stock.creerProduit(const ProduitDraft(nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, seuilAlerte: 4, stockInitial: 10));
    final sucre = await stock.creerProduit(const ProduitDraft(nom: 'Sucre', unite: 'kg', prixAchat: 600, prixVente: 800, stockInitial: 50));
    final huile = await stock.creerProduit(const ProduitDraft(nom: 'Huile 5L', unite: 'bidon', prixAchat: 5000, prixVente: 6500, seuilAlerte: 2, stockInitial: 6));

    final equipe = ApiEquipeRepository(proprio);
    final emailVendeur = 'awa$stamp@recette.test';
    final employe = await equipe.creer(nom: 'Awa', identifiant: emailVendeur, password: 'secret1234', role: 'vendeur');

    // ───────────── 2. Le vendeur encaisse : espèces, Mobile Money, crédit
    final vendeur = _dio((await auth.login(identifiant: emailVendeur, password: 'secret1234')).token);
    final ventes = ApiVentesRepository(vendeur);
    final clientsVendeur = ApiClientsRepository(vendeur);

    final v1 = await ventes.creer(
      uuid: uuid.v4(), lignes: [LignePanier(produit: riz, quantite: 2), LignePanier(produit: sucre, quantite: 5)],
      paiements: [const PaiementSaisi(ModePaiement.especes, 31000)],
    ); // 27 000 + 4 000 = 31 000
    expect(v1.total, 31000);
    expect(v1.statut, StatutVente.soldee);

    final v2 = await ventes.creer(
      uuid: uuid.v4(), lignes: [LignePanier(produit: huile, quantite: 1)], remise: 500,
      paiements: [const PaiementSaisi(ModePaiement.mtnMomo, 6000, reference: 'MP-1')],
    ); // 6 500 - 500 = 6 000
    expect(v2.total, 6000);

    final client = await clientsVendeur.creer(nom: 'Chantier Bonabéri', telephone: '699 00 11 22');
    final venteCredit = uuid.v4();
    final v3 = await ventes.creer(
      uuid: venteCredit, clientId: client.id, lignes: [LignePanier(produit: riz, quantite: 3)],
      paiements: [const PaiementSaisi(ModePaiement.orangeMoney, 10000)],
    ); // 40 500, payé 10 000, dû 30 500
    expect(v3.statut, StatutVente.partielle);
    expect(v3.resteAPayer, 30500);

    // Rejeu (coupure réseau) : même identifiant, même vente, rien de doublé.
    final rejeu = await ventes.creer(
      uuid: venteCredit, clientId: client.id, lignes: [LignePanier(produit: riz, quantite: 3)],
      paiements: [const PaiementSaisi(ModePaiement.orangeMoney, 10000)],
    );
    expect(rejeu.id, v3.id);

    // Le vendeur ne dépasse pas ses droits.
    await _refus(ApiRapportsRepository(vendeur).ventes(jour), 403);
    await _refus(ApiStockRepository(vendeur).archiver(riz.id), 403);
    await _refus(ApiEquipeRepository(vendeur).employes(), 403);
    await _refus(
      ventes.creer(uuid: uuid.v4(), lignes: [LignePanier(produit: riz, quantite: 99)], paiements: const []), 422);

    // ───────────── 3. Contrôles croisés côté propriétaire
    // Ventes : 31 000 + 6 000 + 40 500 = 77 500 ; stock : riz 10-2-3=5, sucre 45, huile 5.
    const chiffreAffaires = 77500;
    expect((await stock.produit(riz.id)).stockActuel, 5);
    expect((await stock.produit(sucre.id)).stockActuel, 45);
    expect((await stock.produit(huile.id)).stockActuel, 5);

    final dash = await ApiDashboardRepository(proprio).tableauDeBord();
    final rap = await ApiRapportsRepository(proprio).ventes(jour);
    expect(dash.caAujourdhui, chiffreAffaires, reason: 'tableau de bord');
    expect(rap.chiffreAffaires, chiffreAffaires, reason: 'rapport des ventes');
    expect(dash.ventesAujourdhui, 3);
    expect(rap.nombreVentes, 3);
    expect(dash.serie.last.chiffreAffaires, chiffreAffaires, reason: 'dernière barre de la courbe = aujourd\'hui');
    expect(rap.parProduit.fold<int>(0, (s, p) => s + p.chiffreAffaires), closeTo(chiffreAffaires, 2), reason: 'somme par produit (remise globale répartie)');
    expect(rap.parVendeur.single.vendeur, 'Awa');

    // Argent encaissé : 31 000 espèces + 6 000 MoMo + 10 000 Orange = 47 000, dû 30 500.
    final ventesProprio = ApiVentesRepository(proprio);
    final enc = await ventesProprio.encaissements(du: DateTime.now(), au: DateTime.now());
    expect(enc.total, 47000);
    expect(enc.parMode[ModePaiement.especes], 31000);
    expect(enc.parMode[ModePaiement.mtnMomo], 6000);
    expect(enc.parMode[ModePaiement.orangeMoney], 10000);
    expect(enc.total + 30500, chiffreAffaires, reason: 'encaissé + à recevoir = chiffre d\'affaires');

    final clients = ApiClientsRepository(proprio);
    final dettes = await ApiRapportsRepository(proprio).dettes(jour);
    expect((await clients.resume()).totalDu, 30500);
    expect(dettes.totalDu, 30500, reason: 'rapport des dettes');
    expect((await clients.fiche(client.id)).client.soldeDette, 30500, reason: 'solde = somme des dettes');
    expect(dettes.totalEncaisse, 47000);

    // Stock : alertes de seuil (riz 5 > 4 : pas encore ; on vend pour passer sous le seuil plus bas).
    final rapStock = await ApiRapportsRepository(proprio).stock();
    expect(rapStock.valeurAchat, 5 * 11000 + 45 * 600 + 5 * 5000);
    expect(rapStock.valeurVente, 5 * 13500 + 45 * 800 + 5 * 6500);

    // ───────────── 4. Remboursement partiel : tout se met à jour de façon cohérente
    final remboursement = uuid.v4();
    final r1 = await clients.rembourser(clientId: client.id, uuid: remboursement, montant: 12000, mode: ModePaiement.especes);
    expect(r1.soldeClient, 18500);
    await clients.rembourser(clientId: client.id, uuid: remboursement, montant: 12000, mode: ModePaiement.especes); // rejeu
    expect((await clients.fiche(client.id)).client.soldeDette, 18500, reason: 'le rejeu n\'a pas encaissé deux fois');
    await _refus(clients.rembourser(clientId: client.id, uuid: uuid.v4(), montant: 99999, mode: ModePaiement.especes), 422);
    final enc2 = await ventesProprio.encaissements(du: DateTime.now(), au: DateTime.now());
    expect(enc2.total, 59000, reason: '47 000 + 12 000 de remboursement');
    expect((await clients.resume()).totalDu, 18500);

    // ───────────── 5. Annulation : stock remis, dette annulée, chiffre d'affaires corrigé
    final annulee = await ApiVentesRepository(vendeur).annuler(v3.id, 'Client a changé d\'avis');
    expect(annulee.statut, StatutVente.annulee);
    expect((await stock.produit(riz.id)).stockActuel, 8);
    expect((await clients.fiche(client.id)).client.soldeDette, 0);
    expect((await ApiDashboardRepository(proprio).tableauDeBord()).caAujourdhui, 37000, reason: '31 000 + 6 000');
    expect((await ApiRapportsRepository(proprio).ventes(jour)).ventesAnnulees, 1);
    await _refus(ApiVentesRepository(vendeur).annuler(v3.id, 'Encore une fois'), 422);

    // ───────────── 6. Notifications de stock : on vend sous le seuil du riz (4) puis la rupture
    await ventes.creer(uuid: uuid.v4(), lignes: [LignePanier(produit: riz, quantite: 5)], paiements: [const PaiementSaisi(ModePaiement.especes, 67500)]); // 8 → 3
    await ventes.creer(uuid: uuid.v4(), lignes: [LignePanier(produit: riz, quantite: 3)], paiements: [const PaiementSaisi(ModePaiement.especes, 40500)]); // 3 → 0
    final notifs = await ApiNotificationsRepository(proprio).liste();
    expect(notifs.items.map((n) => n.type), containsAll([TypeNotification.stockBas, TypeNotification.rupture]));
    expect(notifs.items.firstWhere((n) => n.type == TypeNotification.rupture).produit, 'Riz 25kg');
    expect(notifs.nonLues, notifs.items.where((n) => !n.lue).length);
    final notifsVendeur = await ApiNotificationsRepository(vendeur).liste();
    expect(notifsVendeur.items.map((n) => n.type), contains(TypeNotification.rupture), reason: 'le vendeur est prévenu aussi');
    await ApiNotificationsRepository(proprio).toutesLues();
    expect(await ApiNotificationsRepository(proprio).compteur(), 0);
    expect(await ApiNotificationsRepository(vendeur).compteur(), greaterThan(0), reason: 'lire les siennes ne lit pas celles des autres');

    // ───────────── 7. Même employé, autres rôles : les droits changent aussitôt
    await equipe.modifier(employe.id, role: 'comptable');
    final comptable = _dio((await auth.login(identifiant: emailVendeur, password: 'secret1234')).token);
    final rapComptable = ApiRapportsRepository(comptable);
    expect((await rapComptable.ventes(jour)).nombreVentes, 4); // 2 ventes + 2 ventes de riz, la vente à crédit est annulée
    for (final type in TypeRapport.values) {
      final pdf = await rapComptable.exporter(type, FormatExport.pdf, jour);
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-', reason: 'PDF ${type.code}');
      final xlsx = await rapComptable.exporter(type, FormatExport.xlsx, jour);
      expect(String.fromCharCodes(xlsx.take(2)), 'PK', reason: 'Excel ${type.code}');
    }
    await _refus(
      ApiVentesRepository(comptable).creer(uuid: uuid.v4(), lignes: [LignePanier(produit: sucre, quantite: 1)], paiements: const [PaiementSaisi(ModePaiement.especes, 800)]), 403);
    final remComptable = await ApiClientsRepository(comptable).rembourser(clientId: client.id, uuid: uuid.v4(), montant: 1, mode: ModePaiement.especes)
        .then((_) => 'ok', onError: (e) => (e as ApiException).status.toString());
    expect(remComptable, '422', reason: 'le comptable peut encaisser un remboursement (ici refusé car le client ne doit plus rien)');

    await equipe.modifier(employe.id, role: 'magasinier');
    final magasinier = _dio((await auth.login(identifiant: emailVendeur, password: 'secret1234')).token);
    final stockMagasinier = ApiStockRepository(magasinier);
    await stockMagasinier.entree(produitId: riz.id, quantite: 20, prixAchat: 11500, motif: 'Livraison');
    expect((await stock.produit(riz.id)).stockActuel, 20);
    expect((await stock.produit(riz.id)).prixAchat, 11500, reason: 'le dernier prix d\'achat devient la référence');
    await _refus(ApiVentesRepository(magasinier).ventes(), 403);
    await _refus(ApiRapportsRepository(magasinier).stock(), 403);
    await _refus(ApiDashboardRepository(magasinier).tableauDeBord(), 403);

    // ───────────── 8. Désactivation : l'employé est refusé aussitôt, partout
    await equipe.modifier(employe.id, actif: false);
    await _refus(ApiStockRepository(magasinier).produits(), 401); // ses jetons sont révoqués aussitôt
    await _refus(auth.login(identifiant: emailVendeur, password: 'secret1234'), 403, code: 'compte_inactif');

    // ───────────── 9. Langue : les messages du serveur suivent Accept-Language
    String messageRefus(String langue) => langue;
    final enAnglais = ApiVentesRepository(_dio(inscrit.token, 'en'));
    await expectLater(
      enAnglais.creer(uuid: uuid.v4(), clientId: client.id, lignes: [LignePanier(produit: riz, quantite: 999)], paiements: const []),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', allOf(contains('Not enough stock'), isNot(contains('insuffisant'))))),
    );
    await expectLater(
      ApiVentesRepository(_dio(inscrit.token, 'fr')).creer(uuid: uuid.v4(), clientId: client.id, lignes: [LignePanier(produit: riz, quantite: 999)], paiements: const []),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Stock insuffisant'))),
    );
    expect(messageRefus('fr'), 'fr');

    // ───────────── 10. Isolation : une autre entreprise ne voit rien de tout cela
    final autre = await auth.register(entrepriseNom: 'Autre $stamp', nom: 'X', identifiant: '65${(stamp + 1) % 10000000}'.padRight(9, '0').substring(0, 9), password: 'secret1234');
    final dioAutre = _dio(autre.token);
    expect((await ApiStockRepository(dioAutre).produits()).items, isEmpty);
    expect((await ApiVentesRepository(dioAutre).ventes()).items, isEmpty);
    expect((await ApiClientsRepository(dioAutre).clients()).items, isEmpty);
    expect((await ApiDashboardRepository(dioAutre).tableauDeBord()).caAujourdhui, 0);
    await _refus(ApiVentesRepository(dioAutre).vente(v1.id), 404);
    await _refus(ApiClientsRepository(dioAutre).fiche(client.id), 404);
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false, timeout: const Timeout(Duration(minutes: 3)));
}
