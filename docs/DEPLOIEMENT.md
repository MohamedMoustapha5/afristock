# Déploiement — mettre AfriStock en ligne

Guide pour un **serveur Linux (VPS Ubuntu 24.04)**, avec nginx, PHP-FPM et PostgreSQL. Il suit la liste « À faire au moment de la mise en production » de [SECURITE-SAUVEGARDE-PERFORMANCE.md](SECURITE-SAUVEGARDE-PERFORMANCE.md).

> **Rien de ce guide n'a encore été exécuté sur un vrai serveur** : il n'existe pas encore d'hébergement. Les commandes sont standard, mais faites la première installation sur un serveur de test, avant d'y mettre de vrais clients.

## 0. Ce qu'il vous faut (décisions à prendre)

| Élément | Remarque |
|---|---|
| **Un VPS** | 2 Go de RAM et 2 vCPU suffisent pour démarrer. Choisissez un datacenter proche des utilisateurs (Europe ou Afrique du Sud selon l'offre) ; l'application fonctionne aussi hors ligne, donc la latence compte peu. |
| **Un nom de domaine** | Exemple : `api.votre-domaine.com` pour l'API et la console `/admin`. Un enregistrement DNS `A` pointe vers l'IP du VPS. |
| **Un compte e-mail d'envoi (SMTP)** | Nécessaire pour « mot de passe oublié ». Sans lui, aucun code n'est envoyé. |
| **Un compte Google Play** (25 USD, une fois) | Seulement pour publier l'application ; l'APK peut être distribué à la main pour un pilote. |

## 1. Préparer le serveur

```bash
# Connexion en root la première fois, puis création d'un utilisateur dédié
adduser deploy && usermod -aG sudo deploy
# Pare-feu : seulement SSH, HTTP, HTTPS (PostgreSQL ne doit JAMAIS être ouvert sur Internet)
ufw allow OpenSSH && ufw allow 80 && ufw allow 443 && ufw enable

apt update && apt upgrade -y
apt install -y nginx postgresql git unzip certbot python3-certbot-nginx \
  php8.4-fpm php8.4-cli php8.4-pgsql php8.4-mbstring php8.4-xml php8.4-curl php8.4-zip php8.4-gd php8.4-intl php8.4-bcmath
# Composer : https://getcomposer.org/download/
```

Ne **pas** installer Xdebug sur le serveur (il rend PHP environ 10 fois plus lent).

PHP 8.3 minimum (`composer.json`). Si votre Ubuntu propose une autre version de PHP (8.3), adaptez `php8.4-…` en conséquence.

## 2. Base de données PostgreSQL

```bash
sudo -u postgres psql
CREATE USER afristock WITH PASSWORD 'UN_MOT_DE_PASSE_LONG_ET_UNIQUE';
CREATE DATABASE afristock OWNER afristock ENCODING 'UTF8';
\q
```
PostgreSQL écoute par défaut sur `localhost` uniquement : laissez-le ainsi.

## 3. Installer l'API

```bash
sudo mkdir -p /var/www/afristock && sudo chown deploy: /var/www/afristock
cd /var/www/afristock
git clone <adresse-du-dépôt-GitHub> .
cd afristock-api
composer install --no-dev --optimize-autoloader
cp .env.example .env
php artisan key:generate
```

### Le fichier `.env` de production
Modifiez `afristock-api/.env` (ne le versionnez jamais) :

```ini
APP_NAME=AfriStock
APP_ENV=production
APP_DEBUG=false                       # sinon les erreurs affichent du code et des identifiants
APP_URL=https://api.votre-domaine.com
APP_LOCALE=fr
LOG_LEVEL=warning

DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=afristock
DB_USERNAME=afristock
DB_PASSWORD=UN_MOT_DE_PASSE_LONG_ET_UNIQUE

# L'application mobile n'a pas d'origine web : CORS ne concerne que d'éventuelles versions web.
# Mettre l'adresse exacte du site web de l'application, ou laisser vide si elle n'existe pas.
CORS_ALLOWED_ORIGINS=https://app.votre-domaine.com

SANCTUM_EXPIRATION=129600             # 90 jours, en minutes

MAIL_MAILER=smtp
MAIL_HOST=smtp.votre-fournisseur.com
MAIL_PORT=587
MAIL_USERNAME=...
MAIL_PASSWORD=...
MAIL_FROM_ADDRESS=ne-pas-repondre@votre-domaine.com
MAIL_FROM_NAME=AfriStock
```

Puis :
```bash
php artisan migrate --force
php artisan db:seed --class=PlanAbonnementSeeder --force   # crée les plans d'abonnement (Essai gratuit, Starter, Pro, Business)
php artisan config:cache && php artisan route:cache && php artisan view:cache && php artisan filament:optimize
sudo chown -R www-data:www-data storage bootstrap/cache
sudo chmod -R u+rwX storage bootstrap/cache
```
> **Ne lancez jamais `DemoSeeder`** : il refuse de tourner en production, et c'est voulu (il crée des comptes avec des mots de passe connus).

Après chaque modification du `.env`, relancez `php artisan config:cache`.

### Premier administrateur de la console
```bash
php artisan afristock:creer-admin votre-email@exemple.com "Votre Nom"
```
Le mot de passe est demandé à l'écran (8 caractères minimum, choisissez-en un long). N'utilisez **pas** `admin@afristock.test` : ce compte n'existe que sur votre PC de développement. Connectez-vous ensuite à `https://api.votre-domaine.com/admin` : en production, la console **impose la double authentification** dès la première connexion (scannez le QR code avec une application comme Google Authenticator ou Authy, puis **notez les codes de secours** hors du serveur). Il faut donc avoir un téléphone prêt à ce moment-là.

## 4. nginx

`/etc/nginx/sites-available/afristock` :
```nginx
server {
    listen 80;
    server_name api.votre-domaine.com;
    root /var/www/afristock/afristock-api/public;
    index index.php;

    client_max_body_size 6M;          # photos de produits et logos : 4 Mo maximum côté application

    location / { try_files $uri /index.php?$query_string; }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.4-fpm.sock;
    }

    location ~ /\.(?!well-known) { deny all; }
}
```
```bash
sudo ln -s /etc/nginx/sites-available/afristock /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d api.votre-domaine.com    # HTTPS gratuit (Let's Encrypt), renouvelé automatiquement
```
Certbot ajoute le bloc HTTPS et la redirection. Vérifiez : `https://api.votre-domaine.com/api/v1/ping` doit répondre `{"app":"AfriStock","status":"ok"}`.

PHP-FPM : dans `/etc/php/8.4/fpm/php.ini`, `upload_max_filesize = 6M` et `post_max_size = 8M`, puis `sudo systemctl restart php8.4-fpm`. Activez aussi OPcache (`opcache.enable=1`).

## 5. Tâches planifiées (obligatoire)

L'API envoie chaque matin les notifications de dettes échues (08:00, heure du Cameroun) et purge les anciennes notifications la nuit. Cela passe par le planificateur de Laravel, qu'il faut déclencher **chaque minute** :

```bash
sudo crontab -u www-data -e
```
```cron
* * * * * cd /var/www/afristock/afristock-api && php artisan schedule:run >> /dev/null 2>&1
```
Sans cette ligne, les notifications de dettes ne partent pas.

## 6. Sauvegardes (obligatoire avant le premier vrai client)

**Deux choses à sauvegarder**, pas une :
1. **La base PostgreSQL** (clients, ventes, stock…).
2. **Le dossier `afristock-api/storage/app/private`** : il contient les **photos des produits et les logos**. Une sauvegarde de la base seule les perdrait.

Exemple de script `/usr/local/bin/afristock-sauvegarde.sh` (à rendre exécutable) :
```bash
#!/bin/bash
set -euo pipefail
DEST=/var/backups/afristock
mkdir -p "$DEST"
DATE=$(date +%F)
sudo -u postgres pg_dump -Fc afristock > "$DEST/base-$DATE.dump"
tar -czf "$DEST/fichiers-$DATE.tar.gz" -C /var/www/afristock/afristock-api/storage/app private
# Conserver 14 jours
find "$DEST" -type f -mtime +14 -delete
```
```cron
30 2 * * * /usr/local/bin/afristock-sauvegarde.sh
```
Puis **copiez ces sauvegardes hors du serveur** (autre machine, stockage objet, `rclone`…) : si le serveur est perdu, les sauvegardes qui s'y trouvent le sont aussi.

**Testez une restauration** avant de vous y fier : `createdb afristock_test && pg_restore -d afristock_test --no-owner base-AAAA-MM-JJ.dump`, puis comparez quelques comptages. (Sur Windows, `scripts/sauvegarde.ps1` et `scripts/restauration-test.ps1` font cela pour la base de développement.)

## 7. Mises à jour

```bash
cd /var/www/afristock && git pull
cd afristock-api
composer install --no-dev --optimize-autoloader
php artisan migrate --force
php artisan config:cache && php artisan route:cache && php artisan view:cache && php artisan filament:optimize
sudo systemctl reload php8.4-fpm
```
Faites une sauvegarde juste avant. Lancez `composer audit` de temps en temps (alertes de sécurité des dépendances).

## 8. Application mobile (Android)

### Identité de l'application — à changer **avant** la première publication
Aujourd'hui l'identifiant est `com.example.afristock` : Google Play **refuse** `com.example`, et l'identifiant ne peut plus être changé après publication. Choisissez-le maintenant (par ex. `com.votre-entreprise.afristock`) et remplacez-le dans `afristock/android/app/build.gradle.kts` (`namespace` et `applicationId`).

### Signature
```powershell
cd afristock\android
keytool -genkey -v -keystore afristock-cle.jks -keyalg RSA -keysize 2048 -validity 10000 -alias afristock
```
**Gardez ce fichier et son mot de passe en lieu sûr (et sauvegardé)** : perdre la clé empêche de publier des mises à jour. Créez `android/key.properties` (non versionné) avec `storePassword`, `keyPassword`, `keyAlias=afristock`, `storeFile=afristock-cle.jks`, puis déclarez cette signature dans `build.gradle.kts` (actuellement la version « release » utilise la clé de debug).

### Construire
```powershell
cd afristock
flutter build appbundle --release --dart-define=API_URL=https://api.votre-domaine.com/api/v1   # pour Google Play
flutter build apk --release --dart-define=API_URL=https://api.votre-domaine.com/api/v1         # pour distribuer à la main
```
`API_URL` est **obligatoirement** l'adresse HTTPS de production : sinon l'application viserait l'API de votre PC. Le fichier se trouve dans `build\app\outputs\`. Incrémentez `version:` dans `pubspec.yaml` à chaque publication (le nombre après `+` doit augmenter).

### Google Play
Fiche du magasin (nom, description, captures d'écran, icône), politique de confidentialité (adresse web obligatoire : l'application collecte des noms et téléphones de clients), questionnaire de classification du contenu. Prévoyez un test fermé avant la publication publique.

## 9. Liste de contrôle avant ouverture

- [ ] `APP_ENV=production`, `APP_DEBUG=false`, `APP_KEY` propre au serveur
- [ ] HTTPS actif, `ping` répond, HTTP redirigé vers HTTPS
- [ ] Mot de passe PostgreSQL fort, base non exposée (`ufw status`)
- [ ] Administrateur créé, **2FA activée**, aucun compte `@afristock.test`
- [ ] Plans d'abonnement présents **avec leurs prix**, et **moyens de paiement** renseignés (console → Plans et abonnements → Moyens de paiement)
- [ ] Un e-mail « mot de passe oublié » arrive réellement
- [ ] `schedule:run` dans le cron
- [ ] Sauvegarde nocturne **hors serveur** (base **et** `storage/app/private`), restauration testée
- [ ] Inscription → vente → facture PDF → photo de produit testés **depuis un vrai téléphone** sur l'API de production
- [ ] Identifiant d'application définitif et signature de l'APK (voir [BUILD.md](BUILD.md))
- [ ] Politique de confidentialité publiée

## 10. Ce qui n'existe pas encore (à connaître)

- **Notifications push** (Firebase) : les notifications sont visibles dans l'application mais ne s'affichent pas téléphone verrouillé.
- **Paiement automatique de l'abonnement** : l'entreprise paie par MoMo / Orange Money aux numéros affichés dans l'application et reçoit des rappels avant l'échéance, mais c'est vous qui vérifiez le paiement et prolongez l'abonnement dans la console ([fiche](fonctionnalites/ABO-paiement-abonnement.md)). Le bouton « Relancer » de la console ouvre la modification d'abonnement ; il n'envoie pas de message.
- **Version iOS / App Store** : non préparée (nécessite un Mac et un compte Apple Developer).
