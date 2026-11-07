# Test manuel — Sprint 1 (application mobile)

## Lancer
1. API : dans `afristock-api`, `.\serve.ps1` (laisser ouvert).
2. App, dans un autre terminal :
   ```powershell
   cd afristock
   flutter run -d chrome      # le plus simple ; ou -d windows
   ```
   Aucun émulateur Android n'est installé sur ce PC. Pour un vrai téléphone Android : branchez-le, activez le débogage USB, puis `flutter run --dart-define=API_URL=http://<IP du PC>:8080/api/v1`.

## Scénario
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Premier lancement | écran « Connexion » |
| 2 | Appuyer sur « Se connecter » sans rien saisir | messages rouges sous les deux champs |
| 3 | « Créer mon entreprise », mot de passe `abc` | « Au moins 8 caractères » |
| 4 | Remplir correctement (téléphone ou e-mail), valider | accueil : « Bonjour <nom> », rôle Propriétaire, « Essai gratuit — Encore 14 jours » |
| 5 | Fermer et relancer l'app | accueil direct, sans reconnexion |
| 6 | Déconnexion (icône en haut à droite) | retour à la connexion |
| 7 | Se reconnecter avec le même identifiant | accueil |
| 8 | Se connecter avec un mauvais mot de passe | « Identifiants invalides. » |
| 9 | Créer une entreprise avec le même téléphone/e-mail | erreur « déjà utilisé » sous le champ |
| 10 | Arrêter le serveur, relancer l'app | écran « Impossible de joindre le serveur » + Réessayer ; relancer le serveur puis Réessayer → accueil |
