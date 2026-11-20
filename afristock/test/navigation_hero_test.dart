import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Régression : les onglets Ventes, Stock et Clients portent chacun un bouton « + » flottant et restent
/// tous chargés. Sans `heroTag: null`, ouvrir un écran depuis « Plus » levait « There are multiple heroes
/// that share the same tag within a subtree ».
void main() {
  testWidgets('ouvrir un écran depuis Plus, après avoir visité les onglets à bouton flottant, ne lève aucune erreur', (tester) async {
    await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository());

    for (final onglet in ['Ventes', 'Stock', 'Clients']) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(onglet)));
      await tester.pumpAndSettle();
    }
    await versPlus(tester);

    await tester.tap(find.byKey(const Key('reglage-equipe')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bouton-nouvel-employe')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
