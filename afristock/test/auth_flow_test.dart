import 'package:afristock/app.dart';
import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/auth/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _session = Session(
  userNom: 'Mama Ngo',
  roleCode: 'proprietaire',
  roleNom: 'Propriétaire',
  permissions: ['*'],
  entrepriseNom: 'Boutique Mama',
  abonnementStatut: 'essai',
  abonnementPlan: 'Essai gratuit',
);

class FakeAuthRepository implements AuthRepository {
  ApiException? erreurLogin;
  ApiException? erreurRegister;
  ApiException? erreurMe;
  int appelsLogout = 0;
  Map<String, String>? dernierRegister;

  @override
  Future<AuthResult> login({required String identifiant, required String password}) async {
    if (erreurLogin != null) throw erreurLogin!;
    return const AuthResult('jeton-123', _session);
  }

  @override
  Future<AuthResult> register({
    required String entrepriseNom,
    required String nom,
    required String identifiant,
    required String password,
    String? typeActivite,
  }) async {
    dernierRegister = {'entreprise': entrepriseNom, 'nom': nom, 'identifiant': identifiant, 'type': typeActivite ?? ''};
    if (erreurRegister != null) throw erreurRegister!;
    return const AuthResult('jeton-456', _session);
  }

  @override
  Future<Session> me() async {
    if (erreurMe != null) throw erreurMe!;
    return _session;
  }

  @override
  Future<void> logout() async => appelsLogout++;

  @override
  Future<String> demanderCode(String identifiant) async => 'ok';

  @override
  Future<void> reinitialiserMotDePasse({required String identifiant, required String code, required String password}) async {}
}

Future<void> _lancer(
  WidgetTester tester,
  FakeAuthRepository repo,
  MemoryTokenStorage storage,
) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      tokenStorageProvider.overrideWithValue(storage),
    ],
    child: const AfriStockApp(),
  ));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuthRepository repo;
  late MemoryTokenStorage storage;

  setUp(() {
    repo = FakeAuthRepository();
    storage = MemoryTokenStorage();
  });

  testWidgets('sans jeton, on arrive sur la connexion', (tester) async {
    await _lancer(tester, repo, storage);
    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('champs vides : messages de validation, aucun appel API', (tester) async {
    await _lancer(tester, repo, storage);
    await tester.tap(find.byKey(const Key('bouton-connexion')));
    await tester.pumpAndSettle();

    expect(find.text('Saisissez votre e-mail ou téléphone'), findsOneWidget);
    expect(find.text('Saisissez votre mot de passe'), findsOneWidget);
    expect(await storage.read(), isNull);
  });

  testWidgets('connexion réussie : accueil affiché et jeton stocké', (tester) async {
    await _lancer(tester, repo, storage);
    await tester.enterText(find.byKey(const Key('identifiant')), '677000111');
    await tester.enterText(find.byKey(const Key('password')), 'secret1234');
    await tester.tap(find.byKey(const Key('bouton-connexion')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bonjour Mama'), findsOneWidget);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(await storage.read(), 'jeton-123');
  });

  testWidgets('identifiants faux : message de l\'API, on reste sur la connexion', (tester) async {
    repo.erreurLogin = ApiException('Identifiants invalides.', status: 401, code: 'identifiants_invalides');
    await _lancer(tester, repo, storage);
    await tester.enterText(find.byKey(const Key('identifiant')), 'a@b.cm');
    await tester.enterText(find.byKey(const Key('password')), 'faux');
    await tester.tap(find.byKey(const Key('bouton-connexion')));
    await tester.pumpAndSettle();

    expect(find.text('Identifiants invalides.'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
    expect(await storage.read(), isNull);
  });

  testWidgets('inscription : mot de passe trop court refusé côté appareil', (tester) async {
    await _lancer(tester, repo, storage);
    await tester.ensureVisible(find.byKey(const Key('lien-inscription')));
    await tester.tap(find.byKey(const Key('lien-inscription')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entreprise')), 'Boutique');
    await tester.enterText(find.byKey(const Key('nom')), 'Paul');
    await tester.enterText(find.byKey(const Key('identifiant')), 'p@x.cm');
    await tester.enterText(find.byKey(const Key('password')), 'court');
    await tester.ensureVisible(find.byKey(const Key('bouton-inscription')));
    await tester.tap(find.byKey(const Key('bouton-inscription')));
    await tester.pumpAndSettle();

    expect(find.text('Au moins 8 caractères'), findsOneWidget);
    expect(repo.dernierRegister, isNull);
  });

  testWidgets('inscription : erreur de doublon de l\'API affichée sous le champ', (tester) async {
    repo.erreurRegister = ApiException(
      'Validation',
      status: 422,
      fieldErrors: {'telephone': 'Ce numéro est déjà utilisé.'},
    );
    await _lancer(tester, repo, storage);
    await tester.ensureVisible(find.byKey(const Key('lien-inscription')));
    await tester.tap(find.byKey(const Key('lien-inscription')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entreprise')), 'Boutique');
    await tester.enterText(find.byKey(const Key('nom')), 'Paul');
    await tester.enterText(find.byKey(const Key('identifiant')), '677000111');
    await tester.enterText(find.byKey(const Key('password')), 'secret1234');
    await tester.ensureVisible(find.byKey(const Key('case-conditions')));
    await tester.tap(find.byKey(const Key('case-conditions')));
    await tester.ensureVisible(find.byKey(const Key('bouton-inscription')));
    await tester.tap(find.byKey(const Key('bouton-inscription')));
    await tester.pumpAndSettle();

    expect(find.text('Ce numéro est déjà utilisé.'), findsOneWidget);
    expect(find.textContaining('Bonjour'), findsNothing);
  });

  testWidgets('inscription réussie : arrive sur l\'accueil', (tester) async {
    await _lancer(tester, repo, storage);
    await tester.ensureVisible(find.byKey(const Key('lien-inscription')));
    await tester.tap(find.byKey(const Key('lien-inscription')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entreprise')), '  Boutique Mama ');
    await tester.enterText(find.byKey(const Key('nom')), 'Mama Ngo');
    await tester.enterText(find.byKey(const Key('identifiant')), 'mama@x.cm');
    await tester.enterText(find.byKey(const Key('password')), 'secret1234');
    await tester.ensureVisible(find.byKey(const Key('case-conditions')));
    await tester.tap(find.byKey(const Key('case-conditions')));
    await tester.ensureVisible(find.byKey(const Key('bouton-inscription')));
    await tester.tap(find.byKey(const Key('bouton-inscription')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bonjour Mama'), findsOneWidget);
    expect(repo.dernierRegister!['entreprise'], 'Boutique Mama'); // espaces retirés
    expect(await storage.read(), 'jeton-456');
  });

  testWidgets('jeton valide au démarrage : session restaurée sans reconnexion', (tester) async {
    storage = MemoryTokenStorage('jeton-existant');
    await _lancer(tester, repo, storage);
    expect(find.textContaining('Bonjour Mama'), findsOneWidget);
  });

  testWidgets('jeton expiré au démarrage : retour à la connexion, jeton effacé', (tester) async {
    storage = MemoryTokenStorage('jeton-perime');
    repo.erreurMe = ApiException('Non authentifié.', status: 401);
    await _lancer(tester, repo, storage);

    expect(find.text('Connexion'), findsOneWidget);
    expect(await storage.read(), isNull);
  });

  testWidgets('abonnement expiré au démarrage : retour à la connexion', (tester) async {
    storage = MemoryTokenStorage('jeton');
    repo.erreurMe = ApiException('Abonnement expiré.', status: 403, code: 'compte_inactif');
    await _lancer(tester, repo, storage);

    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('serveur injoignable au démarrage : écran Réessayer, jeton conservé', (tester) async {
    storage = MemoryTokenStorage('jeton');
    repo.erreurMe = ApiException('Impossible de joindre le serveur.');
    await _lancer(tester, repo, storage);

    expect(find.text('Impossible de joindre le serveur.'), findsOneWidget);
    expect(await storage.read(), 'jeton'); // on ne déconnecte pas pour une simple coupure

    repo.erreurMe = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bonjour Mama'), findsOneWidget);
  });

  testWidgets('déconnexion : jeton effacé, retour à la connexion', (tester) async {
    storage = MemoryTokenStorage('jeton');
    await _lancer(tester, repo, storage);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Plus')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('bouton-deconnexion')), 200);
    await tester.tap(find.byKey(const Key('bouton-deconnexion')));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(repo.appelsLogout, 1);
    expect(await storage.read(), isNull);
  });

  test('Session : permissions et jours restants', () {
    const vendeur = Session(
      userNom: 'V', roleCode: 'vendeur', roleNom: 'Vendeur',
      permissions: ['ventes.creer'], entrepriseNom: 'E',
    );
    expect(vendeur.peut('ventes.creer'), isTrue);
    expect(vendeur.peut('parametres.gerer'), isFalse);
    expect(_session.peut('parametres.gerer'), isTrue); // joker *

    final s = Session(
      userNom: 'V', roleCode: 'vendeur', roleNom: 'Vendeur', permissions: const [],
      entrepriseNom: 'E', abonnementFin: DateTime(2026, 11, 19),
    );
    expect(s.joursRestants(DateTime(2026, 11, 5, 14, 30)), 14);
  });

  test('Session.fromJson lit la réponse de l\'API', () {
    final s = Session.fromJson({
      'user': {'nom': 'Test', 'role': {'code': 'proprietaire', 'nom': 'Propriétaire', 'permissions': ['*']}},
      'entreprise': {'nom': 'Boutique'},
      'abonnement': {'statut': 'essai', 'plan': 'Essai gratuit', 'date_fin': '2026-11-19'},
    });
    expect(s.entrepriseNom, 'Boutique');
    expect(s.abonnementFin, DateTime(2026, 11, 19));
  });
}
