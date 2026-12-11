import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "in.clutchapp.clutch"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs java.time on older Android.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "in.clutchapp.clutch"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // full = everything; lite = no SMS / Accessibility (src/lite/AndroidManifest.xml), so
    // Play Protect lets it install when sideloaded. Same applicationId: switching keeps data.
    flavorDimensions += "dist"
    productFlavors {
        create("full") { dimension = "dist" }
        create("lite") { dimension = "dist" }
        // Play Store: like full without the checkout helper (Play allows
        // Accessibility only for apps that help people with disabilities).
        create("play") { dimension = "dist" }
        create("demo") {
            dimension = "dist"
            applicationIdSuffix = ".demo"
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the keystore the APK stays unsigned and won't install:
            // never ship one signed with the public debug key.
            signingConfig = if (hasReleaseKeystore) signingConfigs.getByName("release") else null
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
    // Statement PDFs: text + password-protected files (Android's PdfRenderer does neither).
    implementation("com.tom-roush:pdfbox-android:2.0.27.0")
    // Gmail: Google's own authorization screen, no password or server.
    implementation("com.google.android.gms:play-services-auth:22.0.0")
    // SmsArrived starts the workmanager plugin's job; same version as the plugin.
    implementation("androidx.work:work-runtime:2.11.2")
    // It asks for 1.72, which has published vulnerabilities; pdfbox-android has no newer release.
    constraints {
        for (lib in listOf("bcprov", "bcpkix", "bcutil")) {
            implementation("org.bouncycastle:$lib-jdk15to18:1.87")
        }
    }
}
