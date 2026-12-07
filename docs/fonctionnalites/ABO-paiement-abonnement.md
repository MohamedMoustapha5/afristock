# ABO — Payer et renouveler son abonnement

**Priorité** : M · **Statut** : implémenté (paiement manuel et SasPay) · **Code** : `AbonnementService`, `PaiementAbonnementController`, `SasPayService`, `RappelsAbonnement`, `features/abonnement/` (Flutter)

## Principe
L'entreprise peut payer automatiquement avec la page de checkout hébergée de **SasPay** (Mobile Money ou carte), ou continuer à payer manuellement par MTN MoMo / Orange Money. Les clés SasPay restent exclusivement dans l'environnement du backend.

Pour SasPay, AfriStock crée le checkout depuis Laravel à partir du prix du plan stocké en base, puis vérifie l'état auprès de l'API SasPay avant de prolonger l'abonnement. Le retour visuel de la page de paiement ne suffit jamais à confirmer un paiement. Un propriétaire dont l'abonnement est expiré reçoit après connexion un jeton temporaire (1 heure), strictement limité à l'achat et à la vérification d'un renouvellement.

## Configuration SasPay
- Dans `afristock-api/.env`, renseigner `SASPAY_ENV=sandbox` et `SASPAY_API_KEY=sk_test_...` depuis le compte **Sandbox** SasPay (distinct du compte Live).
- Exécuter `php artisan migrate`, puis `php artisan config:clear` (ou redémarrer le service si la configuration est mise en cache).
- Les prix des plans sont actuellement à `0` dans les données initiales : les fixer dans la console **Plans et abonnements** avant de pouvoir les acheter (aucun tarif commercial n'est inventé par l'intégration).
- Connecter une entreprise avec un **propriétaire** qui possède une adresse e-mail et choisir un plan payant. SasPay reçoit le montant et la devise du backend, puis l'application ouvre `checkout_url`.
- Après la validation Mobile Money/carte, revenir dans AfriStock et toucher **J'ai payé — vérifier**. Le serveur lit le statut réel (`GET /checkout-sessions/{id}/status/`) et ne renouvelle qu'une seule fois si la transaction est `SUCCESS`. Une tâche serveur répète cette vérification toutes les cinq minutes si l'application est fermée.
- Valider en Sandbox avec un numéro de test terminé par `0` (succès), `1` (échec) ou `9` (reste en attente).
- Quand les essais sont terminés, basculer explicitement sur `SASPAY_ENV=live` et remplacer la clé par `sk_live_...`. La base d'API est sélectionnée par `SASPAY_ENV`; les clés ne déterminent pas l'environnement.
- **Ne jamais** mettre la clé dans Flutter, dans une variable `--dart-define`, dans Git, ni dans les journaux. Ne pas partager les clés par chat. Régénérer la clé dans SasPay si elle a été exposée.
- Aucun webhook n'est requis : l'accès est accordé uniquement après vérification serveur du statut SasPay, depuis l'application ou la tâche de réconciliation. Le planificateur Laravel (`schedule:run` chaque minute, voir [DEPLOIEMENT](../DEPLOIEMENT.md)) doit tourner en production pour la réconciliation automatique.

## Console (équipe AfriStock)
- **Plans et abonnements → Moyens de paiement** : numéro MTN MoMo et nom du titulaire, numéro Orange Money et nom du titulaire, numéro WhatsApp pour les preuves, précisions libres (par exemple « prolongé sous 24 h »). Tant qu'aucun numéro n'est saisi, la page affiche un avertissement et l'application dit « Paiement bientôt disponible ».
- **Entreprises** : la référence `AFS-00042` s'affiche sous le nom. La recherche accepte le nom **ou** la référence, sous la forme `AFS-00042`, `afs42` ou `42`.
- **Prolonger après un paiement** : Entreprises → la ligne → **Abonnement** → plan, statut « Actif », nouvelle date de fin, mode de paiement (par exemple `MoMo 12/12`). L'action est inscrite au journal de l'entreprise.
- **Prix des plans** : Plans et abonnements → *Modifier le plan*. Un plan à **0 FCFA** s'affiche « Prix sur demande » dans l'application.

## Application
- **Plus → Mon abonnement** (tous les rôles) :
  - état : plan, « Valable jusqu'au … · Encore N jours », pastille Essai / Actif / En retard / Expiré ;
  - choix du plan : prix par mois et limites ; le plan en cours est choisi par défaut ;
  - **Comment payer** en 4 étapes : montant à envoyer et numéros MoMo et Orange Money (bouton Copier), référence à indiquer (Copier), bouton **Envoyer sur WhatsApp**, puis « prolongé dès vérification » avec les précisions de la console.
- Le bouton WhatsApp ouvre `wa.me` avec un message déjà rempli : entreprise, référence et plan choisi.
- **Abonnement expiré** : la connexion est refusée, mais l'écran de connexion affiche **Renouveler mon abonnement**, qui ouvre le même écran sans session. Les informations sont jointes à la réponse de refus. Un compte **suspendu** par AfriStock n'a pas ce bouton : payer ne suffit pas, il faut contacter AfriStock.
- **Accueil** : bandeau orange « Votre abonnement se termine dans N jours » les **7 derniers jours**, visible du seul gérant (permission `parametres.gerer`). Il ouvre l'écran Abonnement.

## Rappels avant la fin
Chaque matin à 8 h 05 (heure de Douala), la commande `afristock:rappels-abonnement` prévient le gérant de chaque entreprise dont l'abonnement ou l'essai se termine **dans 7, 3 et 1 jour(s), puis le jour même**. Il reçoit une notification dans l'application (qui ouvre l'écran Abonnement) et un **e-mail** s'il a une adresse : numéros, référence et marche à suivre.
- Chaque rappel n'est envoyé **qu'une fois** par échéance. Si la tâche n'a pas tourné un jour, le lendemain envoie le rappel du palier atteint, et un seul.
- Après un renouvellement (nouvelle date de fin), la nouvelle échéance a ses propres rappels.
- Pas de rappel pour une entreprise suspendue, un abonnement résilié ou déjà expiré.
- En production, le planificateur doit tourner chaque minute (`schedule:run` dans le cron, voir [DEPLOIEMENT](../DEPLOIEMENT.md)), et l'envoi d'e-mails doit être configuré.

## API
- `GET /api/v1/abonnement` (tout utilisateur connecté) : `abonnement` (`statut`, `plan`, `plan_code`, `date_fin`, `jours_restants`, `actif`), `plans` proposés (sans l'essai : `code`, `nom`, `prix_mensuel`, `max_utilisateurs`, `max_produits`), `paiement` (`entreprise`, `reference`, `momo`, `orange`, `whatsapp`, `instructions`, `saspay_disponible`, `saspay_autorise`).
- `POST /api/v1/abonnement/paiements` (`plan`) : crée une session SasPay avec les tarifs configurés côté serveur. Réservé au propriétaire.
- `GET /api/v1/abonnement/paiements/{uuid}` : vérifie la session SasPay et active le plan après confirmation réelle; requête idempotente.
- `afristock:verifier-paiements-abonnement` : réconcilie les paiements en attente toutes les cinq minutes (en production, exécuter `schedule:run` chaque minute).
- À la connexion d'un propriétaire dont l'abonnement est expiré, le `403` inclut `jeton_renouvellement` (1 h, accès limité à l'abonnement et au renouvellement; aucun jeton de session standard n'est délivré).
- Abonnement expiré : `POST /auth/login` (mot de passe juste) et toute route protégée répondent **403** `code: compte_inactif` (compris par les anciennes versions de l'application), avec en plus `motif: abonnement_expire` et `abonnement` (même contenu que ci-dessus). Un mauvais mot de passe ne révèle rien.

## Limites
- Les paiements manuels demandent encore une vérification et une prolongation manuelles.
- Pas de facture d'abonnement générée par AfriStock.
- **Google Play et App Store** : vendre un abonnement *à l'intérieur* d'une application mobile peut imposer leur propre système de paiement (commission de 15 à 30 %). L'écran actuel donne des numéros et ne vend rien directement. Vérifiez les règles en vigueur au moment de publier, et faites de préférence payer depuis la version web ou par contact direct.

## Tests
- API : `AbonnementPaiementTest` et `SasPayAbonnementTest` (17 tests). Écran et référence, rappels, console, checkout au tarif serveur, vérification autoritaire et idempotente, renouvellement depuis un jeton limité, réconciliation planifiée et refus d'une clé SasPay dans le mauvais environnement.
- Application : `test/abonnement_test.dart` (14 tests). Écran depuis Réglages, plans et prix, paiement SasPay et vérification, jeton de renouvellement temporaire, paiement manuel WhatsApp, copie, compte suspendu, bandeau et notifications, version anglaise.
- Captures : `tool/capture/capture_test.dart` (60 abonnement, 61 abonnement expiré, 62 accueil fin d'abonnement).
