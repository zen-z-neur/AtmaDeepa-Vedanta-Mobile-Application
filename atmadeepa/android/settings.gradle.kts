pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")

val localProps = java.util.Properties().apply {
    val propFile = file("local.properties")
    if (propFile.exists()) {
        propFile.inputStream().use { load(it) }
    }
}
val sdkDir = localProps.getProperty("flutter.sdk")
if (sdkDir != null) {
    val integrationTestProject = file("$sdkDir/packages/integration_test/android")
    if (integrationTestProject.exists()) {
        include(":integration_test")
        project(":integration_test").projectDir = integrationTestProject
    }
}
