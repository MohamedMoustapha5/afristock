import 'package:afristock/core/format.dart';
import 'package:afristock/features/journal/journal_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

Future<void> _ouvrirJournal(WidgetTester tester, FakeJournalRepository journal, {String role = 'proprietaire'}) async {
  await lancerApp(tester, session: sessionRole(role), stock: FakeStockRepository(), journal: journal);
  await versPlus(tester);
  await tester.ensureVisible(find.byKey(const Key('reglage-journal')));
  await tester.tap(find.byKey(const Key('reglage-journal')));
  await tester.pumpAndSettle();
}

EntreeJournal _entree(int id, String action, {Map<String, dynamic> details = const {}, String? par = 'Awa Vendeuse'}) =>
    EntreeJournal(id: id, action: action, utilisateur: par, details: details, date: DateTime(2026, 11, 5, 14, 30));

void main() {
  group('Journal d\'activité', () {
    testWidgets('seul le propriétaire voit l\'entrée', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: FakeStockRepository());
      await versPlus(tester);
      expect(find.byKey(const Key('reglage-journal')), findsNothing);
    });

    testWidgets('affiche les actions en français, avec auteur, date et précisions', (tester) async {
      await _ouvrirJournal(
        tester,
        FakeJournalRepository([
          _entree(3, 'vente_annulee', details: {'numero': 'FAC-0007', 'motif': 'Erreur de saisie'}),
          _entree(2, 'vente_creee', details: {'numero': 'FAC-0007', 'total': 15000}),
          _entree(1, 'abonnement_modifie', details: {'par_administrateur': true}, par: 'Admin'),
        ]),
      );

      expect(find.text('Vente annulée'), findsOneWidget);
      expect(find.textContaining('Motif : Erreur de saisie'), findsOneWidget);
      expect(find.text('Vente enregistrée'), findsOneWidget);
      expect(find.textContaining('FAC-0007 · ${formatFcfa(15000)}'), findsOneWidget);
      expect(find.textContaining('Awa Vendeuse · 05/11/2026 14:30'), findsNWidgets(2));
      // Les actions de l'équipe AfriStock ne montrent pas le nom du compte administrateur.
      expect(find.textContaining('Équipe AfriStock'), findsOneWidget);
      expect(find.byKey(const Key('journal-voir-plus')), findsNothing);
    });

    testWidgets('« Voir plus » charge la page suivante', (tester) async {
      final journal = FakeJournalRepository([for (var i = 5; i >= 1; i--) _entree(i, 'connexion')], parPage: 3);
      await _ouvrirJournal(tester, journal);

      expect(find.byType(Divider), findsNWidgets(2));
      await tester.ensureVisible(find.byKey(const Key('journal-voir-plus')));
      await tester.tap(find.byKey(const Key('journal-voir-plus')));
      await tester.pumpAndSettle();

      expect(journal.pagesDemandees, [1, 2]);
      expect(find.byType(Divider), findsNWidgets(4));
      expect(find.byKey(const Key('journal-voir-plus')), findsNothing);
    });

    testWidgets('journal vide et action inconnue', (tester) async {
      await _ouvrirJournal(tester, FakeJournalRepository(const []));
      expect(find.byKey(const Key('journal-vide')), findsOneWidget);
    });

    testWidgets('une action inconnue reste lisible', (tester) async {
      await _ouvrirJournal(tester, FakeJournalRepository([_entree(1, 'nouvelle_action')]));
      expect(find.text('Action : nouvelle_action'), findsOneWidget);
    });
  });
}
