# STK-07 / DAS-03 — Alertes de stock

**Priorité** : M (STK-07), S (DAS-03) · **Sprint** : 2 · **Statut** : implémenté (alertes à l'écran ; notifications push au Sprint 5) · **Code** : `ProduitController::alertes`, `Produit::etat()`

## États
| État | Condition |
|---|---|
| `rupture` | stock ≤ 0 |
| `bas` | stock > 0, seuil > 0 et stock ≤ seuil |
| `ok` | tout le reste (un seuil à 0 désactive l'alerte « bas ») |

## API
`GET /produits/alertes` (produits.voir ou gerer) → `{ ruptures_count, bas_count, ruptures[], bas[] }` (50 produits maximum par liste). Seuls les produits actifs comptent. L'état est aussi renvoyé dans chaque fiche produit, et filtrable (`?etat=alerte|bas|rupture|ok`).

## Application mobile
- **Accueil** : carte « 2 produits à surveiller · 1 en rupture · 1 stock bas » qui ouvre la liste filtrée ; « Stock en ordre » sinon. Un échec de chargement n'empêche pas l'accueil de s'afficher.
- **Liste et fiche** : pastille orange « Stock bas » ou rouge « Rupture ».
- Les alertes disparaissent dès qu'une entrée remet le stock au-dessus du seuil.

## Pas encore fait
Notifications push (Firebase) : Sprint 5. Les alertes sont pour l'instant visibles en ouvrant l'application.

## Tests
`test_alertes_et_etats_de_stock`, `test_le_stock_repasse_en_ok_apres_une_entree` (API) ; carte d'accueil et filtre (app).
