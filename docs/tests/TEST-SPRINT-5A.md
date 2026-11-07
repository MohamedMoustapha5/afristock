# Test manuel — Sprint 5a : tableau de bord

## Préparation
API : `.\serve.ps1` (port 8080) · Application : `flutter run -d chrome` (relancer complètement). Connectez-vous avec le compte propriétaire de démonstration.

## Scénario
1. **Accueil** : sous le bouton « Nouvelle vente », la section « Aujourd'hui » montre le chiffre d'affaires et le nombre de ventes du jour.
2. Faites une vente de 13 500 FCFA : revenez à l'accueil et tirez vers le bas pour rafraîchir. Le chiffre d'affaires et le panier moyen augmentent ; la dernière barre de la courbe grandit.
3. Appuyez sur **30 j** : la courbe passe à 30 jours, le total change. Revenez à **7 j**.
4. Annulez cette vente (onglet Ventes) : l'accueil rafraîchi ne la compte plus.
5. « Meilleurs produits » : le produit le plus vendu est en tête.
6. **Droits** : connecté en vendeur, le titre devient « Mes ventes aujourd'hui » et seuls ses chiffres comptent. Le comptable voit toute l'entreprise. Le magasinier n'a pas de section ventes.
7. Coupez l'API puis tirez pour rafraîchir : message d'erreur avec « Réessayer », le reste de l'accueil reste utilisable.

Dites « validé » ou listez ce qui ne va pas.
