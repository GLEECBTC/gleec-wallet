# Windows NVIDIA validation handoff

Work on the RTX 5090 Windows machine from an interactive desktop. Complete the
Wallet shutdown regression and the standalone KDF startup comparison. Record
what ran, fix Wallet-side failures that you can reproduce, and rerun the
affected cases. The [Windows evidence](AUTH_WINDOWS_VALIDATION.md) describes the
original results and the KDF team handoff.

## Check out the exact inputs

Use a new checkout and a disposable Windows user or VM profile. Keep the two
builds, KDF databases and dumps outside the regular Wallet installation. Use a
new unfunded wallet throughout. Keep PINs, wallet passwords, seed phrases and
raw dumps off GitHub. Retain the current driver for the first comparison.

| Input | Value |
| --- | --- |
| Follow-up branch | `fix/windows-nvidia-release-gate` |
| Baseline Wallet | `0fd4813ac41a232d6bf015527a2782f7ede3e6e2` |
| SDK | `77ac019d62a7155fa1ef866869cfc589f0e9199b` |
| Pinned KDF | `fd8249c904ae1c75d66fce1c1e361686f13d723c` |
| Pinned Windows x64 archive SHA-256 | `025a370624982f2af7b078ba9b6a8ed117ca827002a050c619415fcce6fcfd3e` |
| Flutter | `3.50.0` from `.fvmrc`. Record its engine revision. |
| Original machine | Windows 11 x64 `26300.9974`, RTX 5090, NVIDIA Studio `621.40` |

From an existing clone, create separate worktrees. Run the SDK checkout and
build steps in each worktree whose build is needed.

```powershell
git fetch origin refs/heads/fix/windows-nvidia-release-gate
$ValidationRoot = Join-Path $env:TEMP ('GleecNvidia-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $ValidationRoot | Out-Null
$Wallet = Join-Path $ValidationRoot 'wallet'
$Baseline = Join-Path $ValidationRoot 'baseline'
git worktree add --detach $Wallet FETCH_HEAD
git worktree add --detach $Baseline 0fd4813ac41a232d6bf015527a2782f7ede3e6e2
Set-Location $Wallet
git submodule update --init --recursive
git rev-parse HEAD
git -C sdk rev-parse HEAD
flutter --version
flutter doctor -v
```

Use VS 2022 Desktop C++ with the Windows SDK and WebView2 Runtime. Follow
[Windows build setup](BUILD_RUN_APP.md#windows-desktop) for prerequisites. Use
an already authenticated GitHub session for private dependencies. The release
build and tests below use the same pinned packages and verified KDF archive.

```powershell
flutter pub get --enforce-lockfile
dart run tool/prefetch_native_kdf.dart windows
$Framework = (Resolve-Path 'sdk/packages/komodo_defi_framework').Path
cmake "-DKDF_FRAMEWORK_DIR=$Framework" -DFLUTTER_TARGET_PLATFORM=windows-x64 -P "$Framework/windows/validate_native_library.cmake"
$GasFree = @(
  '--dart-define=TRON_GASLESS_ENABLED=true',
  '--dart-define=TRON_GASLESS_RECEIVE_ENABLED=true',
  '--dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron',
  '--dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird'
)
flutter build windows --no-pub --release --dart-define=ANALYTICS_DISABLED=true @GasFree
```

On the first build, the asset transformer can request a rebuild after generating
`coins.json`, `coins_config.json` and the coin icons. Check the generated files
under `$Framework/assets`, then rerun the release build and check its exit code.
Use `--offline` for dependency resolution only when the required cache is ready.
Record any other build failure and its stage. The
[CI asset setup](../.github/actions/generate-assets/action.yml) has the warm-up
sequence if the local build needs it.

```powershell
flutter test --no-pub test_units/sdk/window_close_handler_test.dart
flutter test --no-pub test_units/main.dart @GasFree
Push-Location $Framework
flutter pub get --enforce-lockfile
flutter test --no-pub test/config/kdf_startup_config_test.dart test/operations/native_library_paths_test.dart test/operations/windows_library_packaging_test.dart
Pop-Location
```

Run `check_windows_vault.py --run` with the paths from the
[Windows test instructions](AUTH_WINDOWS_VALIDATION.md#repeatable-automated-checks).
If the xwin layout is absent, use the x64 VS Developer PowerShell to build and
run the dedicated window lifecycle test with the installed SDK. Set
`$FlutterSdk` to the root of the same Flutter checkout before running this block.

```powershell
$PlatformHeaders = Join-Path $FlutterSdk 'engine/src/flutter/shell/platform'
Push-Location $ValidationRoot
try {
  cl.exe /nologo /std:c++20 /EHsc /DUNICODE /D_UNICODE /DNOMINMAX /DFLUTTER_DESKTOP_LIBRARY `
    "/I$PlatformHeaders/windows/public" "/I$PlatformHeaders/common/public" `
    "$Wallet/windows/runner/win32_window.cpp" "$Wallet/windows/runner/test/win32_window_close_test.cpp" `
    /link user32.lib advapi32.lib dwmapi.lib /OUT:win32_window_close_test.exe
  if ($LASTEXITCODE -eq 0) { .\win32_window_close_test.exe }
} finally { Pop-Location }
```

## Compare normal close on the NVIDIA host

Record the OS build, adapter and driver again. Record SHA-256 hashes for the
packaged `gleecdex.exe`, `flutter_windows.dll` and `kdflib.dll`. Use the same
Flutter engine and GPU settings in every comparison. Start each shell from a
working directory outside the release bundle.

| Build or probe | What to exercise | Pass criterion |
| --- | --- | --- |
| Stock Flutter Windows runner with the same engine | Render a frame, then close | Exit `0` and no new matching crash event |
| Isolated Wallet runner with KDF unloaded | Render a frame, then close | Exit `0` and no new matching crash event |
| Isolated Wallet runner with pinned KDF active | Verify RPC and a disposable wallet, then close | Exit `0` and no new matching crash event |
| Isolated Wallet runner with pinned KDF stopped before close | Verify `mm2_main_status == 0`, then close | Exit `0` and no new matching crash event |
| Full patched Wallet release on a clean profile | Start signed out, create an unfunded wallet, cancel close, then confirm close and reopen | One confirmation per attempt, cancel preserves the session, confirm exits `0`, and the same wallet reopens |
| Full patched Wallet release with its in-app browser open | Repeat cancel and confirm with both windows present | The exit confirmation and SDK shutdown still run |

Reuse the isolated runner and Direct3D probes from the December run when
available. Otherwise, use `flutter create --platforms=windows` with the pinned
Flutter SDK for the stock control. For the isolated Wallet control, use that
template's Flutter-managed files and top-level CMake configuration, copy the
tested revision's `windows/runner` sources and runner CMake file, and give the
fixture a minimal Dart view that draws a frame. Keep the generated plug-in
registrant empty in the fixture. Add a disposable `dart:ffi` startup mode using
the pinned DLL beside the fixture executable, the configuration and exports
used by the native probe below, and a loopback-only `version` check. Use a
separate mode to call `mm2_stop` and wait for status `0` before close. Keep
fixture changes in the validation directory. Run the same failing case against
the baseline if a matching setup is available. If a standalone runtime case
still fails, rerun the two-minute Direct3D 11 readback test and check for display
resets. A second driver or graphics adapter is a comparison when one is already
available for testing.

For the full release, launch the absolute EXE from `$ValidationRoot` with
`Start-Process -PassThru`. After confirming close, wait for that PID to exit and
report its exit code in hex. A canceled close must leave the process responsive.
Keep the baseline and patched builds closed between runs so single-instance
handling cannot redirect a launch. Record Application Error and Windows Error
Reporting events for the tested PID and time window. Check System log display
events for new GPU timeouts.

On a crash, collect a local minidump using WinDbg or ProcDump with `-e -mm` for an
unhandled exception. Use symbols matching the executed bundle. Record the
module and offset, exception parameters, and relevant symbolized thread stacks.
Run `!analyze -v`, `.exr -1`, `.ecxr`, `k` and `lmvm flutter_windows`. For
`0xC0000409`, include the first exception parameter to identify the fail-fast
reason. Keep the raw dump local and put the sanitized findings in the report.
[ProcDump](https://learn.microsoft.com/en-us/sysinternals/downloads/procdump) ·
[WinDbg exception record](https://learn.microsoft.com/en-us/windows-hardware/drivers/debuggercmds/-exr--display-exception-record-).

## Compare KDF cold starts

Use x64 Python and the standalone probe below. Each invocation loads the library
into a fresh process and creates a new temporary database. Modes use either no
P2P or just the loopback relay. The probe checks the empty wallet catalog,
verifies the expected source via `version` and records start and stop status.
Run the identity control with P2P enabled after the cold-start repetitions.

```powershell
$Dll = (Resolve-Path "$Framework/windows/bin/kdflib.dll").Path
$Probe = (Resolve-Path 'tool/auth_native_artifacts/windows_kdf_probe.py').Path
$Pinned = 'fd8249c'
$ProbeLog = Join-Path $ValidationRoot 'pinned-kdf-startup.txt'
function Test-KdfColdStarts($Library, $Revision, $Log) {
  foreach ($Mode in @('off', 'loopback')) {
    $Options = @('--expected-version', $Revision)
    if ($Mode -eq 'loopback') { $Options += '--p2p-loopback' }
    foreach ($Attempt in 1..10) {
      "P2P $Mode, cold start $Attempt" | Tee-Object -FilePath $Log -Append
      python $Probe $Library @Options | Tee-Object -FilePath $Log -Append
      "Probe exit $LASTEXITCODE" | Tee-Object -FilePath $Log -Append
    }
  }
}
Test-KdfColdStarts $Dll $Pinned $ProbeLog
python $Probe $Dll --expected-version $Pinned --p2p-loopback --wallet-cycle
```

If an invocation hangs for over 90 seconds, record it as a timeout and capture
a dump of that disposable process if available. For each failure record the FFI
start return, last native status, whether `version` was reached, the process
exit code and the worker diagnostic or dump when available. A `0` start return with the worker gone before RPC is a failed
startup. If a checksum-verified Windows x64 DLL from the KDF team is available,
record its full source revision and archive SHA-256. Run the same comparison
and identity control by providing that DLL's absolute path and revision to the
probe. Use separate files and data for the candidate. Keep the Wallet build
pinned to its approved runtime for its close test. If the KDF candidate is
pending, report that dependency and complete the pinned and Wallet rounds.

## Return the evidence

Save a Markdown report named `WINDOWS_NVIDIA_VALIDATION_RESULTS.md` with the
exact commit and binary identities, commands, results for each row and any
named test failure. Include the number of successful cold starts out of the
attempts for each DLL and mode. Include the Wallet total pass/fail/skip counts,
whether the reopened wallet identity matched, and any remaining blockers.

If a Wallet-side failure reproduces, diagnose it on a separate local branch,
fix the smallest cause and run the affected tests again. For the KDF ownership
case, attach the sanitized native evidence to the KDF handoff. Update
[Windows release evidence](AUTH_WINDOWS_VALIDATION.md) from measured results.
Treat Windows Hello, DPAPI account isolation and other device checks in that
file as separate release gates. If exercising them, use the disposable Windows
accounts and have the user enter any PIN or biometric on the device.
