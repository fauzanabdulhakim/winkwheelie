import java.util.Properties

plugins {
    id("com.android.application")
    // Plugin Gradle Flutter wajib diterapkan setelah plugin Android dan Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Muat konfigurasi penandatanganan rilis dari android/key.properties bila tersedia.
// File key.properties dikecualikan dari Git melalui .gitignore demi keamanan kredensial.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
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
        // MediaPipe tasks-vision 1.3.0 (dukungan penuh Android 16 KB page size) mensyaratkan minSdk 28
        minSdk = 28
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
                storeFile = file(storeFilePath)
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Gunakan Upload Keystore rilis dari android/key.properties; fallback ke debug hanya untuk uji lokal.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                logger.warn(
                    "PERINGATAN: android/key.properties belum ditemukan. " +
                        "Build release ditandatangani dengan debug key (TIDAK dapat diunggah ke Google Play). " +
                        "Salin android/key.properties.example menjadi android/key.properties sebelum rilis produksi."
                )
                signingConfigs.getByName("debug")
            }

            // Aktifkan optimasi R8 & resource shrinking secara eksplisit bersama aturan MediaPipe
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )

            // Sertakan tabel simbol debug native (.so) ke dalam AAB agar Google Play Console tidak menampilkan peringatan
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

dependencies {
    // CameraX untuk akses kamera depan berlatensi rendah (zero-copy preview & ImageAnalysis)
    val cameraXVersion = "1.4.1"
    implementation("androidx.camera:camera-core:$cameraXVersion")
    implementation("androidx.camera:camera-camera2:$cameraXVersion")
    implementation("androidx.camera:camera-lifecycle:$cameraXVersion")

    // MediaPipe Tasks Vision resmi dengan dukungan penuh Android 16 KB page size
    implementation("com.google.mediapipe:tasks-vision:1.3.0")
    implementation("com.google.guava:guava:32.1.3-android")
}
