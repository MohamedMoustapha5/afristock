# Test manuel — Langues et mot de passe oublié

## Préparation
- Relancer **complètement** l'application : `flutter pub get` puis `flutter run -d chrome` (F5 ne suffit pas).
- API : dans `afristock-api`, `php artisan migrate` (nouvelle colonne), puis `.\serve.ps1`. Si le serveur tournait déjà, l'arrêter et le relancer (le fichier `.env` a changé : langue par défaut `fr`).

## Langues
1. Écran de connexion : icône de langue en haut à droite → **English**. Tout passe en anglais immédiatement ; revenir en **Français**.
2. Rechargez la page (F5) : la langue choisie est conservée.
3. Connectez-vous (`gerant@demo.afristock.test` / `demo12345`) en anglais : parcourez Home, Sales, Customers, Products, Settings, Reports. Vérifiez les montants (`13,500 FCFA`), les rôles (Owner), les boutons.
4. Faites une vente en anglais, ouvrez le reçu et partagez le PDF : la **facture est en anglais** (Invoice / Receipt, Balance due…).
5. Rapports → exportez en Excel et en PDF en anglais : titres et colonnes en anglais ; repassez en français : tout redevient français.
6. Provoquez une erreur serveur (par exemple vendre plus que le stock) : le message est dans la langue choisie.

## Mot de passe oublié
1. Connexion → « Mot de passe oublié ? ». Saisissez `gerant@demo.afristock.test` → « Envoyer le code ».
2. Ouvrez `afristock-api/storage/logs/laravel.log` : l'e-mail est écrit à la fin, avec le **code à 6 chiffres**.
3. Saisissez un mauvais code : message « Code invalide ou expiré ». Après 5 essais ratés, redemandez un code (« Renvoyer un code »).
4. Saisissez le bon code et un nouveau mot de passe (8 caractères) : retour à la connexion avec confirmation. L'ancien mot de passe est refusé, le nouveau accepté.
5. Remettez `demo12345` pour la suite (même parcours).
6. Saisissez un e-mail qui n'existe pas : **même message** que pour un compte réel (c'est voulu).

Dites « validé » ou listez ce qui ne va pas.
