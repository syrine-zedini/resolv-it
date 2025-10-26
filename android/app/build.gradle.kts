plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")

    // Plugin Firebase (Google Services)
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.pfaproject"
    compileSdk = flutter.compileSdkVersion
    ndkVersion =  "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.example.pfaproject"
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Importer la BoM (Bill of Materials) Firebase
    implementation(platform("com.google.firebase:firebase-bom:33.16.0"))

    // Ajouter ici les produits Firebase nécessaires
    implementation("com.google.firebase:firebase-auth")
    // Exemple : Firestore
    // implementation("com.google.firebase:firebase-firestore")
    // Exemple : Analytics
    // implementation("com.google.firebase:firebase-analytics")
}
