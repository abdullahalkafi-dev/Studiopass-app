# Keep Flutter + plugin entry points
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Flutter Play Store deferred components — not used for direct APK download
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# Firebase / Google Play services
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Agora RTC
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# Kotlin metadata used by plugins
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**
-keepclassmembers class **$WhenMappings { <fields>; }
-keepclassmembers class **$WhenMappings$Companion { <fields>; }

# Desugaring
-dontwarn java.lang.invoke.**
