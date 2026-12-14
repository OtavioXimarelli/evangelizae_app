# Keep Android AppWidgetProviders, BootReceiver, ReminderReceiver, and MainActivity
# intact if R8/ProGuard minification is enabled in future release builds.
-keep class com.evangelizae.app.widgets.** { *; }
-keep class com.evangelizae.app.BootReceiver { *; }
-keep class com.evangelizae.app.ReminderReceiver { *; }
-keep class com.evangelizae.app.MainActivity { *; }
