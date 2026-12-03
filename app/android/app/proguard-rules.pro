# Clutch R8 / ProGuard keep rules for pilot release APKs.

# Keep home-screen widget providers loaded via reflection by Android & home_widget.
-keep class in.clutchapp.clutch.**WidgetProvider { *; }
-keep class in.clutchapp.clutch.ClutchWidget { *; }
-keep class es.antonborri.home_widget.** { *; }

# Keep flutter_local_notifications & WorkManager callbacks.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }

# Keep AndroidX Biometric / local_auth and ML Kit barcode scanner classes.
-keep class androidx.biometric.** { *; }
-keep class com.google.mlkit.vision.barcode.** { *; }
-dontwarn com.google.mlkit.**

# pdfbox-android: JPEG 2000 images need an optional decoder we do not ship (statement text only).
-dontwarn com.gemalto.jp2.JP2Decoder
