import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload keystore for Play-compatible release builds — see docs/SIGNING.md
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val uploadKeystoreReady = keystorePropertiesFile.exists()
if (uploadKeystoreReady) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
} else {
    println(
        "android/key.properties not found — release builds fall back to the debug signing key. "
            + "For Play uploads, copy key.properties.template to key.properties and add your upload keystore."
    )
}

android {
    namespace = "com.snakegame.snake_game"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.snakegame.snake_game"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (uploadKeystoreReady) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                when {
                    uploadKeystoreReady -> signingConfigs.getByName("release")
                    else -> signingConfigs.getByName("debug")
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
