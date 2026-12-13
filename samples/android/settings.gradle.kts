pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
    plugins {
        id("com.android.application") version "8.7.3"
        id("org.jetbrains.kotlin.android") version "2.0.21"
        kotlin("jvm") version "2.0.21"
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "trafio-android-sample"

include(":app")
include(":trafio-core", ":trafio-okhttp")
project(":trafio-core").projectDir = file("../../packages/kotlin/trafio-core")
project(":trafio-okhttp").projectDir = file("../../packages/kotlin/trafio-okhttp")
