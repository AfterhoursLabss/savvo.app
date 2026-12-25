import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase Analytics reads its project from google-services.json, which is git-ignored (it holds an API key).
// Without the file the plugin is skipped: the app builds and runs, and analytics stays off.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Release signing: the Play upload key, described in android/key.properties
// (git-ignored, like the keystore). Without that file, release builds fall
// back to the debug key so `flutter run --release` still works locally.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.oxvishall.savvo"
    // flutter_local_notifications needs 37; go back to flutter.compileSdkVersion once that is 37 or higher.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Newer Java time classes on older phones, for scheduled notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.oxvishall.savvo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (keystorePropertiesFile.exists()) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // ContextCompat / ActivityCompat for the SMS permission (SmsBridge.kt).
    implementation("androidx.core:core-ktx:1.13.1")
    // Google Play's full-screen update window (AppUpdateBridge.kt).
    implementation("com.google.android.play:app-update:2.1.0")
    // Starts the "saved" wait when an SMS comes in while Savvo is closed (BankSmsReceiver.kt). Keep the version
    // the workmanager plugin uses.
    implementation("androidx.work:work-runtime:2.11.2")
}
