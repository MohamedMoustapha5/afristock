# ABO — Payer et renouveler son abonnement

**Priorité** : M · **Statut** : implémenté (API, console, application) · **Code** : `AbonnementService`, `AbonnementController`, `ParametrePlateforme`, `RappelsAbonnement`, `RappelAbonnement` (e-mail), `features/abonnement/` (Flutter)

## Principe
L'entreprise **paie hors de l'application**, par MTN MoMo ou Orange Money, aux numéros d'AfriStock, en indiquant **sa référence** (`AFS-00042`). Elle envoie ensuite la capture du paiement par WhatsApp. L'équipe AfriStock vérifie le paiement et **prolonge l'abonnement depuis la console** : l'accès revient immédiatement.

Le paiement automatique (l'opérateur confirme lui-même et l'abonnement se prolonge seul) demande un contrat avec un agrégateur (CinetPay, NotchPay, Campay, Monetbil…). Il est prévu plus tard (voir « Limites »).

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
- `GET /api/v1/abonnement` (tout utilisateur connecté) : `abonnement` (`statut`, `plan`, `plan_code`, `date_fin`, `jours_restants`, `actif`), `plans` proposés (sans l'essai : `code`, `nom`, `prix_mensuel`, `max_utilisateurs`, `max_produits`), `paiement` (`entreprise`, `reference`, `momo`, `orange`, `whatsapp`, `instructions`).
- Abonnement expiré : `POST /auth/login` (mot de passe juste) et toute route protégée répondent **403** `code: compte_inactif` (compris par les anciennes versions de l'application), avec en plus `motif: abonnement_expire` et `abonnement` (même contenu que ci-dessus). Un mauvais mot de passe ne révèle rien.

## Limites
- Pas de paiement automatique : la vérification et la prolongation restent manuelles.
- Pas de facture d'abonnement générée par AfriStock.
- **Google Play et App Store** : vendre un abonnement *à l'intérieur* d'une application mobile peut imposer leur propre système de paiement (commission de 15 à 30 %). L'écran actuel donne des numéros et ne vend rien directement. Vérifiez les règles en vigueur au moment de publier, et faites de préférence payer depuis la version web ou par contact direct.

## Tests
- API : `AbonnementPaiementTest` (14 tests). Écran et référence, accès employé, refus de connexion avec les informations de paiement (et sans elles pour un mauvais mot de passe ou un compte suspendu), paliers 7/3/1/0 sans doublon, rattrapage d'un jour manqué, renouvellement, aucun rappel pour un abonnement résilié ou une entreprise suspendue, gérant sans e-mail, contenu de l'e-mail en français et en anglais, console (moyens de paiement, recherche par référence), lecture de la référence.
- Application : `test/abonnement_test.dart` (12 tests). Écran depuis Réglages, plans et prix, message WhatsApp, copie dans le presse-papiers, moyens absents, connexion expirée puis renouvellement, compte suspendu sans bouton, bandeau de l'accueil (paliers, vendeur exclu), notification, version anglaise.
- Captures : `tool/capture/capture_test.dart` (60 abonnement, 61 abonnement expiré, 62 accueil fin d'abonnement).
