# ============================================
# Flutter Stripe - Reglas completas
# ============================================

# Keep todas las clases de Stripe
-keep class com.stripe.android.** { *; }
-keep interface com.stripe.android.** { *; }
-keep enum com.stripe.android.** { *; }

# Keep React Native Stripe SDK
-keep class com.reactnativestripesdk.** { *; }
-keep interface com.reactnativestripesdk.** { *; }

# Push Provisioning (aunque no lo uses, evita el error)
-keep class com.stripe.android.pushProvisioning.** { *; }
-dontwarn com.stripe.android.pushProvisioning.**

# Si faltan clases de Push Provisioning, ignorarlas
-dontwarn com.reactnativestripesdk.pushprovisioning.**

# Evitar warnings de clases opcionales de Stripe
-dontwarn com.stripe.**
-dontwarn kotlin.**
-dontwarn kotlinx.**

# ============================================
# Google Play Core (Deferred Components)
# ============================================
-keep class com.google.android.play.core.** { *; }
-keep interface com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# SplitCompat y SplitInstall
-keep class com.google.android.play.core.splitcompat.** { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }

# ============================================
# Firebase (si usas Firestore, Auth, etc.)
# ============================================
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# ============================================
# Flutter
# ============================================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# Keep constructores
-keepclassmembers class * {
    public <init>(...);
}

# Preserve line numbers para debugging
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# ============================================
# Reglas generales
# ============================================
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions

# Ignora warnings de librerías opcionales
-dontwarn org.conscrypt.**
-dontwarn org.bouncycastle.**
-dontwarn org.openjsse.**