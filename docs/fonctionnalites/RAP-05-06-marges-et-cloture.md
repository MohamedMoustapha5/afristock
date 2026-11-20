# RAP-05 / RAP-06 — Marges par produit et clôture de caisse

**Priorité** : S · **Statut** : implémenté · **Code** : `RapportService::marges`, `RapportService::cloture`, `RapportController`, onglets **Marges** et **Caisse** de l'écran Rapports

## Marges par produit (RAP-05)
`GET /api/v1/rapports/marges?du=&au=&format=json|pdf|xlsx` — permission `rapports.voir`.
- **Chiffre d'affaires** par produit = total des lignes, **remise globale répartie** au prorata (comme pour les autres rapports : la somme « par produit » tombe sur le chiffre d'affaires).
- **Coût** = quantité × **prix d'achat figé au moment de la vente** (`lignes_vente.prix_achat`) : changer le prix d'achat plus tard ne modifie pas les marges passées. Une ligne sans prix d'achat compte pour un coût de 0.
- **Marge** = chiffre d'affaires − coût ; **taux de marge** = marge / chiffre d'affaires (`null` si pas de chiffre d'affaires). Tri par marge décroissante, 50 produits au plus à l'écran (l'export contient le détail).
- Les ventes annulées sont exclues. Période par défaut : du 1er du mois à aujourd'hui, 366 jours au plus.

## Clôture de caisse (RAP-06)
`GET /api/v1/rapports/cloture?du=&au=&format=…` — permissions `rapports.voir` **ou** `ventes.voir`. Par défaut **la journée d'aujourd'hui**.
- **Portée** : le vendeur ne voit que **ses propres** encaissements (`portee: moi`) ; le propriétaire et le comptable voient ceux de toute l'entreprise (`portee: entreprise`, droit `ventes.voir_toutes`).
- Contenu : total encaissé (dont remboursements de dettes), espèces, encaissements **par mode** (espèces, MTN MoMo, Orange Money) et **par vendeur**, nombre de ventes, chiffre d'affaires, part à crédit, ventes annulées.
- Les **espèces** à compter dans le tiroir-caisse = champ `especes`.

## Écrans
Rapports → onglets **Marges** et **Caisse** ; l'entrée Plus → « Clôture de caisse » ouvre directement l'onglet Caisse (`/rapports?onglet=cloture`). Export PDF et Excel comme les autres rapports.

## Tests
API : `AmeliorationsTest` (marges avec remise globale, prix d'achat du jour de la vente, ventes annulées exclues, droits et export ; clôture par mode et par vendeur, clôture du vendeur limitée à ses ventes, période, anglais). Application : `test/rapports_test.dart` (onglets Marges et Caisse).
