// android/app/build.gradle.kts
//
// Flavor-aware build configuration. Two flavors share one codebase:
//   - "user"  -> com.howdy.attendance        (employee app)
//   - "admin" -> com.howdy.attendance.admin  (admin app, side-by-side install)

import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    FileInputStream(localPropertiesFile).use { localProperties.load(it) }
}

val flutterVersionCode: String = localProperties.getProperty("flutter.versionCode") ?: "1"
val flutterVersionName: String = localProperties.getProperty("flutter.versionName") ?: "1.0"

android {
    namespace = "com.howdy.attendance"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    sourceSets {
        getByName("main").java.srcDirs("src/main/kotlin")
    }

    defaultConfig {
        applicationId = "com.howdy.attendance"
        minSdk = flutter.minSdkVersion
        targetSdk = 34
        versionCode = flutterVersionCode.toInt()
        versionName = flutterVersionName
        multiDexEnabled = true
    }

    // ==========================
    // Flavor configuration
    // ==========================
    flavorDimensions += "app"

    productFlavors {
        create("user") {
            dimension = "app"
            // base id: com.howdy.attendance — no suffix
            resValue("string", "app_name", "Attendance")
        }
        create("admin") {
            dimension = "app"
            applicationIdSuffix = ".admin"  // com.howdy.attendance.admin
            versionNameSuffix = "-admin"
            resValue("string", "app_name", "Attendance Admin")
        }
    }

    buildTypes {
        getByName("release") {
            // For real production builds, configure signing here
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
