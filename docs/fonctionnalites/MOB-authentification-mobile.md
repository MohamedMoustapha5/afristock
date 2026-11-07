# Application mobile — authentification (UTI-01, UTI-02)

**Sprint** : 1 · **Statut** : implémenté · **Code** : `afristock/lib/` (Flutter, Riverpod, go_router, Dio)

## Écrans
| Écran | Route | Rôle |
|---|---|---|
| Connexion | `/connexion` | e-mail ou téléphone + mot de passe, bouton afficher/masquer |
| Création d'entreprise | `/inscription` | nom de l'entreprise, nom, e-mail **ou** téléphone, mot de passe (≥ 8) |
| Accueil (provisoire) | `/` | nom, rôle, entreprise, plan et jours restants, bouton de déconnexion |
| Chargement / erreur réseau | `/chargement`, `/erreur` | pendant la vérification de la session ; bouton « Réessayer » |

L'accueil sera remplacé par le tableau de bord au Sprint 5.

## Comportements
- **Validation locale** avant tout appel (champs vides, mot de passe trop court).
- **Erreurs de l'API** : message général (ex. « Identifiants invalides. ») ou message sous le champ concerné (ex. numéro déjà utilisé). Un e-mail ou un téléphone saisi dans le champ unique est envoyé dans le bon champ de l'API (`@` → e-mail).
- **Jeton** stocké dans le Keychain / Keystore (`flutter_secure_storage`), ajouté automatiquement à chaque requête.
- **Au démarrage** : le jeton est revalidé (`/auth/me`).
  - valide → accueil directement, sans se reconnecter ;
  - refusé (401, compte désactivé, entreprise suspendue, abonnement expiré) → jeton effacé, retour à la connexion ;
  - serveur injoignable → écran « Réessayer », le jeton est **conservé** (une coupure ne déconnecte pas).
- **Déconnexion** : le jeton est révoqué côté serveur ; si le réseau est coupé, la déconnexion se fait quand même localement.
- Le routeur redirige tout seul : non connecté → connexion ; connecté → accueil.

## Adresse de l'API
Par défaut : `http://10.0.2.2:8080/api/v1` sur émulateur Android, `http://127.0.0.1:8080/api/v1` ailleurs.
Sur un vrai téléphone : `flutter run --dart-define=API_URL=http://<IP du PC>:8080/api/v1` (même Wi-Fi).

## Pas encore fait
Mode hors-ligne (Sprint 6), connexion biométrique/PIN (UTI-07, priorité S), mot de passe oublié (voir UTI-02), écrans de gestion des employés et des paramètres (l'API existe, les écrans viennent avec le premier module qui en a besoin).

## Tests
- `flutter test` : 14 tests (connexion, validation, erreurs API, inscription, restauration de session, jeton expiré, réseau coupé, déconnexion, modèle `Session`).
- `test/live_api_test.dart` : même parcours contre la vraie API (`--dart-define=API_LIVE=http://127.0.0.1:8080/api/v1`), ignoré par défaut.
