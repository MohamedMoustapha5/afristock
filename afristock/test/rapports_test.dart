import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/rapports/rapports_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

String texteDe(Key cle) =>
    sans(find.descendant(of: find.byKey(cle), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data ?? '').join(' | '));

Future<FakeRapportsRepository> ouvrir(
  WidgetTester tester, {
  String role = 'comptable',
  FakeRapportsRepository? depot,
  List<(String, String, String)>? partages,
}) async {
  final d = depot ?? FakeRapportsRepository();
  await lancerApp(
    tester,
    session: sessionRole(role),
    stock: FakeStockRepository(),
    rapports: d,
    partageFichier: partages == null ? null : (octets, nom, mime) async => partages.add((nom, mime, '${octets.length}')),
  );
  await versPlus(tester);
  await tester.scrollUntilVisible(find.byKey(const Key('reglage-rapports')), 200);
  await tester.tap(find.byKey(const Key('reglage-rapports')));
  await tester.pumpAndSettle();
  return d;
}

Future<void> choisirPeriode(WidgetTester tester, String code) async {
  await tester.tap(find.byKey(const Key('menu-periode')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('periode-$code')));
  await tester.pumpAndSettle();
}

Future<void> exporter(WidgetTester tester, String format) async {
  await tester.scrollUntilVisible(find.byKey(Key('export-$format')), 200, scrollable: find.byType(Scrollable).last);
  await tester.tap(find.byKey(Key('export-$format')));
  await tester.pumpAndSettle();
}

void main() {
  group('Rapports', () {
    testWidgets("accès depuis l'accueil, onglet Ventes", (tester) async {
      final d = await ouvrir(tester);
      expect(find.text('Rapports'), findsWidgets);
      expect(texteDe(const Key('rv-ca')), contains('67 500'));
      expect(texteDe(const Key('rv-nb')), contains('3'));
      expect(texteDe(const Key('rv-vendeurs')), allOf(contains('Awa Vendeuse'), contains('40 500')));
      expect(texteDe(const Key('rv-produits')), contains('Riz 25kg'));
      expect(d.appels.first, 'ventes mois');
    });

    testWidgets('changer de période redemande le rapport', (tester) async {
      final d = await ouvrir(tester);
      await choisirPeriode(tester, '7j');
      expect(d.appels.last, 'ventes 7j');
      await choisirPeriode(tester, 'aujourdhui');
      expect(d.appels.last, 'ventes aujourdhui');
      expect(find.textContaining('Le '), findsOneWidget);
    });

    testWidgets('onglet Stock : valeurs et produits à réapprovisionner, sans choix de période', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.byKey(const Key('onglet-stock')));
      await tester.pumpAndSettle();
      expect(texteDe(const Key('rs-valeur-achat')), contains('250 000'));
      final liste = texteDe(const Key('rs-a-reappro'));
      expect(liste, allOf(contains('Jus'), contains('Huile 5L')));
      expect(liste, isNot(contains('Riz 25kg')));
      expect(find.byKey(const Key('libelle-periode')), findsNothing);
    });

    testWidgets('onglet Dettes : à recevoir, encaissements, clients', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.byKey(const Key('onglet-dettes')));
      await tester.pumpAndSettle();
      expect(texteDe(const Key('rd-du')), contains('22 000'));
      expect(texteDe(const Key('rd-encaisse')), contains('35 000'));
      expect(find.textContaining(RegExp(r'dont 5\s000')), findsOneWidget);
      expect(texteDe(const Key('rd-modes')), contains('MTN MoMo'));
      expect(texteDe(const Key('rd-clients')), allOf(contains('Chantier Bonabéri'), contains('il y a 45 jours')));
    });

    testWidgets('onglet Marges : chiffre d\'affaires, coût, marge et taux, par produit', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.byKey(const Key('onglet-marges')));
      await tester.pumpAndSettle();
      expect(texteDe(const Key('rm-ca')), contains('100 000'));
      expect(texteDe(const Key('rm-cout')), contains('70 000'));
      expect(texteDe(const Key('rm-marge')), contains('30 000'));
      expect(texteDe(const Key('rm-taux')), contains('30 %'));
      expect(texteDe(const Key('rm-produits')), allOf(contains('Riz 25kg'), contains('Taux de marge : 30 %')));
    });

    testWidgets('onglet Caisse : total encaissé, espèces attendues et écart avec les espèces comptées', (tester) async {
      final d = await ouvrir(tester);
      await tester.scrollUntilVisible(find.byKey(const Key('onglet-cloture')), 100, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('onglet-cloture')));
      await tester.pumpAndSettle();
      expect(d.appels.last, 'cloture aujourdhui');
      expect(texteDe(const Key('rc-total')), contains('35 000'));
      expect(texteDe(const Key('rc-especes')), contains('30 000'));
      expect(texteDe(const Key('rc-vendeurs')), allOf(contains('Awa Vendeuse'), contains('MTN 5')));

      await tester.enterText(find.byKey(const Key('cloture-especes-comptees')), '28000');
      await tester.pump();
      expect(texteDe(const Key('cloture-ecart')), 'Écart : -2 000');
      await tester.enterText(find.byKey(const Key('cloture-especes-comptees')), '30000');
      await tester.pump();
      expect(find.text('Caisse juste'), findsOneWidget);
    });

    testWidgets('erreur : message et réessayer', (tester) async {
      final d = FakeRapportsRepository(erreur: ApiException('Serveur injoignable', status: 0));
      await ouvrir(tester, depot: d);
      expect(find.text('Serveur injoignable'), findsOneWidget);
      d.erreur = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rv-ca')), findsOneWidget);
    });
  });

  group('Export', () {
    testWidgets('PDF du rapport affiché, remis avec le bon nom et le bon type', (tester) async {
      final partages = <(String, String, String)>[];
      final d = await ouvrir(tester, partages: partages);
      await exporter(tester, 'pdf');
      expect(d.appels.last, 'export ventes pdf mois');
      expect(partages.single.$1, matches(RegExp(r'^rapport-ventes-\d{8}\.pdf$')));
      expect(partages.single.$2, 'application/pdf');
    });

    testWidgets("Excel de l'onglet Dettes", (tester) async {
      final partages = <(String, String, String)>[];
      final d = await ouvrir(tester, partages: partages);
      await tester.tap(find.byKey(const Key('onglet-dettes')));
      await tester.pumpAndSettle();
      await exporter(tester, 'xlsx');
      expect(d.appels.last, 'export dettes xlsx mois');
      expect(partages.single.$1, endsWith('.xlsx'));
      expect(partages.single.$2, contains('spreadsheetml'));
    });

    testWidgets("erreur d'export : message, rien n'est partagé", (tester) async {
      final partages = <(String, String, String)>[];
      final d = await ouvrir(tester, partages: partages);
      d.erreur = ApiException("Vous n'avez pas le droit d'exporter les rapports.", status: 403);
      await exporter(tester, 'pdf');
      expect(find.textContaining("pas le droit d'exporter"), findsOneWidget);
      expect(partages, isEmpty);
    });
  });

  group('Droits', () {
    testWidgets("le propriétaire a l'accès et l'export", (tester) async {
      await ouvrir(tester, role: 'proprietaire');
      await tester.scrollUntilVisible(find.byKey(const Key('export-pdf')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.byKey(const Key('export-pdf')), findsOneWidget);
    });

    testWidgets("le vendeur et le magasinier n'ont pas l'entrée Rapports", (tester) async {
      for (final role in ['vendeur', 'magasinier']) {
        await lancerApp(tester, session: sessionRole(role), stock: FakeStockRepository());
        await versPlus(tester);
        expect(find.byKey(const Key('reglage-rapports')), findsNothing, reason: role);
      }
    });
  });

  test('PeriodeRapport : bornes des périodes prédéfinies', () {
    final jour = DateTime(2026, 11, 7, 15, 30);
    expect(PeriodeRapport.aujourdhui(jour).du, DateTime(2026, 11, 7));
    expect(PeriodeRapport.septJours(jour).du, DateTime(2026, 11, 1));
    expect(PeriodeRapport.ceMois(jour).du, DateTime(2026, 11, 1));
    expect(PeriodeRapport.ceMois(jour).au, DateTime(2026, 11, 7));
  });

  test('RapportDettes.fromJson', () {
    final r = RapportDettes.fromJson({
      'total_du': 100, 'nombre_debiteurs': 1,
      'clients': [{'client_id': 1, 'nom': 'A', 'telephone': null, 'total_du': 100, 'nombre_dettes': 2, 'plus_ancienne': '2026-11-01', 'anciennete_jours': 6}],
      'encaissements': {'total': 50, 'dont_remboursements': 10, 'par_mode': [{'mode': 'especes', 'libelle': 'Espèces', 'montant': 50}]},
    });
    expect(r.clients.single.telephone, isNull);
    expect(r.parMode.single, ('Espèces', 50));
  });
}
