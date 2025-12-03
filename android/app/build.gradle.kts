plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // ✅ Firebase 연동
}

android {
    namespace = "com.kgy.plantlife" // ✅ 패키지명 (Firebase와 동일)
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.kgy.plantlife"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
        resValue("string", "kakao_app_key", "5dba24d53abfe2b8b77877543418f81a")


        // ✅ 카카오 로그인 스킴 (네이티브 앱 키)
        defaultConfig {
    manifestPlaceholders.put("kakao_scheme", "kakao5dba24d53abfe2b8b77877543418f81a")
}

    }

    signingConfigs {
        create("release") {
            // ✅ 실제 배포 시 keystore 등록
            // storeFile = file("plantlife_release.keystore")
            // storePassword = "비밀번호"
            // keyAlias = "plantlife"
            // keyPassword = "비밀번호"
        }
    }

    buildTypes {
        getByName("debug") {
            signingConfig = signingConfigs.getByName("debug")
        }
        getByName("release") {
            // ✅ 임시로 debug 키 사용 (테스트용)
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }

    buildFeatures {
        // ✅ viewBinding 필요 시 활성화
        // viewBinding = true
    }
}

flutter {
    source = "../.."
}

// ✅ Firebase 플러그인 (google-services.json 연동)
apply(plugin = "com.google.gms.google-services")
