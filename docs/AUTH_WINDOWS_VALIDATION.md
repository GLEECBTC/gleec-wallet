# Windows authentication release gate

## Windows x64 release evidence

The reported 4 December 2026 run used Windows 11 x64 build `26300.9974`,
a GeForce RTX 5090 and NVIDIA Studio driver `621.40`.

| Component | Tested revision |
| --- | --- |
| Wallet `dev` | `0fd4813ac` |
| SDK | `77ac019d62a7155fa1ef866869cfc589f0e9199b` |
| KDF | `fd8249c904ae1c75d66fce1c1e361686f13d723c` |

| Check | Result | Observation |
| --- | --- | --- |
| Windows x64 release packaging | **PASS** | The release built with the checksum-verified `kdflib.dll`. |
| KDF startup and wallet lifecycle with P2P enabled and a loopback peer | **PASS** | Launched from a different working directory, the isolated Flutter runner loaded the DLL from beside its executable. KDF reached RPC-ready, created a disposable wallet, stopped, and reopened the wallet with the same identity. |
| Direct3D 11 smoke test | **PASS** | The two-minute test verified 3,881 readbacks. Windows logged zero new GPU timeouts during the test. |
| KDF lifecycle during Direct3D rendering | **PASS** | A separate KDF lifecycle probe passed with Direct3D rendering active in the same process. |

Full wallet UI, live balances and Windows Hello were outside this run. NVIDIA
driver attribution remains unverified.

## This release

Wallet 0.11.0 keeps the Wallet runner and WebView2 shutdown fixes and KDF
`fd8249c`, on SDK `71f6a3b7`, the merge of [SDK #472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472).
The Windows release build sets `GLEEC_WINDOWS_EXECUTABLE_KDF=true`. The Wallet
then starts the archive's `kdf.exe` as its own process and passes its startup
settings through a current-user named pipe, instead of loading `kdflib.dll`
beside `gleecdex.exe` through Dart FFI. A build without the define still loads
the DLL.

The results below were recorded on 4 December with SDK `77ac019d`, which loaded
the DLL. The close and startup checks still need a run with the executable
engine and the release defines.

### Normal window close

Wallet waits for close confirmation and SDK disposal. The runner then leaves
the Win32 message loop before destroying the Flutter controller. This avoids
destroying the window from inside the Flutter method call.

The original WebView2 plugin also crashed in CoreMessaging during DLL unload.
The Windows build patches plugin version 0.6.0 to drain its dispatcher queue
after Flutter shuts down and before COM exits. The WebView2 test app closed with the plugin idle,
with a page loaded and while a page was still starting. [Dispatcher queue shutdown](https://learn.microsoft.com/en-us/windows/win32/api/dispatcherqueue/nf-dispatcherqueue-createdispatcherqueuecontroller).

The Windows x64 release built with Flutter 3.50.0. CMake accepted the pinned
DLL, and the Win32 lifecycle harness passed all three cases. On the RTX 5090
with Studio driver `621.40`, the isolated Wallet runner gave these results.

| Pinned KDF state | Browser closed | Browser open |
| --- | --- | --- |
| Unloaded | Cancel worked and confirm exited `0` | Cancel worked and confirm exited `0` |
| Active | `0xC0000409` | `0xC0000409` |
| Already stopped | `0xC0000409` | `0xC0000409` |

The close-test dumps pointed to the pinned DLL's exception handler. A separate
native check reproduced the same fail-fast on a recoverable RPC cancellation.
The KDF issue stays open for a later DLL update.

### KDF startup before wallet creation with P2P disabled

With a fresh database and no wallet, the pinned DLL reached RPC in 0/10 starts
with P2P disabled and 10/10 with a loopback peer. In the failed runs,
`mm2_main` returned `0` before the worker exited. The loopback test also
reopened the disposable wallet with the same identity.

## Other Windows checks

- The Win32 runner harness compiled and linked as x64 with both Flutter
  3.41.4 and 3.50.0. Three close widget tests passed on macOS with both
  Flutter versions, including the multiple-window case.
- Eighteen SDK startup and library path checks passed against the pinned SDK.
  All ten Windows packaging checks passed.
- The full Wallet unit suite stopped during setup when the sandbox denied the
  loopback listener for the Windows extraction test.

## Implemented and checked locally

The credential vault uses user-scoped DPAPI. Windows Hello supplies a separate
application authorization check; this is **not Hello-bound decryption**. A
correct Windows account can use DPAPI independently of Hello. The envelope
authenticates its immutable credential key, protection policy and revision.

The desktop Hello ceremony is bound to the app window. Capabilities report
authentication unavailable when that interop or the user's configured device
method is unavailable. Cancellation, session locking and record replacement
revoke pending results and deletion grants. Password-manager saving currently
reports unavailable on Windows rather than silently creating another credential
copy, so the app does not ask Windows Hello to read the password for a save.
[Microsoft desktop verification API](https://learn.microsoft.com/en-us/windows/win32/api/userconsentverifierinterop/nf-userconsentverifierinterop-iuserconsentverifierinterop-requestverificationforwindowasync),
[DPAPI contract](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata).

Validation on 2026-11-08 used clang-cl 23.1.4, the cached Windows SDK 10.0.26100,
MSVC 14.44 CRT headers/import libraries, LLVM lld-link from Rust 1.95, and Flutter
3.41.4's actual C++ wrapper sources. No Windows API was mocked for compilation
or linking.

- The production credential channel and FlutterWindow integration compile to
  Windows x64 objects with `/W4 /WX /std:c++20`.
- A standalone x64 PE harness links against real DPAPI, WinRT and WTS imports.
  It supplies an in-memory Flutter messenger and uses Flutter's actual codec
  and ReplyManager implementation. It is not a complete Flutter application.
- Compilation found an ambiguous ABI/C++-WinRT `AsyncStatus` name; the channel
  now uses a distinct projected enum alias. The runner requests C++20 to avoid
  obsolete experimental coroutine headers.
- The installed pinned `kdflib.dll` is an x64 PE DLL and exports `mm2_main`,
  `mm2_main_status` and `mm2_stop`. Its full runtime-set digest matches the
  immutable manifest/provenance marker.
- The SDK now resolves that DLL only beside the application executable. It
  previously returned no Windows library candidates. Missing or incompatible
  libraries fail safely; credential-bearing executable argument transport is
  never restored.
- Windows CMake rejects missing DLLs, wrong commits/checksums, changed or extra
  runtime files, invalid/truncated PE files, ARM64 DLLs in this x64 distribution,
  and executable images disguised as DLLs. Ten synthetic packaging cases pass,
  including rejection of an ARM64 app paired with the x64 library.

The November checks covered compilation, linking and artifact verification on
macOS. Historical SDK comments about crashes on NVIDIA motivated the December
KDF startup check on an NVIDIA-equipped PC.

## Repeatable automated checks

Use explicitly supplied toolchains; the script downloads nothing and contains
no machine-specific defaults:

```sh
python3 windows/runner/test/check_windows_vault.py \
  --flutter-sdk /path/to/flutter-3.41.4 \
  --xwin-sdk /path/to/cargo-xwin/xwin \
  --compiler /path/to/clang-cl \
  --linker /path/to/lld-link \
  --output /path/to/temporary-validation-output
```

The script compiles the channel and runner and links two Windows x64 tests.
On a Windows host, pass `--run` or execute the test binaries directly.

| Test binary | Coverage |
| --- | --- |
| `credential_vault_envelope_test.exe` | DPAPI round trips, wallet/policy/revision binding, tampering, atomic persistence, and channel teardown/lock-message routing. |
| `win32_window_close_test.exe` | Real Win32 messages and windows for normal close, direct `DestroyWindow`, and failed startup. Flutter's DPI query is fixed in the test. |

The Dart regressions in `test_units/sdk/window_close_handler_test.dart` cover
cancel, repeated close requests, approval after engine disposal and forwarding a
native close when another window is open. The app unit suite includes them.

SDK package checks (set `GLEEC_CMAKE` if CMake is not on PATH):

```sh
flutter test --no-pub test/operations/native_library_paths_test.dart \
  test/operations/windows_library_packaging_test.dart
```

Run from `sdk/packages/komodo_defi_framework`. A missing CMake executable is
reported as a skipped packaging check, never counted as runtime validation.
The production packaging guard can also run independently:

```sh
cmake -DKDF_FRAMEWORK_DIR=/path/to/komodo_defi_framework \
  -P /path/to/komodo_defi_framework/windows/validate_native_library.cmake
```

## Remaining Windows host/device checks

Provide a Windows 11 **x64** PC with Windows Hello PIN configured and, for the
biometric checks, a working fingerprint reader or Hello camera. Use a disposable
unfunded wallet and keep its recovery phrase private. A second disposable Windows
account is needed for the DPAPI isolation check. Use the December NVIDIA
configuration for the crash follow-up where available.

1. Build the complete app with the Flutter version in `.fvmrc`, Visual Studio
   2022's Desktop C++ workload and Windows SDK 10.0.26100. Run `flutter build windows --release`
   after the repository's normal dependency/assets setup. Verify the packaged
   directory includes `kdflib.dll`, then launch the complete Wallet UI from a
   different working directory. Create and reopen an unfunded wallet, check
   live balance loading, and close the window normally. Record OS/build,
   GPU/driver, app commit and the process exit result.
2. Exercise enrollment and return with biometrics and PIN, cancellation,
   repeated incorrect attempts/lockout, and unavailable/unconfigured Hello.
   Return must use the last successful immutable wallet with at most one
   automatic challenge. Cancellation must leave manual unlock and switching
   usable. Declining new enrollment must accurately retain the initial
   unprotected application state.
3. Unlock, press **Win+L**, then return: the app must require fresh unlock
   immediately. Also test ordinary 29/31-second app background returns and
   immediate-lock settings. Lock or switch wallets while a Hello prompt is
   pending; the late completion must not reopen or authorize the wrong wallet.
4. Confirm generated-password phrase backup/export/password change/deletion
   require fresh configured authorization without asking for an unknown
   password. Cancel each action. Prepare deletion, then cancel/lock/wait over
   60 seconds/change the record; the old grant must fail. Successful deletion
   must not prompt again after engine destruction; failed cleanup must remain
   visible and retryable. Verify explicit sign-out remains signed out after
   restarting the app.
5. Run the native harness under the first Windows account. For cross-account
   validation, create a **synthetic** probe with
   `credential_vault_envelope_test.exe --write-account-probe <shared-path>`.
   Under the second account, run
   `credential_vault_envelope_test.exe --verify-foreign-account <shared-path>`;
   it must report that decryption failed. Remove the probe afterward. This
   checks account isolation, not resistance to malware in the original account.
6. Change/remove Hello enrollment and exercise canceled/failed OS verification,
   restart and reinstall. Existing wallet data must survive failed unlock;
   a verified existing password or independently backed-up phrase remains the
   recovery path. Inspect synthetic canaries in process arguments, diagnostics,
   support exports and app-data files; credentials must not appear as plaintext.

Report each case as pass/fail with the OS/build and reproducible steps, without
attaching passwords, phrases, plaintext credential records or PRF output.
