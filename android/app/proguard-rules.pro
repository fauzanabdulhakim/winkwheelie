# ==============================================================================
# Aturan R8 / ProGuard Produksi — Wink Wheelie (com.zantech.winkwheelie)
# ==============================================================================
# MediaPipe tasks-vision 1.3.0 & tasks-core 1.3.0 tidak menyertakan consumer
# proguard.txt bawaan di dalam AAR. Aturan di bawah menjaga seluruh kelas JNI,
# Protobuf Lite, CameraX, dan jembatan channel Flutter tetap utuh saat R8 aktif.
# ==============================================================================

# 1. MediaPipe Tasks Vision, Core, Framework, & Protobuf graph bindings
-keep class com.google.mediapipe.tasks.** { *; }
-keep class com.google.mediapipe.framework.** { *; }
-keep class com.google.mediapipe.components.** { *; }
-keep class com.google.mediapipe.proto.** { *; }
-dontwarn com.google.mediapipe.**

# 2. Pertahankan seluruh deklarasi native method (JNI -> libmediapipe_tasks_jni.so & Flutter)
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}

# 3. Pertahankan Protobuf Lite messages yang dipakai internal MediaPipe graph
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    *;
}
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite$Builder {
    *;
}
-dontwarn com.google.protobuf.**

# 4. Pertahankan enum values & valueOf untuk deserialisasi / JNI
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# 5. Pertahankan jembatan Activity & Native Vision Manager milik Wink Wheelie
-keep class com.zantech.winkwheelie.** { *; }

# 6. CameraX & Guava ListenableFuture (hindari peringatan kelas opsional JVM)
-dontwarn com.google.common.util.concurrent.**
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement
-dontwarn javax.annotation.**
-dontwarn sun.misc.Unsafe
