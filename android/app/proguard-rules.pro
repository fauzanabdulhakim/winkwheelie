# ==============================================================================
# Aturan R8 / ProGuard Produksi — Wink Wheelie (com.zantech.winkwheelie)
# ==============================================================================
# MediaPipe tasks-vision 1.3.0 & tasks-core 1.3.0 tidak menyertakan consumer
# proguard.txt bawaan di dalam AAR. Aturan di bawah menjaga seluruh kelas
# MediaPipe (JNI & Protobuf), Google Flogger (caller stack lookup), Protobuf
# Lite, CameraX, dan jembatan channel Flutter tetap utuh saat R8 aktif.
# ==============================================================================

# 1. Pertahankan seluruh paket MediaPipe (tasks, framework, components, calculator, proto)
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**

# 2. Pertahankan seluruh Google Flogger (dipakai internal oleh MediaPipe Graph & TaskRunner)
# Mencegah R8 full mode meng-inline StackBasedCallerFinder.findLoggingClass ke
# FluentLogger.forEnclosingClass(), yang menggeser kedalaman stack (skip=1) dan
# menyebabkan java.lang.IllegalStateException: no caller found on the stack.
-keep class com.google.common.flogger.** { *; }
-dontwarn com.google.common.flogger.**

# 3. Pertahankan seluruh deklarasi native method (JNI -> libmediapipe_tasks_jni.so & Flutter)
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}

# 4. Pertahankan Protobuf Lite messages & builders yang dipakai internal MediaPipe graph
-keep class * extends com.google.protobuf.GeneratedMessageLite { *; }
-keep class * extends com.google.protobuf.GeneratedMessageLite$Builder { *; }
-dontwarn com.google.protobuf.**

# 5. Pertahankan enum values & valueOf untuk deserialisasi / JNI
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# 6. Pertahankan jembatan Activity & Native Vision Manager milik Wink Wheelie
-keep class com.zantech.winkwheelie.** { *; }

# 7. CameraX & Guava ListenableFuture (hindari peringatan kelas opsional JVM)
-dontwarn com.google.common.util.concurrent.**
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement
-dontwarn javax.annotation.**
-dontwarn sun.misc.Unsafe
