allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Plugins (e.g. package_info_plus) are compiled against an old compileSdk (33),
// but their androidx dependencies require 34+. Raise compileSdk for all
// library plugins. The :app module keeps its own flutter.compileSdkVersion.
subprojects {
    if (name != "app") {
        afterEvaluate {
            val androidExt = extensions.findByName("android")
            if (androidExt != null) {
                try {
                    val m = androidExt.javaClass.getMethod("setCompileSdk", Int::class.javaPrimitiveType)
                    m.invoke(androidExt, 36)
                } catch (e: Exception) {
                    // Ignore if the extension does not expose setCompileSdk.
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
