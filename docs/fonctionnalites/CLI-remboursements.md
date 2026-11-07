# CLI-04 — Remboursements de dettes

**Priorité** : M · **Sprint** : 4 · **Statut** : implémenté · **Code** : `RemboursementService`, `DetteController::rembourser`, table `remboursements`, `remboursement_sheet.dart`

## Principe
Un client qui a pris à crédit vient payer tout ou partie de ce qu'il doit. Le montant est **réparti automatiquement sur ses dettes, de la plus ancienne à la plus récente**. Chaque vente touchée voit son « payé » et son statut (impayée, partielle, soldée) mis à jour.

## API
`POST /clients/{id}/remboursements` (permission `dettes.gerer` : propriétaire, vendeur, comptable)

| Champ | Règle |
|---|---|
| `montant` | entier FCFA, > 0, **jamais supérieur à ce que le client doit** (sinon 422) |
| `mode` | espèces, MTN MoMo, Orange Money |
| `reference` | facultatif (transaction Mobile Money) |
| `operation_uuid` | généré par l'application ; le **même** identifiant renvoyé deux fois (coupure réseau, double clic) ne crée **qu'un** remboursement |

Réponse : montant, **répartition** (numéro de facture, part, reste, soldée ou non) et nouveau solde du client. Tout se fait dans une transaction : si une étape échoue, rien n'est enregistré.

## Encaissements
Les remboursements comptent dans `GET /ventes/encaissements` (total, par mode, par vendeur), avec le détail `dont_remboursements`. Les remboursements de ventes annulées sont exclus.

## Écran
Depuis la fiche client : montant proposé = tout solder, bouton « Tout solder », choix du mode, référence si Mobile Money, message « Il restera X à payer » ou « Cette somme solde toute la dette ». Bouton désactivé si le montant dépasse la dette. Après validation : fiche rafraîchie, message de confirmation, total de l'accueil mis à jour.

## Pas encore fait
Annulation d'un remboursement saisi par erreur ; reçu PDF de remboursement ; remboursement d'argent à un client dont la vente est annulée.

## Tests
API : répartition de la plus ancienne à la plus récente, partiel puis total, dépassement refusé, rejeu idempotent, droits, encaissements, invariant du solde (test de mutation effectué). Application : `clients_test.dart` (montant par défaut, partiel, total, dépassement, Mobile Money, erreur puis même identifiant). Intégration : `live_clients_test.dart`.
