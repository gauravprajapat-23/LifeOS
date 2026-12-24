# LOS-P01B — Android foundation acceptance

## Current status — development/lifeos-app, 2026-12-19

- Owner Windows evidence at `3fcc927`: Gradle produced a debug APK, ADB installed it, and the owner reached setup/settings. That clears the previous local build failure **on the owner's machine for that commit**; it does not verify the current APK or the other Android gates.
- At `4bd075d` the owner reports all tests passed. Follow-up checks: strict Flutter analysis clean; 40 Flutter host tests and 39 Python tooling tests passed. The device suite now also exercises Skip Setup → Home → Settings → enable Planner preference → Save → Home, and verifies that preferences do not initialize Keystore. This new path has not run on Android.
- At `e795411`, 41 Python host checks passed, including the read-only emulator-B guard. The current cloud session has no Android SDK/platform tools or disposable emulator. The guarded Android runner exited 2 without an install. Packaged manifest and backup rules, native database/Keystore acceptance, cold restart, and key-loss handling remain unverified. P01B-08 remains open. Private routes, CI, release signing, deployment and main are untouched.

### 24 December host tooling follow-up

Base audited: `7847fafe0f90ef566bc9b9c28affd276b8815eba`. ADB output that cannot be decoded now returns **BLOCKED (exit 2)** before Flutter can launch; generated release manifests reject every permission-tag variant, including `uses-permission-sdk-m`. Two new focused Python unittest methods were run against the unchanged baseline and candidate using synthetic SDK subprocess/XML fixtures: the baseline had 12 decoding errors and one missing alias rejection; the candidate passed all 15 subcases. These checks use no emulator, actual APK or signing material and do not satisfy P01B-08.

The owner still needs all four independent acceptance results in the table below, on current verified bytes. Do not enable Today, Planner, Habits, or other private modules from these host results.

### Next Windows verification run

Use a clean checkout of the current `development/lifeos-app` commit. Start a **fresh, disposable** Android Studio emulator with no LifeOS app or retained data; never use a phone or an emulator containing user data. Use the Python manifest verifier with actual Android SDK command-line tools and build-tools paths. For the SDK location and build-tools version from the owner's Windows diagnostics, the sequence is:

~~~powershell
git log -1 --oneline
if ($LASTEXITCODE -ne 0) { throw 'Could not identify the current candidate' }
$dirty = git status --porcelain
if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Use a clean candidate checkout before verification' }
$sdk = $env:ANDROID_HOME
if ([string]::IsNullOrWhiteSpace($sdk)) { throw 'Set ANDROID_HOME to the Windows Android SDK.' }
$sdkAdb = Join-Path $sdk 'platform-tools\adb.exe'
if (-not (Test-Path -LiteralPath $sdkAdb -PathType Leaf)) { throw 'SDK adb.exe not found.' }
$emulatorA = 'emulator-5554'  # Replace with the actual serial for A.
python tools/run_android_acceptance.py --device $emulatorA --disposable-emulator --adb $sdkAdb --preflight-only
if ($LASTEXITCODE -ne 0) { throw 'Integration emulator preflight failed; do not build yet' }
flutter pub get --enforce-lockfile
if ($LASTEXITCODE -ne 0) { throw 'Dependency setup failed' }
flutter build apk --debug --no-pub
if ($LASTEXITCODE -ne 0) { throw 'APK build failed' }

$apk = 'build\app\outputs\flutter-apk\app-debug.apk'
$analyzer = Join-Path $sdk 'cmdline-tools\latest\bin\apkanalyzer.bat'
$aapt2 = Join-Path $sdk 'build-tools\37.0.0\aapt2.exe'
# Verify the saved normal APK itself, before Flutter integration replaces build output.
$normalApk = Join-Path $env:TEMP ("lifeos-p01b-normal-" + [guid]::NewGuid() + ".apk")
Copy-Item -LiteralPath $apk -Destination $normalApk -ErrorAction Stop
$verification = python tools/verify_android_manifest.py --apk $normalApk --apkanalyzer $analyzer --aapt2 $aapt2 --variant debug
if ($LASTEXITCODE -ne 0) { throw 'Normal APK not verified' }
$verification | Write-Output
$hashLine = [regex]::Match(($verification -join [Environment]::NewLine), '(?im)^APK SHA-256: ([0-9a-f]{64})\s*$')
if (-not $hashLine.Success) { throw 'Manifest verifier did not report the normal APK digest.' }
$normalApkSha256 = $hashLine.Groups[1].Value
Write-Output "Normal APK: $normalApk"
Write-Output "Verified SHA-256: $normalApkSha256"
Write-Output "SDK ADB: $sdkAdb"
~~~

Use the actual installed paths if the manifest tools differ. Record the saved normal APK path, verifier digest, SDK ADB path and emulator A serial together; never recalculate the expected digest from an unverified file. Run the guarded integration suite on disposable emulator A; substitute its actual serial:

~~~powershell
python tools/run_android_acceptance.py --device $emulatorA --disposable-emulator --adb $sdkAdb
if ($LASTEXITCODE -ne 0) { throw 'Disposable Android integration did not pass' }
~~~

Record commit, emulator API, APK SHA-256, manifest verdict and integration exit status. The Flutter integration run builds a test entry point and Flutter can uninstall that test app at the end. Do not use it for the normal launcher restart check. On a **different fresh disposable emulator B**, install the saved normal APK using its explicit serial (replace `emulator-5556` with the actual serial for B). Use the same PowerShell session or restore the exact recorded values for `$emulatorA`, `$normalApk`, `$normalApkSha256` and `$sdkAdb` before running this block. A different serial alone does not prove B is a fresh emulator:

~~~powershell
$emulatorB = 'emulator-5556'
$recordedEmulatorA = Get-Variable -Name emulatorA -ValueOnly -ErrorAction SilentlyContinue
if ([string]::IsNullOrWhiteSpace($recordedEmulatorA)) {
  throw 'Use the same PowerShell session or set $emulatorA to the recorded integration emulator serial.'
}
if ($emulatorB -eq $recordedEmulatorA) {
  throw 'Use a different fresh disposable emulator for the normal APK.'
}
if ([string]::IsNullOrWhiteSpace($sdkAdb) -or -not (Test-Path -LiteralPath $sdkAdb -PathType Leaf)) {
  throw 'Restore the recorded SDK ADB executable; do not rely on PATH.'
}
if ([string]::IsNullOrWhiteSpace($normalApk) -or $normalApkSha256 -notmatch '^[A-Fa-f0-9]{64}$') {
  throw 'Restore the verified normal APK path and its recorded SHA-256.'
}
python tools/run_android_acceptance.py --device $emulatorB --disposable-emulator --preflight-only --adb $sdkAdb --apk $normalApk --apk-sha256 $normalApkSha256
if ($LASTEXITCODE -ne 0) { throw 'Normal APK emulator preflight failed; do not install' }
if ((Get-FileHash -LiteralPath $normalApk -Algorithm SHA256 -ErrorAction Stop).Hash -ne $normalApkSha256) {
  throw 'Normal APK changed since verification; do not install.'
}
& $sdkAdb -s $emulatorB install $normalApk
if ($LASTEXITCODE -ne 0) { throw 'Normal APK install failed' }
~~~

Launch from the app icon, skip setup, turn on Planner in Settings and save. Confirm Home shows one selection. Force-stop LifeOS on emulator B and open it again from the launcher without clearing app data. Confirm Home and the saved selection persist. This checks preference persistence across process restart, not native Keystore restart or key loss. Key-loss acceptance is separate, on an isolated fixture only. Do not clear an existing installation or call P01B verified from host results. Once P01B is signed off, the next slice is Today → Planner → Habits with app-lock gating and persisted task completion and habit logs.

### Evidence required to close P01B-08

Track each result independently against the same candidate SHA. Record only the command result, synthetic case name, app version, emulator API and artifact checksum. Do not share auth material, signing keys or personal records.

| Evidence | Current result |
| --- | --- |
| Standard debug APK built and manifest/backup resources verified; APK SHA-256 recorded | Owner APK at `3fcc927` only; current candidate manifest and hash not supplied |
| Emulator A guarded integration: startup/Home, SQLite create/reopen/rollback and actual native Keystore behavior | Pending on a fresh disposable emulator |
| Emulator B saved normal APK: launcher start, save preference, force-stop, open from launcher and confirm persistence | Pending on a separate fresh disposable emulator |
| Isolated native Keystore restart/key-loss and recovery behavior | Pending; do not run destructive checks on an existing installation |

Do not advance P02 when only the build, Android Home smoke check or host suite has passed.

## Historical baseline — 2026-12-17

Baseline: `2effb7126242b62d21d79912fd448d4722497ffd` on `development/lifeos-foundation`. No CI, release signing, deployment, publication, main modification, or personal-data feature activation.

## Resolved blockers and evidence

- Previous Gradle failure (`org.gradle.kotlin.kotlin-dsl:6.5.7` unresolved) was caused by an inherited stale JVM proxy in `GRADLE_OPTS`. A standalone JVM HTTPS request to the official Gradle Plugin Portal returned HTTP 200 after specifying the current environment proxy and trusted CA. Gradle then resolved that plugin, compiled Flutter's included Gradle build, downloaded AGP/Kotlin dependencies from official repositories, and `./gradlew help --no-daemon` finished **BUILD SUCCESSFUL**, 5 tasks executed. Correct proxy settings were local to the execution environment, not committed. No disabled TLS verification or modified repository endpoints.
- First actual `flutter build apk --debug --no-pub` progressed beyond dependency resolution but failed because the system Java runtime did not provide `[JAVA_COMPILER]` (`javac` absent). Installed full Eclipse Temurin 21.0.13.1+2 JDK from official Adoptium release; archive size 207869899 bytes and SHA-256 `bb8a93f9ae6e7a693b2b721e85dbeff26ae1a77447985a8d7afcdd9c7cf6222e` matched vendor metadata. `java -version` and `javac -version` both report 21.0.13.1, and Flutter doctor selects that JDK via `JAVA_HOME`. Bootstrap now requires both compiler and runtime from the same JDK, with a JRE-only regression fixture.
- After JDK correction, the second APK build progressed to `:jni:compileDebugJavaWithJavac` and failed because SDK Platform 35 (required by `jni` and `jni_flutter`) was missing and its SDK license had not been accepted. Doctor also reports Android license acceptance outstanding. SDK packages were not marked as licensed by the agent. SDK inventory recognizes platform 36, build-tools 36.0.0 and platform-tools 37.0.3; NDK 28.2.13676358 archive is present. JNI additionally needs CMake. The required Platform 35 and CMake 3.22.1 archives were obtained and verified against Google repository metadata; they were not installed to bypass the explicit license gate. The owner was asked to review and authorize applicable SDK-license acceptance; no approval was received during this verification batch. No debug APK was produced.
- Official SQLite 3.9.3 Android ARM, ARM64 and x64 binaries downloaded and matched the package-published SHA-256 hashes (`f7dc0c1630c36d53721d5624715acbd882f5177ff75d8821aea15b8f1d8717e8`, `e4355d77ffdf11117f63fdb1fcec266d93218ea5d9b85ede9d50be8c39cdaff2`, `e34495f9fd603f8a273e7d80e14cf529ab25959b06dea2c1bbbcd1f584b01345`). Staged only in checksum-verifying native hook cache; actual Android APK packaging/runtime is not established by the downloads.
- `integration_test` SDK dev dependency resolved with five new locked SDK/host packages (106 total). Device suite is absent from production `lib/` and uses existing real production channel/repositories rather than mock replies. `flutter pub get --offline --enforce-lockfile` and 32/32 normal Flutter tests passed; 39/39 Python tests passed, including 13 new synthetic preflight, compiler availability and manifest policy cases. Final analysis/format result: formatter checked 25 files (0 changed), `flutter analyze --no-pub` no issues (5.3s, exit 0).

## Device and APK acceptance automation

`tools/run_android_acceptance.py --device <serial> --disposable-emulator` requires an explicitly selected, booted, single-user Android emulator and rejects installed or retained LifeOS packages before invoking Flutter integration tests. With `--preflight-only`, it returns after the ADB read-only checks, without requiring Flutter, installing an APK, or launching tests. The runner does not explicitly clear app data or delete keys; Flutter may uninstall its test app as part of normal integration-test cleanup. The test additionally checks Android, explicit build-time opt-in, absent production DB files, uninitialized real device key and startup without key mutation. It exercises the real startup/privacy route and back navigation; first schema creation and ledger, SQLite foreign keys, preference persistence across reopen, transaction rollback and fail-closed unsupported-version preservation on private synthetic staging files; and real Android channel calls for uninitialized refusal, explicit initialization, AEAD round-trip, distinct nonces, identity substitution, tampered tag rejection and refusal to reinitialize. The integration test does not explicitly reset the key; Flutter cleanup may remove the test installation. Do not use this suite on any real user device or reuse its test emulator.

`tools/verify_android_manifest.py` reads an actual APK using Android SDK `apkanalyzer` and `aapt2` (checks the actual binary resource IDs, single default XML configuration and referenced file paths) and validates the app ID, SDK levels, debug flag, launcher-only export surface, permission allowlist, signature-protected AndroidX private receiver permission if present, disabled backup and both actual packaged exclusion resources. It fails closed if the APK or analyzer is missing. Host fixtures include synthetic XML and two actual aapt2-linked binary resource-only fixture APKs (one with signature-protected app receiver permission), both passing the verifier after adapting to numeric resource references and signature levels. These are not LifeOS APKs and do not verify the application’s merged manifest.

`adb devices -l` reported no connected Android device; no emulator/system image or `/dev/kvm` was available. Actual preflight attempt exits 2 (ADB device absent); no install or native Keystore calls occurred. Cold restart, device key loss, device-specific permission/backup behavior and actual APK acceptance remain pending. The suite is executable but has not been device-tested.

## Additional independent host verification — 24 December 2026

- All 54 Python tooling tests passed using the exact branch source and candidate
  changes, with native/external calls mocked where required.
- DEF-008: at 320×240 with 2.5× system text, the previous fixed setup footer
  produced a 320-pixel RenderFlex overflow. LifeOsScreen now places status
  and actions in the form scroll under compact/large-text/keyboard constraints,
  retaining its sticky footer at normal sizes. Two widget cases passed in
  an isolated host harness using the exact candidate screen and pinned
  material_ui 1.14.0, Flutter 3.50.4/Dart 3.14.4. The compact test scrolls
  and exercises all three real action targets; normal viewport retains footer.
- These are isolated host results, not a full Flutter application regression
  or Android acceptance. No P01B native gate closed, no future modules enabled.


### Subsequent host verification — 24 December 2026 (IST)

- DEF-009 / DEF-010 (see [defect register](BUG_TRACKER.md)): the Android shell
  generator now refuses incomplete or unexpected seed overlays before
  invoking Flutter, copies only the reviewed required native source and
  backup files, and transforms the known Flutter debug-signed release
  template to an intentionally unsigned release. Other release block shapes
  require manual review. Current tracked Android build settings, permission
  manifest, channel wiring, and the owner’s existing installations were not
  changed. The source-only AndroidPrivateAuthenticator now also has an exact
  seed copy for a complete regenerated shell.
- The initially failing synthetic generator checks and all existing tooling
  tests passed (57 total). The actual installed Flutter Kotlin template text
  also passed the transformation assertion; no Android shell was generated,
  no APK built or signed, no native verification performed.
- Independent staged Habit schedule codec work (DEF-011) prevents new
  numeric target thresholds above the accepted observation bound, retaining
  prior valid data decoding. Six isolated host cases pass, not device
  evidence or authorization to expose private routes.

The four required current-byte P01B evidence results are still open.
