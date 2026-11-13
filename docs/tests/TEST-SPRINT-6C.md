# Test manuel — Sprint 6c : mode hors-ligne

## Préparation
- API : `.\serve.ps1` (laissez-la ouverte). Application : `flutter pub get` puis `flutter run -d chrome` (relancer complètement).
- Connectez-vous en **vendeur** : `vendeur@demo.afristock.test` / `demo12345`. Restez 10 secondes sur l'accueil : l'application copie le catalogue (produits et clients) sur l'appareil.

## Scénario 1 — vendre sans connexion
1. **Coupez la connexion** : dans le terminal qui fait tourner `.\serve.ps1`, faites `Ctrl+C` (le serveur s'arrête = plus de réseau pour l'application).
2. Dans l'application, ouvrez **Nouvelle vente** : les produits s'affichent toujours (copie locale). Ajoutez 2 produits, encaissez en espèces.
   - Attendu : une boîte « **Vente enregistrée hors ligne** », puis la liste des ventes avec une section **À envoyer**. Un **bandeau orange** « Hors ligne · 1 vente en attente » est visible en haut.
3. Faites une seconde vente, **à crédit** pour un client de la liste (le client se trouve avec la recherche, hors ligne aussi).
4. Notez le stock du produit vendu dans Produits : il a **baissé** de ce que vous avez vendu.
5. Touchez le bandeau : écran **Synchronisation** avec les 2 ventes (articles, montants, état « En attente »).

## Scénario 2 — retour de la connexion
6. **Relancez le serveur** : `.\serve.ps1`.
7. Attendez au plus 30 secondes (ou touchez « Synchroniser maintenant ») : le bandeau passe à « à envoyer » puis **disparaît**. Les ventes sont dans la liste, avec leur numéro de facture ; le stock côté serveur est correct ; une seule facture par vente (pas de doublon).

## Scénario 3 — refus du serveur (conflit)
8. Coupez de nouveau le serveur. Vendez **tout le stock restant** d'un produit (par exemple 3 sacs si il en reste 3).
9. Ouvrez une **fenêtre de navigation privée** de Chrome avec l'application en ligne (relancez d'abord le serveur) et connectez-vous en **gérant** : vendez 1 sac du même produit.
10. Dans la première fenêtre (le serveur est revenu), la synchronisation refuse la vente : elle passe en **« À vérifier »** avec « Stock insuffisant… ». Testez **Abandonner** (confirmation) ou faites une **entrée de stock** puis **Réessayer**.

## Scénario 4 — sécurité
11. Avec une vente en attente, appuyez sur **Se déconnecter** (icône en haut à droite de l'accueil) : l'application vous **prévient** que la vente reste sur l'appareil. Reconnectez-vous avec le même compte : elle repart.
12. Vérifiez qu'un **autre compte** (gérant) sur le même navigateur ne voit pas les ventes en attente du vendeur.

Dites « validé » ou listez ce qui ne va pas (étape + capture d'écran).
