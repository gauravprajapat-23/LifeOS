# LifeOS

An Android-first, offline-first personal life management application. Core data will stay on the device; an account, backend, cloud database and paid APIs are not required.

## Development status

LOS-P01 source implementation is in progress. The Flutter entry point, dependency manifest, Riverpod/GoRouter composition root, Drift schema/repository source, Android Keystore adapter, backup-format contracts and regression tests are present. The generated Android shell, Drift generated Dart code, package lockfile and APK are **not yet available** because Flutter/Dart and Android SDK are absent in this execution environment. No private-data feature is enabled and no app runtime or security verification is claimed.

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

The P01 source tree already exists; do **not** rerun the original P00 empty-project initializer or overwrite `lib/`. Use the Android materializer instead. It uses Flutter stable's Android template in a temporary directory, then copies the native adapter and backup exclusions from `android_seed/`. It refuses to overwrite an existing `android/` project. The development package ID is `com.gauravprajapat.lifeos` (provisional until owner review).

```text
python tools/prepare_android.py
flutter doctor -v
flutter pub get
dart run build_runner build
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

Use a stable Flutter SDK with Dart 3.12 or higher that satisfies `pubspec.yaml`. Native SQLite 3.x uses build hooks; a working package/native-asset download and supported Android NDK may be required. No transitive versions or generated output are fabricated; commit the resolved `pubspec.lock`, generated Drift code, generated native platform and actual verification results after a successful build. Source overlay changes must be intentionally applied to the generated Android project before future builds. Review [P01 implementation notes](docs/P01_IMPLEMENTATION.md) for the remaining checks.

Use `python3` instead of `python` on systems that expose only the former executable.

### Foundation tooling checks

```text
python -m unittest discover -s tests -v
python tools/bootstrap.py check
```

The Python tests exercise bootstrap and Android shell staging using a synthetic Flutter process, cross-language security wiring statically, and the canonical schema against real host SQLite. They **do not** verify Flutter/Drift code generation, Android builds or Keystore behavior. The check exits 2 for missing prerequisites; its successful exit does not certify native compatibility without reviewing the diagnostic results.

## Version control

Develop in `development/lifeos-foundation`, with small phase-specific changes and evidence logged in the tracker. Never force-push, trigger CI, merge into main, deploy or publish without explicit authorization. Do not commit signing secrets, local configuration, personal records, generated build artifacts or real backup files.

LifeOS is a working product name; public release naming, commercial pricing, screen inventory and final package ID require owner review.
