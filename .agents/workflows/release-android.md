---
description: Build and publish an Android release
---
1. Ensure `main` is green and ROADMAP milestone is Done.
2. Bump version in `pubspec.yaml`; update `CHANGELOG.md`.
3. `flutter build apk --release` (or appbundle for Play Store).
4. Attach APK to a GitHub Release (free distribution).
5. Never commit the keystore; signing config comes from CI secrets.
