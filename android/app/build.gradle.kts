import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // MainActivity is Kotlin, so on AGP 8 the Kotlin plugin has to be applied
    // explicitly. The Flutter Gradle Plugin must come after both.
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is read from android/key.properties, which is gitignored so
// the upload key never ships in the repo. When the file is absent (a fresh
// clone, or a developer running `flutter run --release` locally), the build
// falls back to the debug key so it still runs — it just cannot be uploaded to
// Play. See android/key.properties.example for the expected fields.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.afriq.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications, which uses java.time APIs
        // that do not exist on older Android versions. Desugaring backports
        // them; without it the build fails at checkDebugAarMetadata.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.afriq.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // Populated only when key.properties exists; otherwise the release
            // build type below selects the debug key instead of this one.
            if (hasReleaseKeystore) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // Lets `flutter run --release` work without the upload key, but
                // such a build must never be shipped to Play.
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
    // Supplies the desugaring enabled in compileOptions above. Enabling the
    // flag without this dependency fails with "coreLibraryDesugaring
    // configuration contains no dependencies" — the two must be set together.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
