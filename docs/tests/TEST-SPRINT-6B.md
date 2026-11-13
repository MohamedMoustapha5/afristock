# Test manuel — Sprint 6b : sécurité, sauvegardes, performance

La plupart des vérifications sont automatiques (tests). Voici ce que vous pouvez contrôler vous-même.

## 1. Sauvegarde et restauration (5 minutes)
Dans PowerShell, depuis `afristock-api` :
```powershell
.\scripts\sauvegarde.ps1
.\scripts\restauration-test.ps1
```
Attendu : « Sauvegarde creee : ... » puis un tableau de 11 tables avec **OK** partout et « Restauration verifiee : la sauvegarde est exploitable. ».

## 2. Connexion limitée
Sur l'écran de connexion de l'application, saisissez **6 fois de suite** un mauvais mot de passe pour `gerant@demo.afristock.test`. À la 6e tentative, le message d'erreur change (trop d'essais) ; attendez une minute, puis connectez-vous normalement.

## 3. Rapports sur gros volume
Ouvrez Rapports → Ventes sur « Choisir » une période d'un an, puis exportez en Excel : le fichier s'ouvre, les montants sont des nombres.

## 4. Mise à jour des dépendances
Rien à faire : `composer audit` indique « No security vulnerability advisories found ».

## 5. Ensuite : pour la mise en ligne
Lisez la liste « À faire au moment de la mise en production » de [SECURITE-SAUVEGARDE-PERFORMANCE](../SECURITE-SAUVEGARDE-PERFORMANCE.md).

Dites « validé » ou listez ce qui ne va pas.
