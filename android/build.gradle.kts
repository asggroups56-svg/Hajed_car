allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    plugins.withId("com.android.library") {
        extensions.configure<
            com.android.build.api.variant.AndroidComponentsExtension<
                com.android.build.api.dsl.LibraryExtension,
                com.android.build.api.variant.LibraryVariantBuilder,
                com.android.build.api.variant.LibraryVariant
            >
        >("androidComponents") {
            finalizeDsl { extension ->
                val compileSdk = extension.compileSdk
                if (compileSdk == null || compileSdk < 34) {
                    extension.compileSdk = 36
                }
            }
        }
    }
}

subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
}

// Automatically resolve "Namespace not specified" error for legacy subprojects
subprojects {
    val configureNamespace = {
        val android = project.extensions.findByName("android")
        if (android != null) {
            try {
                val getNamespace = android.javaClass.getMethod("getNamespace")
                val currentNamespace = getNamespace.invoke(android) as? String
                if (currentNamespace.isNullOrEmpty()) {
                    var manifestPackage: String? = null
                    val manifestFile = project.file("src/main/AndroidManifest.xml")
                    if (manifestFile.exists()) {
                        val contents = manifestFile.readText()
                        val match = Regex("""package=["']([^"']+)["']""").find(contents)
                        if (match != null) {
                            manifestPackage = match.groupValues[1]
                        }
                    }
                    val fallbackNamespace = manifestPackage ?: "com.example.${project.name.replace("-", "_")}"
                    val setNamespace = android.javaClass.getMethod("setNamespace", String::class.java)
                    setNamespace.invoke(android, fallbackNamespace)
                }
            } catch (e: Exception) {
                // Ignore any issues during reflection
            }
        }
    }

    if (project.state.executed) {
        configureNamespace()
    } else {
        project.afterEvaluate {
            configureNamespace()
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
