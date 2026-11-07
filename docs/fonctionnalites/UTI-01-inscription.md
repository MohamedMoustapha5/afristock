# UTI-01 — Inscription d'une entreprise

**Priorité** : M · **Sprint** : 1 · **Statut** : implémenté (API) · **Code** : `AuthController::register`

## Rôle
Un futur gérant crée en une seule étape son entreprise et son compte propriétaire, et démarre un essai gratuit.

## Endpoint
`POST /api/v1/auth/register` (public, limité à 10 requêtes/minute)

| Champ | Règle |
|---|---|
| `entreprise_nom` | obligatoire, ≤ 150 car. |
| `niu` | optionnel |
| `nom` | obligatoire (nom du propriétaire) |
| `email` | requis si pas de `telephone`, unique |
| `telephone` | requis si pas d'`email`, unique ; espaces, points et tirets retirés (`6 77 12-34 56` → `677123456`) |
| `password` + `password_confirmation` | min. 8 caractères |

Réponse `201` : `{ token, user, entreprise, abonnement }`. Erreurs : `422` (validation, doublon).

## Ce qui est créé (dans une seule transaction)
1. `entreprises` (devise XAF, statut `active`)
2. `parametres` par défaut (TVA 19,25 %, préfixe facture `FAC`, seuil d'alerte 5)
3. Les 4 rôles système de l'entreprise (Propriétaire, Vendeur, Magasinier, Comptable)
4. Un abonnement `essai` sur le plan « Essai gratuit » (14 jours, configurable via `plans_abonnement.duree_essai_jours`)
5. Le compte propriétaire (rôle `proprietaire`)
6. Une ligne dans le journal d'activité (`inscription`)

Si une étape échoue, rien n'est créé.

## Limites actuelles
- La vérification par code e-mail/SMS du diagramme de séquence n'est pas implémentée (non classée M au CDC ; fournisseur SMS à choisir).
- Le plan `essai` doit exister (`php artisan db:seed`), sinon l'inscription échoue.

## Tests
`AuthTest` : création complète, inscription par téléphone, doublons et validation.
