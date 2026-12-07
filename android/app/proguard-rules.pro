# flutter_local_notifications stores scheduled reminders with Gson; keep the
# generic type information R8 would otherwise strip in release builds.
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.** { *; }
