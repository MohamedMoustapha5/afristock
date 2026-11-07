# UTI-02 — Connexion, déconnexion, profil

**Priorité** : M · **Sprint** : 1 · **Statut** : implémenté sauf « mot de passe oublié » · **Code** : `AuthController`, `EnsureCompteActif`

## Endpoints
| Méthode | URL | Accès | Rôle |
|---|---|---|---|
| POST | `/api/v1/auth/login` | public (10/min) | connexion |
| POST | `/api/v1/auth/logout` | jeton | révoque le jeton courant |
| GET | `/api/v1/auth/me` | jeton | profil, rôle, permissions, entreprise, abonnement |

## Connexion
Corps : `{ "identifiant": "<email ou téléphone>", "password": "..." }`.
L'e-mail est insensible à la casse ; le téléphone est normalisé comme à l'inscription.
Réponse `200` : `{ token, user{role{permissions}}, entreprise, abonnement }`.
Le client mobile envoie ensuite `Authorization: Bearer <token>` et stocke le jeton dans Keychain/Keystore (NF-03).

| Cas | Code HTTP | `code` |
|---|---|---|
| Identifiants faux (utilisateur inconnu ou mauvais mot de passe, même message) | 401 | `identifiants_invalides` |
| Compte employé désactivé | 403 | `compte_inactif` |
| Entreprise suspendue | 403 | `compte_inactif` |
| Abonnement expiré | 403 | `compte_inactif` |

Toutes les routes métier passent par le middleware `compte.actif` : un compte désactivé, une entreprise suspendue ou un abonnement expiré sont bloqués **à chaque requête**, pas seulement à la connexion.
Un abonnement donne accès s'il est `essai`, `actif` ou `en_retard` et que sa `date_fin` n'est pas dépassée.

## Sécurité
Mots de passe hachés (bcrypt), jamais renvoyés par l'API ; jetons Sanctum ; limitation de débit sur login/inscription ; `derniere_connexion` et journal mis à jour.

## Pas encore fait
**Mot de passe oublié** (UTI-02) : nécessite un canal d'envoi (e-mail SMTP ou SMS). À traiter dès que ce canal est choisi.

## Tests
`AuthTest` : connexion e-mail/téléphone, mauvais mot de passe, accès sans jeton, logout, abonnement expiré, entreprise suspendue, absence du mot de passe dans les réponses.
