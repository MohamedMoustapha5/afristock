# AfriStock — Synthèse d'analyse (base de développement)

Source : Cahier des charges v2.0 + 21 diagrammes UML. Ce document fait foi pour le développement.

## 1. Écart à noter entre le CDC et les diagrammes

Les diagrammes de séquence, de composants et de déploiement datent de la v1 : **PWA React + NestJS + JWT**.
Le CDC v2.0 impose **Flutter + Laravel + PostgreSQL + Sanctum**. Décision : on suit le CDC v2.0.
Le modèle de domaine (classes, MCD/MLD, états, activités) reste valable tel quel.
Équivalences : JWT/refresh → jetons Sanctum ; « Application web (PWA) » → app Flutter ; NestJS → Laravel.

## 2. Produit en bref

SaaS mobile (Android/iOS) de gestion commerciale pour PME camerounaises : stock, ventes, clients/dettes,
rapports. FCFA (XAF, entiers), TVA 19,25 %, français, mode hors-ligne, multi-tenant, abonnements.
67 exigences, 10 modules, MVP = priorité M (+ S si possible).

## 3. Architecture

| Couche | Choix |
|---|---|
| Mobile | Flutter 3 / Dart, Riverpod, go_router, Dio, Drift (SQLite local), flutter_secure_storage |
| API | Laravel 13 (PHP 8.4), REST JSON versionnée `/api/v1`, Sanctum |
| BDD | PostgreSQL 17, multi-tenant par colonne `entreprise_id` |
| Admin plateforme | Laravel Filament (web) — Sprint 6 |
| Notifications | Firebase Cloud Messaging |
| PDF / Excel | DomPDF / Laravel Excel |
| Hébergement | VPS Docker (Nginx, PHP-FPM, PostgreSQL), HTTPS |
| Qualité | PHPUnit (API), flutter_test (mobile), GitHub Actions |

Principes techniques retenus :
- **Isolation tenant** : trait `BelongsToEntreprise` + global scope ; `entreprise_id` rempli automatiquement.
- **Argent** : entiers FCFA (pas de décimales). **Quantités** : `decimal(14,3)`.
- **Stock** : jamais modifié directement ; toujours via un `MouvementStock` (traçabilité, STK-08), en transaction.
- **Hors-ligne** : IDs `uuid` générés côté appareil, opérations idempotentes (clé `uuid` unique côté API).
  → toutes les tables métier (vente, paiement, mouvement, client, produit…) auront une colonne `uuid` unique.
- **Rôles** : table `roles` (permissions JSON) par entreprise, 4 rôles système ; middleware `permission:`.
- **Abonnement** : middleware qui renvoie 403 si compte suspendu / abonnement expiré.

## 4. Base de données (MLD)

Accès & abonnements : `plans_abonnement`, `entreprises`, `parametres`, `roles`, `users`, `abonnements`, `journal_activite`
Stock & achats : `categories`, `produits`, `fournisseurs`, `achats`, `lignes_achat`, `mouvements_stock`
Ventes & clients : `clients`, `ventes`, `lignes_vente`, `paiements`, `factures`, `dettes`, `remboursements`

Écarts volontaires avec le MLD fourni : la table `factures` n'existe pas à part, le **numéro de facture est celui de la vente** (`FAC-00001`) et le PDF est généré à la demande à partir de la vente (aucune donnée en double, impossible qu'une facture et sa vente divergent) ; les `paiements` portent un mode (espèces, MTN MoMo, Orange Money) et une référence, le « crédit » étant le reste non payé qui devient une `dette`.

Règles clés : `ventes.statut` ∈ brouillon/impayée/partiellement_payée/soldée/annulée/abandonnée ;
`dettes.reste_a_payer` ≥ 0 ; vente à crédit ⇒ client obligatoire ; annulation = réintégration stock + dette annulée,
jamais de suppression physique ; `abonnements.statut` ∈ essai/actif/en_retard/suspendu/expiré/résilié.

## 5. Fonctionnalités par module (MVP = M)

- **UTI** : inscription entreprise, login e-mail/téléphone, rôles, comptes employés. (S : journal d'activité, biométrie/PIN)
- **DAS** : KPI, courbe CA avec variation. (S : alertes, classements)
- **STK** : produits, catégories, entrées, sorties auto, ajustements avec motif, stock temps réel, seuils, historique.
- **VEN** : vente, paiements (espèces/MoMo/OM/crédit), paiement partiel → dette, facture PDF numérotée, annulation, encaissements, **hors-ligne**.
- **CLI** : CRUD client, historique, solde, remboursements.
- **RAP** : ventes, stock, dettes, export PDF/Excel.
- **PAR** : profil entreprise, devise, taxes, mentions légales.
- **ADM** : back-office entreprises, plans & limites, essai gratuit.
- **NOT** : push FCM, file hors-ligne + indicateur de synchro.
- Reporté : fournisseurs/achats (S), relances, caisse rapide, thermique (V1.1) ; MoMo API, multi-dépôts, codes-barres, lots (V2).

## 6. Plan de développement

Six sprints : socle, stock, ventes, clients, pilotage, finalisation.
Le détail, les cases cochées et l'avancement sont dans **[PLAN.md](PLAN.md)**, seule source de suivi.

## 7. Points à trancher plus tard

Prix des plans (étude de marché), fournisseur SMS/OTP pour la vérification d'inscription (le diagramme prévoit un code
e-mail/SMS ; le CDC ne le classe pas en M — **non implémenté au Sprint 1**), politique de confidentialité pour les stores.
