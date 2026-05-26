# Apache POI and dependencies
-keep class org.apache.poi.** { *; }
-keep class org.apache.xmlbeans.** { *; }
-keep class org.openxmlformats.** { *; }
-keep class org.apache.commons.** { *; }
-keep class org.apache.logging.** { *; }

# Apache POI optional dependencies
-dontwarn aQute.bnd.annotation.spi.**
-dontwarn org.apache.batik.**
-dontwarn org.osgi.**
-dontwarn org.apache.logging.**
-dontwarn org.apache.xmlbeans.**
-dontwarn org.apache.commons.**
-dontwarn org.openxmlformats.**
-dontwarn org.etsi.**
-dontwarn com.microsoft.schemas.**
-dontwarn javax.xml.stream.**

# java.awt (not available on Android)
-dontwarn java.awt.**
-dontwarn javax.imageio.**
-dontwarn javax.swing.**

# javax.xml.crypto
-dontwarn javax.xml.crypto.**

# Apache XML security
-dontwarn org.apache.jcp.xml.dsig.internal.dom.**
-dontwarn org.apache.xml.security.**
-dontwarn org.apache.pdfbox.**

# Bouncy Castle
-dontwarn org.bouncycastle.**

# Other missing classes
-dontwarn org.ietf.jgss.**
-dontwarn org.w3c.dom.**
-dontwarn de.rototor.pdfbox.graphics2d.**

# ML Kit
-keep class com.google.mlkit.** { *; }

# File picker
-keep class com.mr.flutter.plugin.filepicker.** { *; }
