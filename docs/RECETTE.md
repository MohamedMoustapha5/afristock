# Plan de recette (phase 5)

La recette vérifie que l'application fait bien ce que le cahier des charges demande, **avec les vrais écrans et la vraie base**, avant le pilote. Elle a deux volets : une partie **automatique** (déjà faite, rejouable) et une partie **manuelle** (à dérouler par vous, cases à cocher).

## 1. Recette automatique (faite)

`flutter test test/live_recette_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1` (serveur lancé avec `.\serve.ps1`) déroule **une journée de commerce complète sur la vraie API et PostgreSQL**, avec quatre rôles et surtout des **contrôles croisés** : un même chiffre doit être identique partout où il apparaît.

| Étape | Ce qui est vérifié |
|---|---|
| Création | Inscription, catalogue (3 produits, stock initial), employé vendeur |
| Ventes (vendeur) | Espèces, Mobile Money avec référence, remise globale, vente à crédit avec acompte ; renvoi du même identifiant = aucun doublon ; stock insuffisant refusé |
| Droits du vendeur | Refusé sur les rapports, l'archivage de produit, l'équipe |
| **Chiffre d'affaires** | Identique dans : tableau de bord, rapport des ventes, courbe du jour, somme par produit, somme par vendeur |
| **Argent encaissé** | Par mode de paiement exact ; **encaissé + à recevoir = chiffre d'affaires** |
| **Dettes** | Identiques dans : résumé, rapport des dettes, fiche du client (solde = somme des dettes) |
| **Stock** | Quantités après ventes ; valeur du stock (achat et vente) |
| Remboursement | Partiel : dette, encaissements, résumé mis à jour ; rejeu sans double encaissement ; dépassement refusé |
| Annulation | Stock remis, dette annulée, chiffre d'affaires corrigé, double annulation refusée |
| Notifications | Stock bas puis rupture reçus par le propriétaire **et** le vendeur ; « lu » propre à chacun |
| Comptable | Rapports, 3 exports PDF et 3 exports Excel valides ; ne peut pas vendre |
| Magasinier | Entrée de stock (le prix d'achat devient la référence) ; refusé sur ventes, rapports, tableau de bord |
| Désactivation | Accès coupé aussitôt, connexion refusée |
| Langue | Même erreur en français puis en anglais |
| Isolation | Une autre entreprise ne voit rien (listes vides, fiches introuvables) |

**Défauts réels trouvés et corrigés grâce à elle et aux tests PostgreSQL**
1. Dans les rapports et le tableau de bord, la somme « par produit » ne tombait pas sur le chiffre d'affaires quand une **remise globale** existait : la remise est maintenant répartie au prorata des lignes.
2. Un calcul dépassait la capacité d'un entier PostgreSQL sur de gros montants (invisible sur SQLite) : corrigé.
3. (Avant) la boîte de dialogue de déconnexion fermait l'accueil entier ; (avant) « Renvoyer un code » plantait.

Autres tests automatiques : API 166 tests, application 210 tests, plus les tests d'intégration par domaine (`live_*_test.dart`).

## 2. Recette manuelle (à dérouler)

Matériel : API lancée (`.\serve.ps1`), application `flutter run -d chrome`, jeu de démonstration (`php artisan db:seed --class=DemoSeeder`). Comptes : voir [DEMARRAGE](DEMARRAGE.md). Cochez chaque ligne ; en cas d'écart, notez l'étape et envoyez une capture d'écran.

### A. Propriétaire (`gerant@demo.afristock.test`)
- [ ] **UTI-01** Inscription d'une nouvelle entreprise (« Créer mon entreprise ») : arrive sur l'accueil, essai gratuit affiché, rôle Propriétaire
- [ ] **UTI-02** Déconnexion / reconnexion ; mauvais mot de passe refusé avec un message clair ; « Mot de passe oublié ? » avec le code lu dans `storage/logs/laravel.log`
- [ ] **UTI-03/04** Équipe : créer un vendeur, changer son rôle, le désactiver (il est refusé aussitôt)
- [ ] **PAR-01..03** Paramètres : nom, TVA (une vente suivante utilise le nouveau taux), préfixe des factures, mentions légales visibles sur le PDF
- [ ] **STK-01..08** Produits : créer, modifier, archiver/restaurer, catégories, recherche, filtres, entrée de stock, ajustement, casse (motif obligatoire), historique des mouvements
- [ ] **STK-07 / NOT-01** Passer un produit sous son seuil par une vente : alerte sur l'accueil **et** notification (cloche)
- [ ] **VEN-01..06** Vente en espèces avec rendu de monnaie ; Mobile Money avec référence ; remise ; vente à crédit avec acompte ; facture PDF (partage/téléchargement) ; annulation avec motif
- [ ] **CLI-01..04** Créer/modifier un client, historique d'achats, dettes, remboursement partiel puis total (le solde et le total « À recevoir » de l'accueil suivent)
- [ ] **DAS-01/02, RAP-01..04** Tableau de bord (7 et 30 jours) ; trois rapports ; export PDF et Excel de chacun ; **comparer** le chiffre d'affaires du tableau de bord, du rapport des ventes et de la liste des ventes du jour
- [ ] **Après le Sprint 6** Photos et logo, remise par ligne, paiement mixte, délai de dette, rapports Marges et Caisse, journal d'activité, double authentification : voir [TEST-AMELIORATIONS](tests/TEST-AMELIORATIONS.md)
- [ ] **Langues** Basculer en anglais : parcourir tous les écrans, vérifier une facture PDF et un export Excel en anglais ; revenir en français

### B. Vendeur (`vendeur@demo.afristock.test`)
- [ ] Voit Accueil, Ventes, Clients, Produits ; **ne voit pas** Rapports ni Équipe/Paramètres
- [ ] Ne voit que **ses** ventes ; ne peut annuler que les siennes ; le tableau de bord indique « Mes ventes aujourd'hui »
- [ ] Peut créer un client et encaisser un remboursement

### C. Magasinier (`magasinier@demo.afristock.test`)
- [ ] Voit Produits (et Réglages > Catégories) ; fait une entrée de stock et un inventaire ; **pas d'onglet Ventes ni Clients**, pas de prix d'achat masqué pour lui

### D. Comptable (`comptable@demo.afristock.test`)
- [ ] Voit toutes les ventes et les clients, tous les rapports et les exports ; encaisse un remboursement ; **ne peut ni vendre, ni créer de client, ni modifier le stock**

### E. Mode hors-ligne (voir [TEST-SPRINT-6C](tests/TEST-SPRINT-6C.md))
- [ ] Vente sans connexion, retour de la connexion, aucun doublon ; conflit « À vérifier » ; déconnexion avec vente en attente

### F. Console d'administration (voir [TEST-SPRINT-6A](tests/TEST-SPRINT-6A.md))
- [ ] Suspendre / réactiver ; changer de plan ; durée de l'essai ; le compte gérant est refusé sur `/admin`

### G. Sécurité et robustesse
- [ ] 6 mauvais mots de passe de suite : blocage temporaire
- [ ] Une entreprise ne voit jamais les données d'une autre (créez-en une deuxième et comparez)
- [ ] Un employé désactivé est expulsé aussitôt
- [ ] Sauvegarde et restauration (voir [TEST-SPRINT-6B](tests/TEST-SPRINT-6B.md))

### H. Ergonomie (téléphone)
- [ ] Sur un **vrai téléphone Android** (APK de test, voir [DEMARRAGE](DEMARRAGE.md)) : lisibilité, boutons assez grands, saisie au clavier numérique, rotation, connexion lente ; vente complète en moins d'une minute

## 3. Critères pour passer au pilote
Toutes les cases ci-dessus cochées ; aucun défaut bloquant ouvert ; liste de mise en production de [SECURITE-SAUVEGARDE-PERFORMANCE](SECURITE-SAUVEGARDE-PERFORMANCE.md) déroulée ; sauvegarde restaurée avec succès.
