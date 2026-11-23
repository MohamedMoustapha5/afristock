# Documentation AfriStock

## Où en est le projet ?
- **[PLAN.md](PLAN.md)** — plan de développement avec cases cochées, avancement par sprint, reliquats

## Pour travailler
- **[DEMARRAGE.md](DEMARRAGE.md)** — lancer l'API et l'application, lancer les tests, problèmes connus de l'environnement

- **[RECETTE.md](RECETTE.md)** — plan de recette : tests automatiques de bout en bout (faits) et liste à cocher pour la recette manuelle
- **[SECURITE-SAUVEGARDE-PERFORMANCE.md](SECURITE-SAUVEGARDE-PERFORMANCE.md)** — audit de sécurité, liste de mise en production, sauvegardes, mesures de performance
- **[DEPLOIEMENT.md](DEPLOIEMENT.md)** — mettre l'API en ligne (serveur Linux, HTTPS, cron, sauvegardes) et publier l'application Android
- **[BUILD.md](BUILD.md)** — construire l'application pour Web, Windows, Android, Linux et iOS (script local et GitHub Actions)

## Comprendre le projet
- **[ANALYSE.md](ANALYSE.md)** — synthèse du cahier des charges : architecture, base de données, fonctionnalités
- **[DESIGN.md](DESIGN.md)** — charte, composants et principes visuels de l'application

## Fonctionnalités implémentées
Une fiche par fonctionnalité (rôle, API, règles, écrans, limites, tests), mise à jour à chaque sprint.

| Module | Fiche |
|---|---|
| Utilisateurs | [Mot de passe oublié](fonctionnalites/UTI-02b-mot-de-passe-oublie.md) · [Inscription](fonctionnalites/UTI-01-inscription.md) · [Connexion et profil](fonctionnalites/UTI-02-connexion.md) · [Rôles, employés, journal](fonctionnalites/UTI-03-04-roles-et-employes.md) |
| Paramètres | [Paramètres de l'entreprise (API)](fonctionnalites/PAR-parametres-entreprise.md) · [Écrans Équipe et Paramètres](fonctionnalites/REG-reglages-equipe-parametres.md) |
| Application mobile | [Authentification mobile](fonctionnalites/MOB-authentification-mobile.md) |
| Stock | [Photos et logo](fonctionnalites/MED-photos-et-logo.md) · [Produits et catégories](fonctionnalites/STK-produits-et-categories.md) · [Mouvements de stock](fonctionnalites/STK-mouvements-stock.md) · [Alertes de stock](fonctionnalites/STK-alertes-de-stock.md) |
| Ventes | [Remise et paiement mixte](fonctionnalites/VEN-remise-et-paiement-mixte.md) · [Ventes, paiements et crédit](fonctionnalites/VEN-ventes-et-paiements.md) · [Annulation, facture PDF, encaissements](fonctionnalites/VEN-annulation-facture-encaissements.md) |
| Clients | [Délai de dette](fonctionnalites/CLI-delai-de-dette.md) · [Clients, historique, dettes](fonctionnalites/CLI-clients-et-dettes.md) · [Remboursements](fonctionnalites/CLI-remboursements.md) |
| Tableau de bord | [Indicateurs, courbe, meilleurs produits](fonctionnalites/DAS-tableau-de-bord.md) |
| Rapports | [Rapports et exports PDF / Excel](fonctionnalites/RAP-rapports-et-exports.md) · [Marges et clôture de caisse](fonctionnalites/RAP-05-06-marges-et-cloture.md) |
| Langues | [Français et anglais](fonctionnalites/I18N-langues.md) |
| Notifications | [Stock bas, rupture, dette échue](fonctionnalites/NOT-notifications.md) |
| Administration | [Console d'administration](fonctionnalites/ADM-console-administration.md) · [Journal d'activité](fonctionnalites/JOU-journal-activite.md) · [Payer et renouveler son abonnement](fonctionnalites/ABO-paiement-abonnement.md) |
| Hors ligne | [Ventes sans connexion et synchronisation](fonctionnalites/HOR-mode-hors-ligne.md) |
| Transverse | [Isolation des entreprises et session](fonctionnalites/TRANSVERSE-isolation-et-session.md) |

## Tests manuels (à faire par vous)
| Sprint | Scénario | État |
|---|---|---|
| 1 | [API](tests/TEST-SPRINT-1.md) · [Application mobile](tests/TEST-SPRINT-1-MOBILE.md) | validé |
| 2 | [Produits, stock, alertes](tests/TEST-SPRINT-2.md) | à faire |
| 1-2 | [Équipe, Paramètres, filtre par catégorie](tests/TEST-RELIQUATS.md) | à faire |
| 3 | [Ventes, paiements, facture, annulation](tests/TEST-SPRINT-3.md) | à faire |
| 4 | [Clients, dettes, remboursements](tests/TEST-SPRINT-4.md) | validé |
| 5a | [Tableau de bord](tests/TEST-SPRINT-5A.md) | validé |
| 5b | [Rapports et exports](tests/TEST-SPRINT-5B.md) | validé |
| 5b+ | [Langues et mot de passe oublié](tests/TEST-LANGUES-MDP.md) | validé |
| 5c | [Notifications](tests/TEST-SPRINT-5C.md) | à faire |
| 6a | [Console d'administration](tests/TEST-SPRINT-6A.md) | à faire |
| 6b | [Sécurité, sauvegardes, performance](tests/TEST-SPRINT-6B.md) | à faire |
| 6c | [Mode hors-ligne](tests/TEST-SPRINT-6C.md) | à faire |
| après 6 | [Améliorations : photos/logo, remise et paiement mixte, délai de dette, marges et caisse, journal, double authentification](tests/TEST-AMELIORATIONS.md) | à faire |
