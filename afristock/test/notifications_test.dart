import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

List<NotificationItem> desNotifications({bool toutesLues = false}) {
  final maintenant = DateTime.now();
  return [
    NotificationItem(
      id: 3, type: TypeNotification.detteEchue, lue: toutesLues, date: maintenant.subtract(const Duration(days: 2)),
      donnees: {'client_id': 7, 'client': 'Chantier Bonabéri', 'numero': 'FAC-00003', 'montant': 22000, 'jours': 40},
    ),
    NotificationItem(
      id: 2, type: TypeNotification.rupture, lue: toutesLues, date: maintenant.subtract(const Duration(minutes: 5)),
      donnees: {'produit_id': 4, 'produit': "Jus d'ananas 1L", 'stock': 0, 'unite': 'bouteille', 'seuil': 12},
    ),
    NotificationItem(
      id: 1, type: TypeNotification.stockBas, lue: true, date: maintenant.subtract(const Duration(hours: 3)),
      donnees: {'produit_id': 2, 'produit': 'Farine de blé 50kg', 'stock': 4, 'unite': 'sac', 'seuil': 5},
    ),
  ];
}

Future<FakeNotificationsRepository> ouvrir(
  WidgetTester tester, {
  List<NotificationItem>? items,
  Locale langue = const Locale('fr'),
  FakeNotificationsRepository? depot,
}) async {
  final d = depot ?? FakeNotificationsRepository(items: items ?? desNotifications());
  final stock = FakeStockRepository(produits: [unProduit(4, "Jus d'ananas 1L", stock: 0), unProduit(2, 'Farine de blé 50kg', stock: 4)]);
  await lancerApp(tester, session: sessionRole('proprietaire'), stock: stock, notifications: d, langue: langue);
  return d;
}

Future<void> ouvrirCentre(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('cloche-notifications')));
  await tester.pumpAndSettle();
}

void main() {
  group('Cloche', () {
    testWidgets('affiche le nombre de notifications non lues', (tester) async {
      await ouvrir(tester);
      expect(find.byKey(const Key('badge-notifications')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('badge-notifications')), matching: find.text('2')), findsOneWidget);
    });

    testWidgets('pas de badge quand tout est lu', (tester) async {
      await ouvrir(tester, items: desNotifications(toutesLues: true));
      expect(find.byKey(const Key('cloche-notifications')), findsOneWidget);
      expect(find.byKey(const Key('badge-notifications')), findsNothing);
    });

    testWidgets('au-delà de 99 : « 99+ »', (tester) async {
      final beaucoup = [
        for (var i = 0; i < 120; i++)
          NotificationItem(id: i, type: TypeNotification.rupture, lue: false, date: DateTime.now(), donnees: {'produit_id': 1, 'produit': 'P$i'}),
      ];
      await ouvrir(tester, items: beaucoup);
      expect(find.text('99+'), findsOneWidget);
    });
  });

  group('Centre de notifications', () {
    testWidgets('liste les trois types avec un texte clair et la date relative', (tester) async {
      await ouvrir(tester);
      await ouvrirCentre(tester);

      expect(find.text('Notifications'), findsWidgets);
      expect(find.text("Rupture de stock"), findsOneWidget);
      expect(find.text("Jus d'ananas 1L est en rupture de stock."), findsOneWidget);
      expect(find.text('Stock bas'), findsOneWidget);
      expect(sans(find.textContaining('Farine de blé 50kg : il n\'en reste que').evaluate().map((e) => (e.widget as Text).data).first!), contains('4 sac'));
      expect(find.text('Dette échue'), findsOneWidget);
      expect(sans(find.textContaining('Chantier Bonabéri doit encore').evaluate().map((e) => (e.widget as Text).data).first!),
          'Chantier Bonabéri doit encore 22 000 FCFA (facture FAC-00003) depuis 40 jours.');
      expect(find.text('Il y a 5 min'), findsOneWidget);
      expect(find.text('Il y a 3 h'), findsOneWidget);
    });

    testWidgets('les non lues sont signalées', (tester) async {
      await ouvrir(tester);
      await ouvrirCentre(tester);
      expect(find.byKey(const Key('non-lue-3')), findsOneWidget);
      expect(find.byKey(const Key('non-lue-2')), findsOneWidget);
      expect(find.byKey(const Key('non-lue-1')), findsNothing);
    });

    testWidgets('toucher une rupture la marque lue et ouvre la fiche du produit', (tester) async {
      final d = await ouvrir(tester);
      await ouvrirCentre(tester);

      await tester.tap(find.byKey(const Key('notification-2')));
      await tester.pumpAndSettle();

      expect(d.appels, contains('lue 2'));
      expect(find.byKey(const Key('stock-actuel')), findsOneWidget); // fiche produit
    });

    testWidgets('toucher une dette échue ouvre la fiche du client', (tester) async {
      final d = await ouvrir(tester);
      await ouvrirCentre(tester);

      await tester.tap(find.byKey(const Key('notification-3')));
      await tester.pumpAndSettle();

      expect(d.appels, contains('lue 3'));
      expect(find.byKey(const Key('solde-client')), findsOneWidget);
    });

    testWidgets('« Tout marquer comme lu » vide le badge', (tester) async {
      final d = await ouvrir(tester);
      await ouvrirCentre(tester);

      await tester.tap(find.byKey(const Key('tout-marquer-lu')));
      await tester.pumpAndSettle();

      expect(d.appels, contains('toutes'));
      expect(find.byKey(const Key('tout-marquer-lu')), findsNothing);
      expect(find.byKey(const Key('non-lue-3')), findsNothing);

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('badge-notifications')), findsNothing);
    });

    testWidgets('aucune notification : message d\'accueil', (tester) async {
      await ouvrir(tester, items: []);
      await ouvrirCentre(tester);
      expect(find.text('Aucune notification'), findsOneWidget);
      expect(find.byKey(const Key('tout-marquer-lu')), findsNothing);
    });

    testWidgets('erreur : message et réessayer', (tester) async {
      final d = FakeNotificationsRepository(items: desNotifications(), erreur: ApiException('Serveur injoignable', status: 0));
      await ouvrir(tester, depot: d);
      await ouvrirCentre(tester);
      expect(find.text('Serveur injoignable'), findsOneWidget);

      d.erreur = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-3')), findsOneWidget);
    });

    testWidgets('textes en anglais', (tester) async {
      await ouvrir(tester, langue: const Locale('en'));
      await ouvrirCentre(tester);
      expect(find.text('Out of stock'), findsOneWidget);
      expect(find.text("Jus d'ananas 1L is out of stock."), findsOneWidget);
      expect(find.text('Overdue debt'), findsOneWidget);
      expect(sans(find.textContaining('still owes').evaluate().map((e) => (e.widget as Text).data).first!),
          'Chantier Bonabéri still owes 22,000 FCFA (invoice FAC-00003) for 40 days.');
      expect(find.text('5 min ago'), findsOneWidget);
      expect(find.byTooltip('Mark all as read'), findsOneWidget);
    });
  });

  test('NotificationItem.fromJson', () {
    final n = NotificationItem.fromJson({
      'id': 9, 'type': 'dette_echue', 'lue': false, 'date': '2026-11-07T08:00:00+01:00',
      'donnees': {'client_id': 7, 'client': 'A', 'montant': 100, 'jours': 31, 'numero': 'FAC-1'},
    });
    expect(n.type, TypeNotification.detteEchue);
    expect(n.clientId, 7);
    expect(n.montant, 100);
    expect(NotificationItem.fromJson({'id': 1, 'type': 'nouveau_type', 'lue': true, 'date': '2026-11-07T08:00:00Z', 'donnees': {}}).type, TypeNotification.inconnu);
  });
}
