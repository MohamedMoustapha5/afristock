# Durcissement : sécurité, sauvegardes, performance (Sprint 6b)

## 1. Sécurité

### Ce qui a été vérifié et corrigé
| Point | Résultat |
|---|---|
| **Dépendances vulnérables** | 6 alertes (Symfony http-foundation, http-kernel, routing) corrigées par mise à jour ; `composer audit` : **aucune alerte**. À relancer avant chaque livraison. |
| **Authentification de toutes les routes** | Un test parcourt **automatiquement toutes les routes de l'API** et vérifie qu'elles répondent 401 sans jeton, sauf 5 routes publiques (ping, inscription, connexion, mot de passe oublié). Une nouvelle route non protégée fait échouer le test. |
| **Force brute sur la connexion** | 5 essais par minute pour un même identifiant depuis une même adresse, 20 par adresse (429 au-delà). Un autre identifiant n'est pas bloqué. |
| **Jetons** | Expiration après **90 jours** (`SANCTUM_EXPIRATION`, en minutes). Fermés au changement de mot de passe. Le mode hors-ligne reste utilisable pendant cette durée. |
| **En-têtes HTTP** | `X-Content-Type-Options`, `X-Frame-Options: DENY`, `Referrer-Policy`, `Permissions-Policy`, HSTS en production sous HTTPS ; réponses de l'API jamais mises en cache (`no-store`). |
| **CORS** | Fichier `config/cors.php` : en production, `CORS_ALLOWED_ORIGINS` limite les origines de l'application web. |
| **Isolation entre entreprises** | Déjà testée à chaque sprint (une entreprise ne voit jamais les données d'une autre, ni par liste ni par identifiant). |
| **Droits** | Rôles et permissions vérifiés côté serveur sur chaque route ; aucun champ envoyé en trop ne donne de droit (administrateur de plateforme, second propriétaire). |
| **Mots de passe et codes** | Mots de passe hachés ; code de réinitialisation haché, à usage unique, détruit après 5 essais. |
| **Injection** | Requêtes paramétrées partout ; les noms placés dans les exports Excel sont écrits comme texte (jamais interprétés comme formule). |
| **Console `/admin`** | Réservée aux administrateurs de plateforme ; un compte d'entreprise est refusé. |

### À faire au moment de la mise en production
1. `APP_ENV=production`, `APP_DEBUG=false` (sinon les erreurs affichent du code et des identifiants).
2. HTTPS obligatoire (certificat Let's Encrypt) ; pare-feu qui n'ouvre que 80/443 ; PostgreSQL non exposé sur Internet.
3. Définir `CORS_ALLOWED_ORIGINS`, `MAIL_*` (SMTP réel), un mot de passe de base de données fort, `APP_KEY` propre à la production.
4. Créer les administrateurs avec `php artisan afristock:creer-admin` ; **ne jamais lancer le jeu de démonstration** (il refuse en production) ; supprimer le compte `admin@afristock.test`.
5. **Authentification à deux facteurs de la console** : activée (application d'authentification + codes de secours) et **obligatoire en production** ; chaque administrateur la configure à sa première connexion (profil → double authentification). Notez les codes de secours hors du serveur.
6. Exécuter le planificateur Laravel chaque minute (dettes échues, purge) et planifier la sauvegarde nocturne.
7. Rotation des journaux (`storage/logs`) et surveillance des erreurs.
8. Relancer `composer audit` et `flutter pub outdated` avant chaque version.

### Limites connues
Pas de SMS (réinitialisation de mot de passe par e-mail seulement) ; pas de verrouillage de compte au-delà de la limitation de débit ; pas de chiffrement des données au repos (à confier à l'hébergeur : disque chiffré).

## 2. Sauvegardes

Deux scripts dans `afristock-api/scripts/` :
- **`sauvegarde.ps1`** : `pg_dump` compressé dans `storage/backups` (ou `-Dossier`), conserve les 14 dernières (`-Garder`).
- **`restauration-test.ps1`** : **restaure** la dernière sauvegarde dans une base temporaire, compare le nombre de lignes de 11 tables avec la base en service, puis supprime la base temporaire. *Une sauvegarde jamais restaurée n'est pas une sauvegarde.*

Test réel effectué : sauvegarde de 88 Ko restaurée, 11 tables identiques (entreprises, utilisateurs, produits, ventes, lignes, paiements, clients, dettes, remboursements, mouvements, migrations).

Recommandations : une sauvegarde par nuit **copiée hors du serveur** (autre machine ou stockage cloud), un test de restauration par mois, et avant chaque mise à jour importante. Pour restaurer pour de vrai : créer une base vide puis `pg_restore -d <base> --no-owner fichier.dump`.

## 3. Performance (NF-01)

Mesure sur une entreprise « gros volume » : **3 000 produits, 20 000 ventes (1 an), 800 clients, 1 666 dettes**, base PostgreSQL, serveur PHP sans Xdebug (Xdebug rend PHP environ 10 fois plus lent : à désactiver aussi sur le serveur de production).

| Écran | Temps |
|---|---|
| Tableau de bord | 20–27 ms |
| Liste et recherche de produits | 16 ms |
| Alertes de stock | 35 ms |
| Liste des ventes · détail · encaissements | 11–22 ms |
| Liste des clients · résumé des dettes | 9–11 ms |
| Rapport de ventes (1 mois / 1 an) | 22 ms / 75 ms |
| Rapport de stock | 14 ms |
| Rapport des dettes (800 débiteurs) | 177 ms |
| Export Excel des 20 000 ventes de l'année | 5,3 s, 44 Mo de mémoire |

Corrections apportées grâce à cette mesure : le rapport de stock passait de **7,6 s à 14 ms** (totaux calculés par la base, seule la liste des produits à surveiller est envoyée à l'écran) ; le rapport de ventes d'un an **dépassait la mémoire** (détail ligne par ligne construit même pour l'écran) ; l'export Excel est maintenant écrit **au fil de l'eau** (mémoire constante au lieu de croître avec le nombre de lignes).

Refaire la mesure : `afristock-api/scripts/perf.php` (le script refuse de tourner ailleurs que sur la base dédiée `afristock_perf`).
