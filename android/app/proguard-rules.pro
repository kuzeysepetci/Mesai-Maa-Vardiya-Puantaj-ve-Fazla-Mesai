# ==============================================================================
# Mesai & Maaş 2027 (Kuzey Studio) — Release R8 / ProGuard Koruma Kuralları
# ==============================================================================
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
-keep class kotlin.Metadata { *; }

# 1. Uygulama Ana Sınıfları (MainActivity, HomeWidget, R kaynakları)
-keep class com.mesaimaas.mesai_maas_2027.** { *; }
-keepclassmembers class com.mesaimaas.mesai_maas_2027.** { *; }

# 2. Flutter Engine & Tüm Native Eklentiler
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
-keep class net.nfet.flutter.printing.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }

# 3. Google Mobile Ads (AdMob) — Açılışta MobileAdsInitProvider ve Banner/Rewarded koruması
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-keep public class * extends com.google.android.gms.ads.AdListener { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.dynamic.** { *; }

# 4. Google Play Billing (Satın Alma & Abonelik)
-keep class com.android.billingclient.** { *; }
-keep class com.android.vending.billing.** { *; }

# 5. Google ML Kit Text Recognition (Latin / TR) & ComponentRegistrar (MlKitInitProvider)
-keep class com.google.mlkit.** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_bundled_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.libraries.vision.** { *; }

# 6. AndroidX Startup, WorkManager, Lifecycle & Core
-keep class androidx.startup.** { *; }
-keep class * implements androidx.startup.Initializer { *; }
-keep class androidx.work.** { *; }
-keep class androidx.lifecycle.** { *; }

# 7. Kullanılmayan ML Kit CJK/Devanagari alfabeleri ve opsiyonel Play Core / annotation uyarılarını sustur
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-dontwarn com.google.android.play.core.**
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
-dontwarn com.google.errorprone.annotations.**
