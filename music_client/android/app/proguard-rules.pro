# ── Flutter Play Core (not used, referenced by Flutter engine) ────────────────
-dontwarn com.google.android.play.core.**

# ── Flutter ───────────────────────────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# ── audio_service ─────────────────────────────────────────────────────────────
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.bgaudio.** { *; }
-dontwarn com.ryanheise.audioservice.**

# ── just_audio ────────────────────────────────────────────────────────────────
-keep class com.ryanheise.just_audio.** { *; }
-dontwarn com.ryanheise.just_audio.**

# ── ExoPlayer / Media3 (used by just_audio) ───────────────────────────────────
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**
-keep class com.google.android.exoplayer2.** { *; }
-dontwarn com.google.android.exoplayer2.**

# ── MediaSession / MediaBrowser ───────────────────────────────────────────────
-keep class androidx.media.** { *; }
-keep class android.support.v4.media.** { *; }
-keep class * extends android.support.v4.media.session.MediaSessionCompat { *; }
-keep class * extends androidx.media.app.NotificationCompat { *; }

# ── SQLite ────────────────────────────────────────────────────────────────────
-keep class org.sqlite.** { *; }

# ── Enums, Parcelables, Annotations ───────────────────────────────────────────
-keepclassmembers enum * { *; }
-keep class * implements android.os.Parcelable { *; }
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod
