import 'package:afristock/features/stock/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

FakeStockRepository _depot() => FakeStockRepository(
      categories: [const Categorie(id: 1, nom: 'Céréales', produitsCount: 1)],
      produits: [
        unProduit(1, 'Riz 25kg', stock: 20, seuil: 5, unite: 'sac', prixVente: 13500, reference: 'RIZ', categorie: 'Céréales'),
        unProduit(2, 'Huile 5L', stock: 3, seuil: 5, prixVente: 6500),
        unProduit(3, 'Sucre', stock: 0, seuil: 5, unite: 'kg', prixVente: 800),
      ],
    );

Future<void> _ouvrirProduits(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Stock')));
  await tester.pumpAndSettle();
}

Future<void> _ouvrirDetail(WidgetTester tester, int id) async {
  await tester.tap(find.byKey(Key('produit-$id')));
  await tester.pumpAndSettle();
}

void main() {
  group('Liste des produits', () {
    testWidgets('affiche stock, prix et états colorés', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _ouvrirProduits(tester);

      expect(find.text('20'), findsOneWidget);
      expect(find.text('En stock'), findsOneWidget);
      expect(find.text('Stock bas'), findsNWidgets(2)); // puce de filtre + pastille d'Huile
      expect(find.text('Rupture'), findsNWidgets(2)); // puce de filtre + pastille de Sucre
    });

    testWidgets('le vendeur consulte seulement : ni ajout, ni catégories', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _ouvrirProduits(tester);

      expect(find.byKey(const Key('bouton-nouveau-produit')), findsNothing);
      expect(find.byKey(const Key('bouton-categories')), findsNothing);
    });

    testWidgets('recherche : filtre après la pause de frappe', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);

      await tester.enterText(find.byKey(const Key('recherche-produit')), 'huile');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Riz 25kg'), findsOneWidget); // pas encore filtré : anti-rebond

      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('Huile 5L'), findsOneWidget);
      expect(find.text('Riz 25kg'), findsNothing);
      expect(depot.appels.last, contains('q=huile'));
    });

    testWidgets('filtre « En rupture » et message si rien ne correspond', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());
      await _ouvrirProduits(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Rupture'));
      await tester.pumpAndSettle();
      expect(find.text('Sucre'), findsOneWidget);
      expect(find.text('Riz 25kg'), findsNothing);

      await tester.enterText(find.byKey(const Key('recherche-produit')), 'zzz');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('Aucun produit ne correspond.'), findsOneWidget);
    });

    testWidgets('catalogue vide : invitation à créer un produit (gérant) ou simple message', (tester) async {
      await lancerApp(tester, session: sessionRole('magasinier'), stock: FakeStockRepository());
      await _ouvrirProduits(tester);
      expect(find.textContaining('Appuyez sur « + »'), findsOneWidget);
    });

    testWidgets('le comptable n\'a pas d\'onglet Stock', (tester) async {
      await lancerApp(tester, session: sessionRole('comptable'), stock: _depot());

      // Il garde l'accueil et les ventes (consultation), mais pas le catalogue ni les alertes de stock.
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Stock')), findsNothing);
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ventes')), findsOneWidget);
      expect(find.byKey(const Key('carte-alertes')), findsNothing);
    });
  });

  group('Alertes sur l\'accueil', () {
    testWidgets('résume ruptures et stocks bas puis ouvre la liste filtrée', (tester) async {
      await lancerApp(tester, session: sessionRole('vendeur'), stock: _depot());

      expect(find.text("2 produits sous le seuil d'alerte"), findsOneWidget);

      await tester.tap(find.byKey(const Key('carte-alertes')));
      await tester.pumpAndSettle();

      expect(find.text('Huile 5L'), findsOneWidget);
      expect(find.text('Sucre'), findsOneWidget);
      expect(find.text('Riz 25kg'), findsNothing); // stock normal, masqué par le filtre
    });

    testWidgets('stock en ordre', (tester) async {
      await lancerApp(
        tester,
        session: sessionRole('vendeur'),
        stock: FakeStockRepository(produits: [unProduit(1, 'Riz', stock: 50)]),
      );
      expect(find.byKey(const Key('carte-stock-ok')), findsOneWidget);
    });
  });

  group('Création de produit', () {
    testWidgets('champs obligatoires et montants invalides refusés', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await tester.tap(find.byKey(const Key('bouton-nouveau-produit')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bouton-enregistrer-produit')));
      await tester.pumpAndSettle();
      expect(find.text('Obligatoire'), findsNWidgets(2)); // nom + prix de vente

      await tester.enterText(find.byKey(const Key('champ-nom')), 'Farine');
      await tester.enterText(find.byKey(const Key('champ-prix-vente')), '12,5');
      await tester.tap(find.byKey(const Key('bouton-enregistrer-produit')));
      await tester.pumpAndSettle();
      expect(find.text('Montant entier en FCFA'), findsOneWidget);
      expect(depot.appels.where((a) => a.startsWith('creer')), isEmpty);
    });

    testWidgets('création réussie : le produit apparaît dans la liste avec son stock de départ', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await tester.tap(find.byKey(const Key('bouton-nouveau-produit')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('champ-nom')), 'Farine 50kg');
      await tester.enterText(find.byKey(const Key('champ-prix-vente')), '22 000');
      await tester.enterText(find.byKey(const Key('champ-stock-initial')), '12,5');
      await tester.tap(find.byKey(const Key('bouton-enregistrer-produit')));
      await tester.pumpAndSettle();

      expect(depot.appels, contains('creer Farine 50kg vente=22000 stock=12.5'));
      expect(find.text('Farine 50kg'), findsOneWidget);
      expect(find.text('12,5'), findsOneWidget);
    });
  });

  group('Fiche produit', () {
    testWidgets('le vendeur voit stock et prix de vente, sans prix d\'achat ni actions', (tester) async {
      await lancerApp(
        tester,
        session: sessionRole('vendeur'),
        stock: FakeStockRepository(produits: [unProduit(1, 'Riz', prixAchat: null, stock: 4, unite: 'sac')]),
      );
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 1);

      expect(find.byKey(const Key('stock-actuel')), findsOneWidget);
      expect(find.text('4 sac'), findsOneWidget);
      expect(find.text("Prix d'achat"), findsNothing);
      expect(find.byKey(const Key('bouton-entree-stock')), findsNothing);
      expect(find.byKey(const Key('bouton-modifier-produit')), findsNothing);
      expect(find.byKey(const Key('bouton-archiver')), findsNothing);
      expect(find.text('HISTORIQUE DES MOUVEMENTS'), findsNothing);
    });

    testWidgets('entrée de stock : quantité décimale, stock et historique mis à jour', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 1);

      await tester.tap(find.byKey(const Key('bouton-entree-stock')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bouton-valider-entree')));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez une quantité supérieure à 0'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('champ-quantite')), '2,5');
      await tester.enterText(find.byKey(const Key('champ-prix-achat-entree')), '11 800');
      await tester.enterText(find.byKey(const Key('champ-motif')), 'Livraison Mama');
      await tester.tap(find.byKey(const Key('bouton-valider-entree')));
      await tester.pumpAndSettle();

      expect(depot.appels, contains('entree 1 2.5 prix=11800 motif=Livraison Mama'));
      expect(find.text('22,5 sac'), findsOneWidget);
      expect(find.textContaining('Entrée · +2,5'), findsOneWidget);
      expect(find.textContaining('Livraison Mama'), findsOneWidget);
    });

    testWidgets('inventaire : stock identique refusé, écart accepté', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 1); // 20 sac

      await tester.tap(find.byKey(const Key('bouton-ajuster-stock')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('champ-valeur-ajustement')), '20');
      await tester.enterText(find.byKey(const Key('champ-motif-ajustement')), 'Inventaire');
      await tester.tap(find.byKey(const Key('bouton-valider-ajustement')));
      await tester.pumpAndSettle();
      expect(find.text('Identique au stock actuel : rien à ajuster'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('champ-valeur-ajustement')), '17');
      await tester.tap(find.byKey(const Key('bouton-valider-ajustement')));
      await tester.pumpAndSettle();

      expect(depot.appels, contains('ajuster 1 ajustement q=null constate=17.0 motif=Inventaire'));
      expect(find.text('17 sac'), findsOneWidget);
    });

    testWidgets('casse : motif obligatoire et quantité plafonnée au stock', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 2); // 3 pièces

      await tester.tap(find.byKey(const Key('bouton-ajuster-stock')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('type-ajustement-casse')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('champ-valeur-ajustement')), '1');
      await tester.tap(find.byKey(const Key('bouton-valider-ajustement')));
      await tester.pumpAndSettle();
      expect(find.text('Expliquez le motif (3 caractères minimum)'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('champ-valeur-ajustement')), '4');
      await tester.enterText(find.byKey(const Key('champ-motif-ajustement')), 'Bouteilles cassées');
      await tester.tap(find.byKey(const Key('bouton-valider-ajustement')));
      await tester.pumpAndSettle();
      expect(find.text("Il n'en reste que 3 pièce"), findsOneWidget);
      expect(depot.appels.where((a) => a.startsWith('ajuster')), isEmpty);

      await tester.enterText(find.byKey(const Key('champ-valeur-ajustement')), '1');
      await tester.tap(find.byKey(const Key('bouton-valider-ajustement')));
      await tester.pumpAndSettle();

      expect(depot.appels, contains('ajuster 2 casse q=1.0 constate=null motif=Bouteilles cassées'));
      expect(find.text('2 pièce'), findsOneWidget);
      expect(find.textContaining('Casse · -1'), findsOneWidget);
    });

    testWidgets('archivage avec confirmation, puis restauration', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 3);

      await tester.ensureVisible(find.byKey(const Key('bouton-archiver')));
      await tester.tap(find.byKey(const Key('bouton-archiver')));
      await tester.pumpAndSettle();
      expect(find.text('Archiver ce produit ?'), findsOneWidget);
      expect(depot.appels.where((a) => a.startsWith('archiver')), isEmpty); // pas encore

      await tester.tap(find.byKey(const Key('confirmer-archivage')));
      await tester.pumpAndSettle();
      expect(depot.appels, contains('archiver 3'));
      expect(find.text('Produit archivé'), findsOneWidget);
      expect(find.byKey(const Key('bouton-entree-stock')), findsNothing); // plus d'opération possible

      await tester.ensureVisible(find.byKey(const Key('bouton-archiver')));
      await tester.tap(find.byKey(const Key('bouton-archiver')));
      await tester.pumpAndSettle();
      expect(depot.appels, contains('restaurer 3'));
      expect(find.text('Produit archivé'), findsNothing);
    });

    testWidgets('le propriétaire voit les actions de stock et l\'historique', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('proprietaire'), stock: depot);
      await _ouvrirProduits(tester);
      await _ouvrirDetail(tester, 1);
      expect(find.text('HISTORIQUE DES MOUVEMENTS'), findsOneWidget);
      expect(find.byKey(const Key('bouton-entree-stock')), findsOneWidget);
    });
  });

  group('Catégories', () {
    testWidgets('création, renommage et suppression', (tester) async {
      final depot = _depot();
      await lancerApp(tester, session: sessionRole('magasinier'), stock: depot);
      await _ouvrirProduits(tester);
      await tester.tap(find.byKey(const Key('menu-stock')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bouton-categories')));
      await tester.pumpAndSettle();
      expect(find.text('Céréales'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bouton-nouvelle-categorie')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('valider-categorie')));
      await tester.pumpAndSettle();
      expect(find.text('Obligatoire'), findsOneWidget); // nom vide refusé

      await tester.enterText(find.byKey(const Key('champ-nom-categorie')), 'Boissons');
      await tester.tap(find.byKey(const Key('valider-categorie')));
      await tester.pumpAndSettle();
      expect(depot.appels, contains('categorie+ Boissons'));
      expect(find.text('Boissons'), findsOneWidget);

      await tester.tap(find.text('Boissons'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('champ-nom-categorie')), 'Boissons fraîches');
      await tester.tap(find.byKey(const Key('valider-categorie')));
      await tester.pumpAndSettle();
      expect(find.text('Boissons fraîches'), findsOneWidget);

      await tester.tap(find.byTooltip('Supprimer').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmer-suppression-categorie')));
      await tester.pumpAndSettle();
      expect(find.text('Boissons fraîches'), findsNothing);
      expect(find.text('Céréales'), findsOneWidget);
    });
  });
}
