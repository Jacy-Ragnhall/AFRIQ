pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

// Pinned to the AGP 8 line on purpose. The Flutter 3.44 template defaults to
// AGP 9.0.1, but file_picker 11 cannot build against it: with built-in Kotlin
// off its own Kotlin sources are never compiled, and with it on its buildscript
// puts the Kotlin Gradle Plugin on the classpath, which AGP 9 rejects outright.
// On AGP 8 the plugin takes its supported path. Revisit when file_picker ships
// a built-in-Kotlin-ready release.
// Kotlin 2.2.20 is the floor Flutter 3.44 warns below; flutter_tts also
// declares 2.2.20 in its own buildscript, so this keeps the whole build on one
// Kotlin version instead of letting plugins disagree.
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.12.0" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
