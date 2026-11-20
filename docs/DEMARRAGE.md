# Démarrage — lancer le projet (Windows / WAMP)

## 1. L'API (Laravel + PostgreSQL)
```powershell
cd afristock-api
$env:PATH = "C:\Program Files\PostgreSQL\17\bin;" + $env:PATH   # nécessaire pour charger pdo_pgsql
php artisan migrate                   # crée/met à jour les tables en gardant vos données
php artisan db:seed                   # (première fois) crée les plans d'abonnement
.\serve.ps1                           # serveur sur http://0.0.0.0:8080 (pas `artisan serve`, voir plus bas)
```
Repartir d'une base vide : `php artisan migrate:fresh --seed` (efface toutes les données).
Vérifier que l'API répond : ouvrir `http://127.0.0.1:8080/api/v1/ping`.
Un téléphone sur le même Wi-Fi joint l'API à `http://<IP du PC>:8080/api/v1`.

**Pourquoi 8080 et pas 8000 ?** Un autre projet Laravel (APP-DAG) utilise souvent le port 8000 sur ce PC ; l'app aurait alors parlé à ce projet (erreur « The route api/v1/auth/login could not be found »). Si 8080 est pris à son tour, `serve.ps1` le dit et s'arrête : relancez avec un autre port (`.\serve.ps1 -Port 8090`) et indiquez-le à l'app avec `flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8090/api/v1`.

### Compte de démonstration
`php artisan db:seed --class=DemoSeeder` crée l'entreprise « Boutique Démo Mama Ngo » (plan Pro, valable 1 an) avec 10 produits, 4 catégories, un historique de stock, 2 clients, 4 ventes d'exemple (comptant, Mobile Money, à crédit, annulée) et un compte par rôle. Relançable à volonté : elle repart de zéro (et ne tourne jamais en production).

| Rôle | E-mail | Mot de passe |
|---|---|---|
| Propriétaire | `gerant@demo.afristock.test` | `demo12345` |
| Magasinier | `magasinier@demo.afristock.test` | `demo12345` |
| Vendeur / Caissier | `vendeur@demo.afristock.test` | `demo12345` |
| Comptable | `comptable@demo.afristock.test` | `demo12345` |
| **Console d'administration** (`/admin`) | `admin@afristock.test` | `admin12345` |

## 2. L'application (Flutter)
```powershell
cd afristock
flutter run -d chrome                 # ouvre l'application dans Chrome
```
Aucun émulateur Android n'est installé sur ce PC : Chrome (ou Edge) sert pour les essais.
Téléphone Android réel : `flutter run --dart-define=API_URL=http://<IP du PC>:8080/api/v1`.

## 3. Lancer les tests
```powershell
cd afristock-api ; php artisan test                 # API, sur SQLite en mémoire
cd afristock     ; flutter test ; flutter analyze   # application
```
- API sur PostgreSQL (comme en production) : définir `DB_CONNECTION=pgsql` et `DB_DATABASE=afristock_test` avant `php artisan test`.
- Écran du journal d'activité : `test/journal_test.dart` (tourne avec `flutter test`, sans API).
- Tests contre une vraie API en marche (créent une entreprise de démonstration) :
  `flutter test test/live_api_test.dart test/live_stock_test.dart test/live_equipe_test.dart test/live_ventes_test.dart test/live_clients_test.dart test/live_dashboard_test.dart test/live_rapports_test.dart test/live_notifications_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1`

## Problèmes d'environnement connus
1. **`pdo_pgsql` ne se charge pas** sans `C:\Program Files\PostgreSQL\17\bin` dans le PATH (`serve.ps1` l'ajoute lui-même). Solution durable : ajouter ce dossier au PATH Windows, puis redémarrer le terminal.
2. **`artisan serve` plante** avec `CarbonPeriod::getIterator() must be compatible with DatePeriod::getIterator()`. Cause : avec le `php.ini` de WAMP, la combinaison Xdebug + opcache + intl + pgsql déclenche un bug de PHP 8.4.27 ; retirer l'une de ces extensions le supprime. `serve.ps1` lance donc PHP sans Xdebug. Avec `artisan serve` ou Apache, désactivez Xdebug (ou une de ces extensions) pour l'API.


## 5. Installer l'application sur un téléphone Android (pilote)

À faire une seule fois :
1. `flutter doctor --android-licenses` puis répondre **y** à chaque licence (c'est vous qui acceptez les licences Google : je ne le fais pas à votre place).
2. Vérifier avec `flutter doctor` que « Android toolchain » est coché.

Construire l'application :
```powershell
cd afristock
# Le téléphone doit joindre l'API : utilisez l'adresse IP du PC sur le Wi-Fi (ipconfig) ou, en production, l'adresse HTTPS de l'API.
flutter build apk --release --dart-define=API_URL=http://192.168.1.10:8080/api/v1
```
Le fichier est `build\app\outputs\flutter-apk\app-release.apk` : copiez-le sur le téléphone (câble, WhatsApp, Drive) et ouvrez-le (autoriser les sources inconnues).

Points d'attention :
- **PC + téléphone sur le même Wi-Fi**, serveur lancé avec `.\serve.ps1` (il écoute sur toutes les interfaces) ; autoriser le port 8080 dans le pare-feu Windows si le téléphone n'y arrive pas.
- Android refuse par défaut le HTTP simple dans une application publiée : pour un test local, le plus simple est de faire passer l'API par HTTPS (hébergement) ; sinon ajouter `android:usesCleartextTraffic="true"` à `<application>` dans `android/app/src/main/AndroidManifest.xml` **pour le test uniquement**.
- La permission Internet est déjà déclarée dans le manifeste.
- Pour publier sur Google Play il faudra en plus un identifiant d'application définitif, une signature (keystore) et les visuels du magasin : à traiter avec la mise en production.
## 6. Mise en production
Voir **[DEPLOIEMENT.md](DEPLOIEMENT.md)** (serveur, HTTPS, tâches planifiées, sauvegardes, signature de l'application).
