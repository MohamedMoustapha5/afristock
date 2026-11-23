# ADM-01, ADM-02, ADM-03 — Console d'administration

**Priorité** : M · **Sprint** : 6a · **Statut** : implémenté · **Code** : `app/Filament/` (Filament 4), `AdminPanelProvider`, `User::canAccessPanel`, commande `afristock:creer-admin`

## Accès
- Adresse : **`http://127.0.0.1:8080/admin`** en développement (même serveur que l'API), `https://<votre-domaine>/admin` en production.
- Réservée à l'**équipe AfriStock** (`is_platform_admin`). Un compte d'entreprise (propriétaire, vendeur…) ne peut pas s'y connecter : le formulaire le refuse, et l'adresse directe répond « interdit ». À l'inverse, un administrateur ne peut pas utiliser l'application mobile.
- Compte de développement (créé par le jeu de démonstration) : `admin@afristock.test` / `admin12345`.
- Créer un administrateur (production comprise) : `php artisan afristock:creer-admin adresse@exemple.com "Nom"` (le mot de passe est demandé, 8 caractères minimum).

## Entreprises (ADM-01)
Liste avec recherche : entreprise, état du compte (Active / Suspendue), plan, état de l'abonnement (Essai, Actif, En retard, Expiré), date de fin, nombre d'utilisateurs et de produits, date d'inscription ; filtre par état.
- **Suspendre** : tous les utilisateurs de l'entreprise sont refusés **immédiatement** (l'application les ramène à la connexion avec le message « compte suspendu »). Rien n'est supprimé. **Réactiver** annule la suspension.
- **Modifier** : nom, téléphone, adresse, NIU.
- **Pas de suppression** d'entreprise depuis la console : elle effacerait tout son historique. On suspend.
- Pas de création : une entreprise s'inscrit depuis l'application.
- Chaque suspension, réactivation et changement d'abonnement est inscrit au **journal d'activité** de l'entreprise (avec l'administrateur qui l'a fait).

## Abonnements (ADM-02)
Action **Abonnement** sur chaque entreprise : choisir le **plan**, le **statut** (essai, actif, en retard, suspendu, expiré, résilié), la **date de fin** et le mode de paiement. On modifie l'abonnement en cours, sans en empiler un nouveau. Le changement est appliqué tout de suite : limites du nouveau plan, accès refusé si la date de fin est passée.

## Plans (ADM-02) et essai gratuit (ADM-03)
Menu **Plans d'abonnement** : créer et modifier les plans : nom, prix mensuel, limites d'**utilisateurs** et de **produits** (vide = illimité), « proposé aux entreprises ».
- Le **code** d'un plan est unique et non modifiable.
- **Durée de l'essai gratuit** : champ « Durée de l'essai gratuit » du plan **essai** (14 jours par défaut). Les inscriptions suivantes l'utilisent ; les essais déjà en cours ne changent pas.
- Le plan d'essai et les plans déjà utilisés ne peuvent pas être supprimés (on les désactive).

## Tableau de bord
Entreprises actives et suspendues, abonnements payants et essais en cours, abonnements qui expirent sous 7 jours, nombre et montant des ventes des 30 derniers jours (toutes entreprises).

## Pas encore fait
Encaissement automatique des abonnements : les numéros MoMo/Orange Money, la référence `AFS-…` et les rappels existent, mais la vérification du paiement et la prolongation restent manuelles ([fiche](ABO-paiement-abonnement.md)). Facture d'abonnement ; consultation du détail des utilisateurs d'une entreprise.
*(Fait depuis : rappels par e-mail et notification avant expiration ; double authentification de la console, obligatoire en production.)*

## Tests
`ConsoleAdminTest` (23 tests) : accès (connexion, compte d'entreprise refusé, administrateur désactivé, administrateur sans accès à l'API), liste et recherche, suspension et réactivation avec effet immédiat sur l'API, journal, absence de suppression, changement de plan et limites appliquées, abonnement expiré, validation, plans (création, code unique et non modifiable, suppression interdite), durée de l'essai, tableau de bord, commande de création d'administrateur.
