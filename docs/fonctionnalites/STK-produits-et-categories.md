# STK-01 / STK-02 / STK-06 — Produits et catégories

**Priorité** : M · **Sprint** : 2 · **Statut** : implémenté · **Code** : `ProduitController`, `CategorieController`, `Produit`, `Categorie`

## Fiche produit
Nom, référence (facultative, unique dans l'entreprise), catégorie, unité (pièce, kg, sac, litre…), prix d'achat et de vente (entiers, FCFA), seuil d'alerte, stock actuel, état, archivé ou non.
Le produit reçoit un `uuid` (généré par le serveur, ou fourni par l'appareil pour le mode hors-ligne du Sprint 6).

**Le stock n'est jamais modifiable depuis la fiche** : il ne bouge que par mouvements (voir [STK-mouvements-stock.md](STK-mouvements-stock.md)).

## API
| Méthode | URL | Permission | Effet |
|---|---|---|---|
| GET | `/produits` | produits.voir ou gerer | liste paginée (30/page) |
| GET | `/produits/{id}` | idem | détail |
| POST | `/produits` | produits.gerer | création, avec `stock_initial` facultatif |
| PUT | `/produits/{id}` | produits.gerer | modification (champs envoyés uniquement) |
| DELETE | `/produits/{id}` | produits.gerer | **archivage** (pas de suppression) |
| POST | `/produits/{id}/restaurer` | produits.gerer | réactivation |
| GET / POST / PUT / DELETE | `/categories` | lecture : produits.voir ; écriture : produits.gerer | catégories |

Filtres de la liste : `q` (nom ou référence, sans tenir compte de la casse), `categorie_id`, `etat` (`ok`, `bas`, `rupture`, `alerte`), `archives=1`.

## Règles
- **Archiver plutôt que supprimer** : le produit disparaît des listes mais son historique (mouvements, futures ventes) reste. Aucun mouvement n'est possible sur un produit archivé.
- **Limite du plan** : au-delà de `max_produits` produits actifs (essai : 50), création et restauration refusées (`422`, `code: limite_plan`).
- **Seuil par défaut** : s'il est laissé vide, on applique le « seuil d'alerte par défaut » des paramètres de l'entreprise (5).
- **Prix d'achat masqué** pour les rôles sans `produits.gerer` ni `rapports.voir` (le vendeur ne voit pas les marges).
- **Catégorie supprimée** : ses produits sont conservés, sans catégorie. Nom de catégorie unique par entreprise.
- Une référence peut être réutilisée par une autre entreprise, jamais deux fois dans la même.

## Application mobile
Onglet **Produits** (visible pour qui a `produits.voir` ou `gerer`) : recherche avec pause de frappe, filtres « Tous / À réapprovisionner / En rupture », défilement infini, tirer pour rafraîchir. Fiche produit, formulaire de création/modification, écran Catégories (icône en haut), archives (icône en haut). Le vendeur consulte seulement.

## Pas encore fait
Photo du produit : faite ([MED-photos-et-logo.md](MED-photos-et-logo.md)). Reste : import/export Excel (STK-10), codes-barres (STK-11), ingrédients et recettes (STK-09), lots et péremption (STK-12).

## Tests
API : `ProduitsEtStockTest` (création, validation, unicité, droits par rôle, recherche, archivage, limite du plan, catégories, isolation entre entreprises). App : `stock_flow_test.dart`, `format_test.dart`.
