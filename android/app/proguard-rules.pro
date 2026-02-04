# Prevent R8 from breaking Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }

# Keep generic types needed for Gson serialization
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# Suppress warnings
-dontwarn com.google.gson.**
-dontwarn com.dexterous.flutterlocalnotifications.**
# ---------------------------------------------------------
# ML Kit Text Recognition Fixes
# ---------------------------------------------------------
# Ignore missing classes for languages we aren't using (Chinese, Devanagari, etc.)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep the Latin (English) options we ARE using
-keep class com.google.mlkit.vision.text.latin.** { *; }
-keep class com.google.mlkit.vision.text.TextRecognizerOptionsInterface { *; }