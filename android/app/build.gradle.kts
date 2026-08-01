import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release imzası iki kaynaktan okunabilir (öncelik sırasıyla):
//   1) Environment: KEYSTORE_PATH, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD
//      (CI için; secret'lar Gradle çıktısına basılmaz)
//   2) android/key.properties dosyası (yerel; Git'e girmez)
// Kurulum: android/key.properties.example ve docs/release_signing.md
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

val envKeystorePath: String? = System.getenv("KEYSTORE_PATH")
val signingStoreFile: String? =
    envKeystorePath ?: keystoreProperties.getProperty("storeFile")
val signingStorePassword: String? =
    System.getenv("KEYSTORE_PASSWORD") ?: keystoreProperties.getProperty("storePassword")
val signingKeyAlias: String? =
    System.getenv("KEY_ALIAS") ?: keystoreProperties.getProperty("keyAlias")
val signingKeyPassword: String? =
    System.getenv("KEY_PASSWORD") ?: keystoreProperties.getProperty("keyPassword")

val hasReleaseKeystore = !signingStoreFile.isNullOrBlank() &&
    !signingStorePassword.isNullOrBlank() &&
    !signingKeyAlias.isNullOrBlank() &&
    !signingKeyPassword.isNullOrBlank()

// Geliştirici, mağazaya GİTMEYECEK yerel release denemeleri için debug
// imzasını AÇIKÇA isteyebilir; sessiz fallback yoktur.
val allowDebugSignedRelease =
    System.getenv("ALLOW_DEBUG_SIGNED_RELEASE") == "true"

// Staging build'leri ayri bir uygulama kimligi ve etiketle kurulur; ayni
// cihazda production surumuyle yan yana yasayabilir. Varsayilan bos:
//   ANDROID_APPLICATION_ID_SUFFIX=.staging  veya  -PappIdSuffix=.staging
val appIdSuffix: String = (System.getenv("ANDROID_APPLICATION_ID_SUFFIX")
    ?: (project.findProperty("appIdSuffix") as String?)
    ?: "").trim()
require(appIdSuffix.isEmpty() || Regex("^\\.[a-z][a-z0-9_]*$").matches(appIdSuffix)) {
    "Gecersiz application id eki: '$appIdSuffix' (ornek: .staging)"
}
val appLabel: String = System.getenv("ANDROID_APP_LABEL")
    ?: if (appIdSuffix.isEmpty()) "Nöbetçi Eczanem" else "Nöbetçi Eczanem (Staging)"

android {
    namespace = "com.nobetcieczanem.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.nobetcieczanem.app" + appIdSuffix
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appLabel"] = appLabel
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = signingKeyAlias
                keyPassword = signingKeyPassword
                storeFile = file(signingStoreFile!!)
                storePassword = signingStorePassword
            }
        }
    }

    buildTypes {
        release {
            // Sessiz debug fallback YOKTUR:
            //  * keystore varsa gerçek imza,
            //  * ALLOW_DEBUG_SIGNED_RELEASE=true ise (yalnızca yerel deneme)
            //    debug imzası,
            //  * aksi halde İMZASIZ çıktı üretilir ve build logunda açık
            //    uyarı basılır; imzasız paket mağazaya yüklenemez.
            signingConfig = when {
                hasReleaseKeystore -> signingConfigs.getByName("release")
                allowDebugSignedRelease -> signingConfigs.getByName("debug")
                else -> null
            }
        }
    }

    if (!hasReleaseKeystore) {
        val reason = if (allowDebugSignedRelease) {
            "UYARI: Release, DEBUG anahtariyla imzalanacak " +
                "(ALLOW_DEBUG_SIGNED_RELEASE=true). Magazaya YUKLENEMEZ."
        } else {
            "UYARI: Release keystore tanimli degil; cikti IMZASIZ olacak ve " +
                "magazaya yuklenemez. Kurulum: docs/release_signing.md " +
                "(android/key.properties veya KEYSTORE_* env degiskenleri)."
        }
        logger.warn(reason)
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
