# UTI-02 (suite) — Mot de passe oublié

**Priorité** : M · **Statut** : implémenté · **Code** : `MotDePasseController`, `CodeReinitialisation` (e-mail), `lib/features/auth/mot_de_passe_oublie_page.dart`

## Parcours
1. Sur l'écran de connexion, « Mot de passe oublié ? ».
2. L'utilisateur saisit son e-mail ou téléphone : le serveur envoie un **code à 6 chiffres par e-mail**, valable **15 minutes**.
3. Il saisit le code, un nouveau mot de passe (8 caractères minimum) et sa confirmation.
4. Le mot de passe change, **toutes les sessions ouvertes sont fermées** et il se reconnecte.

## API
- `POST /auth/mot-de-passe-oublie` `{identifiant}` : limité à 5 demandes par minute. Réponse **identique** que le compte existe ou non (aucune fuite sur les comptes existants).
- `POST /auth/reinitialiser-mot-de-passe` `{identifiant, code, password, password_confirmation}` : limité à 10 essais par minute.

## Sécurité
- Le code est **haché** en base (jamais stocké en clair) et **à usage unique**.
- **5 essais ratés** détruisent le code : il faut en redemander un.
- Un code expiré, faux ou inconnu donne le même message (`code_invalide`).
- Un compte désactivé ne reçoit pas de code.
- Le changement est inscrit au journal d'activité.

## Comptes sans e-mail
Un compte créé avec un téléphone seul ne peut pas recevoir de code (pas de SMS en V1). L'écran l'explique : l'employé demande à son responsable de **changer son mot de passe depuis Réglages › Équipe**. Un propriétaire sans e-mail devrait ajouter un e-mail à son compte (à prévoir) ou contacter AfriStock.

## En développement
Le serveur écrit les e-mails dans `afristock-api/storage/logs/laravel.log` (`MAIL_MAILER=log`) : on y lit le code. En production, renseigner `MAIL_MAILER=smtp` et les paramètres SMTP dans `.env`.

## Tests
API : `MotDePasseEtLangueTest` (code envoyé puis mot de passe changé, code haché et à usage unique, réponse identique pour compte inconnu ou sans e-mail, compte désactivé, 5 essais, expiration, sessions fermées, validation, e-mail dans la langue demandée). Application : `mot_de_passe_oublie_test.dart`.
