-keep class androidx.work.impl.WorkDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep public class * extends androidx.work.Worker { *; }
-keep public class * extends androidx.work.ListenableWorker { *; }
-keep public class * extends androidx.startup.Initializer { *; }

# Flutter & Drift / SQLite
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class org.sqlite.** { *; }
-keep class com.simolus3.** { *; }

# Firebase, Auth, Google Pay, AdMob & MLKit
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.wallet.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn com.google.android.play.core.**
