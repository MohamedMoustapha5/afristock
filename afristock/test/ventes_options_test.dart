import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

FakeStockRepository _depot() => FakeStockRepository(produits: [
      unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500),
      unProduit(2, 'Sucre', stock: 10, unite: 'kg', prixVente: 800),
    ]);

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

Future<void> toucher(WidgetTester t, String cle) async {
  await t.ensureVisible(find.byKey(Key(cle)));
  await t.tap(find.byKey(Key(cle)));
  await t.pumpAndSettle();
}

Future<void> saisir(WidgetTester t, String cle, String texte) async {
  await t.enterText(find.byKey(Key(cle)), texte);
  await t.pump();
}

/// Panier avec 2 sacs de riz (27 000 FCFA), arrivé sur l'écran d'encaissement.
Future<FakeVentesRepository> panier(WidgetTester t, {Locale langue = const Locale('fr')}) async {
  final ventes = FakeVentesRepository();
  await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), ventes: ventes, langue: langue);
  await toucher(t, 'accueil-vendre');
  await toucher(t, 'caisse-produit-1');
  await toucher(t, 'plus-1');
  await toucher(t, 'bouton-voir-panier');
  return ventes;
}

void main() {
  group('Remise par ligne', () {
    testWidgets('baisse le total de la ligne et celui de la vente, et part au serveur', (tester) async {
      final ventes = await panier(tester);
      expect(sans(tester.widget<Text>(find.byKey(const Key('total-a-payer'))).data!), '27 000 FCFA');

      await toucher(tester, 'remise-ligne-1');
      await saisir(tester, 'champ-remise-ligne', '2000');
      await toucher(tester, 'appliquer-remise-ligne');

      expect(sans(tester.widget<Text>(find.byKey(const Key('total-ligne-1'))).data!), '25 000 FCFA');
      expect(sans(tester.widget<Text>(find.byKey(const Key('total-a-payer'))).data!), '25 000 FCFA');
      expect(sans(tester.widget<Text>(find.byKey(const Key('remise-affichee-1'))).data!), 'Remise : − 2 000 FCFA');

      await toucher(tester, 'payer-especes');
      await saisir(tester, 'champ-montant-recu', '25000');
      await toucher(tester, 'valider-paiement');

      final envoi = ventes.creations.single;
      expect(envoi['remises'], [(1, 2000)]); // la remise de la ligne est transmise
      expect(envoi['paiements'], [(ModePaiement.especes, 25000, null)]);
    });

    testWidgets('une remise supérieure au montant de la ligne est refusée', (tester) async {
      await panier(tester);
      await toucher(tester, 'remise-ligne-1');
      await saisir(tester, 'champ-remise-ligne', '30000');
      await toucher(tester, 'appliquer-remise-ligne');

      expect(find.textContaining('Au plus'), findsWidgets);
      expect(find.byKey(const Key('champ-remise-ligne')), findsOneWidget); // la boîte reste ouverte
      expect(find.byKey(const Key('remise-affichee-1')), findsNothing);
    });

    testWidgets('on peut retirer la remise (champ vidé)', (tester) async {
      await panier(tester);
      await toucher(tester, 'remise-ligne-1');
      await saisir(tester, 'champ-remise-ligne', '1000');
      await toucher(tester, 'appliquer-remise-ligne');
      expect(find.byKey(const Key('remise-affichee-1')), findsOneWidget);

      await toucher(tester, 'remise-ligne-1');
      await saisir(tester, 'champ-remise-ligne', '');
      await toucher(tester, 'appliquer-remise-ligne');
      expect(find.byKey(const Key('remise-affichee-1')), findsNothing);
      expect(sans(tester.widget<Text>(find.byKey(const Key('total-a-payer'))).data!), '27 000 FCFA');
    });
  });

  group('Paiement mixte', () {
    testWidgets('espèces + Mobile Money avec référence : les deux paiements sont envoyés', (tester) async {
      final ventes = await panier(tester);
      await toucher(tester, 'payer-mixte');
      expect(find.text('Paiement en plusieurs modes'), findsOneWidget);

      await saisir(tester, 'champ-montant-mixte', '10000');
      await toucher(tester, 'ajouter-paiement');
      expect(find.text('Reste à payer'), findsNothing);
      expect(find.textContaining('17 000'.replaceAll(' ', ' ')), findsWidgets); // il reste 17 000

      await toucher(tester, 'mixte-mode-mtn_momo');
      expect(tester.widget<TextField>(find.byKey(const Key('champ-montant-mixte'))).controller!.text, '17000');
      await saisir(tester, 'champ-reference-mixte', 'MP-42');
      await toucher(tester, 'ajouter-paiement');

      expect(find.text('Tout est payé.'), findsOneWidget);
      await toucher(tester, 'valider-mixte');

      expect(ventes.creations.single['paiements'], [(ModePaiement.especes, 10000, null), (ModePaiement.mtnMomo, 17000, 'MP-42')]);
    });

    testWidgets('un paiement qui dépasse le reste est ramené au reste', (tester) async {
      await panier(tester);
      await toucher(tester, 'payer-mixte');
      await saisir(tester, 'champ-montant-mixte', '50000');
      await toucher(tester, 'ajouter-paiement');
      expect(find.text('Tout est payé.'), findsOneWidget);
      expect(find.byKey(const Key('ajouter-paiement')), findsNothing); // plus rien à ajouter
    });

    testWidgets('sans client, tout doit être payé ; avec un client, un acompte suffit', (tester) async {
      await panier(tester);
      await toucher(tester, 'payer-mixte');
      await saisir(tester, 'champ-montant-mixte', '5000');
      await toucher(tester, 'ajouter-paiement');
      expect(tester.widget<FilledButton>(find.byKey(const Key('valider-mixte'))).onPressed, isNull);
      expect(find.textContaining('choisissez un client'), findsOneWidget);
    });

    testWidgets('acompte en deux modes pour un client à crédit', (tester) async {
      final ventes = await panier(tester);
      await toucher(tester, 'choisir-client');
      await toucher(tester, 'client-7');
      await toucher(tester, 'payer-mixte');

      await saisir(tester, 'champ-montant-mixte', '5000');
      await toucher(tester, 'ajouter-paiement');
      await toucher(tester, 'mixte-mode-orange_money');
      await saisir(tester, 'champ-montant-mixte', '3000');
      await toucher(tester, 'ajouter-paiement');
      expect(find.textContaining('dette au nom de Chantier Bonabéri'), findsOneWidget);
      await toucher(tester, 'valider-mixte');

      expect(ventes.creations.single['paiements'], [(ModePaiement.especes, 5000, null), (ModePaiement.orangeMoney, 3000, null)]);
      expect(ventes.creations.single['clientId'], 7);
    });

    testWidgets('on peut retirer un paiement ajouté par erreur', (tester) async {
      await panier(tester);
      await toucher(tester, 'payer-mixte');
      await saisir(tester, 'champ-montant-mixte', '10000');
      await toucher(tester, 'ajouter-paiement');
      expect(find.byKey(const Key('paiement-ajoute-0')), findsOneWidget);

      await tester.tap(find.descendant(of: find.byKey(const Key('paiement-ajoute-0')), matching: find.byIcon(Icons.close_rounded)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paiement-ajoute-0')), findsNothing);
      expect(tester.widget<TextField>(find.byKey(const Key('champ-montant-mixte'))).controller!.text, '27000');
    });

    testWidgets('textes en anglais', (tester) async {
      await panier(tester, langue: const Locale('en'));
      await toucher(tester, 'payer-mixte');
      expect(find.text('Payment in several methods'), findsOneWidget);
      expect(find.text('Add this payment'), findsOneWidget);
    });
  });
}
