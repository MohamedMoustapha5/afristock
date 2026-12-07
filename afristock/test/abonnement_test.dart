import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/format.dart';
import 'package:afristock/features/abonnement/abonnement_models.dart';
import 'package:afristock/features/abonnement/abonnement_page.dart';
import 'package:afristock/features/abonnement/abonnement_repository.dart';
import 'package:afristock/features/auth/session.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Réponse de l'API (GET /abonnement, ou jointe au refus de connexion).
Map<String, dynamic> _json({
  bool configure = true,
  bool saspay = false,
  bool expire = false,
  int prixPro = 15000,
}) => {
  'abonnement': {
    'statut': expire ? 'actif' : 'essai',
    'plan': expire ? 'Pro' : 'Essai gratuit',
    'plan_code': expire ? 'pro' : 'essai',
    'date_fin': '2026-12-01',
    'jours_restants': expire ? -2 : 9,
    'actif': !expire,
  },
  'plans': [
    {
      'code': 'starter',
      'nom': 'Starter',
      'prix_mensuel': 5000,
      'max_utilisateurs': 1,
      'max_produits': 200,
    },
    {
      'code': 'pro',
      'nom': 'Pro',
      'prix_mensuel': prixPro,
      'max_utilisateurs': 5,
      'max_produits': 2000,
    },
    {
      'code': 'business',
      'nom': 'Business',
      'prix_mensuel': 0,
      'max_utilisateurs': null,
      'max_produits': null,
    },
  ],
  'paiement': {
    'entreprise': 'Boutique Mama',
    'reference': 'AFS-00007',
    'momo': configure
        ? {'numero': '677000111', 'titulaire': 'AfriStock SARL'}
        : null,
    'orange': configure ? {'numero': '699000222', 'titulaire': null} : null,
    'whatsapp': configure ? '237 677 00 01 11' : null,
    'instructions': configure ? 'Abonnement prolongé sous 24 h.' : null,
    'saspay_disponible': saspay,
    'saspay_autorise': saspay,
  },
};

class _FakeAbonnement implements AbonnementRepository {
  _FakeAbonnement(this.reponse);

  Map<String, dynamic> reponse;
  int appels = 0;
  String statutPaiement = 'en_attente';
  String? dernierJeton;
  int creationsPaiement = 0;
  Uri checkoutUrl = Uri.https('sandbox-checkout.saspay.me', '/checkout/test');

  @override
  Future<InfosAbonnement> infos({String? jeton}) async {
    appels++;
    return InfosAbonnement.fromJson(reponse);
  }

  @override
  Future<CheckoutAbonnement> creerPaiement(String plan, {String? jeton}) async {
    creationsPaiement++;
    dernierJeton = jeton;
    return CheckoutAbonnement(id: 'paiement-123', url: checkoutUrl);
  }

  @override
  Future<String> verifierPaiement(String id, {String? jeton}) async {
    dernierJeton = jeton;
    return statutPaiement;
  }
}

/// Connexion refusée par l'API (abonnement expiré).
class _AuthRefusee extends FakeAuthRepository {
  _AuthRefusee(super.session, this.refus);

  final ApiException refus;

  @override
  Future<AuthResult> login({
    required String identifiant,
    required String password,
  }) async => throw refus;
}

void main() {
  late List<Uri> liensOuverts;

  Future<_FakeAbonnement> lancer(
    WidgetTester tester, {
    Session? session,
    Map<String, dynamic>? reponse,
    FakeAuthRepository? auth,
    bool connecte = true,
    FakeNotificationsRepository? notifications,
  }) async {
    liensOuverts = [];
    final depot = _FakeAbonnement(reponse ?? _json());
    await lancerApp(
      tester,
      session: session ?? sessionRole('proprietaire'),
      stock: FakeStockRepository(),
      auth: auth,
      connecte: connecte,
      notifications: notifications,
      surcharges: [
        abonnementRepositoryProvider.overrideWithValue(depot),
        ouvrirLienProvider.overrideWithValue((uri) async {
          liensOuverts.add(uri);
          return true;
        }),
      ],
    );
    return depot;
  }

  Future<void> ouvrirDepuisReglages(WidgetTester tester) async {
    await versPlus(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('reglage-abonnement')),
      200,
    );
    await tester.tap(find.byKey(const Key('reglage-abonnement')));
    await tester.pumpAndSettle();
  }

  testWidgets('Réglages → Mon abonnement : état, plans, numéros et référence', (
    tester,
  ) async {
    final depot = await lancer(tester);
    await ouvrirDepuisReglages(tester);

    expect(depot.appels, 1);
    expect(find.text('Mon abonnement'), findsWidgets);
    expect(find.text('Essai gratuit'), findsWidgets);
    expect(
      texteDeCle(tester, const Key('abonnement-echeance')),
      'Valable jusqu\'au 01/12/2026 · Encore 9 jours',
    );

    // Plans : prix par mois, « sur demande » quand il n'est pas encore fixé, limites lisibles.
    expect(
      texteDeCle(tester, const Key('prix-starter')),
      '${formatFcfa(5000)} / mois',
    );
    expect(texteDeCle(tester, const Key('prix-business')), 'Prix sur demande');
    expect(
      find.text('5 utilisateurs · ${formatNombre(2000)} produits'),
      findsOneWidget,
    );
    expect(
      find.text('Utilisateurs illimités · Produits illimités'),
      findsOneWidget,
    );

    // Le premier plan est choisi par défaut ; le montant à envoyer suit le plan touché.
    expect(
      find.textContaining('Envoyez ${formatFcfa(5000)} (plan Starter)'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('plan-pro')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Envoyez ${formatFcfa(15000)} (plan Pro)'),
      findsOneWidget,
    );

    await defiler(tester, 'abonnement-instructions');
    expect(find.text('677000111'), findsOneWidget);
    expect(find.text('Au nom de AfriStock SARL'), findsOneWidget);
    expect(find.text('699000222'), findsOneWidget);
    expect(find.text('AFS-00007'), findsOneWidget);
    expect(find.text('Abonnement prolongé sous 24 h.'), findsOneWidget);
  });

  testWidgets(
    '« Envoyer la preuve par WhatsApp » ouvre wa.me avec la référence et le plan choisi',
    (tester) async {
      await lancer(tester);
      await ouvrirDepuisReglages(tester);
      await tester.tap(find.byKey(const Key('plan-pro')));
      await tester.pumpAndSettle();

      await defiler(tester, 'bouton-whatsapp');
      await tester.tap(find.byKey(const Key('bouton-whatsapp')));
      await tester.pumpAndSettle();

      expect(liensOuverts, hasLength(1));
      final lien = liensOuverts.single;
      expect(lien.host, 'wa.me');
      expect(
        lien.path,
        '/237677000111',
      ); // espaces retirés : wa.me n'accepte que les chiffres
      expect(lien.queryParameters['text'], contains('Référence : AFS-00007'));
      expect(lien.queryParameters['text'], contains('Plan : Pro'));
      expect(
        lien.queryParameters['text'],
        contains('Entreprise : Boutique Mama'),
      );
    },
  );

  testWidgets(
    'les contacts d’assistance ouvrent WhatsApp et un e-mail prérempli',
    (tester) async {
      await lancer(tester, reponse: _json(configure: false, saspay: true));
      await ouvrirDepuisReglages(tester);

      await defiler(tester, 'bouton-support-whatsapp');
      await tester.tap(find.byKey(const Key('bouton-support-whatsapp')));
      await tester.pumpAndSettle();

      expect(liensOuverts, hasLength(1));
      expect(liensOuverts[0].host, 'wa.me');
      expect(liensOuverts[0].path, '/237657626049');
      expect(liensOuverts[0].queryParameters['text'], contains('AfriStock'));

      await defiler(tester, 'bouton-support-email');
      await tester.tap(find.byKey(const Key('bouton-support-email')));
      await tester.pumpAndSettle();

      expect(liensOuverts, hasLength(2));
      expect(liensOuverts[1].scheme, 'mailto');
      expect(liensOuverts[1].path, 'moustondegeneve1111@gmail.com');
      expect(liensOuverts[1].queryParameters['subject'], contains('AfriStock'));
    },
  );

  testWidgets(
    'SasPay ouvre son checkout puis vérifie le paiement côté serveur',
    (tester) async {
      final depot = await lancer(tester, reponse: _json(saspay: true));
      await ouvrirDepuisReglages(tester);

      await defiler(tester, 'bouton-payer-saspay');
      await tester.tap(find.byKey(const Key('bouton-payer-saspay')));
      await tester.pumpAndSettle();

      expect(depot.creationsPaiement, 1);
      expect(liensOuverts.single.host, 'sandbox-checkout.saspay.me');
      await tester.tap(find.byKey(const Key('bouton-verifier-paiement')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-verifier-paiement')), findsOneWidget);

      depot.statutPaiement = 'paye';
      await tester.tap(find.byKey(const Key('bouton-verifier-paiement')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paiement-saspay-confirme')), findsOneWidget);
    },
  );

  testWidgets('SasPay accepte le domaine de checkout Live', (tester) async {
    final depot = await lancer(tester, reponse: _json(saspay: true));
    depot.checkoutUrl = Uri.https('checkout.saspay.me', '/checkout/live-test');
    await ouvrirDepuisReglages(tester);

    await defiler(tester, 'bouton-payer-saspay');
    await tester.tap(find.byKey(const Key('bouton-payer-saspay')));
    await tester.pumpAndSettle();

    expect(depot.creationsPaiement, 1);
    expect(liensOuverts.single.host, 'checkout.saspay.me');
  });

  testWidgets(
    'le jeton de renouvellement limité permet de payer sans ouvrir de session',
    (tester) async {
      final infos = _json(expire: true, saspay: true);
      final depot = await lancer(
        tester,
        connecte: false,
        auth: _AuthRefusee(
          sessionRole('proprietaire'),
          ApiException(
            "L'abonnement a expiré.",
            status: 403,
            code: 'compte_inactif',
            donnees: {
              'code': 'compte_inactif',
              'motif': 'abonnement_expire',
              'abonnement': infos,
              'jeton_renouvellement': 'jeton-temporaire',
            },
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('identifiant')),
        'mama@example.com',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secret1234');
      await tester.tap(find.byKey(const Key('bouton-connexion')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bouton-renouveler')));
      await tester.pumpAndSettle();
      await defiler(tester, 'bouton-payer-saspay');
      await tester.tap(find.byKey(const Key('bouton-payer-saspay')));
      await tester.pumpAndSettle();

      expect(depot.dernierJeton, 'jeton-temporaire');
    },
  );

  testWidgets(
    'copier la référence la met dans le presse-papiers et le confirme',
    (tester) async {
      String? copie;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (appel) async {
          if (appel.method == 'Clipboard.setData')
            copie = (appel.arguments as Map)['text'] as String?;
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await lancer(tester);
      await ouvrirDepuisReglages(tester);
      await defiler(tester, 'copier-reference');

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('copier-reference')),
          matching: find.text('Copier'),
        ),
      );
      await tester.pumpAndSettle();

      expect(copie, 'AFS-00007');
      expect(find.text('AFS-00007 copié'), findsOneWidget);
    },
  );

  testWidgets(
    'aucun numéro renseigné : l\'écran le dit au lieu d\'afficher des étapes vides',
    (tester) async {
      await lancer(tester, reponse: _json(configure: false));
      await ouvrirDepuisReglages(tester);
      await defiler(tester, 'abonnement-sans-moyen');

      expect(
        find.textContaining('Contactez l\'équipe AfriStock'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('copier-momo')), findsNothing);
      expect(find.byKey(const Key('bouton-whatsapp')), findsNothing);
    },
  );

  testWidgets(
    'abonnement expiré : la connexion propose de renouveler, l\'écran de paiement s\'ouvre sans session',
    (tester) async {
      final refus = ApiException(
        "L'abonnement de l'entreprise a expiré. Veuillez le renouveler.",
        status: 403,
        code: 'compte_inactif',
        donnees: {
          'code': 'compte_inactif',
          'motif': 'abonnement_expire',
          'abonnement': _json(expire: true),
        },
      );
      final depot = await lancer(
        tester,
        connecte: false,
        auth: _AuthRefusee(sessionRole('proprietaire'), refus),
      );

      await tester.enterText(
        find.byKey(const Key('identifiant')),
        'mama@example.com',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secret1234');
      await tester.tap(find.byKey(const Key('bouton-connexion')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "L'abonnement de l'entreprise a expiré. Veuillez le renouveler.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('bouton-renouveler')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('abonnement-expire')), findsOneWidget);
      expect(
        texteDeCle(tester, const Key('abonnement-echeance')),
        'Terminé le 01/12/2026',
      );
      expect(find.text('Expiré'), findsOneWidget);
      expect(
        depot.appels,
        0,
      ); // pas de session : tout vient de la réponse de refus
      // Plan en cours (Pro) choisi d'office : on renouvelle le même.
      expect(find.textContaining('(plan Pro)'), findsOneWidget);

      await defiler(tester, 'abonnement-retour-connexion');
      await tester.tap(find.byKey(const Key('abonnement-retour-connexion')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-connexion')), findsOneWidget);
    },
  );

  testWidgets(
    'compte suspendu : pas de bouton Renouveler (payer ne suffit pas)',
    (tester) async {
      final refus = ApiException(
        'Le compte de l\'entreprise est suspendu. Contactez AfriStock.',
        status: 403,
        code: 'compte_inactif',
        donnees: {'code': 'compte_inactif'},
      );
      await lancer(
        tester,
        connecte: false,
        auth: _AuthRefusee(sessionRole('proprietaire'), refus),
      );

      await tester.enterText(
        find.byKey(const Key('identifiant')),
        'mama@example.com',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secret1234');
      await tester.tap(find.byKey(const Key('bouton-connexion')));
      await tester.pumpAndSettle();

      expect(find.textContaining('suspendu'), findsOneWidget);
      expect(find.byKey(const Key('bouton-renouveler')), findsNothing);
    },
  );

  group('bandeau de l\'accueil', () {
    Session finDans(String role, int jours) {
      final base = sessionRole(role);
      final aujourdhui = DateTime.now();
      return Session(
        userNom: base.userNom,
        roleCode: base.roleCode,
        roleNom: base.roleNom,
        permissions: base.permissions,
        entrepriseNom: base.entrepriseNom,
        abonnementStatut: 'actif',
        abonnementPlan: 'Pro',
        abonnementFin: DateTime(
          aujourdhui.year,
          aujourdhui.month,
          aujourdhui.day + jours,
        ),
      );
    }

    testWidgets(
      'le gérant est prévenu les 7 derniers jours et ouvre l\'écran Abonnement',
      (tester) async {
        await lancer(tester, session: finDans('proprietaire', 3));

        expect(
          find.text('Votre abonnement se termine dans 3 jours.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('bandeau-abonnement')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('abonnement-etat')), findsOneWidget);
      },
    );

    testWidgets('dernier jour', (tester) async {
      await lancer(tester, session: finDans('proprietaire', 0));
      expect(
        find.text('Votre abonnement se termine aujourd\'hui.'),
        findsOneWidget,
      );
    });

    testWidgets('rien à plus de 7 jours', (tester) async {
      await lancer(tester, session: finDans('proprietaire', 8));
      expect(find.byKey(const Key('bandeau-abonnement')), findsNothing);
    });

    testWidgets('le vendeur ne paie pas : pas de bandeau', (tester) async {
      await lancer(tester, session: finDans('vendeur', 2));
      expect(find.byKey(const Key('bandeau-abonnement')), findsNothing);
    });
  });

  testWidgets(
    'notification de fin d\'abonnement : texte clair et ouvre l\'écran Abonnement',
    (tester) async {
      final notifications = FakeNotificationsRepository(
        items: [
          NotificationItem(
            id: 1,
            type: TypeNotification.abonnementFin,
            donnees: const {
              'plan': 'Pro',
              'statut': 'actif',
              'date_fin': '2026-12-01',
              'jours': 3,
            },
            lue: false,
            date: DateTime.now(),
          ),
        ],
      );
      await lancer(tester, notifications: notifications);
      await tester.tap(find.byKey(const Key('cloche-notifications')));
      await tester.pumpAndSettle();

      expect(find.text('Fin d\'abonnement'), findsOneWidget);
      expect(
        find.text(
          'Votre abonnement Pro se termine dans 3 jours, le 01/12/2026.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('notification-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('abonnement-etat')), findsOneWidget);
    },
  );

  testWidgets('en anglais', (tester) async {
    liensOuverts = [];
    await lancerApp(
      tester,
      session: sessionRole('proprietaire'),
      stock: FakeStockRepository(),
      langue: const Locale('en'),
      surcharges: [
        abonnementRepositoryProvider.overrideWithValue(
          _FakeAbonnement(_json()),
        ),
      ],
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('More'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('reglage-abonnement')),
      200,
    );
    await tester.tap(find.byKey(const Key('reglage-abonnement')));
    await tester.pumpAndSettle();

    expect(find.text('My subscription'), findsWidgets);
    expect(texteDeCle(tester, const Key('prix-business')), 'Price on request');
    expect(find.text('5 users · 2,000 products'), findsOneWidget);
  });
}

/// Fait défiler la liste de l'écran Abonnement (les onglets restés derrière ont aussi leurs listes).
Future<void> defiler(WidgetTester tester, String cle) =>
    tester.scrollUntilVisible(
      find.byKey(Key(cle)),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AbonnementPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
