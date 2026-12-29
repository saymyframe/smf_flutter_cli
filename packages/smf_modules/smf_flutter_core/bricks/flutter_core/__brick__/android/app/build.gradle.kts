import java.security.KeyStore
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
{{{smf_app_entry__gradle_app_plugins}}}
}

// Your upload key, which android/key.properties names: the section Signing of
// README.md tells how to make one. It signs each release build of the flavor
// prod, the app bundle and the APK. The debug key signs every other build, and
// every build of an app without that file.
val keyProperties = Properties()
rootProject.file("key.properties").takeIf { it.isFile }?.let { source ->
    runCatching { source.reader().use { keyProperties.load(it) } }.onFailure {
        throw GradleException("android/key.properties does not load: ${it.message} Write each path in it with / in place of a backslash, also on Windows: see the section Signing of README.md.")
    }
}
fun uploadKey(name: String): String? = keyProperties.getProperty(name)?.ifEmpty { null }
val uploadStore = uploadKey("storeFile")?.let { file(it) }
val uploadStorePassword = uploadKey("storePassword").orEmpty()
val uploadKeyAlias = uploadKey("keyAlias").orEmpty()
val uploadKeyPassword = uploadKey("keyPassword") ?: uploadStorePassword

android {
    namespace = "{{android_namespace}}"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
{{{smf_app_entry__android_core_library_desugaring_enabled}}}
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "{{android_application_id}}"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The key of a flavor without one of its own.
        signingConfig = signingConfigs.getByName("debug")
    }

    signingConfigs {
        if (uploadStore != null) {
            create("upload") {
                storeFile = uploadStore
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "{{app_name.titleCase()}} Dev"
        }
        create("staging") {
            dimension = "default"
            applicationIdSuffix = ".staging"
            manifestPlaceholders["appName"] = "{{app_name.titleCase()}} Staging"
        }
        create("prod") {
            dimension = "default"
            manifestPlaceholders["appName"] = "{{app_name.titleCase()}}"
            signingConfig = signingConfigs.findByName("upload")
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
{{{smf_app_entry__gradle_app_dependencies}}}
{{{smf_app_entry__android_core_library_desugaring_library}}}
}

// Checks of a build for Google Play, the app bundle of the flavor prod: each
// stops the build while the app is not ready to ship, before anything
// compiles, and says what to change. They run on no other build, such as a
// release APK.
if (gradle.startParameter.taskNames.any { it.substringAfterLast(':') == "bundleProdRelease" }) {
{{{smf_app_entry__android_store_checks}}}
    // The checks of the app itself, in a block of their own, so that a check
    // above may have a variable with a name of theirs.
    run {
        // The id of the app: no store lets you change it after the first release.
        val app = the<com.android.build.api.dsl.ApplicationExtension>()
        val id = app.productFlavors.getByName("prod").applicationId ?: app.defaultConfig.applicationId
        if (id.orEmpty().startsWith("com.example.")) {
            throw GradleException("The id of the app is under com.example, and Google Play takes no such app. Give the app an id of your own, which you cannot change after its first release: see the section Signing of README.md.")
        }
        // The upload key, which Gradle itself reads only after it compiled the app.
        // Android Studio signs with the key that you give its wizard instead.
        if (!providers.gradleProperty("android.injected.signing.store.file").isPresent) {
            if (uploadStore == null) {
                throw GradleException("Google Play takes no app bundle that the debug key signed, and android/key.properties names no upload key of yours (storeFile). Make one: see the section Signing of README.md.")
            }
            runCatching {
                KeyStore.getInstance(uploadStore, uploadStorePassword.toCharArray())
                    .getKey(uploadKeyAlias, uploadKeyPassword.toCharArray())
                    ?: error("$uploadStore has no key with the alias \"$uploadKeyAlias\"")
            }.onFailure {
                throw GradleException("The upload key does not open: ${it.message}. Compare android/key.properties with the section Signing of README.md.")
            }
        }
    }
}
