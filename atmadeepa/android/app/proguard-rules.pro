-keep class androidx.work.impl.WorkDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep public class * extends androidx.work.Worker { *; }
-keep public class * extends androidx.work.ListenableWorker { *; }
-keep public class * extends androidx.startup.Initializer { *; }

