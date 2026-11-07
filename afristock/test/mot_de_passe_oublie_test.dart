import 'package:afristock/core/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

Future<FakeAuthRepository> ouvrir(WidgetTester tester, {Locale langue = const Locale('fr')}) async {
  final auth = FakeAuthRepository(sessionRole('proprietaire'));
  await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), auth: auth, connecte: false, langue: langue);
  await tester.tap(find.byKey(const Key('lien-mot-de-passe-oublie')));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> demanderCode(WidgetTester tester, [String identifiant = 'mama@example.com']) async {
  await tester.enterText(find.byKey(const Key('mdp-identifiant')), identifiant);
  await tester.tap(find.byKey(const Key('mdp-envoyer-code')));
  await tester.pumpAndSettle();
}

void main() {
  group('Mot de passe oublié', () {
    testWidgets("le lien est sur l'écran de connexion et ouvre la demande de code", (tester) async {
      await ouvrir(tester);
      expect(find.text('Mot de passe oublié'), findsOneWidget);
      expect(find.byKey(const Key('mdp-identifiant')), findsOneWidget);
      expect(find.textContaining('Compte sans e-mail'), findsOneWidget);
    });

    testWidgets('identifiant vide : message, aucun appel', (tester) async {
      final auth = await ouvrir(tester);
      await tester.tap(find.byKey(const Key('mdp-envoyer-code')));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez votre e-mail ou téléphone'), findsOneWidget);
      expect(auth.appelsMotDePasse, isEmpty);
    });

    testWidgets('code demandé : la seconde étape apparaît avec le message du serveur', (tester) async {
      final auth = await ouvrir(tester);
      await demanderCode(tester);
      expect(auth.appelsMotDePasse, ['demande mama@example.com']);
      expect(find.text('Nouveau mot de passe'), findsWidgets);
      expect(find.textContaining('un code de réinitialisation vient'), findsOneWidget);
      expect(find.byKey(const Key('mdp-code')), findsOneWidget);
    });

    testWidgets('validation : code à 6 chiffres, mot de passe de 8 caractères, confirmation identique', (tester) async {
      final auth = await ouvrir(tester);
      await demanderCode(tester);

      await tester.enterText(find.byKey(const Key('mdp-code')), '123');
      await tester.enterText(find.byKey(const Key('mdp-nouveau')), 'court');
      await tester.enterText(find.byKey(const Key('mdp-confirmation')), 'autre');
      await tester.tap(find.byKey(const Key('mdp-reinitialiser')));
      await tester.pumpAndSettle();

      expect(find.text('Saisissez le code à 6 chiffres'), findsOneWidget);
      expect(find.text('Au moins 8 caractères'), findsOneWidget);
      expect(find.text('Les deux mots de passe sont différents'), findsOneWidget);
      expect(auth.appelsMotDePasse, hasLength(1)); // seulement la demande de code
    });

    testWidgets('succès : appel avec le code, retour à la connexion et confirmation', (tester) async {
      final auth = await ouvrir(tester);
      await demanderCode(tester);

      await tester.enterText(find.byKey(const Key('mdp-code')), '482913');
      await tester.enterText(find.byKey(const Key('mdp-nouveau')), 'nouveau-mdp-1');
      await tester.enterText(find.byKey(const Key('mdp-confirmation')), 'nouveau-mdp-1');
      await tester.tap(find.byKey(const Key('mdp-reinitialiser')));
      await tester.pumpAndSettle();

      expect(auth.appelsMotDePasse.last, 'reinit mama@example.com 482913 nouveau-mdp-1');
      expect(find.byKey(const Key('bouton-connexion')), findsOneWidget);
      expect(find.text('Mot de passe modifié. Connectez-vous avec le nouveau.'), findsOneWidget);
    });

    testWidgets("code refusé par le serveur : message affiché, on reste sur la page", (tester) async {
      final auth = await ouvrir(tester);
      await demanderCode(tester);
      auth.erreurCode = ApiException('Code invalide ou expiré. Demandez un nouveau code.', status: 422, code: 'code_invalide');

      await tester.enterText(find.byKey(const Key('mdp-code')), '000000');
      await tester.enterText(find.byKey(const Key('mdp-nouveau')), 'nouveau-mdp-1');
      await tester.enterText(find.byKey(const Key('mdp-confirmation')), 'nouveau-mdp-1');
      await tester.tap(find.byKey(const Key('mdp-reinitialiser')));
      await tester.pumpAndSettle();

      expect(find.text('Code invalide ou expiré. Demandez un nouveau code.'), findsOneWidget);
      expect(find.byKey(const Key('mdp-reinitialiser')), findsOneWidget);
    });

    testWidgets('renvoyer un code redemande au serveur ; changer d\'identifiant revient à la première étape', (tester) async {
      final auth = await ouvrir(tester);
      await demanderCode(tester);
      await tester.ensureVisible(find.byKey(const Key('mdp-renvoyer')));
      await tester.tap(find.byKey(const Key('mdp-renvoyer')));
      await tester.pumpAndSettle();
      expect(auth.appelsMotDePasse, ['demande mama@example.com', 'demande mama@example.com']);

      await tester.tap(find.text("Changer d'identifiant"));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mdp-envoyer-code')), findsOneWidget);
    });

    testWidgets('retour à la connexion', (tester) async {
      await ouvrir(tester);
      await tester.ensureVisible(find.byKey(const Key('mdp-retour')));
      await tester.tap(find.byKey(const Key('mdp-retour')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-connexion')), findsOneWidget);
    });

    testWidgets('toute la page est disponible en anglais', (tester) async {
      await ouvrir(tester, langue: const Locale('en'));
      expect(find.text('Forgot password'), findsOneWidget);
      expect(find.text('Send the code'), findsOneWidget);
      expect(find.text('Back to sign in'), findsOneWidget);
      await demanderCode(tester);
      expect(find.text('6-digit code'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);
      expect(find.text('Send a new code'), findsOneWidget);
    });
  });
}
