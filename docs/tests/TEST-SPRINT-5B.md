# Test manuel — Sprint 5b : rapports et exports

## Préparation
API : `.\serve.ps1` (port 8080) · Application : `flutter run -d chrome` (relancer complètement : de nouvelles dépendances ont été ajoutées, faites un `flutter pub get` si besoin). Connectez-vous avec le compte **propriétaire** de démonstration (ou comptable).

## Scénario
1. Accueil → carte **Rapports**.
2. **Ventes** : chiffre d'affaires, nombre de ventes, panier moyen, TVA, remises, annulées ; listes par vendeur et par produit. Comparez avec l'onglet Ventes de l'application.
3. Changez la période : « Aujourd'hui », « 7 jours », « Ce mois », puis « Choisir » (calendrier en français) : les chiffres suivent.
4. **Stock** : valeur du stock (achat / vente), marge potentielle, liste « À réapprovisionner » (ruptures puis stocks bas). Pas de choix de période sur cet onglet.
5. **Dettes** : total à recevoir, encaissé sur la période, détail par mode, clients qui doivent (appui sur un client : sa fiche). Faites un remboursement partiel sur un client puis rafraîchissez : « dont … de remboursements » apparaît.
6. **Export** : icône de partage en haut à droite → « Exporter en PDF », puis « Exporter en Excel ». Sur le navigateur le fichier se télécharge ; ouvrez-le :
   - PDF : bandeau au nom de l'entreprise, tableaux, total.
   - Excel : une feuille par section, montants alignés à droite, additionnables (sélectionnez une colonne : Excel affiche la somme).
7. Exportez depuis chaque onglet : le fichier correspond à l'onglet affiché et à la période choisie.
8. **Droits** : connecté en vendeur ou magasinier, la carte Rapports n'existe pas.

Dites « validé » ou listez ce qui ne va pas.
