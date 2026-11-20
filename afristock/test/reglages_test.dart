import 'package:afristock/features/stock/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

Finder get _barre => find.byType(NavigationBar);

Future<void> _versReglages(WidgetTester tester) async {
  await tester.tap(find.descendant(of: _barre, matching: find.text('Plus')));
  await tester.pumpAndSettle();
}

Future<void> _saisir(WidgetTester tester, String cle, String texte) =>
    tester.enterText(find.byKey(Key(cle)), texte);

Future<void> _toucher(WidgetTester tester, String cle) async {
  await tester.ensureVisible(find.byKey(Key(cle)));
  await tester.tap(find.byKey(Key(cle)));
  await tester.pumpAndSettle();
}

void main() {
  group('Onglet Réglages et droits', () {
    testWidgets('le propriétaire accède à toutes les entrées', (tester) async {
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository());
      await _versReglages(tester);

      expect(find.byKey(const Key('reglage-equipe')), findsOneWidget);
      expect(find.byKey(const Key('reglage-parametres')), findsOneWidget);
      expect(find.byKey(const Key('reglage-categories')), findsOneWidget);
    });

    testWidgets('le magasinier ne voit que les catégories', (tester) async {
      await lancerApp(tester, session: sessionRole('magasinier'), stock: FakeStockRepository());
      await _versReglages(tester);

      expect(find.byKey(const Key('reglage-categories')), findsOneWidget);
      expect(find.byKey(const Key('reglage-equipe')), findsNothing);
      expect(find.byKey(const Key('reglage-parametres')), findsNothing);
    });

    testWidgets('vendeur et comptable ont l\'onglet Plus, sans entrées de gestion', (tester) async {
      for (final role in ['vendeur', 'comptable']) {
        await lancerApp(tester, session: sessionRole(role), stock: FakeStockRepository());
        await _versReglages(tester);
        expect(find.byKey(const Key('reglage-equipe')), findsNothing, reason: role);
        expect(find.byKey(const Key('reglage-parametres')), findsNothing, reason: role);
        expect(find.byKey(const Key('reglage-categories')), findsNothing, reason: role);
        expect(find.byKey(const Key('reglage-abonnement')), findsOneWidget, reason: role);
        await tester.pumpWidget(const SizedBox()); // repart de zéro pour le rôle suivant
      }
    });
  });

  group('Équipe', () {
    Future<FakeEquipeRepository> ouvrir(WidgetTester tester, {int max = 99}) async {
      final equipe = FakeEquipeRepository(maxUtilisateurs: max);
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: FakeStockRepository(), equipe: equipe);
      await _versReglages(tester);
      await tester.tap(find.byKey(const Key('reglage-equipe')));
      await tester.pumpAndSettle();
      return equipe;
    }

    testWidgets('liste les employés avec rôle et contact', (tester) async {
      await ouvrir(tester);

      expect(find.text('Mama Ngo'), findsOneWidget);
      expect(find.text('Propriétaire · gerant@x.cm'), findsOneWidget);
      expect(find.text('Vendeur / Caissier · awa@x.cm'), findsOneWidget);
    });

    testWidgets('création : champs obligatoires, mot de passe trop court, puis succès', (tester) async {
      final equipe = await ouvrir(tester);
      await _toucher(tester, 'bouton-nouvel-employe');

      await _toucher(tester, 'bouton-enregistrer-employe');
      expect(find.text('Obligatoire'), findsNWidgets(2)); // nom + identifiant
      expect(find.text('Au moins 8 caractères'), findsOneWidget);

      await _saisir(tester, 'champ-nom-employe', 'Paul Magasinier');
      await _saisir(tester, 'champ-identifiant-employe', 'paul@x.cm');
      await _saisir(tester, 'champ-mot-de-passe-employe', 'court');
      await _toucher(tester, 'bouton-enregistrer-employe');
      expect(find.text('Au moins 8 caractères'), findsOneWidget);
      expect(equipe.appels, isEmpty);

      await _saisir(tester, 'champ-mot-de-passe-employe', 'secret1234');
      await tester.tap(find.byKey(const Key('champ-role-employe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Magasinier').last);
      await tester.pumpAndSettle();
      await _toucher(tester, 'bouton-enregistrer-employe');

      expect(equipe.appels, ['creer Paul Magasinier paul@x.cm magasinier']);
      expect(find.text('Paul Magasinier'), findsOneWidget); // de retour sur la liste, avec le nouvel employé
      expect(find.text('Magasinier · paul@x.cm'), findsOneWidget);
    });

    testWidgets('un numéro de téléphone est envoyé comme téléphone, pas comme e-mail', (tester) async {
      final equipe = await ouvrir(tester);
      await _toucher(tester, 'bouton-nouvel-employe');
      await _saisir(tester, 'champ-nom-employe', 'Jean');
      await _saisir(tester, 'champ-identifiant-employe', '677123456');
      await _saisir(tester, 'champ-mot-de-passe-employe', 'secret1234');
      await _toucher(tester, 'bouton-enregistrer-employe');

      expect(equipe.items.last.telephone, '677123456');
      expect(equipe.items.last.email, isNull);
    });

    testWidgets('identifiant déjà utilisé : erreur sous le champ, rien n\'est créé', (tester) async {
      final equipe = await ouvrir(tester);
      await _toucher(tester, 'bouton-nouvel-employe');
      await _saisir(tester, 'champ-nom-employe', 'Doublon');
      await _saisir(tester, 'champ-identifiant-employe', 'awa@x.cm');
      await _saisir(tester, 'champ-mot-de-passe-employe', 'secret1234');
      await _toucher(tester, 'bouton-enregistrer-employe');

      expect(find.text('Cet identifiant est déjà utilisé.'), findsOneWidget);
      expect(equipe.items.length, 2);
    });

    testWidgets('limite du plan : le message du serveur est affiché', (tester) async {
      await ouvrir(tester, max: 2);
      await _toucher(tester, 'bouton-nouvel-employe');
      await _saisir(tester, 'champ-nom-employe', 'Trop');
      await _saisir(tester, 'champ-identifiant-employe', 'trop@x.cm');
      await _saisir(tester, 'champ-mot-de-passe-employe', 'secret1234');
      await _toucher(tester, 'bouton-enregistrer-employe');

      expect(find.textContaining('limité à 2 utilisateur'), findsOneWidget);
    });

    testWidgets('modification : rôle changé et compte désactivé, seuls les changements sont envoyés', (tester) async {
      final equipe = await ouvrir(tester);
      await tester.tap(find.byKey(const Key('employe-2')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('champ-role-employe')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comptable').last);
      await tester.pumpAndSettle();
      await _toucher(tester, 'interrupteur-actif');
      await _toucher(tester, 'bouton-enregistrer-employe');

      expect(equipe.appels, ['modifier 2 nom=null role=comptable actif=false mdp=false']);
      expect(find.text('Désactivé'), findsOneWidget);
      expect(find.text('Comptable · awa@x.cm'), findsOneWidget);
    });

    testWidgets('nouveau mot de passe facultatif, mais vérifié s\'il est saisi', (tester) async {
      final equipe = await ouvrir(tester);
      await tester.tap(find.byKey(const Key('employe-2')));
      await tester.pumpAndSettle();

      await _saisir(tester, 'champ-mot-de-passe-employe', 'abc');
      await _toucher(tester, 'bouton-enregistrer-employe');
      expect(find.text('Au moins 8 caractères'), findsOneWidget);
      expect(equipe.appels, isEmpty);

      await _saisir(tester, 'champ-mot-de-passe-employe', 'nouveauMdp1');
      await _toucher(tester, 'bouton-enregistrer-employe');
      expect(equipe.appels, ['modifier 2 nom=null role=null actif=null mdp=true']);
    });

    testWidgets('le propriétaire n\'a ni rôle modifiable ni interrupteur de désactivation', (tester) async {
      await ouvrir(tester);
      await tester.tap(find.byKey(const Key('employe-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('champ-role-employe')), findsNothing);
      expect(find.byKey(const Key('interrupteur-actif')), findsNothing);
      expect(find.textContaining('non modifiable'), findsOneWidget);
    });
  });

  group('Paramètres de l\'entreprise', () {
    Future<void> ouvrir(WidgetTester tester, {FakeParametresRepository? params, FakeAuthRepository? auth}) async {
      await lancerApp(
        tester,
        session: sessionRole('proprietaire'),
        stock: FakeStockRepository(),
        parametres: params,
        auth: auth,
      );
      await _versReglages(tester);
      await tester.tap(find.byKey(const Key('reglage-parametres')));
      await tester.pumpAndSettle();
    }

    testWidgets('affiche les valeurs actuelles', (tester) async {
      await ouvrir(tester);

      expect(find.widgetWithText(TextFormField, 'Boutique Mama'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '19,25'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'FAC'), findsOneWidget);
    });

    testWidgets('valeurs invalides refusées avant tout envoi', (tester) async {
      final params = FakeParametresRepository();
      await ouvrir(tester, params: params);

      await _saisir(tester, 'champ-tva', '150');
      await _saisir(tester, 'champ-prefixe', 'FA C!');
      await _saisir(tester, 'champ-nom-entreprise', '  ');
      await _toucher(tester, 'bouton-enregistrer-parametres');

      expect(find.text('Un taux entre 0 et 100'), findsOneWidget);
      expect(find.text('Lettres, chiffres, tirets uniquement'), findsOneWidget);
      expect(find.text('Obligatoire'), findsOneWidget);
      expect(params.enregistrements, 0);
    });

    testWidgets('délai de dette : 30 jours par défaut, refus hors de 1 à 365, valeur envoyée à l\'enregistrement', (tester) async {
      final params = FakeParametresRepository();
      await ouvrir(tester, params: params);

      expect(find.widgetWithText(TextFormField, '30'), findsOneWidget);

      for (final invalide in ['0', '366']) {
        await _saisir(tester, 'champ-delai-dette', invalide);
        await _toucher(tester, 'bouton-enregistrer-parametres');
        expect(params.enregistrements, 0, reason: invalide);
      }

      await _saisir(tester, 'champ-delai-dette', '10');
      await _toucher(tester, 'bouton-enregistrer-parametres');
      expect(params.enregistrements, 1);
      expect(params.courant.delaiDetteJours, 10);
    });

    testWidgets('enregistrement : confirmation, TVA décimale et nom mis à jour sur l\'accueil', (tester) async {
      final auth = FakeAuthRepository(sessionRole('proprietaire'));
      final params = FakeParametresRepository(
        onEnregistre: (p) => auth.session = sessionRole('proprietaire', entreprise: p.nom),
      );
      await ouvrir(tester, params: params, auth: auth);

      await _saisir(tester, 'champ-nom-entreprise', 'Chez Mama & Fils');
      await _saisir(tester, 'champ-tva', '18,5');
      await _saisir(tester, 'champ-prefixe', 'MAMA');
      await _toucher(tester, 'bouton-enregistrer-parametres');

      expect(find.byKey(const Key('message-enregistre')), findsOneWidget);
      expect(params.courant.tauxTva, 18.5);
      expect(params.courant.prefixeFacture, 'MAMA');
      expect(params.courant.nom, 'Chez Mama & Fils');

      await tester.tap(find.byTooltip('Retour')); // l'application est en français
      await tester.pumpAndSettle();
      expect(find.text('Chez Mama & Fils'), findsOneWidget); // nom dans la carte de l'entreprise (onglet Plus)
    });
  });

  group('Filtre par catégorie (liste des produits)', () {
    testWidgets('filtre la liste, puis « Toutes les catégories » la rétablit', (tester) async {
      final depot = FakeStockRepository(
        categories: [const Categorie(id: 1, nom: 'Céréales'), const Categorie(id: 2, nom: 'Boissons')],
        produits: [
          unProduit(1, 'Riz', categorie: 'Céréales'),
          unProduit(2, 'Eau'),
        ],
      );
      await lancerApp(tester, session: sessionRole('vendeur'), stock: depot);
      await tester.tap(find.descendant(of: _barre, matching: find.text('Stock')));
      await tester.pumpAndSettle();
      expect(find.text('Riz'), findsOneWidget);
      expect(find.text('Eau'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filtre-categorie')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Céréales').last);
      await tester.pumpAndSettle();
      expect(find.text('Riz'), findsOneWidget);
      expect(find.text('Eau'), findsNothing);

      await tester.tap(find.byKey(const Key('filtre-categorie')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toutes les catégories'));
      await tester.pumpAndSettle();
      expect(find.text('Eau'), findsOneWidget);
    });

    testWidgets('sans catégorie, le filtre n\'est pas proposé', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: FakeStockRepository(produits: [unProduit(1, 'Riz')]));
      await tester.tap(find.descendant(of: _barre, matching: find.text('Stock')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('filtre-categorie')), findsNothing);
    });
  });
}
