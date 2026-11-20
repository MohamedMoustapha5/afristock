# RAP-01 à RAP-04 — Rapports et exports PDF / Excel

**Priorité** : M · **Sprint** : 5b · **Statut** : implémenté · **Code** : `RapportController`, `RapportService`, `EncaissementService`, `ExportService`, `resources/views/rapports/export.blade.php`, `lib/features/rapports/`

## API
Permission `rapports.voir` (propriétaire, comptable). Les rapports portent sur **toute l'entreprise**.

| Route | Contenu |
|---|---|
| `GET /rapports/ventes?du=&au=` (RAP-01) | nombre de ventes, chiffre d'affaires, TVA incluse, remises, panier moyen, ventes annulées ; par jour, par vendeur, par produit (50 premiers) |
| `GET /rapports/stock` (RAP-02) | produits actifs, ruptures, stocks bas, **valeur du stock** au prix d'achat et au prix de vente, marge potentielle, détail par produit |
| `GET /rapports/dettes?du=&au=` (RAP-03) | total à recevoir, clients débiteurs (nombre de dettes, ancienneté de la plus ancienne), **encaissements de la période** par mode (remboursements de dettes inclus) |

- Période par défaut : du 1er du mois à aujourd'hui ; fin avant début ou plus de 366 jours : refusé (422).
- Les ventes annulées sont exclues des totaux ; elles figurent (marquées « Annulée ») dans le détail exporté.
- Le calcul des encaissements est partagé avec l'onglet Ventes (`EncaissementService`) : les deux écrans ne peuvent pas diverger.

## Exports (RAP-04)
Ajouter `&format=pdf` ou `&format=xlsx` à la même route. Permission **distincte** `rapports.exporter` (sans elle : 403 « Vous n'avez pas le droit d'exporter les rapports »).
- **PDF** A4 paysage, même charte que les factures : bandeau avec le nom de l'entreprise et la période, un tableau par section, ligne de total.
- **Excel** : une feuille par section ; les montants sont de **vrais nombres** (format « 27 000 FCFA ») donc triables et additionnables ; titres figés, colonnes ajustées.
- Contenu textuel (noms de clients, produits) écrit comme **texte brut** : un nom comme `=SOMME(A1:A9)` ne devient jamais une formule Excel (protection contre l'injection de formules).
- Détail exporté : ventes (facture, date, client, vendeur, total, TVA, payé, reste, statut), produits, vendeurs ; stock complet avec valeurs ; dettes par client et encaissements par mode.

## Application
Carte « Rapports » sur l'accueil (propriétaire, comptable). Trois onglets Ventes / Stock / Dettes ; choix de période (Aujourd'hui, 7 jours, Ce mois, ou calendrier « Choisir », en français) pour Ventes et Dettes ; bouton d'export (PDF ou Excel) dans la barre du haut, pour le rapport affiché, remis via la feuille de partage (téléphone) ou en téléchargement (navigateur). Toucher un client débiteur ouvre sa fiche. Tirer pour rafraîchir ; en cas d'erreur, « Réessayer ».

## Pas encore fait
Marges par produit (RAP-05) et clôture de caisse (RAP-06) : voir [RAP-05-06-marges-et-cloture.md](RAP-05-06-marges-et-cloture.md). Reste : envoi automatique d'un rapport par e-mail ; courbes dans les rapports.

## Tests
API : `RapportsTest` (10 tests : ventes, période et validation, stock, dettes et encaissements, droits, contenu du fichier Excel relu, injection de formule, PDF des trois rapports, droit d'export distinct, isolation entre entreprises) — passent sur SQLite **et** PostgreSQL. Application : `rapports_test.dart`. Intégration : `live_rapports_test.dart`.
