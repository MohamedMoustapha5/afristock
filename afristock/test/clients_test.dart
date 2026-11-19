import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

Future<FakeClientsRepository> ouvrirClients(
  WidgetTester tester, {
  String role = 'vendeur',
  FakeClientsRepository? clients,
}) async {
  final depot = clients ?? FakeClientsRepository();
  await lancerApp(tester, session: sessionRole(role), stock: FakeStockRepository(), clients: depot);
  await tester.tap(find.text('Clients').last);
  await tester.pumpAndSettle();
  return depot;
}

Future<void> ouvrirFiche(WidgetTester tester, int id) async {
  await tester.tap(find.byKey(Key('client-carte-$id')));
  await tester.pumpAndSettle();
}

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

void main() {
  group('Liste des clients', () {
    testWidgets('affiche le total à recevoir et les soldes', (tester) async {
      await ouvrirClients(tester);
      expect(find.byKey(const Key('carte-a-recevoir')), findsOneWidget);
      expect(sans(texteDeCle(tester, const Key('total-a-recevoir'))), contains('22 000'));
      expect(find.text('Chantier Bonabéri'), findsOneWidget);
      expect(find.text('Mme Ngono'), findsOneWidget);
    });

    testWidgets('le filtre « Avec dette » ne garde que les débiteurs', (tester) async {
      final depot = await ouvrirClients(tester);
      await tester.tap(find.text('Avec dette'));
      await tester.pumpAndSettle();
      expect(find.text('Chantier Bonabéri'), findsOneWidget);
      expect(find.text('Mme Ngono'), findsNothing);
      expect(depot.appels.last, contains('debiteurs=true'));
    });

    testWidgets('la recherche interroge le serveur', (tester) async {
      final depot = await ouvrirClients(tester);
      await tester.enterText(find.byKey(const Key('recherche-client-liste')), 'ngono');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(depot.appels.any((a) => a.contains('q=ngono')), isTrue);
      expect(find.text('Chantier Bonabéri'), findsNothing);
      expect(find.text('Mme Ngono'), findsOneWidget);
    });

    testWidgets('personne ne doit rien : message rassurant', (tester) async {
      final depot = FakeClientsRepository(clients: [const Client(id: 8, nom: 'Mme Ngono')], dettes: {});
      await ouvrirClients(tester, clients: depot);
      await tester.tap(find.text('Avec dette'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Aucun client ne vous doit'), findsOneWidget);
    });
  });

  group('Fiche client', () {
    testWidgets('solde, dettes et historique des achats', (tester) async {
      await ouvrirClients(tester);
      await ouvrirFiche(tester, 7);
      expect(sans(texteDeCle(tester, const Key('solde-client'))), contains('22 000'));
      expect(find.byKey(const Key('achat-3')), findsOneWidget);
      await tester.tap(find.byKey(const Key('onglet-client-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dette-1')), findsOneWidget);
    });

    testWidgets('un client à jour affiche « À jour » et pas de bouton', (tester) async {
      await ouvrirClients(tester);
      await ouvrirFiche(tester, 8);
      expect(find.text('À jour'), findsOneWidget);
      expect(find.byKey(const Key('bouton-rembourser')), findsNothing);
    });
  });

  group('Remboursement', () {
    Future<FakeClientsRepository> ouvrirFeuille(WidgetTester tester, {String role = 'vendeur'}) async {
      final depot = await ouvrirClients(tester, role: role);
      await ouvrirFiche(tester, 7);
      await tester.tap(find.byKey(const Key('bouton-rembourser')));
      await tester.pumpAndSettle();
      return depot;
    }

    testWidgets('propose par défaut de tout solder', (tester) async {
      await ouvrirFeuille(tester);
      expect(tester.widget<TextField>(find.byKey(const Key('champ-montant-remboursement'))).controller!.text, '22000');
      expect(find.textContaining('solde toute la dette'), findsOneWidget);
    });

    testWidgets('paiement partiel : annonce ce qu\'il restera, puis enregistre', (tester) async {
      final depot = await ouvrirFeuille(tester);
      await tester.enterText(find.byKey(const Key('champ-montant-remboursement')), '10000');
      await tester.pump();
      expect(sans(find.descendant(of: find.byKey(const Key('reste-apres')), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data).join()), contains('12 000'));

      await tester.tap(find.byKey(const Key('valider-remboursement')));
      await tester.pumpAndSettle();
      expect(depot.appels, contains('rembourser 7 10000 especes'));
      expect(sans(texteDeCle(tester, const Key('solde-client'))), contains('12 000'));
      await tester.tap(find.byKey(const Key('onglet-client-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('+ 10'), findsOneWidget);
    });

    testWidgets('solde total : le client est à jour', (tester) async {
      await ouvrirFeuille(tester);
      await tester.tap(find.byKey(const Key('valider-remboursement')));
      await tester.pumpAndSettle();
      expect(find.text('À jour'), findsOneWidget);
      expect(find.byKey(const Key('bouton-rembourser')), findsNothing);
    });

    testWidgets('montant supérieur à la dette : refusé avant envoi', (tester) async {
      final depot = await ouvrirFeuille(tester);
      await tester.enterText(find.byKey(const Key('champ-montant-remboursement')), '30000');
      await tester.pump();
      expect(find.textContaining('Plus que la dette'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('valider-remboursement'))).onPressed, isNull);
      expect(depot.versements, isEmpty);
    });

    testWidgets('« Tout solder » remet le montant complet', (tester) async {
      await ouvrirFeuille(tester);
      await tester.enterText(find.byKey(const Key('champ-montant-remboursement')), '5');
      await tester.tap(find.byKey(const Key('tout-solder')));
      await tester.pump();
      expect(tester.widget<TextField>(find.byKey(const Key('champ-montant-remboursement'))).controller!.text, '22000');
    });

    testWidgets('Mobile Money : champ référence transmis', (tester) async {
      final depot = await ouvrirFeuille(tester);
      expect(find.byKey(const Key('champ-reference-remboursement')), findsNothing);
      await tester.tap(find.byKey(const Key('mode-mtn_momo')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('champ-reference-remboursement')), 'MP-77');
      await tester.tap(find.byKey(const Key('valider-remboursement')));
      await tester.pumpAndSettle();
      expect(depot.versements.single['reference'], 'MP-77');
    });

    testWidgets('erreur serveur : message affiché et même identifiant au nouvel essai', (tester) async {
      final depot = FakeClientsRepository()..erreurRemboursement = ApiException('Serveur injoignable', status: 0);
      await ouvrirClients(tester, clients: depot);
      await ouvrirFiche(tester, 7);
      await tester.tap(find.byKey(const Key('bouton-rembourser')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('valider-remboursement')));
      await tester.pumpAndSettle();
      expect(find.text('Serveur injoignable'), findsOneWidget);

      depot.erreurRemboursement = null;
      await tester.tap(find.byKey(const Key('valider-remboursement')));
      await tester.pumpAndSettle();
      expect(depot.versements, hasLength(2));
      expect(depot.versements[0]['uuid'], depot.versements[1]['uuid']);
    });
  });

  group('Droits', () {
    testWidgets('le comptable voit les clients et peut encaisser, sans créer ni modifier', (tester) async {
      await ouvrirClients(tester, role: 'comptable');
      expect(find.byKey(const Key('bouton-nouveau-client')), findsNothing);
      await ouvrirFiche(tester, 7);
      expect(find.byKey(const Key('bouton-modifier-client')), findsNothing);
      expect(find.byKey(const Key('bouton-rembourser')), findsOneWidget);
    });

    testWidgets('le vendeur crée, modifie et encaisse', (tester) async {
      await ouvrirClients(tester, role: 'vendeur');
      expect(find.byKey(const Key('bouton-nouveau-client')), findsOneWidget);
      await ouvrirFiche(tester, 7);
      expect(find.byKey(const Key('bouton-modifier-client')), findsOneWidget);
      expect(find.byKey(const Key('bouton-rembourser')), findsOneWidget);
    });

    testWidgets('le magasinier n\'a pas d\'onglet Clients', (tester) async {
      await lancerApp(tester, session: sessionRole('magasinier'), stock: FakeStockRepository());
      expect(find.text('Clients'), findsNothing);
    });
  });

  group('Création et modification', () {
    testWidgets('le nom est obligatoire', (tester) async {
      final depot = await ouvrirClients(tester);
      await tester.tap(find.byKey(const Key('bouton-nouveau-client')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bouton-enregistrer-client')));
      await tester.pumpAndSettle();
      expect(find.text('Obligatoire'), findsOneWidget);
      expect(depot.appels.where((a) => a.startsWith('client+')), isEmpty);
    });

    testWidgets('création : le client apparaît dans la liste', (tester) async {
      final depot = await ouvrirClients(tester);
      await tester.tap(find.byKey(const Key('bouton-nouveau-client')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('champ-nom-client-form')), 'Épicerie Kribi');
      await tester.enterText(find.byKey(const Key('champ-telephone-client-form')), '655000111');
      await tester.tap(find.byKey(const Key('bouton-enregistrer-client')));
      await tester.pumpAndSettle();
      expect(depot.appels.any((a) => a.startsWith('client+ Épicerie Kribi 655000111')), isTrue);
      expect(find.text('Épicerie Kribi'), findsOneWidget);
    });

    testWidgets('modification depuis la fiche', (tester) async {
      final depot = await ouvrirClients(tester);
      await ouvrirFiche(tester, 8);
      await tester.tap(find.byKey(const Key('bouton-modifier-client')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('champ-nom-client-form')), 'Mme Ngono Épouse');
      await tester.tap(find.byKey(const Key('bouton-enregistrer-client')));
      await tester.pumpAndSettle();
      expect(depot.appels.any((a) => a.startsWith('client~ 8 Mme Ngono Épouse')), isTrue);
    });
  });
}
