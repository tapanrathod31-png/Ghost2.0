# Ghost - Stage 1 (v0.1)
Android Studio: open folder -> Sync -> Run. (Gradle wrapper: run `gradle wrapper --gradle-version 8.9` once.)
Termux: `pkg install openjdk-21 gradle aapt2`, install Android SDK (platform 35, build-tools 35.0.0), create local.properties (sdk.dir=...),
uncomment the aapt2 line in gradle.properties, then `gradle wrapper --gradle-version 8.9 && ./gradlew assembleDebug`.
APK: app/build/outputs/apk/debug/app-debug.apk
First run: Settings -> paste your Gemini API key (https://aistudio.google.com).
