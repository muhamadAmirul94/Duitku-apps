import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is read from android/key.properties, which is gitignored.
// See README.md > "Release signing". Never commit the keystore or passwords.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKeystore = keystoreProperties.getProperty("storeFile") != null

// AdMob IDs are read from android/admob.properties (gitignored; see docs/PLAY_STORE.md):
//   appId=ca-app-pub-...~...   bannerId=ca-app-pub-.../...   rewardedId=ca-app-pub-.../...
// Debug builds ALWAYS use Google's official test IDs, even when the file exists, so testing on your
// own phone can never click or show real ads. Release (and profile) builds use the production IDs
// from the file; without it they start no ads at all.
val admobProperties = Properties().apply {
    val file = rootProject.file("admob.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val admobTestAppId = "ca-app-pub-3940256099942544~3347511713"
val admobTestBannerId = "ca-app-pub-3940256099942544/9214589741"
val admobTestRewardedId = "ca-app-pub-3940256099942544/5224354917"

// MYBUDGETLY_TEST_ADS=true makes a release build use the test IDs too: for release APKs that are
// installed on your own phone for testing (R8 and signing as in production, but never live ads).
// Never set it for the App Bundle you upload to Play.
val forceTestAds = System.getenv("MYBUDGETLY_TEST_ADS")?.trim()?.lowercase() == "true"
if (forceTestAds) logger.lifecycle("MYBUDGETLY_TEST_ADS=true: this build shows Google's test ads only.")

// Production IDs, checked so a typo fails the build instead of silently showing no ads.
val admobAppId: String? = admobProperties.getProperty("appId")?.trim()?.ifEmpty { null }
val admobBannerId: String? = admobProperties.getProperty("bannerId")?.trim()?.ifEmpty { null }
val admobRewardedId: String? = admobProperties.getProperty("rewardedId")?.trim()?.ifEmpty { null }
run {
    val appIdPattern = Regex("""ca-app-pub-(\d{16})~\d{10}""")
    val unitPattern = Regex("""ca-app-pub-(\d{16})/\d{10}""")
    val publishers = mutableSetOf<String>()
    admobAppId?.let {
        val m = appIdPattern.matchEntire(it)
            ?: throw GradleException("admob.properties: appId must look like ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX")
        publishers += m.groupValues[1]
    }
    listOf("bannerId" to admobBannerId, "rewardedId" to admobRewardedId).forEach { (key, value) ->
        value?.let {
            val m = unitPattern.matchEntire(it)
                ?: throw GradleException("admob.properties: $key must look like ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX")
            publishers += m.groupValues[1]
        }
    }
    if (admobAppId == null && (admobBannerId != null || admobRewardedId != null)) {
        throw GradleException("admob.properties: ad unit IDs need the appId too")
    }
    if (publishers.size > 1) {
        throw GradleException("admob.properties: appId, bannerId and rewardedId belong to different AdMob accounts")
    }
    if ("3940256099942544" in publishers) {
        logger.warn("admob.properties holds Google's TEST IDs: release builds will show test ads only.")
    }
}

android {
    namespace = "com.ownscreative.mybudgetly"
    // flutter_local_notifications (bill reminders) is compiled against API 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications for scheduled reminders on older Android versions.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Final package ID (Phase 10). It can never change after the first Play Store upload.
        applicationId = "com.ownscreative.mybudgetly"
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
        // Production IDs (release, profile). Without an app ID the SDK still needs a valid one in the
        // manifest, so the test app ID is used and the empty unit IDs keep ads switched off.
        manifestPlaceholders["admobAppId"] = if (forceTestAds) admobTestAppId else admobAppId ?: admobTestAppId
        manifestPlaceholders["admobBannerId"] = if (forceTestAds) admobTestBannerId else admobBannerId ?: ""
        manifestPlaceholders["admobRewardedId"] = if (forceTestAds) admobTestRewardedId else admobRewardedId ?: ""
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            // Development builds: Google's test ads only, whatever admob.properties says.
            manifestPlaceholders["admobAppId"] = admobTestAppId
            manifestPlaceholders["admobBannerId"] = admobTestBannerId
            manifestPlaceholders["admobRewardedId"] = admobTestRewardedId
        }
        release {
            // Uses the upload key when android/key.properties exists; otherwise the
            // debug key so local release builds still run. Debug-signed builds
            // cannot be uploaded to Google Play.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
    // AppCompat themes: the fingerprint dialog (local_auth) needs one on Android 8 and older.
    implementation("androidx.appcompat:appcompat:1.7.0")
}
