pluginManagement {
    repositories {
        mavenCentral()
        gradlePluginPortal()
    }
    plugins {
        kotlin("jvm") version "2.0.21"
    }
}

rootProject.name = "trafio-kotlin"

include(":trafio-core")
include(":trafio-okhttp")
include(":trafio-ktor")
