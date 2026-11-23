# NOT-01 — Notifications (stock bas, rupture, dette échue)

**Priorité** : M · **Sprint** : 5c · **Statut** : implémenté dans l'application ; **notifications push du téléphone : pas encore** (voir plus bas) · **Code** : `NotificationService`, `NotificationController`, table `notifications_app`, `lib/features/notifications/`

## Ce qui déclenche une notification
| Événement | Quand | Qui la reçoit |
|---|---|---|
| **Rupture** | un mouvement de stock (vente, casse, ajustement) fait passer le stock à 0 | utilisateurs avec droit sur les produits ou le stock (propriétaire, vendeur, magasinier) |
| **Stock bas** | le stock franchit le seuil d'alerte du produit (seuil 0 = pas d'alerte) | idem |
| **Dette échue** | une dette ouverte dont la vente date de plus de **30 jours** ; vérification chaque matin à 8 h (heure du Cameroun) | utilisateurs qui gèrent les dettes ou voient les clients (propriétaire, vendeur, comptable) |
| **Fin d'abonnement** | l'abonnement ou l'essai se termine dans 7, 3, 1 ou 0 jour(s) ; chaque matin à 8 h 05, avec un e-mail → [fiche](ABO-paiement-abonnement.md) | le propriétaire (`parametres.gerer`) |

Règles :
- On notifie **au franchissement** du seuil, pas à chaque vente : un stock qui reste bas ne répète pas l'alerte. Après un réapprovisionnement puis une nouvelle baisse, une nouvelle alerte est créée.
- Une dette échue n'est notifiée **qu'une fois** ; une dette soldée ou annulée ne l'est pas.
- Chaque destinataire a **sa propre copie** : lire une notification ne la marque pas lue pour les autres.
- Les notifications de plus de **90 jours** sont supprimées chaque nuit.
- Le serveur n'enregistre pas de texte, seulement un type et des données : l'application écrit le message dans la langue de l'utilisateur.

## API (utilisateur connecté, uniquement ses notifications)
- `GET /notifications` : les 30 dernières (`per_page` jusqu'à 100), plus le nombre de non lues.
- `GET /notifications/compteur` : nombre de non lues (pour le badge).
- `POST /notifications/{id}/lue` · `POST /notifications/lues` (toutes).
- Commandes : `php artisan afristock:dettes-echues [--jours=30]`, `php artisan afristock:purger-notifications`. Elles sont planifiées ; **en production il faut exécuter le planificateur Laravel chaque minute** (`* * * * * php artisan schedule:run`), sinon les dettes échues ne sont jamais détectées. En développement, lancer `php artisan afristock:dettes-echues` à la main.

## Application
- **Cloche** en haut de l'accueil avec un badge rouge (nombre de non lues, « 99+ » au-delà), actualisé toutes les 60 secondes, après un mouvement de stock et quand on tire l'accueil pour rafraîchir.
- **Centre de notifications** : liste (non lues sur fond bleu avec un point), date relative (« Il y a 5 min »), toucher une notification la marque lue et ouvre la **fiche du produit** ou du **client** concerné ; bouton « Tout marquer comme lu » ; tirer pour rafraîchir.

## Notifications push (téléphone) : pas encore fait
Recevoir une alerte application fermée demande un projet **Firebase Cloud Messaging** (compte Google, fichiers de configuration Android et iOS) que je ne peux pas créer à votre place. Tout est prêt pour l'ajouter : même événements, même destinataires ; il restera à enregistrer le jeton de l'appareil à la connexion et à envoyer le message au moment où la notification est créée. Dites-moi quand le projet Firebase existe.

## Pas encore fait
Le délai d'échéance est réglable (voir [CLI-delai-de-dette.md](CLI-delai-de-dette.md)). Reste : choix des types de notification par utilisateur ; notification d'abonnement qui expire (Sprint 6).

## Tests
API : `NotificationsTest` (14 tests : franchissement des seuils, pas de doublon, réapprovisionnement, seuil 0, destinataires par rôle, dettes échues, idempotence, dette soldée, lecture et compteur, confidentialité entre utilisateurs, isolation entre entreprises, purge). Application : `notifications_test.dart`. Intégration : `live_notifications_test.dart`.
