# PAR-01 / PAR-02 / PAR-03 — Paramètres de l'entreprise

**Priorité** : M · **Sprint** : 1 · **Statut** : implémenté · **Code** : `ParametreController`

## Endpoints (permission `parametres.gerer`, donc propriétaire)
- `GET /api/v1/parametres` → `{ entreprise{nom, adresse, telephone, niu, devise, logo}, parametres{taux_tva, prefixe_facture, modele_facture, mentions_legales, seuil_alerte_defaut} }`
- `PUT /api/v1/parametres` → mise à jour partielle (seuls les champs envoyés changent), renvoie le même format.

## Validation
`nom` obligatoire s'il est envoyé · `devise` = `XAF` uniquement (V1) · `taux_tva` entre 0 et 100 (défaut 19,25) · `prefixe_facture` alphanumérique, ≤ 10 car. · `seuil_alerte_defaut` ≥ 0.

## Utilisation par les sprints suivants
- `taux_tva`, `prefixe_facture`, `mentions_legales` : ventes et factures PDF (Sprint 3).
- `seuil_alerte_defaut` : valeur proposée à la création d'un produit (Sprint 2).

## Pas encore fait
**Logo** (PAR-01) : fait, voir [MED-photos-et-logo.md](MED-photos-et-logo.md).

## Tests
`EmployesEtParametresTest` : modification, bornes de TVA, devise refusée, accès refusé à un vendeur, isolation entre entreprises.
