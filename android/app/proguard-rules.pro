# Keep Android AppWidgetProviders, BootReceiver, ReminderReceiver, and MainActivity
# intact when R8/ProGuard minification is enabled in release builds.
-keep class com.evangelizae.app.widgets.** { *; }
-keep class com.evangelizae.app.BootReceiver { *; }
-keep class com.evangelizae.app.ReminderReceiver { *; }
-keep class com.evangelizae.app.MainActivity { *; }
-keep class dev.isar.** { *; }
-dontwarn javax.annotation.**
