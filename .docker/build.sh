#!/bin/bash
set -e

DEFAULT_BUILD_TARGET="web"
DEFAULT_BUILD_MODE="release"

if [ "$#" -eq 0 ]; then
    BUILD_TARGET=$DEFAULT_BUILD_TARGET
    BUILD_MODE=$DEFAULT_BUILD_MODE
elif [ "$#" -eq 2 ]; then
    BUILD_TARGET=$1
    BUILD_MODE=$2
else
    printf 'Usage: %s [<build_target> <build_mode>]\nE.g. %s web release\n' "$0" "$0"
    exit 1
fi

# These positional arguments are embedded in the container's build command.
case "$BUILD_TARGET" in web|apk|appbundle|linux|macos|windows|ios) ;; *) echo "Unsupported build target" >&2; exit 1 ;; esac
case "$BUILD_MODE" in release|profile|debug) ;; *) echo "Unsupported build mode" >&2; exit 1 ;; esac

echo "Building with target: $BUILD_TARGET, mode: $BUILD_MODE"

# Select public LI.FI settings before any expensive build steps. The credential
# bundle must never be used as a Dart defines file or passed into this container.
LIFI_BUILD_DEFINES=$(python3 tool/lifi_build_config.py "${LIFI_BUILD_ENVIRONMENT:-production}") || exit 1

# Initialize missing SDK checkouts without resetting local SDK work. Refuse a
# different checked-out commit (including nested submodules) before updating.
SDK_STATUS=$(git submodule status --recursive -- sdk)
if printf '%s\n' "$SDK_STATUS" | grep -Eq '^[+U]'; then
    echo "SDK submodule differs from the recorded commit or has conflicts. Resolve its pin explicitly before building; local work was left intact." >&2
    exit 1
fi
git submodule sync --recursive -- sdk
git submodule update --init --recursive --checkout -- sdk

if [ "$(uname)" = "Darwin" ]; then
    PLATFORM_ARGS=(--platform linux/amd64)
else
    PLATFORM_ARGS=()
fi

HOST_UID=$(id -u)
HOST_GID=$(id -g)

# Use fallback UID/GID if running as root to avoid conflicts
# in GitHub Actions where the UID/GID may be 0.
# android-sdk.dockerfile attempts to create a user with the 
# provided UID/GID, so 0 is not a valid choice (already exists).
if [ "$HOST_UID" = "0" ]; then
    HOST_UID=1000
    HOST_GID=1000
fi

docker build "${PLATFORM_ARGS[@]}" --build-arg "BUILD_USER_ID=$HOST_UID" -f .docker/android-sdk.dockerfile . -t komodo/android-sdk:36
docker build "${PLATFORM_ARGS[@]}" -f .docker/komodo-wallet-android.dockerfile . -t komodo/komodo-wallet

# Create the build directory ourselves to prevent it from being created by the Docker daemon (as root)
mkdir -p ./build

COMMIT_HASH=$(git rev-parse --short HEAD | cut -c1-7)
BUILD_DATE=$(date -u '+%Y-%m-%dT%H:%MZ')

# Only pass GITHUB_API_PUBLIC_READONLY_TOKEN as environment variable
ENV_ARGS=()
if [ -n "$GITHUB_API_PUBLIC_READONLY_TOKEN" ]; then
    ENV_ARGS=(-e GITHUB_API_PUBLIC_READONLY_TOKEN)
fi

# Build command logic
BUILD_COMMAND="flutter build $BUILD_TARGET --no-pub --$BUILD_MODE"
BUILD_COMMAND="$BUILD_COMMAND --dart-define-from-file=$LIFI_BUILD_DEFINES"
# Prepare build command with feedback service credentials
BUILD_CMD="$BUILD_COMMAND"
# Add commit hash and build date to build command
BUILD_CMD="$BUILD_CMD --dart-define=COMMIT_HASH=$COMMIT_HASH"
BUILD_CMD="$BUILD_CMD --dart-define=BUILD_DATE=$BUILD_DATE"

# Check and add the shared Trello board and list IDs if they are available
HAVE_TRELLO_IDS=false
if [ -n "$TRELLO_BOARD_ID" ] && [ -n "$TRELLO_LIST_ID" ]; then
  HAVE_TRELLO_IDS=true
  # Add these shared IDs to the build command
  BUILD_CMD="$BUILD_CMD --dart-define=TRELLO_BOARD_ID=$TRELLO_BOARD_ID"
  BUILD_CMD="$BUILD_CMD --dart-define=TRELLO_LIST_ID=$TRELLO_LIST_ID"
fi

# Add Trello feedback service variables if ALL required values are provided
if [ "$HAVE_TRELLO_IDS" = true ] && [ -n "$TRELLO_API_KEY" ] && [ -n "$TRELLO_TOKEN" ]; then
  echo "Adding Trello feedback service configuration"
  BUILD_CMD="$BUILD_CMD --dart-define=TRELLO_API_KEY=$TRELLO_API_KEY"
  BUILD_CMD="$BUILD_CMD --dart-define=TRELLO_TOKEN=$TRELLO_TOKEN"
else
  # If any Trello credential is missing, log a message but continue the build
  if [ -n "$TRELLO_API_KEY" ] || [ -n "$TRELLO_TOKEN" ] || [ -n "$TRELLO_BOARD_ID" ] || [ -n "$TRELLO_LIST_ID" ]; then
    echo "Warning: Incomplete Trello credentials provided. All Trello credentials must be present to include them in the build."
  fi
fi

# Add Cloudflare feedback service variables if ALL required values are provided
# Note: Cloudflare also needs the Trello board and list IDs to be available
if [ "$HAVE_TRELLO_IDS" = true ] && [ -n "$FEEDBACK_API_KEY" ] && [ -n "$FEEDBACK_PRODUCTION_URL" ]; then
  echo "Adding Cloudflare feedback service configuration"
  BUILD_CMD="$BUILD_CMD --dart-define=FEEDBACK_API_KEY=$FEEDBACK_API_KEY"
  BUILD_CMD="$BUILD_CMD --dart-define=FEEDBACK_PRODUCTION_URL=$FEEDBACK_PRODUCTION_URL"
else
  # If any Cloudflare credential is missing, log a message but continue the build
  if [ -n "$FEEDBACK_API_KEY" ] || [ -n "$FEEDBACK_PRODUCTION_URL" ] ||
     { [ -n "$TRELLO_BOARD_ID" ] || [ -n "$TRELLO_LIST_ID" ]; }; then
    echo "Warning: Incomplete Cloudflare feedback credentials provided. All Cloudflare credentials and Trello board/list IDs must be present to include them in the build."
  fi
fi
# Add Matomo tracking variables if ALL required values are provided
# Matomo configuration only used when both are non-empty
if [ -n "$MATOMO_URL" ] && [ -n "$MATOMO_SITE_ID" ]; then
  echo "Adding Matomo tracking configuration"
  BUILD_CMD="$BUILD_CMD --dart-define=MATOMO_URL=$MATOMO_URL"
  BUILD_CMD="$BUILD_CMD --dart-define=MATOMO_SITE_ID=$MATOMO_SITE_ID"
else
  echo "Warning: Missing Matomo parameters. Both MATOMO_URL and MATOMO_SITE_ID must be provided."
fi
# GasFree TRON is compiled out unless these are passed. Default to the
# production values CI builds with (.github/workflows/desktop-builds.yml);
# TRON_GASLESS_ENABLED=false turns the rail off.
export TRON_GASLESS_ENABLED=${TRON_GASLESS_ENABLED:-true}
export TRON_GASLESS_RECEIVE_ENABLED=${TRON_GASLESS_RECEIVE_ENABLED:-true}
export TRON_GASLESS_BASE_URL=${TRON_GASLESS_BASE_URL-https://quicknode.gleec.com/gasfree/tron}
export TRON_GASLESS_SERVICE_PROVIDER=${TRON_GASLESS_SERVICE_PROVIDER-TLntW9Z59LYY5KEi9cmwk3PKjQga828ird}
export TRON_GASLESS_REQUIRED_NETWORK=${TRON_GASLESS_REQUIRED_NETWORK-tron}
bash .github/scripts/validate_tron_gasless_config.sh || exit 1
BUILD_CMD="$BUILD_CMD --dart-define=TRON_GASLESS_ENABLED=$TRON_GASLESS_ENABLED"
BUILD_CMD="$BUILD_CMD --dart-define=TRON_GASLESS_RECEIVE_ENABLED=$TRON_GASLESS_RECEIVE_ENABLED"
if [ -n "$TRON_GASLESS_BASE_URL" ]; then
  BUILD_CMD="$BUILD_CMD --dart-define=TRON_GASLESS_BASE_URL=$TRON_GASLESS_BASE_URL"
fi
if [ -n "$TRON_GASLESS_SERVICE_PROVIDER" ]; then
  BUILD_CMD="$BUILD_CMD --dart-define=TRON_GASLESS_SERVICE_PROVIDER=$TRON_GASLESS_SERVICE_PROVIDER"
fi
# Add web-specific build arguments if the target is web. These are the options
# CI builds the hosted bundle with (.github/actions/generate-assets).
if [ "$BUILD_TARGET" = "web" ]; then
    echo "Adding web-specific build arguments: --csp --no-web-resources-cdn"
    BUILD_CMD="$BUILD_CMD --csp --no-web-resources-cdn"
fi
# Use the provided arguments for flutter build
# Build a second time if needed, as asset downloads will require a rebuild on the first attempt
# Native configuration happens before Flutter runs asset transformers. Prepare
# the pinned, verified library first, as the shared CI build action does.
NATIVE_PREPARATION=""
case "$BUILD_TARGET" in
  apk|appbundle) NATIVE_PREPARATION="dart tool/prefetch_native_kdf.dart android; " ;;
  linux|macos|windows|ios) NATIVE_PREPARATION="dart tool/prefetch_native_kdf.dart $BUILD_TARGET; " ;;
esac
docker run "${PLATFORM_ARGS[@]}" --rm -v "$(pwd)/build:/app/build" \
  -v "$(pwd):/app" \
  -u "$HOST_UID:$HOST_GID" \
  "${ENV_ARGS[@]}" \
  komodo/komodo-wallet:latest bash -e -c \
  "sudo chown -R komodo:komodo /app/build; flutter pub get --enforce-lockfile; $NATIVE_PREPARATION$BUILD_COMMAND || true; $BUILD_CMD"

# Finish the web bundle the way the shared CI build action does: self-host the
# audited offline-game scripts for the strict CSP, then reject local fixtures.
if [ "$BUILD_TARGET" = "web" ]; then
    if [ -f build/web/assets/packages/flutter_inappwebview/assets/t_rex_runner/t-rex.html ]; then
        python3 tool/prepare_wallet_web_assets.py build/web
    fi
    python3 tool/verify_wallet_artifacts.py build
fi

# Check a Linux bundle as desktop CI does (.github/workflows/desktop-builds.yml),
# in the image that built it: its Ubuntu 22.04 libraries are the supported
# baseline, and the host may be macOS or a newer Ubuntu. This fails a build that
# lacks the security-key bridge, as one without libfido2-dev does.
if [ "$BUILD_TARGET" = "linux" ]; then
    docker run "${PLATFORM_ARGS[@]}" --rm -v "$(pwd):/app:ro" \
      -u "$HOST_UID:$HOST_GID" \
      komodo/komodo-wallet:latest \
      python3 tool/verify_linux_runtime.py "build/linux/x64/$BUILD_MODE/bundle"
fi
