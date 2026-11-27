allprojects {
    repositories {
        google()
        mavenCentral()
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
    val overrideCompileSdk = { proj: Project ->
        proj.extensions.findByName("android")?.let { ext ->
            try {
                val getCompileSdk = ext.javaClass.methods.firstOrNull {
                    it.name == "getCompileSdk" && it.parameterTypes.isEmpty()
                }
                val setCompileSdk = ext.javaClass.methods.firstOrNull {
                    it.name == "setCompileSdk" && it.parameterTypes.size == 1
                }
                val current = getCompileSdk?.invoke(ext) as? Int
                if (current != null && current >= 37) {
                    setCompileSdk?.invoke(ext, 36)
                }
            } catch (_: Exception) {
            }
        }
    }
    if (project.state.executed) {
        overrideCompileSdk(project)
    } else {
        project.afterEvaluate {
            overrideCompileSdk(this)
        }
    }
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
