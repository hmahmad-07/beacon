import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val secretsProperties = Properties()
val secretsFile = rootProject.file("secrets.properties")

if (secretsFile.exists()) {
    secretsProperties.load(FileInputStream(secretsFile))
}

val apiKey: String = secretsProperties.getProperty("MAPS_API_KEY") ?: ""

// The upload key for Google Play: android/key.properties and android/app/upload-keystore.jks.
// Neither is ever in git.
val keyProperties = Properties()
val keyFile = rootProject.file("key.properties")

if (keyFile.exists()) {
    keyProperties.load(FileInputStream(keyFile))
}

android {
    namespace = "com.erp.app.admin.parc"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion // "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.erp.app.admin.parc"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] = apiKey
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties the build still runs on a phone, but Google Play refuses it.
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "release" else "debug")
        }
    }
}

flutter {
    source = "../.."
}
