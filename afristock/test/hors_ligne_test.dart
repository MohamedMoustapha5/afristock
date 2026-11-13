import 'dart:convert';

import 'package:afristock/app.dart';
import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/stockage_local.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/hors_ligne/catalogue_local.dart';
import 'package:afristock/features/hors_ligne/file_attente.dart';
import 'package:afristock/features/hors_ligne/hors_ligne_models.dart';
import 'package:afristock/features/hors_ligne/synchroniseur.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

FakeStockRepository _depot() => FakeStockRepository(produits: [
      unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500, seuil: 5),
      unProduit(2, 'Sucre', stock: 10, unite: 'kg', prixVente: 800),
      unProduit(3, "Jus d'ananas", stock: 0, prixVente: 600),
    ]);

/// Adaptateur réseau : échoue sans réponse (câble débranché), répond 422 (refus), ou répond 200.
class _ReseauCommande implements HttpClientAdapter {
  String mode = 'coupe';

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    switch (mode) {
      case 'coupe':
        throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
      case 'refus':
        return ResponseBody.fromString('{"message":"Refus"}', 422, headers: {Headers.contentTypeHeader: ['application/json']});
      default:
        return ResponseBody.fromString('{}', 200, headers: {Headers.contentTypeHeader: ['application/json']});
    }
  }

  @override
  void close({bool force = false}) {}
}

String sans(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');

OperationEnAttente uneOperation(String id, {String proprietaire = '1:1', int quantite = 2, EtatOperation etat = EtatOperation.enAttente, String? erreur, DateTime? date}) {
  final riz = unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500);
  return OperationEnAttente(
    id: id,
    proprietaire: proprietaire,
    creeLe: date ?? DateTime(2026, 11, 9, 10),
    etat: etat,
    erreur: erreur,
    vente: VenteHorsLigne(
      lignes: [LigneHorsLigne.depuis(LignePanier(produit: riz, quantite: quantite.toDouble()))],
      paiements: [PaiementSaisi(ModePaiement.especes, 13500 * quantite)],
      total: 13500 * quantite,
    ),
  );
}

/// Conteneur sans interface : dépôts réels (copie locale + file d'attente) au-dessus d'API factices.
class Banc {
  Banc({String proprietaire = '1:1', StockageLocal? stockage}) : stockage = stockage ?? StockageLocalMemoire() {
    stockApi = StockApiFactice(_depot());
    clientsApi = ClientsApiFactice(FakeClientsRepository());
    conteneur = ProviderContainer(overrides: [
      stockageLocalProvider.overrideWithValue(this.stockage),
      proprietaireProvider.overrideWithValue(proprietaire),
      ventesApiProvider.overrideWithValue(ventesApi),
      stockApiProvider.overrideWithValue(stockApi),
      clientsApiProvider.overrideWithValue(clientsApi),
    ]);
  }

  final StockageLocal stockage;
  final ventesApi = VentesApiFactice();
  late final StockApiFactice stockApi;
  late final ClientsApiFactice clientsApi;
  late final ProviderContainer conteneur;

  VentesRepository get ventes => conteneur.read(ventesRepositoryProvider);

  StockRepository get stock => conteneur.read(stockRepositoryProvider);

  ClientsRepository get clients => conteneur.read(clientsRepositoryProvider);

  FileAttenteNotifier get file => conteneur.read(fileAttenteProvider.notifier);

  Synchroniseur get synchro => conteneur.read(synchroniseurProvider.notifier);

  CatalogueLocal get catalogue => conteneur.read(catalogueLocalProvider);

  /// Laisse le temps au chargement asynchrone de la file depuis le stockage local.
  Future<void> charger() async {
    conteneur.read(fileAttenteProvider);
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }

  void liberer() => conteneur.dispose();
}

void main() {
  group('Détection du réseau', () {
    test('sans réponse du serveur : erreur « réseau » et mode hors ligne ; une réponse, même un refus, le remet en ligne', () async {
      final c = ProviderContainer(overrides: [tokenStorageProvider.overrideWithValue(MemoryTokenStorage())]);
      addTearDown(c.dispose);
      final reseau = _ReseauCommande();
      final dio = c.read(dioProvider)..httpClientAdapter = reseau;

      await expectLater(appelApi(() => dio.get('/x')), throwsA(isA<ApiException>().having((e) => e.reseau, 'reseau', isTrue)));
      expect(c.read(horsLigneProvider), isTrue);

      reseau.mode = 'refus';
      await expectLater(appelApi(() => dio.get('/x')), throwsA(isA<ApiException>().having((e) => e.reseau, 'reseau', isFalse).having((e) => e.status, 'status', 422)));
      expect(c.read(horsLigneProvider), isFalse, reason: 'un refus prouve que le serveur répond');

      reseau.mode = 'coupe';
      await expectLater(appelApi(() => dio.get('/x')), throwsA(isA<ApiException>()));
      expect(c.read(horsLigneProvider), isTrue);

      reseau.mode = 'ok';
      await dio.get('/x');
      expect(c.read(horsLigneProvider), isFalse);
    });
  });

  group('Vente hors ligne (dépôt)', () {
    final riz = unProduit(1, 'Riz 25kg', stock: 20, unite: 'sac', prixVente: 13500);

    test('sans réseau : la vente est gardée, avec le stock local baissé', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();      // copie du catalogue faite en ligne
      b.ventesApi.reseau = false;

      final vente = await b.ventes.creer(
        uuid: 'u-1', lignes: [LignePanier(produit: riz, quantite: 3)], paiements: [PaiementSaisi(ModePaiement.especes, 20000)],
      );

      expect(vente.enAttente, isTrue);
      expect(vente.total, 40500);
      expect(vente.montantPaye, 20000);
      expect(vente.resteAPayer, 20500);
      expect(vente.statut, StatutVente.partielle);
      expect(b.file.enAttente.single.id, 'u-1');
      expect((await b.catalogue.produits())!.firstWhere((p) => p.id == 1).stockActuel, 17);
    });

    test('un refus du serveur n\'est pas un défaut de réseau : rien n\'est gardé', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      b.ventesApi.refus = ApiException('Stock insuffisant', status: 422);

      await expectLater(
        b.ventes.creer(uuid: 'u-1', lignes: [LignePanier(produit: riz, quantite: 99)], paiements: const []),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Stock insuffisant')),
      );
      expect(b.file.state, isEmpty);
    });

    test('en ligne, la vente part directement au serveur', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      final v = await b.ventes.creer(uuid: 'u-1', lignes: [LignePanier(produit: riz, quantite: 1)], paiements: [PaiementSaisi(ModePaiement.especes, 13500)]);
      expect(v.enAttente, isFalse);
      expect(b.ventesApi.recues.keys, ['u-1']);
      expect(b.file.state, isEmpty);
    });

    test('à crédit : le nom du client vient de la copie locale', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();
      b.ventesApi.reseau = false;

      final v = await b.ventes.creer(uuid: 'u-2', clientId: 7, lignes: [LignePanier(produit: riz, quantite: 1)], paiements: const []);
      expect(v.clientNom, 'Chantier Bonabéri');
      expect(v.statut, StatutVente.impayee);
      expect(b.file.enAttente.single.vente.clientNom, 'Chantier Bonabéri');
    });
  });

  group('File d\'attente', () {
    test('survit à la fermeture de l\'application (stockage local)', () async {
      final stockage = StockageLocalMemoire();
      final b1 = Banc(stockage: stockage);
      await b1.charger();
      await b1.file.ajouter(uneOperation('u-1'));
      b1.liberer();

      final b2 = Banc(stockage: stockage);
      addTearDown(b2.liberer);
      await b2.charger();
      expect(b2.file.state.single.id, 'u-1');
      expect(b2.file.state.single.vente.total, 27000);
      expect(b2.file.state.single.vente.lignes.single.nom, 'Riz 25kg');
    });

    test('chaque compte ne voit et ne garde que ses propres opérations', () async {
      final stockage = StockageLocalMemoire();
      final a = Banc(proprietaire: '1:1', stockage: stockage);
      await a.charger();
      await a.file.ajouter(uneOperation('u-a'));
      a.liberer();

      final autre = Banc(proprietaire: '2:9', stockage: stockage);
      await autre.charger();
      expect(autre.file.state, isEmpty);
      await autre.file.ajouter(uneOperation('u-b', proprietaire: '2:9'));
      autre.liberer();

      // Les opérations du premier compte n'ont pas été effacées.
      final retour = Banc(proprietaire: '1:1', stockage: stockage);
      addTearDown(retour.liberer);
      await retour.charger();
      expect(retour.file.state.map((o) => o.id), ['u-a']);
    });

    test('un stockage corrompu ou vide ne fait pas planter', () async {
      final stockage = StockageLocalMemoire()..donnees['file_attente'] = jsonEncode([]);
      final b = Banc(stockage: stockage);
      addTearDown(b.liberer);
      await b.charger();
      expect(b.file.state, isEmpty);
    });
  });

  group('Synchronisation', () {
    test('envoie dans l\'ordre, vide la file et rafraîchit la copie locale', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1', date: DateTime(2026, 11, 9, 9)));
      await b.file.ajouter(uneOperation('u-2', date: DateTime(2026, 11, 9, 10), quantite: 1));
      b.ventesApi.reseau = true;

      await b.synchro.synchroniser();

      expect(b.ventesApi.ordre, ['u-1', 'u-2']);
      expect(b.file.state, isEmpty);
      expect(b.conteneur.read(synchroniseurProvider).envoyees, 2);
      expect(b.stockApi.copies, 1); // la copie locale est refaite après un envoi réussi
    });

    test('pas de réseau : tout reste en file et le mode hors ligne est signalé', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1'));
      b.ventesApi.reseau = false;

      await b.synchro.synchroniser();

      expect(b.file.enAttente, hasLength(1));
      expect(b.conteneur.read(horsLigneProvider), isTrue);
      expect(b.ventesApi.tentatives, 1); // on s'arrête à la première coupure
    });

    test('panne du serveur (500) : on garde et on réessaiera, sans conflit', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1'));
      b.ventesApi.panne = true;

      await b.synchro.synchroniser();

      expect(b.file.conflits, isEmpty);
      expect(b.file.enAttente.single.tentatives, 1);
      b.ventesApi.panne = false;
      await b.synchro.synchroniser();
      expect(b.file.state, isEmpty);
    });

    test('refus du serveur : conflit avec la raison, les suivantes continuent', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1', date: DateTime(2026, 11, 9, 9)));
      await b.file.ajouter(uneOperation('u-2', date: DateTime(2026, 11, 9, 10)));
      b.ventesApi.refus = ApiException('Validation', status: 422, fieldErrors: {'lignes': 'Stock insuffisant pour « Riz 25kg » : il en reste 1 sac.'});

      await b.synchro.synchroniser();
      expect(b.file.conflits.map((o) => o.id), ['u-1', 'u-2']);
      expect(b.file.conflits.first.erreur, contains('Stock insuffisant'));
      // Les conflits ne bloquent pas la copie : leur stock n'a pas été décompté sur le serveur, la copie locale redevient exacte.
      expect(b.stockApi.copies, 1);
    });

    test('un conflit réessayé après correction part normalement', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1', etat: EtatOperation.conflit, erreur: 'Stock insuffisant'));
      b.ventesApi.refus = null;

      await b.synchro.synchroniser();
      expect(b.file.state.single.etat, EtatOperation.conflit, reason: 'un conflit n\'est jamais renvoyé sans décision de l\'utilisateur');

      await b.file.reessayer('u-1');
      await b.synchro.synchroniser();
      expect(b.file.state, isEmpty);
      expect(b.ventesApi.ordre, ['u-1']);
    });

    test('un renvoi du même identifiant ne crée pas de doublon (coupure pendant l\'envoi)', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      b.ventesApi.recues['u-1'] = {}; // le serveur avait déjà reçu la vente, mais l'application ne l'a pas su
      await b.file.ajouter(uneOperation('u-1'));

      await b.synchro.synchroniser();

      expect(b.ventesApi.recues, hasLength(1));
      expect(b.file.state, isEmpty);
    });

    test('les opérations d\'un autre compte ne sont jamais envoyées', () async {
      final stockage = StockageLocalMemoire();
      final autre = Banc(proprietaire: '2:9', stockage: stockage);
      await autre.charger();
      await autre.file.ajouter(uneOperation('u-autre', proprietaire: '2:9'));
      autre.liberer();

      final b = Banc(proprietaire: '1:1', stockage: stockage);
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.synchroniser();
      expect(b.ventesApi.tentatives, 0);
    });

    test('pas de deux synchronisations en même temps', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.file.ajouter(uneOperation('u-1'));
      await Future.wait([b.synchro.synchroniser(), b.synchro.synchroniser()]);
      expect(b.ventesApi.ordre, ['u-1']);
    });
  });

  group('Catalogue hors ligne', () {
    test('produits : recherche, filtres et pagination depuis la copie locale', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();
      b.stockApi.reseau = false;

      expect((await b.stock.produits()).items.map((p) => p.nom), ['Jus d\'ananas', 'Riz 25kg', 'Sucre']);
      expect((await b.stock.produits(q: 'riz')).items.single.id, 1);
      expect((await b.stock.produits(etat: 'rupture')).items.single.id, 3);
      expect((await b.stock.produits(etat: 'alerte')).items.map((p) => p.id), [3]);
      expect((await b.stock.produits(q: 'introuvable')).items, isEmpty);
    });

    test('sans copie locale, l\'erreur réseau remonte', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      b.stockApi.reseau = false;
      await expectLater(b.stock.produits(), throwsA(isA<ApiException>().having((e) => e.reseau, 'reseau', isTrue)));
    });

    test('en ligne, le serveur fait foi', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();
      b.stockApi.depot.items = [unProduit(1, 'Riz 25kg', stock: 3, prixVente: 13500)];
      expect((await b.stock.produits()).items.single.stockActuel, 3);
    });

    test('clients : recherche et filtre « qui doivent » hors ligne', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();
      b.clientsApi.reseau = false;

      expect((await b.clients.clients()).items, hasLength(2));
      expect((await b.clients.clients(q: 'ngono')).items.single.id, 8);
      expect((await b.clients.clients(debiteurs: true)).items.single.id, 7);
    });

    test('les ventes hors ligne baissent le stock local, jamais sous zéro', () async {
      final b = Banc();
      addTearDown(b.liberer);
      await b.charger();
      await b.synchro.rafraichirCatalogue();
      await b.catalogue.retirerStock({1: 18, 2: 99});
      final p = (await b.catalogue.produits())!;
      expect(p.firstWhere((x) => x.id == 1).stockActuel, 2);
      expect(p.firstWhere((x) => x.id == 2).stockActuel, 0);
      expect(p.firstWhere((x) => x.id == 2).etat, EtatStock.rupture);
    });

    test('la copie d\'un compte n\'est pas visible par un autre', () async {
      final stockage = StockageLocalMemoire();
      final a = Banc(proprietaire: '1:1', stockage: stockage);
      await a.charger();
      await a.synchro.rafraichirCatalogue();
      a.liberer();
      final b = Banc(proprietaire: '2:9', stockage: stockage);
      addTearDown(b.liberer);
      expect(await b.catalogue.produits(), isNull);
    });
  });

  group('Écrans', () {
    Future<(VentesApiFactice, StockApiFactice, StockageLocalMemoire)> ouvrir(
      WidgetTester tester, {
      List<OperationEnAttente> file = const [],
      bool horsLigne = false,
      String role = 'vendeur',
      Locale langue = const Locale('fr'),
    }) async {
      final ventesApi = VentesApiFactice();
      final stockApi = StockApiFactice(_depot());
      final clientsApi = ClientsApiFactice(FakeClientsRepository());
      final stockage = StockageLocalMemoire();
      // La session de test n'a pas d'identifiants serveur : son compte local est « 0:0 ».
      if (file.isNotEmpty) stockage.donnees['file_attente'] = jsonEncode([for (final o in file) {...o.toJson(), 'proprietaire': '0:0'}]);

      await lancerApp(
        tester,
        session: sessionRole(role),
        stock: stockApi.depot,
        stockageLocal: stockage,
        depotsHorsLigne: true,
        langue: langue,
        surcharges: [
          ventesApiProvider.overrideWithValue(ventesApi),
          stockApiProvider.overrideWithValue(stockApi),
          clientsApiProvider.overrideWithValue(clientsApi),
          if (horsLigne) horsLigneProvider.overrideWith((ref) => true),
        ],
      );
      await tester.pumpAndSettle();
      return (ventesApi, stockApi, stockage);
    }

    testWidgets('bandeau « hors ligne » avec le nombre de ventes en attente', (tester) async {
      await ouvrir(tester, file: [uneOperation('u-1'), uneOperation('u-2')], horsLigne: true);
      expect(find.byKey(const Key('bandeau-reseau')), findsOneWidget);
      expect(find.text('Hors ligne · 2 ventes en attente'), findsOneWidget);
    });

    testWidgets('en ligne avec des ventes à envoyer : bandeau bleu, puis plus de bandeau quand tout est parti', (tester) async {
      final (ventesApi, _, _) = await ouvrir(tester, file: [uneOperation('u-1')]);
      expect(find.text('1 vente à envoyer'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bandeau-reseau')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('synchroniser-maintenant')));
      await tester.pumpAndSettle();

      expect(ventesApi.ordre, ['u-1']);
      expect(find.text('Tout est synchronisé'), findsOneWidget);
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bandeau-reseau')), findsNothing);
    });

    testWidgets('écran de synchronisation : état, détail des ventes en attente et en conflit', (tester) async {
      await ouvrir(tester, horsLigne: true, file: [
        uneOperation('u-1', quantite: 2),
        uneOperation('u-2', etat: EtatOperation.conflit, erreur: 'Stock insuffisant pour « Riz 25kg » : il en reste 1 sac.'),
      ]);
      await tester.tap(find.byKey(const Key('bandeau-reseau')));
      await tester.pumpAndSettle();

      expect(find.text('Synchronisation'), findsOneWidget);
      expect(find.byKey(const Key('etat-connexion')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('etat-connexion'))).data, 'Hors ligne');
      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('À vérifier'), findsOneWidget);
      expect(find.textContaining('2 sac × Riz 25kg'), findsWidgets);
      expect(find.textContaining('Stock insuffisant pour « Riz 25kg »'), findsOneWidget);
    });

    testWidgets('conflit : abandonner demande confirmation puis retire la vente', (tester) async {
      await ouvrir(tester, file: [uneOperation('u-2', etat: EtatOperation.conflit, erreur: 'Stock insuffisant')]);
      await tester.tap(find.byKey(const Key('bandeau-reseau')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('abandonner-u-2')));
      await tester.pumpAndSettle();
      expect(find.text('Abandonner cette vente ?'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('operation-u-2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('abandonner-u-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmer-abandon')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('operation-u-2')), findsNothing);
      expect(find.text('Tout est synchronisé'), findsOneWidget);
    });

    testWidgets('conflit : « Réessayer » renvoie la vente', (tester) async {
      final (ventesApi, _, _) = await ouvrir(tester, file: [uneOperation('u-2', etat: EtatOperation.conflit, erreur: 'Stock insuffisant')]);
      await tester.tap(find.byKey(const Key('bandeau-reseau')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('reessayer-u-2')));
      await tester.pumpAndSettle();

      expect(ventesApi.ordre, ['u-2']);
      expect(find.byKey(const Key('operation-u-2')), findsNothing);
    });

    testWidgets('vente sans connexion : confirmation claire, vente visible « À envoyer », stock local baissé', (tester) async {
      final (ventesApi, stockApi, _) = await ouvrir(tester);

      // Copie locale faite quand on est en ligne.
      final conteneur = ProviderScope.containerOf(tester.element(find.byType(AfriStockApp)));
      await conteneur.read(synchroniseurProvider.notifier).rafraichirCatalogue();
      expect(stockApi.copies, 1);

      await tester.ensureVisible(find.byKey(const Key('accueil-vendre')));
      await tester.tap(find.byKey(const Key('accueil-vendre')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('caisse-produit-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bouton-voir-panier')));
      await tester.pumpAndSettle();

      ventesApi.reseau = false; // la connexion tombe au moment d'encaisser
      stockApi.reseau = false;
      await tester.tap(find.byKey(const Key('payer-especes')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('champ-montant-recu')), '13500');
      await tester.pump();
      await tester.tap(find.byKey(const Key('valider-paiement')));
      await tester.pumpAndSettle();

      expect(find.text('Vente enregistrée hors ligne'), findsOneWidget);
      expect(sans(find.textContaining('la vente est gardée sur cet appareil').evaluate().map((e) => (e.widget as Text).data).first!), contains('13 500 FCFA'));
      await tester.tap(find.byKey(const Key('ok-vente-hors-ligne')));
      await tester.pumpAndSettle();

      // Sur la liste des ventes : la vente attend d'être envoyée.
      expect(find.text('À ENVOYER'), findsOneWidget);
      expect(find.textContaining('Vente de 13'), findsWidgets);
      expect(ventesApi.recues, isEmpty);

      final file = conteneur.read(fileAttenteProvider);
      expect(file.single.vente.lignes.single.produitId, 1);
      expect((await conteneur.read(catalogueLocalProvider).produits())!.firstWhere((p) => p.id == 1).stockActuel, 19);

      // La connexion revient : la synchronisation envoie la vente.
      ventesApi.reseau = true;
      stockApi.reseau = true;
      await conteneur.read(synchroniseurProvider.notifier).synchroniser();
      await tester.pumpAndSettle();
      expect(ventesApi.ordre, [file.single.id]);
      expect(conteneur.read(fileAttenteProvider), isEmpty);
    });

    testWidgets('se déconnecter avec des ventes non envoyées : confirmation d\'abord', (tester) async {
      await ouvrir(tester, role: 'proprietaire', file: [uneOperation('u-1')]);

      await tester.tap(find.byKey(const Key('bouton-deconnexion')));
      await tester.pumpAndSettle();
      expect(find.text("Des ventes n'ont pas été envoyées"), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('salutation')), findsOneWidget); // toujours connecté

      await tester.tap(find.byKey(const Key('bouton-deconnexion')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmer-deconnexion')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-connexion')), findsOneWidget);
    });

    testWidgets('se déconnecter sans rien en attente : immédiat', (tester) async {
      await ouvrir(tester, role: 'proprietaire');
      await tester.tap(find.byKey(const Key('bouton-deconnexion')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-connexion')), findsOneWidget);
    });

    testWidgets('textes en anglais', (tester) async {
      await ouvrir(tester, horsLigne: true, langue: const Locale('en'), file: [uneOperation('u-1')]);
      expect(find.text('Offline · 1 sale waiting'), findsOneWidget);
      await tester.tap(find.byKey(const Key('bandeau-reseau')));
      await tester.pumpAndSettle();
      expect(find.text('Synchronization'), findsOneWidget);
      expect(find.text('Synchronize now'), findsOneWidget);
      expect(find.text('Waiting'), findsOneWidget);
    });
  });
}
