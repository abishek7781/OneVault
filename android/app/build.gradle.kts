plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.onevault.abi"
    // Overridden above flutter.compileSdkVersion (34): file_picker's
    // transitive flutter_plugin_android_lifecycle dependency requires
    // compiling against API 36+. Independent of minSdk/targetSdk below.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (java.time APIs on API < 26).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.onevault.abi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// Names the built output OpenVault-<variant>.apk instead of the default
// app-<variant>.apk (Gradle's replacement for the deprecated
// android.defaultConfig.archivesBaseName). This renames Gradle's own
// per-variant output under outputs/apk/<variant>/, but the Flutter Gradle
// plugin separately copies that into outputs/flutter-apk/ — the folder
// `flutter build apk` actually reports — using its own hardcoded
// app-<mode>.apk name, ignoring archivesName. renameOpenVaultApk below
// adds an OpenVault-named copy there too, without touching the app-*.apk
// file Flutter's own tooling expects to find.
base {
    archivesName.set("OpenVault")
}

val renameOpenVaultApk by tasks.registering {
    doLast {
        val flutterApkDir = layout.buildDirectory.dir("outputs/flutter-apk").get().asFile
        flutterApkDir
            .listFiles { file -> file.name.startsWith("app-") && file.name.endsWith(".apk") }
            ?.forEach { apk ->
                apk.copyTo(File(flutterApkDir, apk.name.replaceFirst("app-", "OpenVault-")), overwrite = true)
            }
    }
}

tasks.matching { it.name.startsWith("assemble") }.configureEach {
    finalizedBy(renameOpenVaultApk)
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
}
