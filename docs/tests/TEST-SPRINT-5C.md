# Test manuel — Sprint 5c : notifications

## Préparation
- API : `php artisan migrate` (nouvelle table) puis `.\serve.ps1`. Application : relancer complètement `flutter run -d chrome`.
- Connectez-vous en propriétaire (`gerant@demo.afristock.test` / `demo12345`). La cloche, en haut de l'accueil, n'a pas de badge.

## Scénario
1. **Stock bas** : choisissez un produit dont le stock est juste au-dessus du seuil d'alerte (fiche produit : « Alerte à X »). Vendez-en assez pour atteindre ou passer sous ce seuil.
   - Attendu : après la vente, le badge de la cloche apparaît (au plus 1 minute, ou immédiatement en tirant l'accueil vers le bas) ; le centre de notifications affiche « Stock bas ».
2. **Rupture** : vendez tout le reste du produit → notification « Rupture de stock ». Vendre encore un produit déjà bas ne crée **pas** de doublon.
3. Touchez la notification : elle passe en lue et ouvre la **fiche du produit**. Le badge baisse.
4. Faites une **entrée de stock** sur ce produit (au-dessus du seuil) puis revendez-le sous le seuil : une **nouvelle** alerte apparaît.
5. **Dette échue** : les dettes de la démo sont trop récentes (30 jours). Pour le voir tout de suite, dans `afristock-api` lancez `php artisan afristock:dettes-echues --jours=0`, puis tirez l'accueil vers le bas : une notification « Dette échue » apparaît pour chaque client qui doit de l'argent ; toucher la notification ouvre la fiche du client. Relancer la commande ne recrée rien.
6. **Tout marquer comme lu** (icône ✓✓ en haut à droite) : le badge disparaît.
7. **Rôles** : connecté en vendeur ou magasinier, vous recevez les alertes de stock ; le comptable reçoit les dettes échues mais pas les alertes de stock.
8. **Langue** : passez en English : les notifications sont écrites en anglais.

Dites « validé » ou listez ce qui ne va pas.
