allprojects {
    repositories {
        // dl.google.com is blocked on this network: mirror Google Maven first.
        maven("https://maven.aliyun.com/repository/google")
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
    // flutter_local_notifications pulls androidx.core 1.19.0, which requires
    // AGP 9.1+. This project stays on the Flutter-tested AGP 9.0.1, so pin
    // core to the previous stable release with the same public APIs.
    configurations.configureEach {
        resolutionStrategy {
            force("androidx.core:core:1.18.0")
            force("androidx.core:core-ktx:1.18.0")
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
