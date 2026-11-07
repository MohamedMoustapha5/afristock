# VEN-04, VEN-05, VEN-06 — Annulation, facture PDF, encaissements

**Priorité** : M · **Sprint** : 3 · **Statut** : implémenté (sans logo) · **Code** : `VenteService::annuler`, `FactureService`, `resources/views/factures/vente.blade.php`, `VenteController`

## Annulation (VEN-05)
`POST /ventes/{id}/annuler` avec un **motif obligatoire** (3 caractères minimum). Permission `ventes.annuler` (propriétaire et vendeur, ce dernier uniquement sur ses ventes).
- Chaque article est **remis en stock** par un mouvement `retour` tracé (« Annulation FAC-00003 : motif »).
- La **dette** de la vente est annulée et le **solde du client** diminué d'autant.
- La vente passe à `annulee` avec le motif, la date et l'auteur. **Rien n'est supprimé** : la vente, ses lignes et ses paiements restent consultables, et sa facture reste téléchargeable (marquée « VENTE ANNULÉE »).
- Une vente ne peut être annulée **qu'une fois** (stock remis une seule fois).
- Les ventes annulées sont exclues des encaissements.
- Le remboursement éventuel du client en argent se fait hors de l'application en V1.

Application : bouton « Annuler la vente » sur le reçu, boîte de dialogue avec motif obligatoire ; la vente apparaît barrée, avec son motif, dans la liste.

## Facture / reçu PDF (VEN-04)
`GET /ventes/{id}/pdf` (permission `ventes.voir`, mêmes règles de visibilité que la vente) renvoie un PDF A4.
- En-tête : nom, adresse, téléphone et NIU de l'entreprise.
- Titre **REÇU** si la vente est soldée, **FACTURE** s'il reste un montant à payer ou si elle est annulée.
- Numéro et date, client (ou « Client de passage »), vendeur.
- Lignes : désignation, quantité, prix unitaire, remise, total.
- Totaux : sous-total et remise (si remise), **Total HT, TVA (taux), Total TTC**, payé, **reste à payer** (en rouge), détail des paiements avec références Mobile Money, **mentions légales** de l'entreprise.
Police DejaVu Sans (accents et symboles corrects).

Application : « Partager le reçu / la facture (PDF) » sur le détail de la vente. Téléphone : feuille de partage du système (WhatsApp, e-mail, enregistrement…). Navigateur : téléchargement du fichier.

## Encaissements (VEN-06)
`GET /ventes/encaissements?du=&au=` (permission `ventes.voir`) : total encaissé sur la période (aujourd'hui par défaut), **par mode de paiement** et **par vendeur**, ventes annulées exclues. Un vendeur ne voit que ses propres encaissements ; le propriétaire et le comptable voient ceux de toute l'entreprise.
Application : carte « Encaissé aujourd'hui » en tête de l'onglet Ventes, avec le détail par mode.

## Fuseau horaire
L'API travaille à l'heure du Cameroun (Africa/Douala, UTC+1) : « aujourd'hui » et les dates des factures suivent la journée locale.

## Pas encore fait
Logo de l'entreprise sur la facture (avec l'envoi du logo, reliquat PAR-01) ; envoi automatique de la facture au client ; remboursement tracé d'une vente annulée ; encaissements par période choisie dans l'application (l'API le permet) ; export Excel (Sprint 5).

## Tests
API : annulation (stock, dette, solde, double annulation, droits, vente d'un collègue), PDF (en-tête `%PDF`, nom de fichier, vente annulée, isolation), encaissements (par mode, par vendeur, ventes annulées exclues, filtre vendeur). Application : annulation avec motif, partage du PDF (octets et nom de fichier). Intégration : `live_ventes_test.dart`.
