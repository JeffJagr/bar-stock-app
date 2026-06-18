plugins {
    id("com.android.application")
<<<<<<< HEAD
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
=======
    id("kotlin-android")
    id("com.google.gms.google-services")
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
<<<<<<< HEAD
    namespace = "com.example.smart_bar_app"
=======
    // Placeholder namespace/application ID is replaced via CI for signed store builds.
    namespace = "com.placeholder.barstockapp"
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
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
<<<<<<< HEAD
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.smart_bar_app"
=======
        applicationId = "com.placeholder.barstockapp"
        // The semantic version (MAJOR.MINOR.PATCH) is defined in pubspec.yaml; keep versionName in sync.
        versionName = flutter.versionName
        // versionCode must monotonically increase with every semantic version bump for Play Console uploads.
        versionCode = flutter.versionCode
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
<<<<<<< HEAD
        versionCode = flutter.versionCode
        versionName = flutter.versionName
=======
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
    }

    buildTypes {
        release {
<<<<<<< HEAD
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
=======
            // Signing configs are supplied by CI/CD or locally via gradle.properties before publishing.
            // Keep this block unsigned so QA builds remain free of release credentials.
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
        }
    }
}

flutter {
    source = "../.."
}
<<<<<<< HEAD
=======

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:34.6.0"))
    implementation("com.google.firebase:firebase-analytics")
}
>>>>>>> e8dbb5441c5dcdc6bcbce030c9a12d86c6c37a7f
