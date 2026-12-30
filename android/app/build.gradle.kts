import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.exists()) {
    keyPropertiesFile.inputStream().use { keyProperties.load(it) }
}

fun signingValue(envName: String, propName: String): String? {
    val envVal = System.getenv(envName)?.trim()
    if (!envVal.isNullOrEmpty()) return envVal
    val propVal = keyProperties.getProperty(propName)?.trim()
    return if (propVal.isNullOrEmpty()) null else propVal
}

val releaseStorePath = signingValue("EVANGELIZAE_KEYSTORE_PATH", "storeFile")
val releaseStorePassword = signingValue("EVANGELIZAE_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("EVANGELIZAE_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("EVANGELIZAE_KEY_PASSWORD", "keyPassword")
val releaseKeystoreFile = releaseStorePath?.let { rootProject.file(it) }

val hasReleaseSigning =
    releaseKeystoreFile != null &&
    releaseKeystoreFile.exists() &&
    releaseStorePassword != null &&
    releaseKeyAlias != null &&
    releaseKeyPassword != null

val requireReleaseSigning = System.getenv("EVANGELIZAE_REQUIRE_RELEASE_SIGNING") == "true"
val buildingReleaseTask = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

if (requireReleaseSigning && buildingReleaseTask && !hasReleaseSigning) {
    throw GradleException(
        "Release signing is required (set EVANGELIZAE_KEYSTORE_* env vars or android/key.properties).",
    )
}

android {
    namespace = "dev.ximarelli.evangelizae"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.ximarelli.evangelizae"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseKeystoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                logger.warn(
                    "Evangelizae release signing config not found; falling back to debug keystore.",
                )
                signingConfig = signingConfigs.getByName("debug")
            }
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
    implementation("androidx.work:work-runtime:2.9.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
