# LOS-P01 source implementation and local verification

Baseline: `b6c667eff3be2a8c5e788963a0d20dc5c29f8015`; branch `development/lifeos-foundation`. Owner explicitly requested P01 implementation despite the remaining P00 toolchain blocker. This batch implements source and host-verifiable checks without claiming the P00/P01 phase gates are complete.

## Runtime structure

- `lib/main.dart`, `lib/app/`: Flutter Material foundation, one Riverpod-owned database startup, reactive preference read port (theme mapping), explicit recovery action, GoRouter routes for real storage/privacy information and unknown-route fallback. No private record feature routes or premium UI. No automatic key initialization or destructive database reset.
- `pubspec.yaml`: exact direct dependency candidates. Review actual resolution, license, native-asset and security compatibility once the SDK is available. Modern Drift 2.36.0 + matching drift_dev use SQLite 3.x, which bundles native SQLite through hooks; do not add the deprecated legacy sqlite3_flutter_libs. Riverpod 3.5.0 and GoRouter 18.2.1 are candidate releases; provider retry is disabled for storage and security failures to avoid automatic reopen loops. Dart >=3.12 and Flutter >=3.44 are declared minimums; resolved toolchain and lockfile are still required. Review at [pub.dev](https://pub.dev/) and run dependency resolution; do not infer security compatibility from version numbers.
- `lib/core/database/`: one canonical v1 Drift SQL schema, app-private background SQLite opener, non-destructive migration/integrity gates, and transaction-backed non-sensitive preferences. All private payloads are BLOBs; SQL checks do not prove ciphertext authenticity. Do not activate private repositories until encryption, access authorization and metadata review pass.
- `lib/core/domain/`: immutable preference/value types, repository interfaces and bounded read contracts; later features implement their own write and summary ports.
- `lib/core/security/` and `android_seed/`: real Android JCA AES-GCM record adapter; non-exportable Keystore wrapping key for a random DEK, explicit initialization and marker, atomic key files, bounded versioned envelopes and identity-bound AAD. Dart uses a method channel and redacted failures. It is not an authenticated vault session or full cryptographic verification. Startup inspects state only; future explicit initialization must independently establish a genuinely fresh database/store. No automatic reset. No hardware-backed claim, key rotation or nonce-volume acceptance yet.
- `lib/core/backup/`: proposed versioned bounded header and manifest descriptors plus restore staging requirements, not a working backup/export/restore feature. P16 must implement reviewed KDF/AEAD/container parsing, staging, key rewrap, atomic activation and actual recovery tests.
- `lib/core/permissions/`, error policy and Android backup rules: limited startup permissions, explicit feature permission routing, no broad storage request, redacted failure codes and release exception logging. Android no-backup exclusions cover old backup rules plus cloud/device transfer rules. Actual merged manifests, device transfer and release log audit remain untested.
- `tools/prepare_android.py`: runs actual Flutter Android template creation only with SDK present, enforces provisional package ID and minimum API 23, preserves authored Dart and overlays native source/resources, refuses an existing Android project, excludes local properties. The real generated Gradle wrapper, SDK/NDK, Kotlin, AGP and Gradle compatibility remain pending.
- `test/`: Dart/Flutter regression fixtures for startup/recovery/navigation, database/repositories, security envelope/permission and backup contract. They are authored but require dependency resolution and code generation before execution.

## Evidence and blockers

Host environment: OpenJDK 21.0.13.1 and Python SQLite available. Flutter, Dart, Android SDK, Gradle and adb are not installed. Repeated SDK metadata request to the Flutter distribution host times out. The preflight and Android materializer both report exit 2. No CI was used.

Host commands:
```text
python -m unittest discover -s tests -v
python tools/bootstrap.py check
python tools/prepare_android.py
```

Host SQLite tests execute the canonical DDL and check real constraints, transactions and integrity; they do not substitute for Drift codegen or Dart migration-runner tests. Android materializer tests use a synthetic Flutter process and security-wiring tests inspect source/XML; they do not prove real Gradle generation or Keystore behavior.

## Complete the native verification gate

1. Install a compatible Flutter/Dart + Android build SDK/NDK set; run `flutter doctor -v`, record versions and accept Android SDK licenses locally. Resolve B-01.
2. Run `python tools/prepare_android.py` and inspect the materialized Gradle wrapper and package ID. No generated Android platform is currently checked in. Preserve the native source overlay. Confirm the development namespace before permanent package registration.
3. Run `flutter pub get`, inspect resolved versions/security/maintenance and commit the generated lockfile only after successful resolution. Run `dart run build_runner build` to generate `app_database.g.dart`; inspect generator diagnostics and schema snapshots.
4. Run formatter, static analysis, all Flutter tests and actual debug build; inspect merged permissions and backup rules. Record the exact toolchain, commands, failures and commit.
5. Test native key create/reopen on a dedicated disposable test install, same identity vs swapped identity, wrong/tampered data, interrupted setup, missing/invalidated key, corrupted wrapped key, process death and repeated encryptions. Never clear an existing user's protected store for this test. Validate key/nonce policy, session access and private-data/WAL/log inspection before collecting real sensitive data.
6. Verify database migration/rollback, recovery, startup and navigation on emulator/device; benchmark integrity checks before supporting large real datasets. Complete the P00/P01 gates before starting dependent production features.

No release, ad, billing, backup UI, actual personal records, deployment or publish is authorized by this batch.
