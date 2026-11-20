import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signature de production : `android/key.properties` (jamais versionné) décrit la clé.
// Sans ce fichier, la version « release » est signée avec la clé de debug : suffisant pour essayer
// l'application, mais refusé par Google Play. Voir docs/BUILD.md.
val cleProperties = Properties().apply {
    val fichier = rootProject.file("key.properties")
    if (fichier.exists()) fichier.inputStream().use { load(it) }
}

android {
    namespace = "com.example.afristock"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // À remplacer AVANT la première publication (Google Play refuse « com.example »,
        // et l'identifiant ne peut plus changer ensuite). Voir docs/BUILD.md.
        applicationId = "com.example.afristock"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (cleProperties.containsKey("storeFile")) {
            create("production") {
                storeFile = rootProject.file(cleProperties.getProperty("storeFile"))
                storePassword = cleProperties.getProperty("storePassword")
                keyAlias = cleProperties.getProperty("keyAlias")
                keyPassword = cleProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("production") ?: signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
