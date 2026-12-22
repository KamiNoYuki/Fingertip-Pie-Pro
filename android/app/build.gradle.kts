import groovy.json.JsonSlurper
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("release-key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

val debugKeystoreProperties = Properties()
val debugKeystorePropertiesFile = rootProject.file("debug-key.properties")
if (debugKeystorePropertiesFile.exists()) {
    debugKeystorePropertiesFile.inputStream().use { debugKeystoreProperties.load(it) }
}

val amapProperties = Properties()
val amapPropertiesFile = rootProject.file("amap-key.properties")
if (amapPropertiesFile.exists()) {
    amapPropertiesFile.inputStream().use { amapProperties.load(it) }
}
val amapKey = providers.environmentVariable("AMAP_API_KEY").orNull
    ?: amapProperties.getProperty("AMAP_API_KEY")
    ?: ""

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.reader(Charsets.UTF_8).use { localProperties.load(it) }
}

val defineEntriesByKey = linkedMapOf<String, String>()
val rawFallbackDefines = mutableListOf<String>()

val skipLocalDefines =
    providers.environmentVariable("FINGERTIP_SKIP_LOCAL_DEFINES").orNull == "1"
val localDefinesFile = rootProject.file("../config/dart_defines.local.json")
if (!skipLocalDefines && localDefinesFile.isFile) {
    val parsed = JsonSlurper().parse(localDefinesFile, Charsets.UTF_8.name()) as? Map<*, *>
    parsed?.forEach { (rawKey, rawValue) ->
        val key = rawKey?.toString()?.trim().orEmpty()
        val value = rawValue?.toString().orEmpty()
        if (key.isNotEmpty() && value.isNotEmpty()) {
            defineEntriesByKey[key] = Base64.getEncoder()
                .encodeToString("$key=$value".toByteArray(Charsets.UTF_8))
        }
    }
}

val clientSignKey = providers.environmentVariable("CLIENT_SIGN_KEY").orNull?.trim()?.takeIf { it.isNotEmpty() }
    ?: localProperties.getProperty("CLIENT_SIGN_KEY")?.trim()?.takeIf { it.isNotEmpty() }
if (clientSignKey != null) {
    defineEntriesByKey["CLIENT_SIGN_KEY"] = Base64.getEncoder()
        .encodeToString("CLIENT_SIGN_KEY=$clientSignKey".toByteArray(Charsets.UTF_8))
}

val existingDartDefines = project.findProperty("dart-defines")
    ?.toString()
    ?.split(",")
    ?.map { it.trim() }
    ?.filter { it.isNotEmpty() }
    .orEmpty()
for (entry in existingDartDefines) {
    val decoded = runCatching {
        String(Base64.getDecoder().decode(entry), Charsets.UTF_8)
    }.getOrNull()
    if (decoded == null) {
        rawFallbackDefines += entry
        continue
    }
    if (decoded == "CLIENT_SIGN_KEY=" && clientSignKey != null) {
        continue
    }
    val separator = decoded.indexOf('=')
    if (separator > 0) {
        val key = decoded.substring(0, separator)
        defineEntriesByKey[key] = entry
    } else {
        rawFallbackDefines += entry
    }
}

val mergedDefines = (defineEntriesByKey.values + rawFallbackDefines)
    .distinct()
    .joinToString(",")
if (mergedDefines.isNotEmpty()) {
    extensions.extraProperties.set("dart-defines", mergedDefines)
}

tasks.matching { it.name == "preDebugBuild" }.configureEach {
    doFirst {
        val required = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        check(required.all { !debugKeystoreProperties.getProperty(it).isNullOrBlank() }) {
            "Debug signing requires android/debug-key.properties with storeFile, storePassword, keyAlias and keyPassword."
        }
        check(file(debugKeystoreProperties.getProperty("storeFile")).isFile) {
            "Debug signing keystore was not found. Check android/debug-key.properties."
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        val required = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        check(required.all { !keystoreProperties.getProperty(it).isNullOrBlank() }) {
            "Release signing requires android/release-key.properties with storeFile, storePassword, keyAlias and keyPassword."
        }
        check(file(keystoreProperties.getProperty("storeFile")).isFile) {
            "Release signing keystore was not found. Check android/release-key.properties."
        }
    }
}

android {
    namespace = "com.sho.fingertip.pie.pro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.sho.fingertip.pie.pro"
        manifestPlaceholders["AMAP_API_KEY"] = amapKey
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = 1261201
        versionName = "v1.26.12.1"
    }

    signingConfigs {
        getByName("debug") {
            keyAlias = debugKeystoreProperties.getProperty("keyAlias")
            keyPassword = debugKeystoreProperties.getProperty("keyPassword")
            storeFile = debugKeystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = debugKeystoreProperties.getProperty("storePassword")
            // v1 必须显式开启：AGP 9 默认只签 v2，keytool / 解压 META-INF 这类
            // 只读 v1 的检查会报“没有证书”。v1+v2 双签才能被所有工具识别。
            // signingConfigs 容器返回的是基类 SigningConfig（无 v1/v2 属性），
            // 须转成 ApkSigningConfig 才能设（AGP 9.1.0 实测）。
            (this as com.android.build.api.dsl.ApkSigningConfig).enableV1Signing = true
            (this as com.android.build.api.dsl.ApkSigningConfig).enableV2Signing = true
        }
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        getByName("debug") {
            // Isolated package for device delivery tests; ordinary debug retains
            // the registered applicationId and AMap Key binding.
            if (providers.environmentVariable("FINGERTIP_DELIVERY_TEST").orNull == "1") {
                applicationIdSuffix = ".deliverytest"
            }
        }
        release {
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

dependencies {
    implementation("com.amap.api:location:6.5.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
