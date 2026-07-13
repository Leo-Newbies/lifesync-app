## ==========================================
## ATURAN PROGUARD UNTUK HIVE DATABASE (FIXED)
## ==========================================

-keep class io.hive.** { *; }
-dontwarn io.hive.**

## Jaga semua class yang merupakan TypeAdapter dan HiveObject
-keep class * extends io.hive.TypeAdapter { *; }
-keep class * extends io.hive.HiveObject { *; }

## ==========================================
## JAGA MODEL DATA APLIKASI (LYVRATECH LIFESYNC)
## ==========================================

-keep class com.lyvratech.lifesync.models.** { *; }