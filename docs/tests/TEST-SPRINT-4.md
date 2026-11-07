# Test manuel — Sprint 4 : clients, dettes, remboursements

## Préparation
1. API : `cd afristock-api` puis `php artisan migrate`, `php artisan db:seed --class=DemoSeeder` (si pas déjà fait), `.\serve.ps1` (port 8080).
2. Application : `flutter run -d chrome` (**relancer complètement**, F5 ne suffit pas).
3. Compte propriétaire de démonstration : voir [DEMARRAGE](../DEMARRAGE.md).

## Scénario
1. **Accueil** : une carte « À recevoir : … FCFA » apparaît. Appuyez : vous arrivez dans Clients, filtre « Qui doivent ».
2. **Onglet Clients** : la carte « À recevoir » montre le total. Testez la recherche par nom puis par téléphone, puis les filtres Tous / Qui doivent.
3. **Créer un client** : bouton « Client », laissez le nom vide → « Obligatoire » ; puis saisissez nom + téléphone → il apparaît dans la liste.
4. **Modifier** : ouvrez sa fiche, icône crayon, changez l'adresse, enregistrez.
5. **Vente à crédit** : Ventes → Nouvelle vente, ajoutez un produit, encaissez **moins** que le total en choisissant ce client. Retournez dans Clients : son solde est à jour.
6. **Remboursement partiel** : fiche du débiteur → « Encaisser un remboursement ». Le montant proposé est la dette entière ; tapez une somme plus petite → « Il restera X à payer ». Choisissez MTN MoMo : un champ référence apparaît. Validez.
   - Attendu : message de confirmation, solde diminué, remboursement listé dans « Remboursements reçus », la dette la plus ancienne diminue d'abord.
7. **Dépassement** : saisissez plus que la dette → message rouge, bouton grisé.
8. **Solde total** : « Tout solder » puis valider → « À jour », le bouton disparaît, l'accueil perd (ou réduit) la carte « À recevoir ».
9. **Encaissements** : onglet Ventes, « Encaissé aujourd'hui » inclut les remboursements.
10. **Droits** : connectez-vous en comptable (voit et encaisse, pas de bouton « Client » ni crayon) puis en magasinier (pas d'onglet Clients).

## Ce qui doit rester vrai
- Le solde du client = somme des restes à payer de ses dettes.
- Un clic répété sur « Enregistrer » ne crée jamais deux remboursements.

Notez ce qui ne va pas (capture d'écran + étape) et dites « validé » pour passer au Sprint 5.
