plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android") // Required: compiles MainActivity.kt
    id("dev.flutter.flutter-gradle-plugin") // Must be after Kotlin plugin
    // Reads android/app/google-services.json for Firebase
    id("com.google.gms.google-services")
}

android {
    namespace = "com.califnco.waterapp"
    compileSdk = 37
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.califnco.waterapp"
        // Firebase Auth requires at least API 23.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

 buildTypes {
    release {
        // Keep debug signing for your demo
        signingConfig = signingConfigs.getByName("debug")
        // Disable R8 to prevent it from stripping needed classes
        isMinifyEnabled = false
        isShrinkResources = false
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
}