## ==========================================
## ATURAN PROGUARD UNTUK HIVE DATABASE (FIXED)
## ==========================================

# Proteksi core library Hive & Hive Flutter
-keep class io.github.hivedb.** { *; }
-dontwarn io.github.hivedb.**
-keep class io.hive_flutter.** { *; }
-dontwarn io.hive_flutter.**

## Jaga semua class yang merupakan TypeAdapter dan HiveObject
-keep class * extends io.github.hivedb.HiveObject { *; }
-keep class * extends io.github.hivedb.TypeAdapter { *; }

## Jaga agar anotasi Hive (HiveField, HiveType) tidak dihilangkan oleh R8
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

## ==========================================
## JAGA MODEL DATA APLIKASI (LYVRATECH LIFESYNC)
## ==========================================

-keep class com.lyvratech.lifesync.models.** { *; }