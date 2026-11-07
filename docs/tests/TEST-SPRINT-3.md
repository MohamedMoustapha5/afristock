# Test manuel — Sprint 3 (ventes)

## Préparation
1. API : `cd afristock-api`, PostgreSQL dans le PATH, `php artisan migrate` (ajoute les tables des ventes et met à jour les droits des rôles), puis `.\serve.ps1`.
2. Jeu d'essai propre (recommandé) : `php artisan db:seed --class=DemoSeeder`. Il crée aussi 4 ventes d'exemple (FAC-00001 à 00004) et 2 clients.
3. App : `cd afristock`, puis `flutter run -d chrome`. Si elle était ouverte : touche **R** dans le terminal Flutter.
4. Connexion : **propriétaire** `gerant@demo.afristock.test` / `demo12345` pour les étapes 1 à 4 (il voit toutes les ventes) ; **vendeur** `vendeur@demo.afristock.test` / `demo12345` à partir de l'étape 5 (il ne voit et n'annule que **ses** ventes).

## Scénario
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Barre du bas (propriétaire) | onglets Accueil, **Ventes**, Produits, Réglages |
| 2 | Onglet Ventes | carte « Encaissé aujourd'hui » **61 600 FCFA** (29 400 espèces, 30 000 MTN MoMo, 2 200 Orange Money) ; 4 ventes dont FAC-00004 barrée « Annulée » (non comptée). Le vendeur, lui, n'en voit que 3 (les siennes) et **31 600 FCFA** |
| 3 | Toucher FAC-00003 | reçu : Total HT 43 606, **TVA (19,25 %) 8 394**, TTC 52 000, payé 30 000, **reste 22 000 en rouge**, paiement MTN MoMo réf. MP-775201 |
| 4 | « Partager la facture (PDF) » | le PDF se télécharge / s'ouvre : en-tête de l'entreprise, lignes, TVA, reste à payer |
| 5 | Retour, « Vendre » | caisse avec les produits ; le jus d'ananas est grisé « Rupture de stock » |
| 6 | Toucher Riz, puis « + » | quantité 2 ; en bas « Voir le panier — 27 000 FCFA » |
| 7 | Toucher la quantité, saisir `2,5` sur le Sucre | accepté ; `11` refusé (« Il n'en reste que… ») |
| 8 | « Voir le panier » | articles, total TTC, « TVA incluse », modes de paiement |
| 9 | Remise `1000` | le total baisse de 1 000 |
| 10 | **Espèces**, montant reçu = total + 1 500 | « Rendu de monnaie : 1 500 FCFA » ; valider : reçu « Vente enregistrée », numéro suivant (FAC-00005) |
| 11 | Retour sur l'onglet Ventes | « Encaissé aujourd'hui » augmenté du total (pas du rendu) ; la vente est en tête |
| 12 | Onglet Produits | le stock du riz a baissé de la quantité vendue ; l'accueil recalcule les alertes |
| 13 | Nouvelle vente, 1 produit, **Espèces**, montant `1000` | « Reste … choisissez un client » ; bouton désactivé |
| 14 | Choisir le client « Chantier Bonabéri » (il doit déjà 22 000) | l'écran annonce « dette au nom de Chantier Bonabéri » ; valider : statut **Partielle** |
| 15 | Nouvelle vente, **Vente à crédit** sans client | refusé : « Choisissez un client » |
| 16 | Même vente, avec un client créé à la volée (« Nouveau client ») | confirmation, statut **Impayée** |
| 17 | Sur un reçu : « Annuler la vente », valider sans motif | « Expliquez le motif » ; avec motif : vente annulée, barrée dans la liste |
| 18 | Produits | le stock est revenu ; le client voit sa dette diminuer (sélecteur de client) |
| 19 | Se connecter en **comptable** | onglet Ventes visible (toutes les ventes, encaissements de l'entreprise), **sans** bouton Vendre ni Annuler |
| 20 | Se connecter en **magasinier** | pas d'onglet Ventes |
| 21 | Arrêter le serveur pendant l'encaissement | message « Impossible de joindre le serveur » ; le panier est conservé ; relancer le serveur et valider à nouveau : **une seule** vente créée |
