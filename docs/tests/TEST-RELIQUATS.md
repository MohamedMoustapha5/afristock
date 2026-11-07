# Test manuel — Équipe, Paramètres et filtre par catégorie

À faire avec le compte propriétaire de démonstration (`gerant@demo.afristock.test` / `demo12345`), l'API lancée par `.\serve.ps1` et l'app par `flutter run -d chrome` (voir [DEMARRAGE](../DEMARRAGE.md)). Si l'app était déjà ouverte, appuyez sur **R** dans le terminal Flutter pour la redémarrer.

## Onglet Réglages et filtre
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Barre du bas | trois onglets : Accueil, Produits, **Réglages** |
| 2 | Onglet Réglages | trois entrées : Équipe, Paramètres de l'entreprise, Catégories de produits |
| 3 | Onglet Produits, pastille **Catégorie** | menu avec « Toutes les catégories », Céréales, Boissons, Épicerie, Quincaillerie |
| 4 | Choisir « Boissons » | seuls l'eau et le jus d'ananas restent ; « Toutes les catégories » rétablit la liste |

## Équipe
| # | Action | Résultat attendu |
|---|---|---|
| 5 | Réglages → Équipe | 4 comptes : Mama Ngo (Propriétaire), Paul (Magasinier), Awa (Vendeur), Jean (Comptable) |
| 6 | Toucher Mama Ngo | pas de choix de rôle ni d'interrupteur (« non modifiable ») |
| 7 | « Employé » : tout vider et valider | « Obligatoire » (nom, identifiant) et « Au moins 8 caractères » |
| 8 | Créer « Test Vendeur », e-mail `test@demo.afristock.test`, mot de passe `secret1234`, rôle Vendeur | il apparaît dans la liste. Le plan Pro autorise 5 utilisateurs : c'est le 5ᵉ |
| 9 | Créer un 6ᵉ employé | refusé : message de limite du plan |
| 10 | Recréer avec `test@demo.afristock.test` | « Cet identifiant est déjà utilisé. » (ce contrôle passe avant celui de la limite du plan) |
| 11 | Toucher « Test Vendeur » → changer le rôle en Comptable, décocher « Compte actif », enregistrer | pastille « Désactivé » et rôle Comptable dans la liste |
| 12 | Déconnexion, puis connexion avec `test@demo.afristock.test` / `secret1234` | refusée : compte désactivé |
| 13 | Reconnecté en propriétaire, réactiver « Test Vendeur », puis le reconnecter | connexion réussie, onglet Réglages absent (Comptable) |

## Paramètres de l'entreprise
| # | Action | Résultat attendu |
|---|---|---|
| 14 | Réglages → Paramètres | valeurs actuelles : TVA 19,25, préfixe FAC, adresse Rue Joss… |
| 15 | TVA `150`, préfixe `FA C!`, nom vide, Enregistrer | trois messages d'erreur, rien n'est envoyé |
| 16 | Nom « Chez Mama », TVA `18,5`, préfixe `MAMA`, Enregistrer | « Paramètres enregistrés » |
| 17 | Retour, onglet Accueil | l'en-tête affiche « Chez Mama » sans reconnexion |
| 18 | Rouvrir les paramètres | valeurs conservées (`18,5`, `MAMA`) |

Remettre les données d'origine : `php artisan db:seed --class=DemoSeeder` (dans `afristock-api`).
