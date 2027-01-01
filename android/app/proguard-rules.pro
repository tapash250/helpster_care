# Helpster Care R8 / ProGuard Rules
# Keep Flutter engine, plugin JNI entrypoints, SQLite/PowerSync, and AndroidX Biometrics.

-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep AndroidX Biometric / FragmentActivity classes used by local_auth
-keep class androidx.biometric.** { *; }
-keep class androidx.fragment.app.** { *; }

# Keep SQLite native bindings (sqlite3_flutter_libs / PowerSync)
-keep class eu.simonbinder.sqlite3_flutter_libs.** { *; }

# Keep Google Tink / EncryptedSharedPreferences used by flutter_secure_storage
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
-dontwarn com.google.android.play.core.**
-dontwarn org.joda.time.**
-dontwarn javax.annotation.**

# Strip verbose debug logs in release builds
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
}
