# LifeOS

An Android-first, offline-first personal life management application. Core data will stay on the device; an account, backend, cloud database and paid APIs are not required.

## Development status

LOS-P01 source and local verification are in progress. The Flutter app, generated Android project, and resolved dependency lockfile are present. See the [P01 verification report](docs/P01_VERIFICATION.md) for actual toolchain, generation, analysis, test and build evidence. The phase remains gated until Android runtime and security checks pass; no private-data feature is enabled.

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

The Android project is checked in. Do **not** run Flutter create or the P00 initializer over the existing project. `tools/prepare_android.py` is for a missing Android shell only, and refuses to overwrite one. The development package ID is `com.gauravprajapat.lifeos` (provisional until owner review). The `android_seed/` copies are the original security overlay; changes must also be applied to the actual Android project.

```text
flutter doctor -v
flutter pub get --enforce-lockfile
dart run build_runner build
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

The verification environment used Flutter 3.50.3, Dart 3.14.3, JDK 21, Android API 36/build-tools 36.0.0, NDK 28.2.13676358 and Gradle 9.5.0. Other SDK versions require revalidation. Native SQLite 3.x uses build hooks; working package/native-asset download and a supported Android NDK may be required. Release signing is intentionally absent; only local debug builds are authorized. Review [P01 implementation notes](docs/P01_IMPLEMENTATION.md) and the verification report before moving to P02.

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
