allprojects {
    repositories {
        val cachedEngine = rootProject.file("../.local/maven")
        if (cachedEngine.isDirectory) {
            maven {
                url = cachedEngine.toURI()
                content { includeModule("io.flutter", "arm64_v8a_release"); includeModule("io.flutter", "flutter_embedding_release") }
            }
        }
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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
