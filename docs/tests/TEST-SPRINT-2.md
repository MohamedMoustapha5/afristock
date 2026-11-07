# Test manuel — Sprint 2 (produits, stock, alertes)

## Préparation
1. API : `cd afristock-api` puis `$env:PATH = "C:\Program Files\PostgreSQL\17\bin;" + $env:PATH`, `php artisan migrate` (ajoute les tables du stock sans effacer vos données), puis `.\serve.ps1`.
2. App : `cd afristock` puis `flutter run -d chrome`.
3. Les employés se créent dans l'application : Réglages → Équipe (voir [TEST-RELIQUATS](TEST-RELIQUATS.md)). Le compte de démonstration a déjà les 4 rôles.

## Scénario (en propriétaire, qui a tous les droits)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Onglet **Produits** | liste vide : « Appuyez sur « Produit » pour commencer » |
| 2 | Icône catégories → « Catégorie » → nom vide | « Obligatoire » ; puis créer « Céréales » : elle apparaît |
| 3 | Retour, « Produit » : valider à vide | « Obligatoire » sous nom et prix de vente |
| 4 | Prix de vente `12,5` | « Montant entier en FCFA » |
| 5 | Créer « Riz 25kg », unité sac, catégorie Céréales, achat 11000, vente 13500, seuil 5, stock de départ 2,5 | produit dans la liste : « 2,5 sac » + pastille orange « Stock bas » |
| 6 | Accueil | carte orange « 1 produit à surveiller · 1 stock bas » ; la toucher ouvre la liste filtrée |
| 7 | Fiche du riz → **Entrée** : quantité 10, note « Livraison » | stock 12,5 sac, plus d'alerte ; ligne « Entrée · +10 » dans l'historique |
| 8 | **Ajuster → Casse** : quantité 99, motif « Vol » | refusé : « Il n'en reste que 12,5 sac » |
| 9 | Casse 0,75, motif vide | « Expliquez le motif » ; avec motif « Sac percé » : stock 11,75 |
| 10 | **Ajuster → Inventaire** : stock compté 3 | stock 3 sac, alerte « Stock bas » de retour, écart −8,75 dans l'historique |
| 11 | Créer un 2ᵉ produit sans stock de départ | pastille rouge « Rupture » ; accueil : « 2 produits à surveiller » |
| 12 | Filtre « En rupture », puis recherche `riz` | listes filtrées |
| 13 | Fiche du riz → modifier le nom | le stock reste inchangé |
| 14 | Archiver (confirmation) | produit absent de la liste ; visible via l'icône archives ; « Restaurer » le remet |
| 15 | Se connecter avec un compte **vendeur** | onglet Produits en lecture seule : ni « + », ni catégories, ni prix d'achat, ni boutons de stock, ni historique |
| 16 | Se connecter avec un compte **comptable** | pas d'onglet Produits |
| 17 | Créer une 2ᵉ entreprise | elle ne voit aucun produit de la première |
