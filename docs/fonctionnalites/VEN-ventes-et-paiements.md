# VEN-01 à VEN-03, STK-04 — Ventes, paiements et crédit

**Priorité** : M · **Sprint** : 3 · **Statut** : implémenté · **Code** : `VenteService`, `VenteController`, `Vente`, `LigneVente`, `Paiement`, `Dette` ; application : `lib/features/ventes/`

## Principe
Une vente est enregistrée **en une seule transaction** : la vente et ses lignes, la sortie de stock de chaque article, les paiements et la dette éventuelle. Si une étape échoue (stock insuffisant, paiement incohérent…), **rien** n'est enregistré, ni le numéro de facture.

## Calculs (prix TTC)
- Prix de vente des produits = **TTC** (TVA incluse).
- `sous_total` = somme des lignes (quantité × prix − remise de ligne) ; `total` = sous-total − remise globale.
- `tva` = part de TVA **incluse** dans le total : `total × taux / (100 + taux)`, arrondie au franc. `total_ht` = total − tva.
- Le taux de TVA (paramètres de l'entreprise, 19,25 % par défaut) est **figé dans la vente** : changer le taux plus tard ne modifie pas les anciennes factures. Il en va de même du prix et du nom des produits (une ligne garde le prix et la désignation du jour de la vente).
- Quantités décimales acceptées (2,5 kg) ; montants en FCFA entiers.

## API
| Méthode | URL | Permission | Effet |
|---|---|---|---|
| POST | `/ventes` | ventes.creer | enregistre une vente |
| GET | `/ventes` | ventes.voir | liste paginée (filtres : `du`, `au`, `statut`, `client_id`, `q` = n° de facture) |
| GET | `/ventes/{id}` | ventes.voir | détail (lignes, paiements, client, vendeur) |
| GET | `/clients`, POST `/clients` | clients.voir / clients.gerer | choisir ou créer un client (minimum nécessaire ; la suite au Sprint 4) |

Corps de `POST /ventes` : `{ uuid?, client_id?, remise?, date?, lignes: [{produit_id, quantite, remise?}], paiements?: [{mode, montant, reference?}] }`.

## Paiements (VEN-02, VEN-03)
- Modes : `especes`, `mtn_momo`, `orange_money` (Mobile Money : seul le mode et une référence facultative sont enregistrés, aucun appel à l'opérateur en V1).
- **Plusieurs paiements** possibles sur une même vente (l'API les accepte ; l'écran en saisit un seul pour l'instant).
- **Paiement partiel ou crédit** : si la somme payée est inférieure au total, le reste devient une **dette** au nom du client, qui est alors **obligatoire**. Statut : `soldee`, `partiellement_payee` ou `impayee`.
- Un paiement supérieur au total est refusé (le rendu de monnaie se calcule à l'écran ; seul le montant dû est enregistré).
- La dette augmente le **solde** du client (`solde_dette`).

## Garde-fous
- **Stock** : la quantité vendue ne peut pas dépasser le stock (refus avec le message du produit concerné). Chaque ligne crée un mouvement `sortie_vente` tracé (« Vente FAC-00001 »). Produits verrouillés dans un ordre fixe : deux ventes simultanées ne peuvent ni vendre le même dernier article, ni se bloquer.
- **Numérotation** : `FAC-00001`, `FAC-00002`… par entreprise, sans trou ni doublon, même avec des ventes simultanées (le compteur est verrouillé pendant l'enregistrement). Le préfixe se règle dans les paramètres.
- **Rejeu sans doublon** : l'application génère l'`uuid` de la vente dès l'ouverture du panier. Si l'envoi est répété (coupure réseau), le serveur reconnaît la vente et renvoie la même, sans doubler stock ni dette. Base du mode hors-ligne (Sprint 6).
- **Visibilité** : un vendeur ne voit et n'annule que **ses** ventes ; le propriétaire et le comptable (`ventes.voir_toutes`) voient toutes celles de l'entreprise. Isolation stricte entre entreprises.
- Remise supérieure au montant, produit archivé ou d'une autre entreprise, quantité nulle, mode inconnu : refusés (422).

## Application
- Onglet **Ventes** : « Encaissé aujourd'hui » (par mode de paiement), liste (Aujourd'hui / Toutes / Annulées), bouton **Vendre**. Accès rapide « Nouvelle vente » sur l'accueil.
- **Caisse** : recherche, un toucher ajoute un article, boutons − / + (bornés au stock), quantité modifiable au clavier (2,5), produits en rupture grisés, barre « Voir le panier » avec le total.
- **Encaissement** : articles, client (choisi ou créé à la volée, avec sa dette actuelle), remise globale, total TTC, puis **Espèces / MTN MoMo / Orange Money** ou **Vente à crédit**. Espèces : montant reçu et **rendu de monnaie**. Paiement partiel : l'écran annonce la dette et exige un client. Mobile Money : référence de transaction facultative.
- Après validation : reçu avec confirmation. Si le serveur est injoignable ou refuse (stock changé entre-temps), le panier est conservé et un nouvel essai ne crée pas de doublon.

## Pas encore fait
Remise par ligne et paiement en plusieurs modes : faits, voir [VEN-remise-et-paiement-mixte.md](VEN-remise-et-paiement-mixte.md) ; mode caisse rapide fait (bascule dans l'écran de vente). Reste : devis / proforma (VEN-09) ; impression thermique (VEN-11) ; produits au-delà des 30 premiers sans recherche.

## Tests
API : `VentesTest` (26 scénarios : TVA, numérotation, crédit, dettes, retour en arrière, rejeu, droits, visibilité, isolation, filtres). Application : `ventes_test.dart` (panier, caisse, encaissement, reçu). Intégration : `live_ventes_test.dart` contre la vraie API.
