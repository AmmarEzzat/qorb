# ProGuard / R8 Rules for Anti-Decompiling & Code Obfuscation (Shafy App)

# 1. Attributes & Annotation Keeps
-keepattributes Signature, *Annotation*, InnerClasses, EnclosingMethod
-keepattributes SourceFile, LineNumberTable

# 2. Obfuscation Enhancements
-repackageclasses ''
-allowaccessmodification
-dontusemixedcaseclassnames
-dontpreverify

# 3. Flutter & Firebase Protection Keeps
-keep class io.flutter.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# 4. JSON Models & Gson Keeps
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# 5. Prevent Native Library Symbol Stripping Issues
-keepclasseswithmembernames class * {
    native <methods>;
}

# 6. Ignore missing Play Core / Deferred Components references in R8
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
