# Mobile continuous integration

`.github/workflows/mobile-ci.yml` runs on pull requests, pushes to
`feature/implementation_BusinessMembershipExperience`, main/develop, and manual dispatch.

Ubuntu 24.04 uses Java 17 and Flutter 3.44.0 (Dart 3.12.0), matching the tracked
.metadata revision and pubspec.yaml SDK requirement.

Steps: flutter pub get --enforce-lockfile -> dart format --output=none
--set-exit-if-changed lib test -> flutter analyze --no-pub -> flutter test --no-pub
-> flutter build apk --debug --no-pub.

Formatting covers authored source/tests and excludes generated build/cache files.
pubspec.yaml and pubspec.lock, including qr_flutter, remain unchanged.
The debug APK uses development signing only; no release-signing credentials or
app-store deployment is configured. No Dockerfile/Compose deployment is tracked.
**CD: NOT CONFIGURED**.

Local Windows validation may encounter Kotlin incremental-cache paths split
across C: (Pub cache) and E: (checkout). This is reported as a local build
limitation; the Ubuntu workflow does not embed a Windows workaround. A configured
APK build step is not proof of a successful GitHub-hosted build.