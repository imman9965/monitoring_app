// android/app/build.gradle
//
// Flavor-aware build configuration. Replace your existing app-level build.gradle
// with this content, or merge the `flavorDimensions` and `productFlavors` blocks.

plugins {
    id "com.android.application"
    id "kotlin-android"
    id "dev.flutter.flutter-gradle-plugin"
}

def localProperties = new Properties()
def localPropertiesFile = rootProject.file('local.properties')
if (localPropertiesFile.exists()) {
    localPropertiesFile.withReader('UTF-8') { reader ->
        localProperties.load(reader)
    }
}

def flutterVersionCode = localProperties.getProperty('flutter.versionCode') ?: '1'
def flutterVersionName = localProperties.getProperty('flutter.versionName') ?: '1.0'

android {
    namespace "com.howdy.attendance"
    compileSdk 34
    ndkVersion flutter.ndkVersion

            compileOptions {
                coreLibraryDesugaringEnabled true
                sourceCompatibility JavaVersion.VERSION_1_8
                        targetCompatibility JavaVersion.VERSION_1_8
            }

    kotlinOptions {
        jvmTarget = '1.8'
    }

    sourceSets {
        main.java.srcDirs += 'src/main/kotlin'
    }

    defaultConfig {
        applicationId "com.howdy.attendance"
        minSdkVersion 21
        targetSdkVersion 34
        versionCode flutterVersionCode.toInteger()
        versionName flutterVersionName
                multiDexEnabled true
    }

    // ==========================
    // Flavor configuration
    // ==========================
    flavorDimensions += "app"

    productFlavors {
        user {
            dimension "app"
            applicationIdSuffix ""        // base id: com.howdy.attendance
            versionNameSuffix ""
            resValue "string", "app_name", "Attendance"
        }
        admin {
            dimension "app"
            applicationIdSuffix ".admin"  // com.howdy.attendance.admin
            versionNameSuffix "-admin"
            resValue "string", "app_name", "Attendance Admin"
        }
    }

    buildTypes {
        release {
            // For real production builds, configure signing here
            signingConfig signingConfigs.debug
        }
    }
}

flutter {
    source '../..'
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'
}
