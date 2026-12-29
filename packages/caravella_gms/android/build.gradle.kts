// Native side of caravella_gms: only the receipt scanner (Google's document
// scanner). The F-Droid stand-in, packages/caravella_gms_foss, has none.
group = "io.caravella.gms"
version = "1.0"

plugins {
    id("com.android.library")
}

android {
    namespace = "io.caravella.gms"
    compileSdk = 37

    defaultConfig {
        minSdk = 29
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
    }
}

dependencies {
    implementation("com.google.android.gms:play-services-mlkit-document-scanner:16.0.0")
}
