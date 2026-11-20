# VEN-01 / VEN-02 — Remise (par ligne et globale) et paiement en plusieurs modes

**Statut** : implémenté (API et écrans) · **Code** : `VenteController`, écrans `caisse_page`, `encaissement_page`

## Remise
- **Par ligne** : réduction en FCFA sur une ligne du panier (le total de la ligne = quantité × prix − remise).
- **Globale** : réduction sur toute la vente, **répartie au prorata** sur les lignes dans les rapports et le tableau de bord (la somme par produit reste égale au chiffre d'affaires).
- Une remise supérieure au montant est refusée (`422`).

## Paiement mixte
Une vente peut être réglée avec **plusieurs modes** (ex. 5 000 en espèces + 3 000 en MTN MoMo + reste à crédit). L'écran d'encaissement propose les modes, le montant de chacun, la référence pour le Mobile Money, le rendu de monnaie pour les espèces, et calcule le **reste à payer** qui devient une dette (client obligatoire alors).
Un même `uuid` renvoyé deux fois ne crée pas de doublon (reprise sûre après coupure ou hors ligne).

## Tests
API : `VentesTest` (`test_remise_globale_et_plusieurs_modes_de_paiement`, `test_remise_superieure_au_montant_refusee`). Application : `test/ventes_options_test.dart`, `test/ventes_test.dart`, recette `live_recette_test.dart`.
