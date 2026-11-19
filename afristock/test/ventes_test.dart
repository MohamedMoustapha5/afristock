import 'dart:typed_data';

import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/ventes/panier.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

FakeStockRepository _depot() => FakeStockRepository(produits: [
      unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500),
      unProduit(2, 'Sucre', stock: 10, unite: 'kg', prixVente: 800),
      unProduit(3, 'Jus d\'ananas', stock: 0, prixVente: 600),
    ]);

Future<void> _toucher(WidgetTester t, String cle) async {
  await t.ensureVisible(find.byKey(Key(cle)));
  await t.tap(find.byKey(Key(cle)));
  await t.pumpAndSettle();
}

Future<void> _saisir(WidgetTester t, String cle, String texte) async {
  await t.enterText(find.byKey(Key(cle)), texte);
  await t.pump();
}

/// Ouvre la caisse depuis l'accueil.
Future<void> _caisse(WidgetTester t) async {
  await _toucher(t, 'accueil-vendre');
}

Future<void> _versEncaissement(WidgetTester t) => allerEncaisser(t);

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

void main() {
  group('Panier (logique)', () {
    ProviderContainer conteneur() {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      return c;
    }

    final riz = unProduit(1, 'Riz', stock: 5, prixVente: 13500);
    final sucre = unProduit(2, 'Sucre', stock: 10, prixVente: 800);

    test('ajoute, cumule et calcule le total', () {
      final c = conteneur();
      final p = c.read(panierProvider.notifier);
      p.ajouter(riz);
      p.ajouter(riz);
      p.ajouter(sucre, quantite: 2.5);

      final panier = c.read(panierProvider);
      expect(panier.nombreArticles, 2);
      expect(panier.lignes.first.quantite, 2);
      expect(panier.sousTotal, 2 * 13500 + 2000);
      expect(panier.total, 29000);
    });

    test('la quantité est bornée au stock disponible', () {
      final c = conteneur();
      final p = c.read(panierProvider.notifier);
      p.ajouter(riz, quantite: 99);
      expect(c.read(panierProvider).lignes.single.quantite, 5);

      p.definirQuantite(1, 50);
      expect(c.read(panierProvider).lignes.single.quantite, 5);
    });

    test('un produit en rupture ne s\'ajoute pas', () {
      final c = conteneur();
      c.read(panierProvider.notifier).ajouter(unProduit(9, 'Rupture', stock: 0));
      expect(c.read(panierProvider).vide, isTrue);
    });

    test('quantité 0 retire la ligne ; la remise est bornée au sous-total', () {
      final c = conteneur();
      final p = c.read(panierProvider.notifier);
      p.ajouter(sucre, quantite: 2); // 1 600
      p.remiseGlobale(5000);
      expect(c.read(panierProvider).remise, 1600);
      expect(c.read(panierProvider).total, 0);

      p.definirQuantite(2, 0);
      expect(c.read(panierProvider).vide, isTrue);
      expect(c.read(panierProvider).remise, 0);
    });

    test('vider repart avec un nouvel identifiant de vente', () {
      final c = conteneur();
      final avant = c.read(panierProvider).uuid;
      c.read(panierProvider.notifier).ajouter(riz);
      c.read(panierProvider.notifier).vider();

      expect(c.read(panierProvider).vide, isTrue);
      expect(c.read(panierProvider).uuid, isNot(avant));
    });

    test('LignePanier : arrondi du total d\'une quantité décimale', () {
      expect(LignePanier(produit: sucre, quantite: 2.5).total, 2000);
      expect(LignePanier(produit: sucre, quantite: 0.333).total, (0.333 * 800).round());
      expect(LignePanier(produit: sucre, quantite: 1, remise: 2000).total, 0); // jamais négatif
    });
  });

  group('Droits d\'accès', () {
    testWidgets('vendeur et comptable ont l\'onglet Ventes, le magasinier non', (tester) async {
      for (final (role, attendu) in [('vendeur', true), ('comptable', true), ('magasinier', false)]) {
        await lancerApp(tester, session: sessionRole(role), stock: _depot());
        expect(
          find.descendant(of: find.byType(NavigationBar), matching: find.text('Ventes')),
          attendu ? findsOneWidget : findsNothing,
          reason: role,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('le comptable consulte les ventes mais ne peut pas vendre', (tester) async {
      await lancerApp(tester, session: sessionRole('comptable'), stock: _depot(), ventes: FakeVentesRepository(ventes: [uneVente(1)]));
      expect(find.byKey(const Key('accueil-vendre')), findsNothing);

      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ventes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-nouvelle-vente')), findsNothing);
      expect(find.textContaining('FAC-00001'), findsOneWidget);
    });
  });

  group('Caisse', () {
    testWidgets('toucher un produit l\'ajoute ; +/- ajustent ; la barre affiche le total', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _caisse(tester);
      expect(find.byKey(const Key('bouton-voir-panier')), findsNothing); // panier vide

      await _toucher(tester, 'caisse-produit-1');
      expect(find.byKey(const Key('panier-total')), findsOneWidget);
      expect(find.text('13 500 FCFA'), findsWidgets);

      await _toucher(tester, 'plus-1');
      expect(tester.widget<Text>(find.byKey(const Key('quantite-1'))).data, '2');
      expect(sans(texteDeCle(tester, const Key('panier-total'))), sans('27 000 FCFA'));

      await _toucher(tester, 'moins-1');
      await _toucher(tester, 'moins-1'); // 0 : la ligne disparaît
      expect(find.byKey(const Key('bouton-voir-panier')), findsNothing);
    });

    testWidgets('un produit en rupture n\'est pas vendable', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _caisse(tester);

      expect(find.text('Rupture de stock'), findsOneWidget);
      await tester.tap(find.byKey(const Key('caisse-produit-3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-voir-panier')), findsNothing);
    });

    testWidgets('la quantité ne dépasse jamais le stock (bouton + désactivé)', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: FakeStockRepository(produits: [unProduit(1, 'Riz', stock: 2, prixVente: 1000)]));
      await _caisse(tester);
      await _toucher(tester, 'caisse-produit-1');
      await _toucher(tester, 'plus-1');

      expect(tester.widget<Text>(find.byKey(const Key('quantite-1'))).data, '2');
      expect(tester.widget<IconButton>(find.byKey(const Key('plus-1'))).onPressed, isNull);
    });

    testWidgets('quantité décimale saisie au clavier (2,5 kg)', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _caisse(tester);
      await _toucher(tester, 'caisse-produit-2');

      await tester.tap(find.byKey(const Key('quantite-2')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('champ-quantite-vente')), '2,5');
      await tester.tap(find.byKey(const Key('valider-quantite')));
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(const Key('quantite-2'))).data, '2,5');
      expect(sans(texteDeCle(tester, const Key('panier-total'))), sans('2 000 FCFA'));
    });

    testWidgets('quantité supérieure au stock refusée dans la saisie', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _caisse(tester);
      await _toucher(tester, 'caisse-produit-2');
      await tester.tap(find.byKey(const Key('quantite-2')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('champ-quantite-vente')), '11');
      await tester.tap(find.byKey(const Key('valider-quantite')));
      await tester.pumpAndSettle();

      expect(find.text("Il n'en reste que 10"), findsOneWidget);
    });

    testWidgets('la recherche filtre les produits', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _caisse(tester);

      await tester.enterText(find.byKey(const Key('recherche-caisse')), 'sucre');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.byKey(const Key('caisse-produit-2')), findsOneWidget);
      expect(find.byKey(const Key('caisse-produit-1')), findsNothing);
    });
  });

  group('Encaissement', () {
    Future<FakeVentesRepository> panierRiz(WidgetTester t, {int quantite = 1, FakeVentesRepository? repo, FakeClientsRepository? clients}) async {
      final ventes = repo ?? FakeVentesRepository();
      await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), ventes: ventes, clients: clients);
      await _caisse(t);
      await _toucher(t, 'caisse-produit-1');
      for (var i = 1; i < quantite; i++) {
        await _toucher(t, 'plus-1');
      }
      await _versEncaissement(t);
      return ventes;
    }

    testWidgets('espèces : montant reçu supérieur, rendu de monnaie, vente enregistrée', (tester) async {
      final ventes = await panierRiz(tester);
      expect(tester.widget<Text>(find.byKey(const Key('total-a-payer'))).data, '13 500 FCFA');

      await _toucher(tester, 'payer-especes');
      await _saisir(tester, 'champ-montant-recu', '15000');
      expect(find.text('Rendu de monnaie : 1 500 FCFA'), findsOneWidget);
      await _toucher(tester, 'valider-paiement');

      final envoi = ventes.creations.single;
      expect(envoi['paiements'], [(ModePaiement.especes, 13500, null)]); // 13 500 encaissés, pas 15 000
      expect(envoi['lignes'], [(1, 1.0)]);
      expect(envoi['uuid'], isNotEmpty);
      expect(envoi['clientId'], isNull);

      // On arrive sur le reçu, avec la confirmation.
      expect(find.byKey(const Key('vente-enregistree')), findsOneWidget);
      expect(find.textContaining('FAC-00001'), findsWidgets);
      expect(sans(tester.widget<Text>(find.byKey(const Key('recu-total'))).data!), sans('13 500 FCFA'));
    });

    testWidgets('Mobile Money : la référence est transmise', (tester) async {
      final ventes = await panierRiz(tester);

      await _toucher(tester, 'payer-mtn_momo');
      await _saisir(tester, 'champ-reference-paiement', 'MP-1234');
      await _toucher(tester, 'valider-paiement');

      expect(ventes.creations.single['paiements'], [(ModePaiement.mtnMomo, 13500, 'MP-1234')]);
    });

    testWidgets('paiement partiel sans client : bouton désactivé et explication', (tester) async {
      final ventes = await panierRiz(tester);

      await _toucher(tester, 'payer-especes');
      await _saisir(tester, 'champ-montant-recu', '10000');
      expect(find.textContaining('choisissez un client'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('valider-paiement'))).onPressed, isNull);
      expect(ventes.creations, isEmpty);
    });

    testWidgets('paiement partiel avec client : la dette est annoncée puis enregistrée', (tester) async {
      final ventes = await panierRiz(tester);

      await _toucher(tester, 'choisir-client');
      await _toucher(tester, 'client-7');
      expect(find.text('Chantier Bonabéri'), findsOneWidget);
      expect(find.text('Doit déjà 22 000 FCFA'), findsOneWidget);

      await _toucher(tester, 'payer-especes');
      await _saisir(tester, 'champ-montant-recu', '10000');
      expect(find.textContaining('dette au nom de Chantier Bonabéri'), findsOneWidget);
      expect(find.text('Reste 3 500 FCFA : dette au nom de Chantier Bonabéri.'), findsOneWidget);
      await _toucher(tester, 'valider-paiement');

      final envoi = ventes.creations.single;
      expect(envoi['paiements'], [(ModePaiement.especes, 10000, null)]);
      expect(envoi['clientId'], 7);
      expect(find.text('Partielle'), findsWidgets);
      expect(sans(tester.widget<Text>(find.byKey(const Key('recu-reste'))).data!), sans('3 500 F'));
    });

    testWidgets('vente à crédit : refusée sans client, confirmée avec client', (tester) async {
      final ventes = await panierRiz(tester, quantite: 2);

      await _toucher(tester, 'payer-credit');
      expect(find.textContaining('Choisissez un client'), findsOneWidget);
      expect(ventes.creations, isEmpty);

      await _toucher(tester, 'choisir-client');
      await _toucher(tester, 'client-7');
      await _toucher(tester, 'payer-credit');
      expect(find.textContaining('seront enregistrés comme dette de Chantier Bonabéri'), findsOneWidget);
      await _toucher(tester, 'confirmer-credit');

      expect(ventes.creations.single['paiements'], isEmpty);
      expect(ventes.creations.single['clientId'], 7);
      expect(find.text('Impayée'), findsWidgets);
    });

    testWidgets('créer un client à la volée', (tester) async {
      final clients = FakeClientsRepository();
      await panierRiz(tester, clients: clients);
      await _toucher(tester, 'choisir-client');
      await _toucher(tester, 'nouveau-client');
      await _saisir(tester, 'champ-nom-client', 'Mme Ngono');
      await _saisir(tester, 'champ-telephone-client', '677334455');
      await _toucher(tester, 'valider-client');

      expect(clients.appels, contains('client+ Mme Ngono 677334455 null'));
      expect(find.text('Mme Ngono'), findsOneWidget); // choisi pour la vente
    });

    testWidgets('remise globale : le total à payer baisse et la remise est transmise', (tester) async {
      final ventes = await panierRiz(tester);
      await _saisir(tester, 'champ-remise', '1000');
      expect(tester.widget<Text>(find.byKey(const Key('total-a-payer'))).data, '12 500 FCFA');

      await _toucher(tester, 'payer-especes');
      await _toucher(tester, 'valider-paiement');

      expect(ventes.creations.single['remise'], 1000);
      expect(ventes.creations.single['paiements'], [(ModePaiement.especes, 12500, null)]);
    });

    testWidgets('retirer le client, retirer une ligne', (tester) async {
      await panierRiz(tester);
      await _toucher(tester, 'choisir-client');
      await _toucher(tester, 'client-7');
      await _toucher(tester, 'retirer-client');
      expect(find.text('Client de passage'), findsOneWidget);

      await _toucher(tester, 'retirer-1');
      expect(find.text('Le panier est vide.'), findsOneWidget);
    });

    testWidgets('erreur du serveur (stock) : message affiché, panier conservé, même identifiant au réessai', (tester) async {
      final ventes = FakeVentesRepository()
        ..erreurCreation = ApiException('Validation', status: 422, fieldErrors: {'quantite': 'Stock insuffisant pour « Riz 25kg » : il en reste 0 sac.'});
      await panierRiz(tester, repo: ventes);

      await _toucher(tester, 'payer-especes');
      await _toucher(tester, 'valider-paiement');
      expect(find.text('Stock insuffisant pour « Riz 25kg » : il en reste 0 sac.'), findsOneWidget);
      expect(find.byKey(const Key('total-a-payer')), findsOneWidget); // toujours sur l'encaissement, panier intact

      ventes.erreurCreation = null;
      await _toucher(tester, 'payer-especes');
      await _toucher(tester, 'valider-paiement');

      expect(ventes.creations, hasLength(2));
      expect(ventes.creations[0]['uuid'], ventes.creations[1]['uuid']); // rejouable sans doublon côté serveur
      expect(find.byKey(const Key('vente-enregistree')), findsOneWidget);
    });

    testWidgets('serveur injoignable : le message est clair', (tester) async {
      final ventes = FakeVentesRepository()..erreurCreation = ApiException('Impossible de joindre le serveur. Vérifiez votre connexion Internet.');
      await panierRiz(tester, repo: ventes);

      await _toucher(tester, 'payer-especes');
      await _toucher(tester, 'valider-paiement');

      expect(find.textContaining('Impossible de joindre le serveur'), findsOneWidget);
    });
  });

  group('Liste et détail des ventes', () {
    FakeVentesRepository donnees() => FakeVentesRepository(ventes: [
          uneVente(3, total: 52000, paye: 30000, statut: StatutVente.partielle, client: 'Chantier Bonabéri', paiements: [
            const PaiementVente(mode: ModePaiement.mtnMomo, montant: 30000, reference: 'MP-775201'),
          ]),
          uneVente(2, total: 2200, paye: 2200),
          uneVente(1, total: 6500, paye: 6500, statut: StatutVente.annulee, motifAnnulation: 'Doublon'),
        ]);

    Future<void> ouvrirVentes(WidgetTester t, FakeVentesRepository v, {String role = 'vendeur', Future<void> Function(Uint8List, String)? partage}) async {
      await lancerApp(t, session: sessionRole(role), stock: _depot(), ventes: v, partage: partage);
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ventes')));
      await t.pumpAndSettle();
    }

    testWidgets('liste : encaissé du jour, statuts, vente annulée barrée', (tester) async {
      await ouvrirVentes(tester, donnees());

      // 30 000 (MoMo) + 2 200 (espèces) ; la vente annulée est exclue.
      expect(tester.widget<Text>(find.byKey(const Key('encaisse-jour'))).data, '32 200 FCFA');
      expect(find.text('FAC-00003'), findsOneWidget);
      expect(find.text('Partielle'), findsWidgets);
      expect(find.text('Annulée'), findsWidgets);
    });

    testWidgets('le filtre « Annulées » interroge le serveur', (tester) async {
      final v = donnees();
      await ouvrirVentes(tester, v);
      await tester.tap(find.text('Annulées'));
      await tester.pumpAndSettle();

      expect(v.appels.last, 'ventes statut=annulee du=-');
      expect(find.textContaining('FAC-00001'), findsOneWidget);
      expect(find.text('FAC-00003'), findsNothing);
    });

    testWidgets('aucune vente : message d\'accueil', (tester) async {
      await ouvrirVentes(tester, FakeVentesRepository());
      expect(find.text('Aucune vente pour le moment.'), findsOneWidget);
      expect(find.textContaining('Appuyez sur « Vendre »'), findsOneWidget);
    });

    testWidgets('détail : lignes, TVA incluse, paiements, reste à payer', (tester) async {
      await ouvrirVentes(tester, donnees());
      await tester.tap(find.byKey(const Key('vente-3')));
      await tester.pumpAndSettle();

      expect(find.textContaining('TVA incluse (19,25 %)'), findsOneWidget);
      expect(sans(tester.widget<Text>(find.byKey(const Key('recu-total'))).data!), sans('52 000 F'));
      expect(sans(tester.widget<Text>(find.byKey(const Key('recu-reste'))).data!), sans('22 000 F'));
      expect(find.textContaining('MTN MoMo · réf. MP-775201'), findsOneWidget);
      expect(find.byKey(const Key('bouton-encaisser-reste')), findsOneWidget); // reste à payer : on propose d'encaisser le reste
    });

    testWidgets('un reçu soldé se partage comme « reçu »', (tester) async {
      await ouvrirVentes(tester, donnees());
      await tester.tap(find.byKey(const Key('vente-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-encaisser-reste')), findsNothing);
      expect(find.text('Partager'), findsOneWidget);
    });

    testWidgets('partage du PDF : octets du serveur et nom de fichier', (tester) async {
      final partages = <(Uint8List, String)>[];
      final v = donnees();
      await ouvrirVentes(tester, v, partage: (octets, nom) async => partages.add((octets, nom)));
      await tester.tap(find.byKey(const Key('vente-3')));
      await tester.pumpAndSettle();
      await _toucher(tester, 'bouton-partager-pdf');

      expect(v.appels, contains('pdf 3'));
      expect(partages, hasLength(1));
      expect(partages.single.$2, 'FAC-00003.pdf');
      expect(partages.single.$1, [0x25, 0x50, 0x44, 0x46]);
    });

    testWidgets('annulation : motif obligatoire, puis vente marquée annulée', (tester) async {
      final v = donnees();
      await ouvrirVentes(tester, v);
      await tester.tap(find.byKey(const Key('vente-2')));
      await tester.pumpAndSettle();

      await _toucher(tester, 'bouton-annuler-vente');
      await _toucher(tester, 'confirmer-annulation');
      expect(find.text('Expliquez le motif (3 caractères minimum)'), findsOneWidget);
      expect(v.appels.where((a) => a.startsWith('annuler')), isEmpty);

      await _saisir(tester, 'champ-motif-annulation', 'Erreur de saisie');
      await _toucher(tester, 'confirmer-annulation');

      expect(v.appels, contains('annuler 2 Erreur de saisie'));
      expect(find.byKey(const Key('vente-annulee')), findsOneWidget);
      expect(find.textContaining('Erreur de saisie'), findsWidgets);
      expect(find.byKey(const Key('bouton-annuler-vente')), findsNothing); // déjà annulée
    });

    testWidgets('le comptable ne peut pas annuler', (tester) async {
      await ouvrirVentes(tester, donnees(), role: 'comptable');
      await tester.tap(find.byKey(const Key('vente-2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bouton-annuler-vente')), findsNothing);
      expect(find.byKey(const Key('bouton-partager-pdf')), findsOneWidget);
    });

    testWidgets('une vente annulée affiche son motif', (tester) async {
      await ouvrirVentes(tester, donnees());
      await tester.tap(find.byKey(const Key('vente-1')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Vente annulée : Doublon'), findsOneWidget);
    });
  });

  group('Modèles', () {
    test('Vente.fromJson lit la réponse de l\'API', () {
      final v = Vente.fromJson({
        'id': 1, 'uuid': 'u', 'numero': 'FAC-00001', 'date': '2026-11-07T10:00:00+01:00', 'statut': 'partiellement_payee',
        'sous_total': 27000, 'remise': 0, 'total': 27000, 'taux_tva': 19.25, 'tva': 4358, 'total_ht': 22642,
        'montant_paye': 10000, 'reste_a_payer': 17000, 'motif_annulation': null,
        'client': {'id': 7, 'nom': 'Chantier', 'telephone': null}, 'vendeur': 'Awa',
        'lignes': [
          {'produit_id': 1, 'designation': 'Riz', 'unite': 'sac', 'quantite': 2, 'prix_unitaire': 13500, 'remise': 0, 'total': 27000}
        ],
        'paiements': [
          {'mode': 'orange_money', 'libelle': 'Orange Money', 'montant': 10000, 'reference': 'OM-1'}
        ],
      });

      expect(v.statut, StatutVente.partielle);
      expect(v.clientNom, 'Chantier');
      expect(v.lignes.single.quantite, 2.0);
      expect(v.paiements.single.mode, ModePaiement.orangeMoney);
      expect(v.resteAPayer, 17000);
    });

    test('codes inconnus : repli sûr', () {
      expect(ModePaiement.depuisCode('cheque'), ModePaiement.especes);
      expect(StatutVente.depuisCode('bizarre'), StatutVente.soldee);
    });

    test('Encaissements.fromJson', () {
      final e = Encaissements.fromJson({
        'total': 100, 'par_mode': [{'mode': 'mtn_momo', 'libelle': 'MTN MoMo', 'montant': 100}], 'par_vendeur': [{'vendeur': 'Awa', 'montant': 100}],
      });
      expect(e.parMode[ModePaiement.mtnMomo], 100);
      expect(e.parVendeur['Awa'], 100);
    });

    test('Produit de test cohérent avec le stock', () {
      expect(unProduit(1, 'X', stock: 0).etat, EtatStock.rupture);
    });
  });
}
