# LifeOS

An Android-first, offline-first personal life management application. Core data will stay on the device; an account, backend, cloud database and paid APIs are not required.

## Development status

LOS-P00 foundation is in progress. The product and engineering specifications are committed, but the Flutter project has **not yet been generated or compiled**: this execution environment lacks Flutter/Dart and the Android SDK. There is no installable APK, finished feature or release readiness claim.

## Source of truth

- [Product requirements](LifeOS_PRD.md)
- [Development tracker](DEVELOPMENT_TRACKER.md)
- [Architecture](ARCHITECTURE.md)
- [Security requirements](SECURITY_REQUIREMENTS.md)
- [Design system](DESIGN_SYSTEM.md)
- [Test plan](TEST_PLAN.md)
- [Release checklist](RELEASE_CHECKLIST.md)
- [Foundation decisions and environment evidence](docs/FOUNDATION_DECISIONS.md)

## Local setup (Windows, macOS or Linux)

Install Python 3.10+, Git, the stable Flutter SDK (including its Dart SDK), Android Studio/SDK with platform tools and build tools, and a compatible JDK. Follow the official [Flutter Android setup guide](https://docs.flutter.dev/platform-integration/android/setup). Review and accept Android SDK licenses yourself before builds; never commit credentials or local SDK paths.

```text
git clone https://github.com/gauravprajapat-23/LifeOS.git
cd LifeOS
git switch development/lifeos-foundation
python tools/bootstrap.py check
```

Run the initialization command only after reviewing the application ID namespace; the example is not a final product identity. Initialization uses Flutter's empty Android template in a staging directory, preserves the existing repository documentation, and refuses to overwrite existing Flutter project paths.

```text
python tools/bootstrap.py init --org com.gauravprajapat
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The commands after initialization are P01 verification targets, not evidence they have already passed. Add a meaningful baseline Flutter test before reporting the test gate complete. Use `python3` instead of `python` on systems that expose only the former executable.

### Foundation tooling checks

```text
python -m unittest discover -s tests -v
python tools/bootstrap.py check
```

The Python tests exercise bootstrap staging, preservation and failure handling using a synthetic Flutter process. They **do not** verify Flutter or Android builds. The check exits 2 for missing prerequisites; its successful exit does not certify native compatibility without reviewing the diagnostic results.

## Version control

Develop in `development/lifeos-foundation`, with small phase-specific changes and evidence logged in the tracker. Never force-push, trigger CI, merge into main, deploy or publish without explicit authorization. Do not commit signing secrets, local configuration, personal records, generated build artifacts or real backup files.

LifeOS is a working product name; public release naming, commercial pricing, screen inventory and final package ID require owner review.
