# Construire l'application (Web, Windows, Android, Linux, iOS)

## Qui construit quoi

| Plateforme | Où la construire | Ce qu'on distribue | Comment l'utilisateur installe |
|---|---|---|---|
| **Windows** | votre PC Windows (`scripts\build.ps1`) ou GitHub | **`AfriStock-Setup-1.0.0.exe`** | double-clic → assistant (français/anglais) → raccourcis menu Démarrer (et Bureau en option) ; désinstallation dans *Paramètres → Applications* |
| **Android** | votre PC Windows ou GitHub | **`AfriStock-1.0.0.apk`** | ouvrir le fichier sur le téléphone, autoriser « sources inconnues » une fois |
| **Android (Google Play)** | votre PC Windows ou GitHub | `AfriStock-1.0.0.aab` | envoyé sur la console Google Play, pas installable directement |
| **Linux** | **GitHub uniquement** (ou un PC Linux) | **`AfriStock-1.0.0-amd64.deb`** | double-clic (Ubuntu, Debian, Mint…) ou `sudo apt install ./AfriStock-1.0.0-amd64.deb` → AfriStock dans le menu des applications |
| **Web** | votre PC Windows ou GitHub | dossier `web` (ou `AfriStock-web-1.0.0.zip`) | déposé sur un serveur HTTPS ; dans Chrome, l'icône « Installer » ajoute AfriStock comme une application |
| **iOS** | **GitHub uniquement** (ou un Mac) | `Runner.app` **non signé** | aucune installation possible sans compte Apple Developer (voir § 4) |

L'installateur Windows contient les bibliothèques Visual C++ : AfriStock démarre sur un PC neuf, sans rien installer d'autre. Il s'installe sans droits d'administrateur (pour l'utilisateur courant) ; l'assistant propose aussi « pour tous les utilisateurs ». Une nouvelle version s'installe par-dessus l'ancienne.

**Avertissement Windows « l'éditeur n'a pas pu être vérifié » (SmartScreen)** : normal tant que l'installateur n'est pas signé. L'utilisateur clique sur *Informations complémentaires → Exécuter quand même*. Pour le supprimer, il faut un **certificat de signature de code** (≈ 100 à 400 USD/an, au nom de votre entreprise) ; dites-moi quand vous l'avez, j'ajoute la signature au script.

**Linux et iOS ne se construisent pas sous Windows** : ce n'est pas un réglage manquant, les compilateurs d'Apple et de Linux n'existent pas sur Windows. Le fichier `.github/workflows/build.yml` les construit automatiquement sur des machines GitHub.

## 1. Votre PC (Windows)

### Outils nécessaires
| Outil | État sur ce PC |
|---|---|
| Flutter 3.41 | installé (`C:\flutter`) |
| Android SDK (plates-formes 34 à 36, outils de build 35 et 36.1, NDK 28.2.13676358, CMake 3.22.1) | installé (`C:\Android\Android\Sdk`) |
| **Java 17** (Gradle et le SDK Android l'exigent) | installé : Microsoft OpenJDK 17, déclaré à Flutter avec `flutter config --jdk-dir`. Votre `JAVA_HOME` système (Java 8) n'a **pas** été modifié : il reste utilisable par vos autres projets. |
| Gradle | téléchargé automatiquement au premier build Android (version 8.14, via `gradlew`) : **rien à installer** |
| Visual Studio 2022 + « Développement Desktop en C++ » | nécessaire pour la cible Windows (voir « Vérifier l'installation ») |
| Licences Android | à accepter une fois : `flutter doctor --android-licenses`, répondre `y` |
| Inno Setup 6 (fabrique `AfriStock-Setup.exe`) | installé (`%LOCALAPPDATA%\Programs\Inno Setup 6`) ; sinon `winget install JRSoftware.InnoSetup --source winget` |

### Vérifier l'installation
```powershell
flutter doctor -v
```
Tout doit être coché, sauf éventuellement « Android Studio » (inutile pour construire en ligne de commande) et les appareils.

### Construire
```powershell
cd afristock
.\scripts\build.ps1 -Cible windows -ApiUrl https://api.votre-domaine.com/api/v1   # → AfriStock-Setup-1.0.0.exe
.\scripts\build.ps1 -Cible apk -ApiUrl https://api.votre-domaine.com/api/v1       # → AfriStock-1.0.0.apk
.\scripts\build.ps1 -Cible all -ApiUrl https://api.votre-domaine.com/api/v1 -Verifier
.\scripts\build.ps1 -Cible web -Essai      # essai local, vise l'API de votre PC
```
Les fichiers arrivent dans `afristock\dist\` (non versionné) : `AfriStock-Setup-<version>.exe`, `AfriStock-<version>.apk`, `AfriStock-<version>.aab`, et les dossiers `web` et `windows` (version Windows sans installation). La version vient de `pubspec.yaml`.

Fichiers de l'installateur : `installer/windows/afristock.iss` (Inno Setup), `scripts/installateur-windows.ps1` (ajoute les bibliothèques Visual C++ et compile), `installer/linux/construire-deb.sh` (paquet Linux). L'icône Windows se régénère depuis le logo avec `scripts\icone-windows.ps1`.

Le script **refuse** de construire sans `-ApiUrl` (ou sans `-Essai`) : une application construite sans adresse viserait `127.0.0.1`, c'est-à-dire le téléphone du client lui-même, et ne fonctionnerait pour personne. Il refuse aussi une adresse qui ne commence pas par `https://`. `-Verifier` joue l'analyse et les tests avant de construire.

## 2. GitHub (toutes les plateformes, y compris Linux et iOS)

Le workflow **Build** se lance à chaque envoi sur `main`, sur chaque demande de fusion, et à la demande (GitHub → onglet **Actions** → *Build* → *Run workflow*). Il analyse et teste, puis construit toutes les plateformes ; les installateurs (`.exe`, `.apk`, `.aab`, `.deb`) se téléchargent dans le résumé de l'exécution (rubrique **Artifacts**, 14 jours). Le paquet `.deb` y est réellement installé puis désinstallé pour vérifier qu'il fonctionne.

### Publier une version (page « Releases »)
1. Changez la version dans `afristock/pubspec.yaml` (par exemple `version: 1.0.1+2`).
2. Envoyez le changement, puis une étiquette du même numéro :
   ```powershell
   git tag v1.0.1
   git push origin v1.0.1
   ```
3. Le workflow construit tout et crée une **Release** sur GitHub (onglet *Releases* du dépôt) avec `AfriStock-Setup-1.0.1.exe`, `AfriStock-1.0.1.apk`, `.aab`, `.deb` et le site web en `.zip`. Ces fichiers restent disponibles sans limite de durée : c'est le lien à donner à vos clients.

L'étiquette doit correspondre à la version de `pubspec.yaml`, sinon la publication est refusée. Ne publiez pas avant d'avoir réglé `API_URL` (ci-dessous) : la Release le signale si ce n'est pas fait.

**À régler une fois** : GitHub → Settings → Secrets and variables → Actions → onglet *Variables* → `API_URL` = `https://api.votre-domaine.com/api/v1`.
Tant que cette variable n'existe pas, les builds visent `127.0.0.1` : ils prouvent que tout compile, mais ne servent pas à distribuer.

## 3. Publier sur Google Play : signature et identifiant

### a) Identifiant de l'application — **à faire avant la première publication**
Aujourd'hui : `com.example.afristock`. Google Play le **refuse**, et il ne peut plus être changé après publication. Choisissez-le maintenant, par exemple `com.votre-entreprise.afristock`, puis remplacez-le dans :
- `afristock/android/app/build.gradle.kts` (`namespace` **et** `applicationId`) ;
- le dossier Kotlin `afristock/android/app/src/main/kotlin/com/example/afristock/` (le chemin et la ligne `package` de `MainActivity.kt`) ;
- `afristock/ios/Runner.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`), et `afristock/linux/CMakeLists.txt` (`APPLICATION_ID`).

Dites-moi l'identifiant choisi et je fais ces remplacements et je vérifie que tout compile.

### b) Clé de signature
```powershell
cd afristock\android
keytool -genkey -v -keystore afristock-cle.jks -keyalg RSA -keysize 2048 -validity 10000 -alias afristock
```
(`keytool` est dans `C:\Program Files\Microsoft\jdk-17.0.21.102-hotspot\bin`.)
Créez `afristock\android\key.properties` :
```properties
storeFile=afristock-cle.jks
storePassword=<mot de passe du keystore>
keyAlias=afristock
keyPassword=<mot de passe de la clé>
```
Ces deux fichiers sont **exclus de Git** (`.gitignore`). **Sauvegardez le `.jks` et ses mots de passe hors de votre PC** (gestionnaire de mots de passe, clé USB) : perdre la clé interdit définitivement les mises à jour de l'application sur Google Play.

Le `build.gradle.kts` utilise cette clé automatiquement quand `key.properties` existe ; sinon il signe avec la clé de test (le script le signale en jaune).

**Pour GitHub** : encodez le keystore (`[Convert]::ToBase64String([IO.File]::ReadAllBytes("afristock-cle.jks"))`) et créez 4 *secrets* : `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

### c) Numéro de version
`afristock/pubspec.yaml` : `version: 1.0.0+1`. Le nombre après `+` doit **augmenter à chaque envoi** sur Google Play.

## 4. iOS (App Store)
Le workflow vérifie que l'application compile pour iOS (sans signature). Pour publier il faut : un **compte Apple Developer** (99 USD/an), un certificat de distribution et un profil de provisionnement, puis une étape de signature dans le workflow. Ce n'est pas préparé tant que vous n'avez pas ce compte.

## 5. Problèmes fréquents
- **« Could not determine java version »** : Flutter utilise un Java trop ancien → `flutter config --jdk-dir="C:\Program Files\Microsoft\jdk-17.0.21.102-hotspot"`.
- **« Android license status unknown / not accepted »** : `flutter doctor --android-licenses`.
- **Première construction Android très longue** (jusqu'à 25 min sur ce PC) : Gradle télécharge ses dépendances, la plate-forme 35 et CMake ; les suivantes prennent environ 1 min.
- **« [CXX1101] NDK at … did not have a source.properties file »** : le dossier `Sdk\ndk\28.2.13676358` existe mais est vide (téléchargement interrompu). Supprimez-le, puis `sdkmanager "ndk;28.2.13676358"`. Si `sdkmanager` reste bloqué (il interroge un index Google parfois très lent), installez le NDK à la main : téléchargez `https://dl.google.com/android/repository/android-ndk-r28c-windows.zip` (748 Mo), extrayez-le et renommez le dossier `android-ndk-r28c` en `Sdk\ndk\28.2.13676358`. Le fichier `source.properties` doit indiquer `Pkg.Revision = 28.2.13676358`.
- **Linux : « The following required packages were not found: libsecret-1 »** (sur un PC Ubuntu) : `sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev libsecret-1-dev` (`libsecret` sert au stockage sécurisé de la session).
- **Windows : « Visual Studio is missing necessary components »** : ouvrir *Visual Studio Installer* → Modifier → cocher **Développement Desktop en C++**.
