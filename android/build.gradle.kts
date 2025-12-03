// ✅ Flutter 기본 호환용 Gradle 설정 (버전 충돌 없음)
plugins {
    id("com.android.application") apply false
    id("org.jetbrains.kotlin.android") apply false
    id("com.google.gms.google-services") apply false
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ✅ 빌드 디렉토리 통합 설정
val customBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(customBuildDir)

subprojects {
    layout.buildDirectory.value(customBuildDir.dir(name))
    evaluationDependsOn(":app")
}
