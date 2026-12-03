# GestureOS module in JARVIS AI

This Android library module adapts the hand-tracking and gesture-control implementation from:

- Upstream: https://github.com/Git-Frk/GestureControl
- Upstream release documented in README: v0.6.2
- License: MIT; see [LICENSE](LICENSE)
- Original copyright: Franky George (2026)

## Integrated capabilities

- CameraX front-camera capture
- MediaPipe Hand Landmarker (21 hand landmarks)
- On-device gesture classification and smoothing
- In-app and system-wide cursor
- Pinch-to-tap, two-finger scrolling, three-finger Back/Home
- Media volume gesture mode
- AccessibilityService-based dispatch, explicitly enabled by the device owner

## Build and compatibility

- Android minSdk 33 (Android 13)
- compileSdk 35
- Java/Kotlin target 17
- Camera model is downloaded during Gradle build and SHA-256 verified before packaging
- Camera frames are processed on-device; no network permission is added by this library

Upstream's published physical-device testing is Nokia T20 / Android 13. JARVIS has not yet been device-tested with this integration. Test camera permissions, orientation, overlay alignment, sustained tracking, battery and thermal use on each target device before release.

## User control and safety

Camera tracking starts only after the user starts it in the GestureOS screen. Android Accessibility access must be enabled manually in system settings. The screen-lock and tracking-loss guards in the upstream engine remain enabled. Disable tracking with the in-app Stop control or the foreground notification.
