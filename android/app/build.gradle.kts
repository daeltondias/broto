import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Assinatura de release: usada quando existe android/key.properties.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.daelton.broto"
    // androidx.core (usado pelos lembretes) exige compilar com a API 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.daelton.broto"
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
        if (!keyProperties.isEmpty) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    // O `flutter run` compila o Flutter só para a arquitetura do aparelho, mas os
    // plugins trazem bibliotecas para todas. No MEmu (x86_64 que também aceita
    // ARM) o Android escolhia ARM, não achava o libflutter.so e o app fechava.
    // Aqui ficam no APK só as arquiteturas que o Flutter está compilando.
    val flutterAbis = mapOf(
        "android-arm" to "armeabi-v7a",
        "android-arm64" to "arm64-v8a",
        "android-x64" to "x86_64",
    )
    val targetAbis = (project.findProperty("target-platform") as String?)
        ?.split(",")
        ?.mapNotNull { flutterAbis[it] }
        .orEmpty()
    if (targetAbis.isNotEmpty()) {
        packaging {
            jniLibs {
                (flutterAbis.values + "x86" - targetAbis.toSet()).forEach {
                    excludes += "lib/$it/**"
                }
            }
        }
    }

    buildTypes {
        release {
            // Sem key.properties, assina com a chave de debug (serve só para testes).
            signingConfig = signingConfigs.getByName(
                if (keyProperties.isEmpty) "debug" else "release"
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
