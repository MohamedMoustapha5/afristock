import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/dashboard/dashboard_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

Future<FakeDashboardRepository> accueil(WidgetTester tester, {String role = 'proprio', FakeDashboardRepository? depot}) async {
  final d = depot ?? FakeDashboardRepository();
  await lancerApp(tester, session: sessionRole(role), stock: FakeStockRepository(), dashboard: d);
  return d;
}

String texteDe(WidgetTester tester, Key cle) =>
    sans(find.descendant(of: find.byKey(cle), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data ?? '').join(' | '));

void main() {
  group('Tableau de bord', () {
    testWidgets("affiche le chiffre d'affaires, les ventes, le panier moyen et la variation", (tester) async {
      await accueil(tester);
      expect(texteDe(tester, const Key('kpi-ca-jour')), allOf(contains('40 500'), contains('+50 % vs hier')));
      expect(texteDe(tester, const Key('kpi-nb-ventes')), allOf(contains('2'), contains('Panier moyen 20 250')));
    });

    testWidgets('la période affiche le total et la baisse en rouge', (tester) async {
      await accueil(tester);
      expect(sans(tester.widget<Text>(find.byKey(const Key('ca-periode'))).data!), contains('81 000'));
      expect(find.textContaining('-12,5 % vs 7 jours avant'), findsOneWidget);
    });

    testWidgets('la courbe est dessinée et le choix 30 jours redemande les données', (tester) async {
      final d = await accueil(tester);
      expect(find.descendant(of: find.byKey(const Key('carte-courbe')), matching: find.byType(CustomPaint)), findsWidgets);
      expect(d.appels, [7]);
      await tester.ensureVisible(find.byKey(const Key('periode-30')));
      await tester.tap(find.byKey(const Key('periode-30')));
      await tester.pumpAndSettle();
      expect(d.appels.last, 30);
    });

    testWidgets('meilleurs produits classés', (tester) async {
      await accueil(tester);
      await tester.scrollUntilVisible(find.byKey(const Key('carte-top-produits')), 300, scrollable: find.byType(Scrollable).first);
      expect(find.descendant(of: find.byKey(const Key('carte-top-produits')), matching: find.text('Riz 25kg')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('carte-top-produits')), matching: find.text('Sucre')), findsOneWidget);
    });

    testWidgets('aucune vente : message clair, pas de pourcentage', (tester) async {
      await accueil(tester, depot: FakeDashboardRepository(tableau: unTableau(vide: true)));
      expect(find.text('Aucune vente sur la période'), findsOneWidget);
      expect(find.textContaining('% vs'), findsNothing);
      expect(find.byKey(const Key('carte-top-produits')), findsNothing);
    });

    testWidgets("un vendeur voit « Mes ventes aujourd'hui »", (tester) async {
      await accueil(tester, role: 'vendeur', depot: FakeDashboardRepository(tableau: unTableau(toutes: false)));
      expect(find.text("MES VENTES AUJOURD'HUI"), findsOneWidget);
    });

    testWidgets("le propriétaire voit « Aujourd'hui »", (tester) async {
      await accueil(tester);
      expect(find.text("AUJOURD'HUI"), findsOneWidget);
    });

    testWidgets('erreur : message et bouton réessayer, le reste de l\'accueil reste utilisable', (tester) async {
      final d = FakeDashboardRepository(erreur: ApiException('Serveur injoignable', status: 0));
      await accueil(tester, depot: d);
      expect(find.text('Serveur injoignable'), findsOneWidget);
      expect(find.byKey(const Key('accueil-vendre')), findsOneWidget);

      d.erreur = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kpi-ca-jour')), findsOneWidget);
    });

    testWidgets("le magasinier n'a pas de tableau de bord", (tester) async {
      final d = await accueil(tester, role: 'magasinier');
      expect(find.byKey(const Key('kpi-ca-jour')), findsNothing);
      expect(d.appels, isEmpty);
    });
  });

  test('TableauDeBord.fromJson lit la réponse de l\'API', () {
    final t = TableauDeBord.fromJson({
      'portee': 'moi',
      'aujourdhui': {'chiffre_affaires': 100, 'nombre_ventes': 1, 'panier_moyen': 100, 'chiffre_affaires_hier': 0, 'variation_pct': null},
      'periode': {
        'jours': 7, 'chiffre_affaires': 100, 'chiffre_affaires_precedent': 50, 'variation_pct': 100.0,
        'serie': [{'date': '2026-11-07', 'ca': 100, 'nombre_ventes': 1}],
      },
      'top_produits': [{'designation': 'Riz', 'unite': 'sac', 'quantite': 1.5, 'chiffre_affaires': 100}],
    });
    expect(t.toutesLesVentes, isFalse);
    expect(t.variationJour, isNull);
    expect(t.variationPeriode, 100);
    expect(t.serie.single.chiffreAffaires, 100);
    expect(t.topProduits.single.quantite, 1.5);
  });
}
