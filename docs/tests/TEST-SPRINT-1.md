# Test manuel — Sprint 1 (API)

Lancer d'abord `.\serve.ps1` dans `afristock-api` (voir [DEMARRAGE](../DEMARRAGE.md)), puis utiliser Postman/Insomnia (base URL `http://127.0.0.1:8080/api/v1`, en-tête `Accept: application/json`).
Les étapes 1 à 10 ont été exécutées par Claude en HTTP réel sur PostgreSQL le 5 nov. 2026 : toutes conformes. L'étape 11 reste à vérifier à la main.

| # | Action | Résultat attendu |
|---|---|---|
| 1 | `POST /auth/register` avec nom d'entreprise, nom, téléphone `677 00 01 11`, mot de passe ≥ 8 (+ confirmation) | 201, `token`, rôle `proprietaire`, abonnement `essai` à J+14 |
| 2 | Même requête une 2ᵉ fois | 422 (téléphone déjà utilisé) |
| 3 | `POST /auth/login` avec `677000111` puis avec un mauvais mot de passe | 200 puis 401 |
| 4 | `GET /auth/me` sans jeton, puis avec | 401 puis 200 |
| 5 | `POST /employes` (jeton propriétaire) : rôle `vendeur` | 201 |
| 6 | Même requête avec rôle `magasinier` | 422 `limite_plan` (essai = 2 utilisateurs) |
| 7 | Connexion du vendeur, puis `GET /employes` avec son jeton | 403 `permission_refusee` |
| 8 | `PUT /employes/{id}` `{ "statut": "desactive" }` puis reconnexion du vendeur | 403 |
| 9 | `PUT /parametres` `{ "taux_tva": 18 }` puis `GET /parametres` | TVA = 18 |
| 10 | `PUT /parametres` `{ "taux_tva": 150 }` | 422 |
| 11 | Dans PostgreSQL, passer `abonnements.date_fin` à hier puis `GET /auth/me` | 403 |
