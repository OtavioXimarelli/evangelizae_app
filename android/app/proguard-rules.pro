# Keep Android AppWidgetProviders, BootReceiver, ReminderReceiver, and MainActivity
# intact when R8/ProGuard minification is enabled in release builds.
-keep class dev.ximarelli.evangelizae.widgets.** { *; }
-keep class dev.ximarelli.evangelizae.BootReceiver { *; }
-keep class dev.ximarelli.evangelizae.ReminderReceiver { *; }
-keep class dev.ximarelli.evangelizae.MainActivity { *; }
-keep class dev.isar.** { *; }
-keep class app.rive.** { *; }
-dontwarn javax.annotation.**

# Keep Room database implementations & WorkManager reflection targets under
# R8 full mode (AGP 8+/9+): room-runtime:2.5.0 and work-runtime:2.9.1 ship
# class-only rules that let R8 strip reflective no-arg constructors.
-keep class * extends androidx.room.RoomDatabase {
    public <init>();
    <methods>;
}
-keep class * extends androidx.work.InputMerger {
    public <init>();
}
-keep public class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.startup.Initializer {
    public <init>();
}
