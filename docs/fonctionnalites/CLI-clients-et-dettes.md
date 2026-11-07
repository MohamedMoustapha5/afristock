# CLI-01, CLI-02, CLI-03 — Clients, historique d'achats, dettes

**Priorité** : M · **Sprint** : 4 · **Statut** : implémenté · **Code** : `ClientController`, `DetteController`, modèles `Client` / `Dette`, écrans `lib/features/clients/`

## Clients (CLI-01)
- `GET /clients?q=&debiteurs=1&page=` : liste paginée de l'entreprise, recherche sur le nom **et** le téléphone. `debiteurs=1` ne garde que ceux qui doivent de l'argent, du plus gros débiteur au plus petit.
- `POST /clients` et `PUT /clients/{id}` : nom obligatoire ; téléphone (nettoyé, par exemple « 699 00 11 22 » devient `699001122`) et adresse facultatifs. Permission `clients.gerer` (propriétaire et vendeur).
- `GET /clients` et la fiche demandent `clients.voir` (propriétaire, vendeur, comptable). Le magasinier n'a pas d'onglet Clients.

## Historique des achats (CLI-02)
- `GET /clients/{id}` : fiche avec nombre d'achats, total acheté, dernière vente (ventes annulées exclues), **dettes ouvertes** et remboursements reçus.
- `GET /clients/{id}/ventes` : toutes les ventes du client, annulées comprises (barrées). L'historique est complet pour qui a `clients.voir`, mais le **détail** d'une vente ne s'ouvre que pour son auteur, le propriétaire et le comptable (règle `ventes.voir_toutes`).

## Solde et dettes (CLI-03)
- Chaque vente à crédit ou partiellement payée crée une **dette** au nom du client.
- Règle d'or, testée : `solde_dette du client = somme des restes à payer de ses dettes ouvertes`.
- `GET /dettes` (dettes ouvertes) et `GET /dettes/resume` : total à recevoir, nombre de débiteurs, nombre de dettes.
- L'annulation d'une vente annule sa dette et diminue le solde.

## Écrans
- **Onglet Clients** : carte « À recevoir » (total), recherche, filtre Tous / Qui doivent, cartes colorées pour les débiteurs, bouton « Client » (si droit de gestion).
- **Fiche client** : solde en grand, bouton « Encaisser un remboursement », dettes à régler avec barre d'avancement, remboursements reçus, historique des achats.
- **Accueil** : carte « À recevoir » (pour qui voit les clients), un appui ouvre la liste filtrée sur les débiteurs. Elle disparaît quand plus rien n'est dû.
- Le choix du client dans la caisse utilise le même dépôt de données que l'onglet Clients.

## Pas encore fait
Relances automatiques par SMS/WhatsApp ; plafond de crédit par client ; suppression d'un client ; échéance des dettes.

## Tests
API : `ClientsEtDettesTest` (création, recherche, isolation entre entreprises, droits, solde = somme des dettes). Application : `clients_test.dart` (liste, filtre, recherche, fiche, droits par rôle, formulaire). Intégration : `live_clients_test.dart`.
