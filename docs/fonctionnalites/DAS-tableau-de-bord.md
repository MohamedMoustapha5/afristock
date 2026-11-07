# DAS-01, DAS-02, DAS-04 — Tableau de bord

**Priorité** : M (DAS-01, DAS-02), S (DAS-04) · **Sprint** : 5a · **Statut** : implémenté · **Code** : `DashboardController`, `lib/features/dashboard/`

## API
`GET /dashboard?jours=7|30` (permission `ventes.voir` ou `rapports.voir`)

| Bloc | Contenu |
|---|---|
| `portee` | `entreprise` (propriétaire, comptable) ou `moi` (vendeur : ses ventes uniquement) |
| `aujourdhui` | chiffre d'affaires, nombre de ventes, panier moyen, chiffre d'affaires d'hier, variation en % |
| `periode` | total sur 7 ou 30 jours, total de la période précédente, variation, **série jour par jour** (les jours sans vente valent 0) |
| `top_produits` | 5 meilleurs produits de la période (quantité, chiffre d'affaires) |
| `dettes` | total à recevoir et nombre de débiteurs — seulement si `clients.voir` |
| `stock` | produits actifs, ruptures, stocks bas — seulement si `produits.voir` |

Règles :
- Les ventes **annulées** ne comptent jamais.
- Le chiffre d'affaires est le total TTC des ventes (payées ou non), pas l'argent encaissé (voir « Encaissé aujourd'hui » dans l'onglet Ventes).
- Quand la référence vaut 0 (rien hier), la variation est `null` : l'application n'affiche alors aucun pourcentage plutôt qu'un « +∞ % ».
- Les jours suivent l'heure du Cameroun.
- Le magasinier n'a pas de tableau de bord (403) : son accueil reste centré sur le stock.

## Écran (accueil)
Deux cartes (chiffre d'affaires du jour avec variation vs hier ; nombre de ventes avec panier moyen), une carte « Chiffre d'affaires » avec choix **7 j / 30 j**, total, variation vs période précédente et histogramme (aujourd'hui en bleu plein), puis les meilleurs produits. Tirer pour rafraîchir. En cas d'erreur, la carte propose « Réessayer » sans bloquer le reste de l'accueil.

## Pas encore fait
Courbe par heure ; comparaison libre entre deux périodes ; chiffre d'affaires par vendeur (rapports, Sprint 5b).

## Tests
API : `DashboardTest` (10 tests : indicateurs, variation, série complète, période précédente, ventes annulées, vendeur limité à ses ventes, droits, stock et dettes, isolation). Application : `dashboard_test.dart` (10 tests). Intégration : `live_dashboard_test.dart`.
