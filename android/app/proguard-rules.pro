# ==============================================================================
# Aturan R8 / ProGuard Produksi — Wink Wheelie (com.zantech.winkwheelie)
# ==============================================================================

# Pertahankan deklarasi native method JNI & Flutter engine
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}

# Pertahankan enum values & valueOf untuk deserialisasi / JNI
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Pertahankan kelas Activity milik Wink Wheelie
-keep class com.zantech.winkwheelie.** { *; }
