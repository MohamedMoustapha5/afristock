# Test manuel — Sprint 6a : console d'administration

## Préparation
- API (dans `afristock-api`) : `$env:PATH += ';C:\Program Files\PostgreSQL\17\bin'`, puis `php artisan db:seed --class=DemoSeeder` (ajoute le compte administrateur), puis `.\serve.ps1`.
- Ouvrez dans Chrome : **http://127.0.0.1:8080/admin**

## Scénario
1. **Connexion** : `admin@afristock.test` / `admin12345`. Vous arrivez sur un tableau de bord (entreprises actives, abonnements, ventes sur 30 jours).
2. **Sécurité** : déconnectez-vous et essayez `gerant@demo.afristock.test` / `demo12345` sur la même page : la connexion est **refusée**.
3. Menu **Entreprises** : « Boutique Démo Mama Ngo » apparaît avec son plan (Pro), son abonnement (Actif), sa date de fin, ses 4 utilisateurs. Testez la recherche et le filtre.
4. **Suspendre** : cliquez « Suspendre » et confirmez. Dans l'application (Chrome, compte gérant), tirez l'accueil ou changez d'écran : vous êtes ramené à la connexion ; reconnectez-vous : message « Le compte de l'entreprise est suspendu ». Dans la console, « Réactiver » : la connexion refonctionne.
5. **Abonnement** : action « Abonnement » → choisissez le plan **Starter** (1 utilisateur) ; dans l'application, Réglages › Équipe › Employé : création refusée (limite du plan). Remettez le plan **Pro**. Mettez ensuite une date de fin **passée** : l'accès est refusé (« abonnement expiré ») ; remettez une date d'ici un an.
6. Menu **Plans d'abonnement** : modifiez la durée de l'essai gratuit (plan « Essai gratuit », 14 → 30 jours), créez un plan « Gold » (utilisateurs illimités : champ vide). Le code d'un plan existant n'est pas modifiable ; le plan d'essai n'a pas de bouton supprimer.
7. Inscrivez une nouvelle entreprise depuis l'application (« Créer mon entreprise ») : dans la console elle apparaît en **Essai**, avec la nouvelle durée.

Dites « validé » ou listez ce qui ne va pas.
