# ML Kit text recognition (Phase 8): DuitKu bundles only the Latin script model.
# The Flutter plugin also references the optional Chinese, Devanagari, Japanese
# and Korean recognisers, which are not included, so R8 must not fail on them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# WorkManager 2.7.0 (pulled in by the Google Mobile Ads SDK) brings Room 2.2.5, whose keep rules
# predate R8 full mode: they keep the classes but not their no-argument constructors, so R8
# removed WorkDatabase_Impl's constructor and every release build crashed at start-up in
# androidx.startup ("Failed to create an instance of androidx.work.impl.WorkDatabase").
# Room and WorkManager create these by reflection.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
