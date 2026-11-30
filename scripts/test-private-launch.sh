#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun --sdk macosx clang -fobjc-arc -DQS_BRIDGE_TESTING=1 \
    -framework Foundation -I "$root/CameraControlRouter" \
    "$root/CameraControlRouter/PrivateAppLauncher.m" \
    "$root/tests/PrivateAppLauncherTests.m" -o "$tmp/bridge-tests"
"$tmp/bridge-tests"
