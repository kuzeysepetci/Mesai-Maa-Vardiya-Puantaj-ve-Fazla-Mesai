# Google ML Kit Text Recognition — sadece Latin (TR/EN) alfabesi kullanılır,
# kullanılmayan Çince/Japonca/Korece/Devanagari opsiyon sınıfları için R8 uyarısını kapat:
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
