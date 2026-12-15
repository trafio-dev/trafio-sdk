import com.vanniktech.maven.publish.MavenPublishBaseExtension

plugins {
    kotlin("jvm") apply false
    // 0.34.0 is the newest line that still supports Kotlin 2.0.x; 0.36+
    // requires Kotlin 2.2 and 0.35 requires Gradle 8.13.
    id("com.vanniktech.maven.publish") version "0.34.0" apply false
}

allprojects {
    // Verify control of trafio.dev via DNS in the Sonatype Central Portal.
    group = "dev.trafio"
    version = "0.2.2"

    repositories {
        mavenCentral()
    }
}

// Per-module POM names/descriptions for the three published artifacts.
val moduleNames = mapOf(
    "trafio-core" to "Trafio Core",
    "trafio-okhttp" to "Trafio OkHttp",
    "trafio-ktor" to "Trafio Ktor",
)
val moduleDescriptions = mapOf(
    "trafio-core" to "Shared core for Trafio client adapters: config, rewrite, gateway probe, device metadata, and structured logging.",
    "trafio-okhttp" to "Debug-only OkHttp interceptor that routes traffic through the Trafio app gateway (127.0.0.1:6625).",
    "trafio-ktor" to "Debug-only Ktor client plugin that routes traffic through the Trafio app gateway (127.0.0.1:6625).",
)

subprojects {
    // Subproject build scripts evaluate after this block, so wire publishing
    // once each module applies `java-library`.
    plugins.withId("java-library") {
        pluginManager.apply("com.vanniktech.maven.publish")

        extensions.configure<MavenPublishBaseExtension> {
            coordinates("dev.trafio", project.name, project.version.toString())

            pom {
                name.set(moduleNames[project.name] ?: "Trafio ${project.name}")
                description.set(moduleDescriptions[project.name] ?: "")
                url.set("https://github.com/trafio-dev/trafio-sdk")
                licenses {
                    license {
                        name.set("MIT License")
                        url.set("https://opensource.org/licenses/MIT")
                    }
                }
                developers {
                    developer {
                        id.set("trafio")
                        name.set("Trafio")
                        organization.set("Trafio")
                        organizationUrl.set("https://github.com/trafio-dev")
                    }
                }
                scm {
                    connection.set("scm:git:https://github.com/trafio-dev/trafio-sdk.git")
                    developerConnection.set("scm:git:https://github.com/trafio-dev/trafio-sdk.git")
                    url.set("https://github.com/trafio-dev/trafio-sdk")
                }
            }

            // Sonatype Central Portal (CI runs publishAndReleaseToMavenCentral).
            publishToMavenCentral()

            // Central requires a PGP signature on every deployed artifact.
            signAllPublications()
        }
    }
}

subprojects {
    tasks.withType<Test>().configureEach {
        useJUnitPlatform()
    }
}
