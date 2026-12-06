import java.util.Properties

plugins {
    id("com.android.application")
    // Plugin Gradle Flutter wajib diterapkan setelah plugin Android dan Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Muat konfigurasi penandatanganan rilis dari android/key.properties.
// File key.properties dikecualikan dari Git melalui .gitignore demi keamanan kredensial.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

val isReleaseBuildRequested = gradle.startParameter.taskNames.any { task ->
    task.contains("Release", ignoreCase = true)
}
if (isReleaseBuildRequested && !hasReleaseKeystore) {
    throw GradleException(
        "Build release diblokir: android/key.properties tidak ditemukan. " +
            "Buat Upload Keystore release dan salin android/key.properties.example menjadi " +
            "android/key.properties agar AAB/APK tidak ditandatangani dengan debug key."
    )
}

android {
    namespace = "com.zantech.winkwheelie"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zantech.winkwheelie"
        // Mode ketuk layar murni kompatibel luas mulai Android 7.0 (API 24) hingga Android 16 (API 36)
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                val storeFilePath = keystoreProperties.getProperty("storeFile")
                require(!storeFilePath.isNullOrBlank()) {
                    "Properti 'storeFile' wajib diisi pada android/key.properties"
                }
                val resolvedStoreFile = file(storeFilePath)
                require(resolvedStoreFile.exists()) {
                    "File keystore tidak ditemukan di: ${resolvedStoreFile.absolutePath}"
                }
                storeFile = resolvedStoreFile
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Wajib memakai Upload Keystore release (bukan debug) saat membangun rilis Google Play.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }

            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )

            // Sertakan tabel simbol debug native (.so) ke dalam AAB untuk Google Play Console
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }

    // Pastikan seluruh library native (.so) disimpan uncompressed & aligned 16 KB (Android 15+)
    packaging {
        jniLibs {
            useLegacyPackaging = false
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
