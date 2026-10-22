import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kunci tanda tangan rilis. android/key.properties (tidak di-commit) menunjuk
// ke keystore di luar repo. APK yang dibagikan ke siswa WAJIB ditandatangani
// kunci ini: kunci berbeda membuat siswa harus menghapus aplikasi dulu.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "id.kuisin.kuisin"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.kuisin.kuisin"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = 35
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Gagal build bila key.properties tidak ada, supaya tidak pernah
            // terbit APK bertanda tangan debug.
            signingConfig = signingConfigs.getByName("release")
            // R8 dimatikan: shared_preferences_android dipanggil dari Dart lewat
            // JNI (nama kelas/metode Kotlin dicari saat runtime). R8 membuang dan
            // mengganti nama kelas-kelas itu sehingga Supabase.initialize() gagal
            // dan APK rilis berhenti di layar hitam (debug tidak terkena).
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// APK rilis untuk HP siswa: ARM 32-bit dan 64-bit saja (x86 hanya untuk
// emulator). Jangan build rilis dengan --target-platform satu ABI: folder ABI
// lain yang hanya berisi pustaka plugin membuat Android memilihnya, lalu
// aplikasi layar hitam karena libflutter/libapp tidak ada di sana.
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        variant.packaging.jniLibs.excludes.addAll(listOf("lib/x86/**", "lib/x86_64/**"))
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
