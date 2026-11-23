# Plan de développement AfriStock — suivi d'avancement

*Dernière mise à jour : 20 novembre 2026.*

**Légende** : `[x]` fait, testé et documenté · `[ ]` à faire.
Une exigence est **complète** quand elle existe dans l'API **et** dans l'application, avec tests automatiques et documentation. Quand il ne manque qu'une partie, la partie faite est cochée et le reste est listé à part, sur sa propre ligne.

## Vue d'ensemble

| # | Sprint | Contenu | Avancement | Votre test manuel |
|---|---|---|---|---|
| 1 | Socle | API, PostgreSQL, Flutter, authentification, rôles, employés, paramètres | **terminé** (reliquats ci-dessous) | validé (+ écrans Équipe et Paramètres à tester) |
| 2 | Stock | Produits, catégories, mouvements de stock, alertes | **terminé** (reliquats ci-dessous) | à faire → [TEST-SPRINT-2](tests/TEST-SPRINT-2.md) |
| 3 | Ventes | Ventes, paiements, factures PDF, annulations | **terminé** (reliquats ci-dessous) | à faire → [TEST-SPRINT-3](tests/TEST-SPRINT-3.md) |
| 4 | Clients | Clients, dettes, remboursements | **terminé** | validé → [TEST-SPRINT-4](tests/TEST-SPRINT-4.md) |
| 5 | Pilotage | Tableau de bord (5a), rapports et exports (5b), notifications (5c) | **terminé** (push : reliquat) | 5a, 5b validés → [5A](tests/TEST-SPRINT-5A.md), [5B](tests/TEST-SPRINT-5B.md) ; 5c à faire → [5C](tests/TEST-SPRINT-5C.md) |
| 6 | Finalisation | Hors-ligne et synchronisation, console d'administration, abonnements, durcissement | à faire | — |

**Exigences prioritaires (« M ») du MVP : 38 au total.** Complètes : **34** · partielles (il manque un détail précis, listé plus bas) : **4** · pas commencées : **0**.
Les 4 partielles : STK-01 (photo du produit), PAR-01 et VEN-04 (logo de l'entreprise), VEN-06 (période et détail par vendeur dans l'application).

Méthode à chaque sprint : migrations + API + écrans → tests automatiques (je les lance) → documentation → **vous testez** avec le scénario fourni → on valide avant de continuer.

---

## Sprint 1 — Socle ✔
- [x] Projet API Laravel 13 + PostgreSQL 17 + Sanctum ; projet Flutter (Riverpod, go_router, Dio)
- [x] Script de lancement `serve.ps1` (contourne le bug PHP/WAMP)
- [x] **UTI-01** Inscription d'une entreprise (entreprise, paramètres, 4 rôles, essai gratuit 14 jours) — [fiche](fonctionnalites/UTI-01-inscription.md)
- [x] **UTI-02** Connexion e-mail ou téléphone, déconnexion, profil, blocage si compte/abonnement refusé — [fiche](fonctionnalites/UTI-02-connexion.md)
  - [x] Mot de passe oublié par code e-mail → [fiche](fonctionnalites/UTI-02b-mot-de-passe-oublie.md)
- [x] **UTI-03** Rôles et permissions (Propriétaire, Vendeur, Magasinier, Comptable) — [fiche](fonctionnalites/UTI-03-04-roles-et-employes.md)
- [x] **UTI-04** Employés : création, modification, désactivation, limite du plan (API **et écran Équipe**) — [fiche](fonctionnalites/UTI-03-04-roles-et-employes.md)
- [x] **UTI-05** (S) Journal d'activité : enregistrement des actions
  - [ ] Écran / API de consultation du journal
- [x] **PAR-02 à PAR-04** Devise XAF, TVA 19,25 %, préfixe et mentions de facture, gestion des utilisateurs (API **et écran Paramètres**) — [fiche](fonctionnalites/PAR-parametres-entreprise.md)
- [x] **PAR-01** Profil de l'entreprise : nom, adresse, téléphone, NIU (API et écran)
  - [ ] Logo de l'entreprise *(prévu avec les factures PDF, Sprint 3)*
- [x] Onglet **Réglages** de l'application (Équipe, Paramètres, Catégories), affiché selon les droits du rôle — [fiche](fonctionnalites/REG-reglages-equipe-parametres.md)
- [x] Application : connexion, inscription, accueil, session restaurée au démarrage, déconnexion — [fiche](fonctionnalites/MOB-authentification-mobile.md)
- [x] Isolation des données entre entreprises — [fiche](fonctionnalites/TRANSVERSE-isolation-et-session.md)
- [x] Tests automatiques et test manuel validé par vous ([API](tests/TEST-SPRINT-1.md), [mobile](tests/TEST-SPRINT-1-MOBILE.md))

## Sprint 2 — Produits et stock ✔
- [x] **STK-02** Catégories de produits — [fiche](fonctionnalites/STK-produits-et-categories.md)
- [x] **STK-03** Entrées de stock (approvisionnements) — [fiche](fonctionnalites/STK-mouvements-stock.md)
- [x] **STK-05** Ajustements, inventaire, casse, avec motif obligatoire
- [x] **STK-07** Alertes de seuil et de rupture à l'écran — [fiche](fonctionnalites/STK-alertes-de-stock.md)
  - [ ] Notifications push de ces alertes *(Sprint 5, NOT-01)*
- [x] **STK-08** Historique détaillé des mouvements
- [x] **STK-01** Fiche produit : créer, modifier, archiver
  - [ ] Photo du produit
- [x] **STK-06** Consultation du stock en temps réel par produit et par catégorie (filtre dans la liste)
- [x] **STK-04** Sortie de stock automatique à chaque vente *(branchée au Sprint 3)*
- [x] Compte et données de démonstration (`DemoSeeder`) — voir [DEMARRAGE](DEMARRAGE.md)
- [x] **Refonte du design** : police Poppins, palette de la charte, composants réutilisables, accueil, liste et fiche produit, réglages, grand écran — voir [DESIGN](DESIGN.md)
- [x] Tests automatiques : 43 API, 67 application, 3 contre la vraie API
- [ ] **Test manuel par vous** : [TEST-SPRINT-2](tests/TEST-SPRINT-2.md) et [TEST-RELIQUATS](tests/TEST-RELIQUATS.md) *(l'ouverture de l'app et la connexion de démo fonctionnent déjà chez vous)*

## Sprint 3 — Ventes et facturation ✔
- [x] **VEN-01** Enregistrer une vente : produits, quantités décimales, remise, client facultatif — [fiche](fonctionnalites/VEN-ventes-et-paiements.md)
- [x] **STK-04** Sorties de stock automatiques à chaque vente (mouvement tracé, refus si stock insuffisant)
- [x] **VEN-02** Modes de paiement : espèces (avec rendu de monnaie), MTN MoMo, Orange Money (mode et référence enregistrés), crédit
- [x] **VEN-03** Paiement partiel et vente à crédit : dette au nom du client (client obligatoire), solde du client
- [x] **VEN-05** Annulation avec motif : stock remis, dette annulée, vente conservée et tracée — [fiche](fonctionnalites/VEN-annulation-facture-encaissements.md)
- [x] **VEN-04** Facture / reçu PDF numéroté (FAC-00001…), TVA incluse, paiements, mentions légales, partage depuis l'application
  - [ ] Logo de l'entreprise sur la facture *(envoi de fichier à construire, avec la photo des produits)*
- [x] **VEN-06** Encaissements par mode de paiement et par vendeur (API) ; carte « encaissé aujourd'hui » dans l'application
  - [ ] Choix d'une période et détail par vendeur dans l'application *(l'API le gère déjà)*
- [x] **VEN-10** (S) TVA 19,25 % paramétrable, figée dans chaque vente
- [x] **VEN-08** (S) Partage du reçu en PDF (WhatsApp, e-mail… via la feuille de partage du système)
- [x] Clients : choisir ou créer un client pendant la vente (le reste au Sprint 4)
- [x] Numérotation sans trou ni doublon ; rejeu d'une vente sans doublon ; visibilité par vendeur ; isolation entre entreprises
- [x] Tests automatiques : 70 API, 104 application, 4 contre la vraie API
- [ ] **Test manuel par vous** → [TEST-SPRINT-3](tests/TEST-SPRINT-3.md)

## Sprint 4 — Clients et dettes
- [x] **CLI-01** Créer, modifier, rechercher un client → [fiche](fonctionnalites/CLI-clients-et-dettes.md)
- [x] **CLI-02** Historique des achats d'un client
- [x] **CLI-03** Solde et dettes de chaque client (carte « À recevoir » sur l'accueil et dans l'onglet Clients)
- [x] **CLI-04** Remboursements de dettes, totaux ou partiels, répartis de la plus ancienne dette à la plus récente → [fiche](fonctionnalites/CLI-remboursements.md)
- [x] **Test manuel par vous** → [TEST-SPRINT-4](tests/TEST-SPRINT-4.md)

## Sprint 5 — Tableau de bord, rapports, notifications
- [x] **DAS-01** Indicateurs clés (ventes du jour, chiffre d'affaires, panier moyen, dettes, stock) → [fiche](fonctionnalites/DAS-tableau-de-bord.md)
- [x] **DAS-02** Courbe du chiffre d'affaires (7 / 30 jours) avec variation
- [x] **RAP-01** Rapport des ventes · **RAP-02** Rapport de stock · **RAP-03** Dettes et encaissements → [fiche](fonctionnalites/RAP-rapports-et-exports.md)
- [x] **RAP-04** Export PDF et Excel
- [x] **Test manuel 5b par vous** → [TEST-SPRINT-5B](tests/TEST-SPRINT-5B.md)
- [x] **Test manuel 5b par vous** → [TEST-SPRINT-5B](tests/TEST-SPRINT-5B.md)
- [x] **NOT-01** Notifications dans l'application (stock bas, rupture, dette échue) → [fiche](fonctionnalites/NOT-notifications.md)
  - [ ] Notifications push du téléphone *(attend un projet Firebase)*
- [ ] **Test manuel 5c par vous** → [TEST-SPRINT-5C](tests/TEST-SPRINT-5C.md)
- [x] (S) DAS-03 alertes de stock (Sprint 2) et DAS-04 meilleurs produits
- [ ] (S) RAP-05 marges, RAP-06 clôture de caisse
- [x] **Test manuel 5a par vous** → [TEST-SPRINT-5A](tests/TEST-SPRINT-5A.md)

## Sprint 6 — Hors-ligne, administration, durcissement
- [x] **VEN-12 / NOT-02** Mode hors-ligne : copie locale du catalogue, file d'attente des ventes, indicateur de synchronisation → [fiche](fonctionnalites/HOR-mode-hors-ligne.md)
- [x] **NOT-03** (S) Conflits (écran « À vérifier »), reprise après coupure sans doublon
- [ ] **Test manuel 6c par vous** → [TEST-SPRINT-6C](tests/TEST-SPRINT-6C.md)
- [x] **ADM-01** Console web Filament : entreprises, activation / suspension → [fiche](fonctionnalites/ADM-console-administration.md)
- [x] **ADM-02** Plans d'abonnement et limites · **ADM-03** Essai gratuit configurable
- [ ] **Test manuel 6a par vous** → [TEST-SPRINT-6A](tests/TEST-SPRINT-6A.md)
- [x] Durcissement : audit de sécurité, sauvegardes testées, performance → [détails](SECURITE-SAUVEGARDE-PERFORMANCE.md)
- [ ] **Test manuel 6b par vous** → [TEST-SPRINT-6B](tests/TEST-SPRINT-6B.md)
- [x] **Améliorations** : interface des maquettes, photos/logo, remise par ligne et paiement mixte, délai de dette, marges et caisse, journal d'activité, double authentification de la console, guide de déploiement
- [ ] **Test manuel des améliorations par vous** → [TEST-AMELIORATIONS](tests/TEST-AMELIORATIONS.md)

---

## Reliquats à replanifier
Éléments laissés de côté volontairement ; à placer dans un sprint ou à reporter.

| Élément | Exigence | Proposition |
|---|---|---|
| ~~Photo du produit et logo de l'entreprise~~ | STK-01, PAR-01, VEN-04 | **fait** → [fiche](fonctionnalites/MED-photos-et-logo.md) |
| ~~Encaissements par période et par vendeur~~ | VEN-06 | **fait** (onglet Caisse) → [fiche](fonctionnalites/RAP-05-06-marges-et-cloture.md) |
| ~~Remise par ligne et paiement en plusieurs modes~~ | VEN-01, VEN-02 | **fait** → [fiche](fonctionnalites/VEN-remise-et-paiement-mixte.md) |
| Notifications push du téléphone (Firebase) | NOT-01 | dès que le projet Firebase existe |
| Hors ligne : stock, clients, remboursements ; base Drift chiffrée | VEN-12 | après le pilote, selon les besoins constatés |
| ~~Journal d'activité consultable~~ | UTI-05 (S) | **fait** (écran Plus → Journal) → [fiche](fonctionnalites/JOU-journal-activite.md) |
| ~~Payer l'abonnement, rappels avant expiration~~ | ADM-02 | **fait** (paiement MoMo/OM manuel, écran Abonnement, rappels 7/3/1/0 j) → [fiche](fonctionnalites/ABO-paiement-abonnement.md) ; paiement automatique : V2 |

*Réglés le 7 novembre 2026 : mot de passe oublié (par e-mail), application en français et anglais. Réglés le 6 novembre 2026 : écran Équipe (UTI-04), écran Paramètres (PAR-01 à 03), filtre par catégorie (STK-06).*

## Après le MVP (feuille de route du cahier des charges)
- **V1.1** : fournisseurs et achats, relances par SMS/WhatsApp, mode caisse rapide, impression thermique, recettes de boulangerie, import/export Excel des produits, connexion biométrique/PIN.
- **V2** : intégration directe MTN MoMo / Orange Money, multi-dépôts, codes-barres, lots et péremption.
- **V3** : version tablette/web pour les entreprises, comptabilité, API publique.

## Phases du projet (cahier des charges §9.1)
- [x] 1. Analyse et cahier des charges
- [x] 2. Modélisation UML *(diagrammes fournis ; ceux de séquence/déploiement datent de la v1, voir [ANALYSE](ANALYSE.md))*
- [x] 3. Maquettes *(reçues après le Sprint 6 : l'interface reproduit vos maquettes, voir [DESIGN](DESIGN.md))*
- [x] 4. Implémentation *(6 sprints terminés, en attente de vos validations 5c, 6a, 6b, 6c)*
- [ ] 5. Tests de recette complets *(partie automatique faite : [RECETTE](RECETTE.md) ; reste votre recette manuelle)*
- [ ] 6. Déploiement : API en production, publication Google Play / App Store, pilote avec les premières PME *(guide écrit : [DEPLOIEMENT](DEPLOIEMENT.md) ; reste l'hébergement, le domaine, le compte Google Play, Firebase)*
