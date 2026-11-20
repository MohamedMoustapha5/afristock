# UTI-03 / UTI-04 / UTI-05 — Rôles, permissions, employés, journal

**Priorité** : M (UTI-05 : S) · **Sprint** : 1 · **Statut** : implémenté · **Code** : `EmployeController`, `EnsurePermission`, `App\Support\Permissions`, `JournalActivite`

## Rôles et permissions
Quatre rôles système sont créés pour chaque entreprise (table `roles`, permissions en JSON) :

| Rôle | Permissions |
|---|---|
| Propriétaire | `*` (tout) |
| Vendeur / Caissier | produits.voir, ventes.creer/voir/annuler, clients.voir/gerer, dettes.gerer |
| Magasinier | produits.voir/gerer, stock.gerer, fournisseurs.gerer |
| Comptable | ventes.voir, clients.voir, dettes.gerer, rapports.voir/exporter |

Les permissions `parametres.gerer` et `utilisateurs.gerer` appartiennent au seul propriétaire (via `*`).
Une route se protège avec `->middleware('permission:code')` ; sans la permission : `403` avec `code: permission_refusee`.
Le catalogue est dans `app/Support/Permissions.php` ; les sprints suivants y ajoutent leurs routes, pas de nouveau mécanisme.

## Gestion des employés (propriétaire uniquement)
| Méthode | URL | Effet |
|---|---|---|
| GET | `/api/v1/employes` | liste des utilisateurs de l'entreprise |
| POST | `/api/v1/employes` | crée un employé (`nom`, `email` ou `telephone`, `password` ≥ 8, `role` ∈ vendeur/magasinier/comptable) |
| PUT | `/api/v1/employes/{id}` | modifie nom, contacts, mot de passe, rôle, `statut` (`actif`/`desactive`) |

Règles :
- **Limite du plan** : au-delà de `max_utilisateurs` (utilisateurs actifs), `422` + `code: limite_plan`. Essai gratuit = 2.
- On ne peut pas créer de second « propriétaire » ni attribuer un rôle inconnu.
- Le **propriétaire ne peut pas être désactivé** ni changer de rôle ; on ne peut pas désactiver son propre compte.
- **Désactiver** un employé révoque tous ses jetons immédiatement et bloque sa reconnexion ; le réactiver (`statut: actif`) rétablit l'accès.
- Un employé d'une autre entreprise est introuvable (`404`) : isolation multi-tenant (NF-04).

## Journal d'activité (UTI-05)
Table `journal_activite` (qui, quoi, quand, détails). Actions enregistrées au Sprint 1 : `inscription`, `connexion`, `employe_cree`, `employe_modifie`, `parametres_modifies`. Chaque sprint ajoutera ses actions via `JournalActivite::enregistrer(...)`. Consultation : `GET /journal` et écran Plus → Journal d'activité, voir [JOU-journal-activite.md](JOU-journal-activite.md).

## Tests
`EmployesEtParametresTest` : création/liste, refus d'un vendeur, rôles interdits, limite du plan, désactivation + jetons révoqués, protection du propriétaire, isolation entre entreprises, journal.
