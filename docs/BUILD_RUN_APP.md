# Build and run the App

Before proceeding, make sure that you have set up a working environment for your host platform according to the [guide](PROJECT_SETUP.md#host-platform-setup).

Use Flutter **3.50.0 / Dart 3.14.0**, pinned in `.fvmrc`. Run `fvm install`
and use `fvm flutter` for the commands below, or prepend `.fvm/flutter_sdk/bin`
to your session's `PATH`. The SDK submodule uses the same pin. See
[Flutter version management](FLUTTER_VERSION.md).

There are two main commands, `flutter run` to run the app or `flutter build` to build for the specified platform.

When using `flutter run` you can specify the mode in which the app will run. By default, it uses the debug mode.

```bash
# debug mode:
flutter run
# release mode:
flutter run --release
# profile mode:
flutter run --profile
```

To build the app, use `flutter build` followed by the build target.

As an example, for the mobile platforms:

```bash
# Android APK:
flutter build apk
# Android app bundle:
flutter build appbundle
# iOS device build:
flutter pub get
dart run tool/prefetch_native_kdf.dart ios
flutter build ios
```

## Build-time settings

Some settings are fixed when the app is built, with `--dart-define` on `flutter run` or `flutter build`. Most are documented with their feature: GasFree in [TRON_GASFREE_RECEIVE_BUILD_POLICY.md](TRON_GASFREE_RECEIVE_BUILD_POLICY.md), analytics in [ANALYTICS.md](ANALYTICS.md), and test switches in [TESTING.md](TESTING.md).

### `LIFI_PROXY_URL`

Where routed swaps send their LI.FI requests. Unset, builds use the KDF team's LI.FI proxy, `https://quicknode.gleec.com/lifi` (the default in `lib/shared/constants.dart`). It holds the partner key; the app holds none. Point a build at another Komodo proxy with:

```bash
flutter build web --dart-define=LIFI_PROXY_URL=https://<proxy host>/<path>
```

An empty value (`--dart-define=LIFI_PROXY_URL=`) makes KDF call LI.FI's public API without a key, which allows 75 quotes every two hours per network address, shared by everyone behind it.

- KDF receives it as `lifi_proxy_url` and requests `<URL>/v1/quote`, `/v1/status`, `/v1/chains`, `/v1/tokens` and `/v1/tools`. The URL may end in `/v1`, `/` or neither.
- KDF signs every proxy request with its P2P key (the `X-Auth-Payload` header), the same scheme as GasFree's proxy. The proxy answers an unsigned request with 401, so only a Komodo proxy works here, and KDF must run with P2P on; the SDK refuses a proxy URL when P2P is off. The proxy also refused an engine started without seed nodes (2026-10-07), so a test engine needs the usual ones. For web builds the proxy must allow that header in CORS.
- The proxy refuses a peer over its limit with an empty HTTP 406. KDF reports that as `RateLimited` without a `provider_request_id`, and the swap form pauses cross-network prices as it does for LI.FI's own 429.
- The URL must be HTTPS. KDF can't use a URL with credentials, a query or a fragment. Any other value is ignored with a log line, and the public API is used. Debug builds also accept plain HTTP to this machine (`localhost`, `127.0.0.1`, `::1`).
- The key stays on the proxy. There is no setting for it: LI.FI says a key must never ship in a client.
- A partner key's limit covers every user at once, so size it for peak use. Quotes from every open swap form count, and so does KDF's status polling: every 5 seconds (12 requests a minute) for each cross-network swap until it finishes, errors included.

### `FIAT_RAMPS_URL`

Where Buy sends its requests to the on-ramp providers. Builds use `https://fiat-ramps.gleec.com`, the proxy that holds the providers' keys; the app holds none. Debug and profile builds can point at another proxy, such as one running on this machine while developing:

```bash
flutter run -d chrome --dart-define=FIAT_RAMPS_URL=http://localhost:8787
```

Release builds ignore it. Debug builds also use the providers' test environments (Transak's staging), so they never move real money. The proxy's routes are specified in the SDK, in `sdk/packages/komodo_fiat_onramp/contract/`.

### LI.FI commission

The wallet supplies deployment policy to KDF's global `lifi_integrator` startup
configuration through `KomodoDefiSdkConfig.lifiIntegrator`. The reusable SDK defaults
to no integrator. Wallet defaults, confirmed for this integration, are:

| Build define | Default |
|---|---|
| `LIFI_INTEGRATOR_ENABLED` | `true` |
| `LIFI_INTEGRATOR_NAME` | `gleec-dex-production` |
| `LIFI_INTEGRATOR_FEE_BPS` | `178` |
| `LIFI_FEE_BPS` | `22` |

Override these with `--dart-define` on `flutter build` or `flutter run`. Set
`--dart-define=LIFI_INTEGRATOR_ENABLED=false` to omit the integrator explicitly.
Invalid enabled settings, blank/reserved names, noninteger or negative fees, and
combined fees of 10,000 bps or more fail configuration. Disabled builds do not use
the other commission settings.

The policy survives signed-out startup, registration, sign-in, sign-out and engine
restarts. KDF requests the fee and validates the provider's allocation. Neither
Flutter nor the proxy calculates or injects a commission; the proxy holds the API
key. The combined included fee is displayed once, already reflected in the quote.
These 178 + 22 bps are deployment policy, not two independently measured payouts.

For the public production profile, CI validation and artifact verification,
see [LI.FI build configuration](LIFI_PRODUCTION_SETUP.md).

The coin feed remains pinned. SDK normalization supplies missing native-platform
fee models for Base (`op_stack`), Mantle (`mantle`), Monad (`monad`) and Avalanche
(`avalanche`) on bundled, cached and refreshed configurations. Explicit settings
win, and ERC-20 tokens inherit their platform's fee model in KDF.

----

## Ruby setup

On macOS, Ruby is required for CocoaPods and Xcode tooling. Install Ruby 3.0+ (recommended: 3.4.x) using one of these version managers:

- rbenv (recommended): lightweight, uses shims. Install via Homebrew and ruby-build.

  ```bash
  brew install rbenv
  rbenv init # detects current shell and adds init command to shell config
  source ~/.zshrc || source ~/.bash_profile
  rbenv install 3.4.5
  rbenv global 3.4.5
  ruby -v
  ```

- RVM: full-featured manager with gemsets.

  ```bash
  \curl -sSL https://get.rvm.io | bash -s stable --ruby
  rvm install 3.4.5
  rvm use 3.4.5 --default
  ruby -v
  ```

- chruby (with ruby-install): minimal, simple switching.

  ```bash
  brew install chruby ruby-install
  echo 'source /opt/homebrew/opt/chruby/share/chruby/chruby.sh' >> ~/.zshrc
  echo 'source /opt/homebrew/opt/chruby/share/chruby/auto.sh' >> ~/.zshrc
  source ~/.zshrc
  ruby-install ruby 3.4.5
  chruby 3.4.5
  ruby -v
  ```

You may also use alternatives like asdf or mise; ensure Ruby 3.0+.

## CocoaPods installation

CocoaPods 1.15+ is required for iOS/macOS builds with the latest Xcode.

NOTE: preferably do not install CocoaPods using `sudo`, as it may lead to permission issues.

```bash
gem install cocoapods
pod --version
```

If you installed Ruby via a version manager, ensure the selected Ruby is active in your shell before installing CocoaPods.

## Target platforms

### Web

Google Chrome is required, and the `chrome` binary must be accessible by the flutter command (e.g. via the system path)

```bash
flutter clean
flutter pub get
```

Run in debug mode:

```bash
flutter run -d chrome
```

Run in release mode:

```bash
flutter run -d chrome --release
```

Run with WebAssembly:

```bash
flutter run -d chrome --wasm
```

Run with WebAssembly in release mode:

```bash
flutter run -d chrome --wasm --release
```

Running on web-server (useful for testing/debugging in different browsers):

```bash
flutter run -d web-server --web-port=8080
```

Running on web-server with WebAssembly:

```bash
flutter run -d web-server --web-port=8080 --wasm
```

`--wasm` builds require COEP/COOP headers in deployment. See `docs/BUILD_RELEASE.md`.

## Desktop

### macOS desktop

In order to build for macOS, you need to use a macOS host.

Prerequisites (macOS): Ensure Ruby 3.0+ and CocoaPods 1.15+ are installed. See [Ruby setup](#ruby-setup) and [CocoaPods installation](#cocoapods-installation).

Prepare the pinned KDF Swift package before the first build and after updating
its pin. CocoaPods handles plugins that still require it.

```bash
flutter clean
flutter pub get
dart run tool/prefetch_native_kdf.dart macos
```

In Xcode, open `macos/Runner.xcworkspace` and set Product > Destination >
Destination Architectures to Show Both for a universal build.

Debug mode

```bash
flutter run -d macos
```

If you encounter build errors, try to follow any instructions in the error message.
In many cases, simply running the app from XCode before trying `flutter run -d macos` again will resolve the error.

- Open `macos/Runner.xcworkspace` in XCode
- Product -> Run

Release mode

```bash
flutter run -d macos --release
```

Build

```bash
flutter build macos
```

### Windows desktop

In order to build for Windows, you need to use a Windows host.

Run `flutter config --enable-windows-desktop` to enable Windows desktop support.

If you are using Windows 10, please ensure that [Microsoft WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2?form=MA13LH) is installed for Webview support. Windows 11 ships with it, but Windows 10 users might need to install it.

Please ensure the following prerequisites are installed:

- [Visual Studio](https://visualstudio.microsoft.com/vs/community/) | Community 17.13.0 (Windows only), with the `Desktop development with C++` workload installed.
- [Nuget CLI](https://www.nuget.org/downloads) is required for Windows desktop builds. Install with winget

    ```PowerShell
    winget install -e --id Microsoft.NuGet
    # Add a primary package source
    . $profile
    nuget sources add -name "NuGet.org" -source https://api.nuget.org/v3/index.json
    ```

- Enable long paths in Windows registry. Open CMD or PowerShell as Administrator, run the following, and restart:

    ```PowerShell
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "LongPathsEnabled" -Value 1
    ```

Before building for Windows, run `flutter doctor` to check if all the dependencies are installed. If not, follow the instructions in the error message.

```bash
flutter doctor
```

```bash
flutter clean
flutter pub get
```

Debug mode

```bash
flutter run -d windows
```

Release mode

```bash
flutter run -d windows --release
```

Build

```bash
flutter build windows
```

### Linux desktop

In order to build for Linux, you need to use a Linux host with support for [libwebkit2gtk-4.1](https://packages.ubuntu.com/search?keywords=webkit2gtk), i.e. Ubuntu 22.04 (jammy) or later.

Run `flutter config --enable-linux-desktop` to enable Linux desktop support.

Before building for Linux, run `flutter doctor` to check if all the dependencies are installed. If not, follow the instructions in the error message.

```bash
flutter doctor
```

The Linux dependencies, [according to flutter.dev](https://docs.flutter.dev/get-started/install/linux#additional-linux-requirements) are as follow:

> For Linux desktop development, you need the following in addition to the Flutter SDK:
>
> - Clang
> - CMake
> - GTK development headers
> - Ninja build
> - pkg-config
> - liblzma-dev (This might be necessary)
> - libstdc++-12-dev
> - webkit2gtk-4.1 (Webview support)

To install on Ubuntu 20.04 or later, run:

```bash
sudo apt-get install -y clang cmake git ninja-build pkg-config \
    libgtk-3-dev liblzma-dev libstdc++-12-dev webkit2gtk-4.1 \
    curl git unzip xz-utils zip libglu1-mesa libfido2-dev
```

`libfido2-dev` supplies only headers: the app loads `libfido2.so.1` when a
security key is first used, so users need `libfido2-1` (which `openssh-client`
already installs on Ubuntu, Debian and Fedora). Without the headers the build
still succeeds, with a CMake warning, but cannot unlock wallets with a
security key, and `tool/verify_linux_runtime.py` refuses such a bundle.

Users of Ubuntu 24.04 (Noble) or later, might need to install additional dependencies, and add `PKG_CONFIG_PATH` to their bash configuration. If that doesn't work, then try adding it to `/etc/environment` as well.

```bash
# Install xproto & xorg development libraries (xorg is precautionary, so can be excluded)
sudo apt-get install -y x11proto-dev xorg-dev libgl1-mesa-dev

# Check if PKG_CONFIG_PATH exists first before modifying or overwriting it
echo $PKG_CONFIG_PATH

# Add PKG_CONFIG_PATH to .bashrc only if it doesn't exist or is empty
if [ -z "$PKG_CONFIG_PATH" ]; then
    echo "PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/local/lib/pkgconfig:/usr/lib/x86_64-linux-gnu/pkgconfig:/usr/share/pkgconfig" | sudo tee -a ~/.bashrc
    source ~/.bashrc
    pkg-config --cflags --libs gtk+-3.0
else
    echo "PKG_CONFIG_PATH is already set."
fi

# Confirm that gtk+-3.0 is found in the output
flutter doctor
```

```bash
flutter clean
flutter pub get
```

Debug mode

```bash
flutter run -d linux
```

Release mode

```bash
flutter run -d linux --release
```

Build

```bash
flutter build linux
```

### Mobile

Building an app for Android and iOS requires you to download their respective IDEs and enable developer mode to build directly to the device.

However, iOS tooling only works on macOS host.

### Android

For Android, after installing the IDE and initial tools using the setup wizard, run the app with `flutter run`.
Flutter will attempt to build the app, and any missing Android SDK dependency will be downloaded.

Running the app on an Android emulator has been tested on Apple Silicon Macs only; for other host platforms, a physical device might be required.

1. `flutter clean`
2. `flutter pub get`
3. Activate developer mode and USB debugging on your device
4. Connect your device to your computer with a USB cable
5. Ensure Flutter is aware of your device by running `flutter devices`
6. Copy your device ID
7. Run in debug mode with `flutter run -d <device-id>`
8. Follow instructions on your device

Release mode:

```bash
flutter run -d <device-id> --release
```

Build APK:

```bash
flutter build apk
```

Build App Bundle:

```bash
flutter build appbundle
```

### iOS

In order to build for iOS/iPadOS, you need to use a macOS host (Apple silicon recommended)
Physical iPhone or iPad required, simulators are not yet supported.

Prerequisites (macOS): Ensure Ruby 3.0+ and CocoaPods 1.15+ are installed. See [Ruby setup](#ruby-setup) and [CocoaPods installation](#cocoapods-installation).

Prepare the pinned KDF Swift package before the first build and after updating
its pin. CocoaPods handles plugins that still require it.

```bash
flutter clean
flutter pub get
dart run tool/prefetch_native_kdf.dart ios
```

1. Connect your device to your Mac with a USB cable
2. Ensure Flutter is aware of your device by running `flutter devices`
3. Copy your device ID
4. Run in debug mode with `flutter run -d <device-id>`
5. Follow the instructions in the error message (if any)
   In many cases it's worth trying to run the app from XCode first, then run `flutter run -d <device-id>` again
    - Open `ios/Runner.xcworkspace` in XCode
    - Product -> Run
6. Follow the instructions on your device to trust the developer

Run in release mode:

```bash
flutter run -d <device-id> --release
```

Build:

```bash
flutter build ios
```
