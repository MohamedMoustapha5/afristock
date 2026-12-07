// Génère des captures d'écran de l'application (PNG) pour contrôler le design.
// Hors de test/ : ne fait pas partie de `flutter test`. Lancer :
//   flutter test tool/capture/capture_test.dart --update-goldens --dart-define=CAPTURE_DIR=C:/chemin/sortie
// Les polices (Poppins de l'application, icônes Material du SDK) sont chargées pour un rendu fidèle.
import 'dart:io';

import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/abonnement/abonnement_models.dart';
import 'package:afristock/features/abonnement/abonnement_repository.dart';
import 'package:afristock/features/auth/session.dart';
import 'package:go_router/go_router.dart';
import 'package:afristock/core/stockage_local.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/hors_ligne/hors_ligne_models.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';

import '../../test/helpers/fakes.dart';

const _sortie = String.fromEnvironment('CAPTURE_DIR');

Future<void> _charger(String famille, List<String> chemins) async {
  final loader = FontLoader(famille);
  for (final c in chemins) {
    final octets = File(c).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(octets.buffer)));
  }
  await loader.load();
}

Uri _fichier(String nom) => Uri.file('$_sortie/$nom.png');

FakeStockRepository _depot() => FakeStockRepository(
      categories: [
        const Categorie(id: 1, nom: 'Céréales', produitsCount: 3),
        const Categorie(id: 2, nom: 'Boissons', produitsCount: 2),
        const Categorie(id: 3, nom: 'Épicerie', produitsCount: 3),
      ],
      produits: [
        unProduit(1, 'Riz 25kg', stock: 24, seuil: 5, unite: 'sac', prixVente: 13500, reference: 'RIZ-25', categorie: 'Céréales'),
        unProduit(2, 'Farine de blé 50kg', stock: 4, seuil: 5, unite: 'sac', prixVente: 22000, reference: 'FAR-50', categorie: 'Céréales'),
        unProduit(3, 'Eau minérale 1,5L', stock: 120, seuil: 24, unite: 'bouteille', prixVente: 400, reference: 'EAU-15', categorie: 'Boissons'),
        unProduit(4, "Jus d'ananas 1L", stock: 0, seuil: 12, unite: 'bouteille', prixVente: 600, reference: 'JUS-AN', categorie: 'Boissons'),
        unProduit(5, 'Huile végétale 5L', stock: 3, seuil: 5, unite: 'bidon', prixVente: 6500, reference: 'HUI-5', categorie: 'Épicerie'),
        unProduit(6, 'Sucre', stock: 23.5, seuil: 10, unite: 'kg', prixVente: 800, reference: 'SUC', categorie: 'Épicerie'),
      ],
    );

Future<FakeStockRepository> _depotAvecHistorique() async {
  final d = _depot();
  await d.entree(produitId: 2, quantite: 20, prixAchat: 18000, motif: 'Stock initial');
  await d.ajuster(produitId: 2, type: 'casse', motif: 'Sac déchiré au transport', quantite: 1);
  await d.ajuster(produitId: 2, type: 'ajustement', motif: 'Inventaire du samedi', stockConstate: 4);
  return d;
}

class _AbonnementCapture implements AbonnementRepository {
  _AbonnementCapture(this.reponse);

  final InfosAbonnement reponse;

  @override
  Future<InfosAbonnement> infos({String? jeton}) async => reponse;

  @override
  Future<CheckoutAbonnement> creerPaiement(String plan, {String? jeton}) async =>
      CheckoutAbonnement(id: 'capture', url: Uri.https('sandbox-checkout.saspay.me', '/checkout/capture'));

  @override
  Future<String> verifierPaiement(String id, {String? jeton}) async => 'en_attente';
}

Future<void> _onglet(WidgetTester t, String nom) async {
  await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(nom)));
  await t.pumpAndSettle();
}

Future<void> _photo(WidgetTester t, String nom) async {
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(_fichier(nom)));
}

Future<void> _taille(WidgetTester t, double l, double h, {double dpr = 2}) async {
  t.view.physicalSize = Size(l * dpr, h * dpr);
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
}

void main() {
  tableauDeBordCaptures();
  languesCaptures();
  notificationsCaptures();
  horsLigneCaptures();
  setUpAll(() async {
    expect(_sortie, isNotEmpty, reason: 'définir --dart-define=CAPTURE_DIR=...');
    Directory(_sortie).createSync(recursive: true);
    final dossier = Directory('assets/fonts').absolute.path;
    await _charger('Poppins', [
      '$dossier/Poppins-Regular.ttf',
      '$dossier/Poppins-Medium.ttf',
      '$dossier/Poppins-SemiBold.ttf',
      '$dossier/Poppins-Bold.ttf',
    ]);
    await _charger('MaterialIcons', ['C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
  });

  testWidgets('01 connexion', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, connecte: false, configurerVue: false);
    await _photo(t, '01-connexion');
  });

  // Écran Abonnement : en cours (Réglages), expiré (depuis la connexion) et bandeau de l'accueil.
  final infosAbonnement = {
    'abonnement': {'statut': 'actif', 'plan': 'Pro', 'plan_code': 'pro', 'date_fin': '2026-12-01', 'jours_restants': 9, 'actif': true},
    'plans': [
      {'code': 'starter', 'nom': 'Starter', 'prix_mensuel': 5000, 'max_utilisateurs': 1, 'max_produits': 200},
      {'code': 'pro', 'nom': 'Pro', 'prix_mensuel': 15000, 'max_utilisateurs': 5, 'max_produits': 2000},
      {'code': 'business', 'nom': 'Business', 'prix_mensuel': 30000, 'max_utilisateurs': null, 'max_produits': null},
    ],
    'paiement': {
      'entreprise': 'Boutique Mama',
      'reference': 'AFS-00007',
      'momo': {'numero': '677 00 01 11', 'titulaire': 'AfriStock SARL'},
      'orange': {'numero': '699 00 02 22', 'titulaire': 'AfriStock SARL'},
      'whatsapp': '237677000111',
      'instructions': 'Abonnement prolongé sous 24 h après réception du paiement.',
    },
  };

  testWidgets('60 abonnement', (t) async {
    await _taille(t, 390, 1500);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, configurerVue: false, surcharges: [
      abonnementRepositoryProvider.overrideWithValue(_AbonnementCapture(InfosAbonnement.fromJson(infosAbonnement))),
    ]);
    await versPlus(t);
    await t.scrollUntilVisible(find.byKey(const Key('reglage-abonnement')), 200);
    await t.tap(find.byKey(const Key('reglage-abonnement')));
    await t.pumpAndSettle();
    await _photo(t, '60-abonnement');
  });

  testWidgets('61 abonnement expire', (t) async {
    await _taille(t, 390, 1600);
    final expire = {
      ...infosAbonnement,
      'abonnement': {'statut': 'actif', 'plan': 'Pro', 'plan_code': 'pro', 'date_fin': '2026-11-18', 'jours_restants': -2, 'actif': false},
    };
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, configurerVue: false, connecte: false);
    final contexte = t.element(find.byKey(const Key('bouton-connexion')));
    GoRouter.of(contexte).push('/abonnement-expire', extra: InfosAbonnement.fromJson(expire));
    await t.pumpAndSettle();
    await _photo(t, '61-abonnement-expire');
  });

  testWidgets('62 accueil fin abonnement', (t) async {
    await _taille(t, 390, 844);
    final base = sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo');
    final now = DateTime.now();
    await lancerApp(t,
        session: Session(
          userNom: base.userNom,
          roleCode: base.roleCode,
          roleNom: base.roleNom,
          permissions: base.permissions,
          entrepriseNom: base.entrepriseNom,
          abonnementStatut: 'essai',
          abonnementPlan: 'Essai gratuit',
          abonnementFin: DateTime(now.year, now.month, now.day + 3),
        ),
        stock: _depot(),
        largeur: 390,
        configurerVue: false);
    await _photo(t, '62-accueil-fin-abonnement');
  });

  testWidgets('02 inscription', (t) async {
    await _taille(t, 390, 1000);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, connecte: false, configurerVue: false);
    await t.tap(find.text('Créer mon entreprise'));
    await t.pumpAndSettle();
    await _photo(t, '02-inscription');
  });

  testWidgets('03 accueil', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo'), stock: _depot(), largeur: 390, configurerVue: false);
    await _photo(t, '03-accueil');
  });

  testWidgets('04 produits', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('magasinier'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Produits');
    await _photo(t, '04-produits');
  });

  testWidgets('05 fiche produit', (t) async {
    await _taille(t, 390, 1100);
    await lancerApp(t, session: sessionRole('magasinier'), stock: await _depotAvecHistorique(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Produits');
    await t.tap(find.byKey(const Key('produit-2')));
    await t.pumpAndSettle();
    await _photo(t, '05-fiche-produit');
  });

  testWidgets('06 reglages', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Réglages');
    await _photo(t, '06-reglages');
  });

  testWidgets('07 equipe', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Réglages');
    await t.tap(find.byKey(const Key('reglage-equipe')));
    await t.pumpAndSettle();
    await _photo(t, '07-equipe');
  });

  testWidgets('08 formulaire produit', (t) async {
    await _taille(t, 390, 1100);
    await lancerApp(t, session: sessionRole('magasinier'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Produits');
    await t.tap(find.byKey(const Key('bouton-nouveau-produit')));
    await t.pumpAndSettle();
    await _photo(t, '08-formulaire-produit');
  });

  testWidgets('10 entree de stock', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('magasinier'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Produits');
    await t.tap(find.byKey(const Key('produit-2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('bouton-entree-stock')));
    await t.pumpAndSettle();
    await _photo(t, '10-entree-de-stock');
  });

  testWidgets('11 parametres', (t) async {
    await _taille(t, 390, 1200);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Réglages');
    await t.tap(find.byKey(const Key('reglage-parametres')));
    await t.pumpAndSettle();
    await _photo(t, '11-parametres');
  });

  testWidgets('12 erreurs de formulaire', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, connecte: false, configurerVue: false);
    await t.tap(find.byKey(const Key('bouton-connexion')));
    await t.pumpAndSettle();
    await _photo(t, '12-erreurs-connexion');
  });

  FakeVentesRepository ventesDemo() => FakeVentesRepository(ventes: [
        uneVente(4, numero: 'FAC-00004', total: 6500, paye: 6500, statut: StatutVente.annulee, motifAnnulation: 'Client a changé d\'avis'),
        uneVente(3, numero: 'FAC-00003', total: 52000, paye: 30000, statut: StatutVente.partielle, client: 'Chantier Bonabéri', lignes: const [
          LigneVente(designation: 'Ciment 50kg', unite: 'sac', quantite: 10, prixUnitaire: 5200, remise: 0, total: 52000),
        ], paiements: const [PaiementVente(mode: ModePaiement.mtnMomo, montant: 30000, reference: 'MP-775201')]),
        uneVente(2, numero: 'FAC-00002', total: 2200, paye: 2200, lignes: const [
          LigneVente(designation: 'Sucre', unite: 'kg', quantite: 2, prixUnitaire: 800, remise: 0, total: 1600),
          LigneVente(designation: 'Sel fin 1kg', unite: 'paquet', quantite: 3, prixUnitaire: 200, remise: 0, total: 600),
        ], paiements: const [PaiementVente(mode: ModePaiement.orangeMoney, montant: 2200, reference: 'OM-482913')]),
        uneVente(1, numero: 'FAC-00001', total: 29400, paye: 29400),
      ]);

  testWidgets('13 caisse', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), largeur: 390, configurerVue: false);
    await t.tap(find.byKey(const Key('accueil-vendre')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('caisse-produit-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('plus-1')));
    await t.tap(find.byKey(const Key('caisse-produit-3')));
    await t.pumpAndSettle();
    await _photo(t, '13-caisse');
  });

  testWidgets('14 encaissement', (t) async {
    await _taille(t, 390, 1000);
    await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), largeur: 390, configurerVue: false);
    await t.tap(find.byKey(const Key('accueil-vendre')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('caisse-produit-1')));
    await t.tap(find.byKey(const Key('caisse-produit-3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('bouton-voir-panier')));
    await t.pumpAndSettle();
    await _photo(t, '14-encaissement');
  });

  testWidgets('15 paiement', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), largeur: 390, configurerVue: false);
    await t.tap(find.byKey(const Key('accueil-vendre')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('caisse-produit-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('bouton-voir-panier')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('payer-especes')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('champ-montant-recu')), '15000');
    await t.pumpAndSettle();
    await _photo(t, '15-paiement');
  });

  testWidgets('16 ventes', (t) async {
    await _taille(t, 390, 844);
    await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), ventes: ventesDemo(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Ventes');
    await _photo(t, '16-ventes');
  });

  testWidgets('17 recu', (t) async {
    await _taille(t, 390, 1000);
    await lancerApp(t, session: sessionRole('vendeur'), stock: _depot(), ventes: ventesDemo(), largeur: 390, configurerVue: false);
    await _onglet(t, 'Ventes');
    await t.tap(find.byKey(const Key('vente-3')));
    await t.pumpAndSettle();
    await _photo(t, '17-recu');
  });

  testWidgets('09 grand ecran', (t) async {
    await _taille(t, 1200, 760, dpr: 1);
    await lancerApp(t, session: sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo'), stock: _depot(), largeur: 1200, configurerVue: false);
    await _onglet2(t);
    await _photo(t, '09-grand-ecran-produits');
  });
}

/// Sur grand écran, la navigation est un rail latéral.
Future<void> _onglet2(WidgetTester t) async {
  await t.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Produits')));
  await t.pumpAndSettle();
}

void tableauDeBordCaptures() {
  testWidgets('20 accueil avec tableau de bord', (t) async {
    await _taille(t, 390, 1500);
    await lancerApp(t, session: sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo'), stock: _depot(), largeur: 390, configurerVue: false);
    await _photo(t, '20-accueil-tableau-de-bord');
  });
}

void languesCaptures() {
  testWidgets('30 connexion anglais', (t) async {
    await _taille(t, 390, 900);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, connecte: false, configurerVue: false, langue: const Locale('en'));
    await _photo(t, '30-connexion-en');
  });

  testWidgets('31 mot de passe oublie', (t) async {
    await _taille(t, 390, 900);
    await lancerApp(t, session: sessionRole('proprietaire'), stock: _depot(), largeur: 390, connecte: false, configurerVue: false);
    await t.tap(find.byKey(const Key('lien-mot-de-passe-oublie')));
    await t.pumpAndSettle();
    await _photo(t, '31-mdp-oublie');
    await t.enterText(find.byKey(const Key('mdp-identifiant')), 'mama@example.com');
    await t.tap(find.byKey(const Key('mdp-envoyer-code')));
    await t.pumpAndSettle();
    await _photo(t, '32-mdp-code');
  });

  testWidgets('33 accueil anglais', (t) async {
    await _taille(t, 390, 1500);
    await lancerApp(t, session: sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo'), stock: _depot(), largeur: 390, configurerVue: false, langue: const Locale('en'));
    await _photo(t, '33-accueil-en');
  });
}

void notificationsCaptures() {
  testWidgets('40 notifications', (t) async {
    await _taille(t, 390, 700);
    final maintenant = DateTime.now();
    final depot = FakeNotificationsRepository(items: [
      NotificationItem(id: 3, type: TypeNotification.detteEchue, lue: false, date: maintenant.subtract(const Duration(days: 2)),
          donnees: {'client_id': 7, 'client': 'Chantier Bonabéri', 'numero': 'FAC-00003', 'montant': 22000, 'jours': 40}),
      NotificationItem(id: 2, type: TypeNotification.rupture, lue: false, date: maintenant.subtract(const Duration(minutes: 5)),
          donnees: {'produit_id': 4, 'produit': "Jus d'ananas 1L", 'stock': 0, 'unite': 'bouteille'}),
      NotificationItem(id: 1, type: TypeNotification.stockBas, lue: true, date: maintenant.subtract(const Duration(hours: 3)),
          donnees: {'produit_id': 2, 'produit': 'Farine de blé 50kg', 'stock': 4, 'unite': 'sac'}),
    ]);
    await lancerApp(t, session: sessionRole('proprietaire', entreprise: 'Boutique Démo Mama Ngo'), stock: _depot(), largeur: 390, configurerVue: false, notifications: depot);
    await _photo(t, '40-accueil-cloche');
    await t.tap(find.byKey(const Key('cloche-notifications')));
    await t.pumpAndSettle();
    await _photo(t, '41-notifications');
  });
}

void horsLigneCaptures() {
  testWidgets('50 hors ligne', (t) async {
    await _taille(t, 390, 900);
    final riz = unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500);
    OperationEnAttente op(String id, {EtatOperation etat = EtatOperation.enAttente, String? erreur, int q = 2}) => OperationEnAttente(
          id: id, proprietaire: '0:0', creeLe: DateTime.now().subtract(const Duration(minutes: 12)), etat: etat, erreur: erreur,
          vente: VenteHorsLigne(
            lignes: [LigneHorsLigne.depuis(LignePanier(produit: riz, quantite: q.toDouble()))],
            paiements: [PaiementSaisi(ModePaiement.especes, 13500)],
            total: 13500 * q, clientNom: 'Chantier Bonabéri', clientId: 7,
          ),
        );
    final stockage = StockageLocalMemoire()
      ..donnees['file_attente'] = jsonEncode([
        op('a').toJson(),
        op('b', etat: EtatOperation.conflit, erreur: 'Stock insuffisant pour « Riz 25kg » : il en reste 1 sac.', q: 3).toJson(),
      ]);
    final stockApi = StockApiFactice(_depot());
    await lancerApp(t, session: sessionRole('vendeur', entreprise: 'Boutique Démo Mama Ngo'), stock: stockApi.depot, largeur: 390, configurerVue: false,
        stockageLocal: stockage, depotsHorsLigne: true, surcharges: [
          ventesApiProvider.overrideWithValue(VentesApiFactice()),
          stockApiProvider.overrideWithValue(stockApi),
          clientsApiProvider.overrideWithValue(ClientsApiFactice(FakeClientsRepository())),
          horsLigneProvider.overrideWith((ref) => true),
        ]);
    await _photo(t, '50-accueil-hors-ligne');
    await t.tap(find.byKey(const Key('bandeau-reseau')));
    await t.pumpAndSettle();
    await _photo(t, '51-synchronisation');
  });
}
