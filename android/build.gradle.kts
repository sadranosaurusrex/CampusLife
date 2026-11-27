import org.gradle.api.artifacts.dsl.RepositoryHandler
import org.gradle.api.artifacts.repositories.MavenArtifactRepository

fun RepositoryHandler.configureMirrors() {
    maven { url = uri("https://maven.myket.ir") }
    maven { url = uri("https://maven.devneeds.ir") }
    maven { url = uri("https://maven.aliyun.com/repository/google") }
    maven { url = uri("https://maven.aliyun.com/repository/central") }
    maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
    maven { url = uri("https://maven.aliyun.com/repository/public") }

    withType<MavenArtifactRepository>().configureEach {
        val currentUrl = url
        val host = currentUrl.host?.lowercase() ?: return@configureEach
        val replacement = when {
            host == "dl.google.com" -> "https://maven.aliyun.com/repository/google"
            host == "repo.maven.apache.org" || host == "repo1.maven.org" ->
                "https://maven.aliyun.com/repository/central"
            host == "plugins.gradle.org" ->
                "https://maven.aliyun.com/repository/gradle-plugin"
            host == "jcenter.bintray.com" ->
                "https://maven.aliyun.com/repository/public"
            host == "storage.googleapis.com" && currentUrl.path.startsWith("/download.flutter.io") -> {
                val flutterBase =
                    System.getenv("FLUTTER_STORAGE_BASE_URL")?.trim()?.trimEnd('/')
                        ?.takeIf { it.isNotEmpty() } ?: "https://storage.flutter-io.cn"
                "$flutterBase/download.flutter.io"
            }
            else -> null
        }
        if (replacement != null) {
            url = uri(replacement)
        }
    }
}

allprojects {
    buildscript {
        repositories.configureMirrors()
    }
    repositories.configureMirrors()
}

subprojects {
    buildscript {
        configurations.configureEach {
            resolutionStrategy.eachDependency {
                if (requested.group == "com.android.tools.build" && requested.name == "gradle") {
                    useVersion("9.1.0")
                } else if (requested.group == "org.jetbrains.kotlin" && requested.name == "kotlin-gradle-plugin") {
                    useVersion("2.4.0")
                }
            }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    afterEvaluate {
        val ext = extensions.findByName("android")
        if (ext != null && project.name != "app") {
            listOf(
                "setCompileSdk" to Int::class.javaObjectType,
                "setCompileSdk" to Int::class.javaPrimitiveType,
                "compileSdkVersion" to Int::class.javaPrimitiveType,
                "compileSdkVersion" to Int::class.javaObjectType,
            ).any { (name, paramType) ->
                runCatching {
                    ext.javaClass.getMethod(name, paramType).invoke(ext, 36)
                }.isSuccess
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
