plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.github.solanachetis.seeker_wallet_guard"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.solanachetis.seeker_wallet_guard"
        // Same floor as the codama-kotlin Android demo the core is tested in.
        minSdk = 31
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The transaction guard and the core (RPC, transaction reader, wallet health) come from codama-kotlin,
    // pinned as a git submodule and compiled as they are: no copy to drift.
    sourceSets["main"].java.srcDir("../../third_party/codama-kotlin/kotlin-demo/src/main/kotlin")

    buildFeatures { buildConfig = true }

    // dApp Store release key. It lives OUTSIDE the repository: its path and passwords come from
    // ~/.gradle/gradle.properties (swgKeystorePath, swgKeystorePwd, swgKeyPwd) or the environment
    // (SWG_KEYSTORE_PATH, SWG_KEYSTORE_PWD, SWG_KEY_PWD). Never write them in this file.
    val keystorePath = (findProperty("swgKeystorePath") as String?) ?: System.getenv("SWG_KEYSTORE_PATH")
    signingConfigs {
        create("dappStore") {
            if (keystorePath != null) {
                storeFile = file(keystorePath)
                storePassword = (findProperty("swgKeystorePwd") as String?) ?: System.getenv("SWG_KEYSTORE_PWD")
                keyAlias = "seeker-wallet-guard"
                keyPassword = (findProperty("swgKeyPwd") as String?) ?: System.getenv("SWG_KEY_PWD")
            }
        }
    }

    buildTypes {
        release {
            // With the release key when it is configured; otherwise the debug key, for local testing only.
            // Before any upload, `apksigner verify --print-certs` must NOT show "CN=Android Debug".
            signingConfig = if (keystorePath != null) signingConfigs.getByName("dappStore") else signingConfigs.getByName("debug")
        }
    }

    testOptions { unitTests.isReturnDefaultValues = true }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Same library the generated clients are written against.
    implementation("com.solanamobile:web3-solana:0.3.1")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.jetbrains.kotlin:kotlin-test")
    testImplementation("org.jetbrains.kotlinx:kotlinx-coroutines-test:1.10.2")
}

flutter {
    source = "../.."
}
