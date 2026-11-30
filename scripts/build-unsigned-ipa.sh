#!/bin/bash
set -euo pipefail

if (( $# > 2 )); then
    echo "Usage: $0 [git-revision] [output.ipa]" >&2
    exit 2
fi

repo=$(cd "$(dirname "$0")/.." && pwd)
revision=$(git -C "$repo" rev-parse --verify "${1:-HEAD}^{commit}")
output=${2:-QuickSwitch.ipa}
mkdir -p "$(dirname "$output")"
output="$(cd "$(dirname "$output")" && pwd)/$(basename "$output")"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/source" "$scratch/package/Payload"

git -C "$repo" archive "$revision" | tar -xf - -C "$scratch/source"
xcodebuild -project "$scratch/source/CameraControlRouter.xcodeproj" \
    -scheme CameraControlRouter -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath "$scratch/DerivedData" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build

app="$scratch/DerivedData/Build/Products/Release-iphoneos/CameraControlRouter.app"
test -f "$app/Info.plist"
test -d "$app/PlugIns/CameraControlRouterWidgetExtension.appex"
test -d "$app/Extensions/CameraControlRouterCaptureExtension.appex"
if find "$app" \( -name embedded.mobileprovision -o -name _CodeSignature \) -print | grep -q .; then
    echo "Unexpected signing artifacts in unsigned build." >&2
    exit 1
fi

ditto "$app" "$scratch/package/Payload/CameraControlRouter.app"
ditto -c -k --keepParent "$scratch/package/Payload" "$scratch/QuickSwitch.ipa"
unzip -tq "$scratch/QuickSwitch.ipa"
mv -f "$scratch/QuickSwitch.ipa" "$output"
printf 'Unsigned IPA from %s\n%s\n' "$revision" "$output"
