import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Baca kunci ketika bina APK. Jangan masukkan kunci ke dalam kod Dart.
val mapSecrets = Properties().apply {
    val localFile = rootProject.file("secrets.properties")
    if (localFile.exists()) localFile.inputStream().use { load(it) }
}
val mapsKey = (System.getenv("MAPS_API_KEY") ?: mapSecrets.getProperty("MAPS_API_KEY", "")).trim()

android {
    namespace = "my.edu.upsi.upsi_campus_navigation"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "my.edu.upsi.upsi_campus_navigation"
        manifestPlaceholders["MAPS_API_KEY"] = mapsKey
        resValue("bool", "google_maps_configured", mapsKey.isNotBlank().toString())
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // With a single Flutter target, exclude other processors' JNI
            // helpers too. Otherwise Android may accept an incompatible APK.
            if (project.findProperty("split-per-abi") != "true") {
                val abi = when (project.findProperty("target-platform")) {
                    "android-arm64" -> "arm64-v8a"
                    "android-arm" -> "armeabi-v7a"
                    "android-x64" -> "x86_64"
                    else -> null
                }
                if (abi != null) {
                    ndk.abiFilters.clear()
                    ndk.abiFilters.add(abi)
                }
            }
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
