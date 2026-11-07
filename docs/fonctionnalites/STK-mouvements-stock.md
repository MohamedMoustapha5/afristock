# STK-03 / STK-05 / STK-08 — Mouvements de stock

**Priorité** : M · **Sprint** : 2 · **Statut** : implémenté · **Code** : `StockService` (seul point qui modifie un stock), `StockController`, `MouvementStock`

## Principe
Chaque variation de stock crée un **mouvement** : produit, type, quantité signée (+ entrée, − sortie), stock après, motif, utilisateur, date. Le stock du produit est mis à jour dans la même transaction, avec verrouillage du produit : deux opérations simultanées ne peuvent pas écraser le stock l'une de l'autre ni vendre deux fois le dernier article.

Types : `entree`, `sortie_vente` (utilisé par les ventes au Sprint 3), `ajustement`, `retour` (annulation de vente, Sprint 3), `casse`.

## API (permission `stock.gerer`)
- `POST /stock/entrees` : `{ produit_id, quantite > 0, prix_achat?, motif?, uuid? }`. Le prix d'achat saisi devient le prix d'achat de référence du produit.
- `POST /stock/ajustements` : `{ produit_id, type: ajustement|casse, motif (obligatoire, ≥ 3 car.), quantite?, stock_constate?, uuid? }`
  - `casse` : `quantite` positive = quantité perdue ;
  - `ajustement` : soit `quantite` (écart signé), soit `stock_constate` (stock réellement compté, l'écart est calculé côté serveur).
- `GET /stock/mouvements?produit_id=&type=` (permission `stock.gerer` **ou** `rapports.voir`) : historique, du plus récent au plus ancien.

Réponse des deux POST : `{ data: mouvement, produit: produit à jour }` (201 ; 200 si l'opération était déjà enregistrée).

## Règles
- **Stock jamais négatif** : une sortie supérieure au stock est refusée (`422`, message avec le stock restant), rien n'est modifié.
- **Quantités décimales** acceptées (0,75 kg), arrondies à 3 décimales.
- Un ajustement sans écart (stock constaté = stock actuel) est refusé.
- **Rejeu sans doublon** : si l'appareil renvoie la même opération avec le même `uuid` (coupure réseau), elle n'est appliquée qu'une fois. Base du mode hors-ligne (Sprint 6).
- Produit archivé ou d'une autre entreprise : refusé.

## Application mobile
Fiche produit → **Entrée** (quantité, prix d'achat, note) et **Ajuster** (onglet *Inventaire* : stock compté ; onglet *Casse / perte* : quantité perdue ; motif obligatoire). Le stock et l'historique se mettent à jour immédiatement. Les boutons n'apparaissent que pour les rôles ayant `stock.gerer`.

## Tests
API : entrée, validation des quantités, décimales, refus de stock négatif, inventaire, rejeu par `uuid`, filtres de l'historique. App : saisies, messages d'erreur, mise à jour de l'écran.
