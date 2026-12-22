import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// La clé de signature de l'app publiée (Google Play) : android/key.properties
// (storeFile, storePassword, keyAlias, keyPassword), jamais commité, avec
// son fichier .jks. Sans lui, la version release est signée avec la clé de
// développement : bonne pour essayer, refusée par Google Play.
val proprietesCle =
    Properties().apply {
        val fichier = rootProject.file("key.properties")
        if (fichier.exists()) fichier.inputStream().use { load(it) }
    }

android {
    namespace = "be.tabl.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "be.tabl.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (proprietesCle.getProperty("storeFile") != null) {
            create("publication") {
                storeFile = rootProject.file(proprietesCle.getProperty("storeFile"))
                storePassword = proprietesCle.getProperty("storePassword")
                keyAlias = proprietesCle.getProperty("keyAlias")
                keyPassword = proprietesCle.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                signingConfigs.findByName("publication")
                    ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // La fenêtre de Google Play qui propose de noter l'app (canal
    // `tabl/note`, MainActivity) ; la bibliothèque même du paquet
    // in_app_review, qui applique encore kotlin-android (refusé par AGP 9).
    implementation("com.google.android.play:review:2.0.2")
}
