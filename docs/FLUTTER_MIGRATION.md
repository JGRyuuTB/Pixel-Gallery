# Flutter + LibVLC migration

## Agreed architecture

- Flutter/Dart owns every application screen, navigation element, dialog, menu,
  animation, and playback control.
- LibVLC is a playback engine only. Its own UI must never be presented.
- Rust remains the application core. The current JNI exports stay intact while
  the Dart FFI boundary is designed and tested.
- Kotlin is retained only for Android platform integration and native bridges.
- The existing Android application remains available during the migration.
  No existing screens or features are removed until their Flutter replacements
  have passed functional and build checks.

## Repository findings

- The repository currently contains an Android/Gradle project at its root and
  another project snapshot under `Pixel-Gallery-main/`. Both contain Kotlin
  application sources. The active root Gradle project is the one built by the
  root workflow.
- There is no Flutter project in the current baseline.
- The current Android app uses Jetpack Compose, Media3/ExoPlayer, Coil, and a
  Rust shared library exposed through handwritten JNI bindings.
- The current app has gallery, albums, trash, image editing, settings,
  onboarding, localization, external media intents, and OTA update behavior.
  These are migration requirements, not disposable legacy code.

## VLC integration decision

The initial Flutter dependency is `vlc_player 3.1.0`. Its published package
metadata documents Android API 29+ and Flutter 3.50.1 / Dart 3.14+.
This makes Android 10 (API 29) the expected minimum for the VLC-based Flutter
application. The Android minimum SDK will not be raised in the legacy project
until the Flutter host build and supported-device matrix are verified.

The Flutter layer will own the player chrome. The VLC view is only a video
surface; playback state and controls are driven through the Dart controller.
Audio-only playback must also be validated before the existing Media3 player
is removed.

LibVLC expands format and protocol coverage but cannot guarantee playback of
every file: codec availability, hardware decoders, damaged media, DRM, and
device capabilities still matter.

## Migration phases

1. **Foundation (current):** add an isolated Flutter application skeleton and
   record architecture and compatibility constraints. Keep the root Android
   application unchanged.
2. **Playback spike:** integrate the VLC surface/controller, verify local
   file and content-URI playback, audio-only sessions, lifecycle pause/resume,
   seeking, volume, speed, tracks, subtitles, and disposal.
3. **Rust bridge:** define a stable C ABI for the Rust functions used by Dart,
   build Android ABIs, and add Dart FFI tests. Keep JNI for the legacy app until
   the Flutter app has parity.
4. **Media access:** implement Android media indexing, permissions, thumbnail
   loading, content URIs, and external VIEW/PICK/GET_CONTENT intents.
5. **Feature migration:** move onboarding, photos, albums, viewer, trash,
   editor, settings, localization, icon selection, and updater in independently
   testable slices.
6. **Host integration:** switch the Android launcher/host to Flutter only after
   the migrated flows pass device tests. Remove Compose/Media3 dependencies only
   after parity and release build verification.

## Security and release checklist

- The current repository tree includes a signing keystore and Gradle signing
  credentials. Treat those credentials as exposed: rotate the signing key if
  it has been used for public releases, remove secrets from tracked source, and
  migrate release signing to protected CI secrets before publishing another
  release.
- Review LibVLC and plugin binary redistribution notices and include required
  third-party notices/source offers in release artifacts.
- Test Android 10, 11, 13, 14, 15, and 16 where available, including 16 KB page
  size requirements for native libraries.
- Do not claim universal codec compatibility; maintain a real media test corpus.
