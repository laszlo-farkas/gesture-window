#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

local_build=false
if [[ "${1:-}" == --local ]]; then
    local_build=true
    shift
fi

configuration="${CONFIGURATION:-release}"
profile="${NOTARY_PROFILE:-GestureWindow}"
notary_options=(--keychain-profile "$profile")
if [[ -n "${NOTARY_KEYCHAIN:-}" ]]; then
    notary_options+=(--keychain "$NOTARY_KEYCHAIN")
fi
identity="${SIGNING_IDENTITY:-}"
output="$root/dist"
signing_options=(--options runtime)

if "$local_build"; then
    output="$output/local"
    identity="${identity:--}"
else
    if [[ "$configuration" != release ]]; then
        printf 'Use --local to package a debug build.\n' >&2
        exit 1
    fi
    if [[ -z "$identity" ]]; then
        identities="$(security find-identity -v -p codesigning |
            awk '/"Developer ID Application:/ { print $2 }')"
        if [[ -z "$identities" || "$identities" == *$'\n'* ]]; then
            printf 'Set SIGNING_IDENTITY to a Developer ID Application identity in Keychain.\n' >&2
            exit 1
        fi
        identity="$identities"
    fi
    if [[ "$identity" == - ]]; then
        printf 'A release requires Developer ID Application signing. Use --local for ad hoc builds.\n' >&2
        exit 1
    fi
    signing_options+=(--timestamp)
    if ! xcrun notarytool history "${notary_options[@]}" --output-format json >/dev/null; then
        printf 'The notarization profile %s could not authenticate with Apple.\n' "$profile" >&2
        exit 1
    fi
fi

swift build -c "$configuration" "$@"
swift build -c "$configuration" --product GestureWindowUpdater "$@"
binary_path="$(swift build -c "$configuration" "$@" --show-bin-path)/GestureWindow"
updater_path="$(swift build -c "$configuration" --product GestureWindowUpdater "$@" --show-bin-path)/GestureWindowUpdater"
mkdir -p "$output"
staging="$(mktemp -d "$output/.build-XXXXXX")"
trap 'rm -rf "$staging"' EXIT
bundle_name="Gesture Window.app"
app="$staging/$bundle_name"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
mkdir -p "$app/Contents/Helpers"
cp "$binary_path" "$app/Contents/MacOS/GestureWindow"
cp "$updater_path" "$app/Contents/Helpers/GestureWindowUpdater"
if [[ "$configuration" == release ]]; then
    # The linker debug map contains absolute paths from the build machine.
    xcrun strip -S "$app/Contents/MacOS/GestureWindow"
fi
cp Scripts/Info.plist "$app/Contents/Info.plist"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
swift Scripts/make-icon.swift "$app/Contents/Resources/GestureWindow.icns"
if [[ -n "${GW_LICENSE_URL:-}" ]]; then
    plutil -insert GestureWindowLicenseURL -string "$GW_LICENSE_URL" "$app/Contents/Info.plist"
fi
if [[ -n "${GW_UPDATE_FEED:-}" ]]; then
    plutil -insert GestureWindowUpdateFeed -string "$GW_UPDATE_FEED" "$app/Contents/Info.plist"
fi

codesign --force --sign "$identity" "${signing_options[@]}" "$app/Contents/Helpers/GestureWindowUpdater"
codesign --force --sign "$identity" "${signing_options[@]}" "$app"
codesign --verify --strict "$app"
if ! "$local_build"; then
    signature="$(codesign --display --verbose=4 "$app" 2>&1)"
    if [[ "$signature" != *"Authority=Developer ID Application:"* || "$signature" != *"Timestamp="* ]]; then
        printf 'A release must be signed with a timestamped Developer ID Application certificate.\n' >&2
        exit 1
    fi

    archive="$staging/GestureWindow.zip"
    ditto -c -k --keepParent "$app" "$archive"
    xcrun notarytool submit "$archive" "${notary_options[@]}" --output-format json > "$staging/submission.json"
    submission="$(plutil -extract id raw -o - "$staging/submission.json")"
    printf 'Apple notarization submission: %s\n' "$submission" >&2
    xcrun notarytool wait "$submission" "${notary_options[@]}" --timeout 30m --output-format json > "$staging/result.json"
    status="$(plutil -extract status raw -o - "$staging/result.json")"
    if [[ "$status" != Accepted ]]; then
        printf 'Apple notarization returned %s.\n' "$status" >&2
        xcrun notarytool log "$submission" "${notary_options[@]}" >&2 || true
        exit 1
    fi

    xcrun stapler staple "$app"
    rm "$archive"
    ditto -c -k --keepParent "$app" "$archive"
    ditto -x -k "$archive" "$staging/verify"
    packaged_app="$staging/verify/$bundle_name"
    xcrun stapler validate "$packaged_app"
    codesign --verify --strict "$packaged_app"
    syspolicy_check distribution "$packaged_app"
fi

# Replace the entire bundle so stale resources or an earlier ticket cannot survive.
target="$output/$bundle_name"
if [[ -e "$target" ]]; then
    mv "$target" "$staging/previous.app"
fi
if ! mv "$app" "$target"; then
    if [[ -e "$staging/previous.app" ]]; then
        mv "$staging/previous.app" "$target"
    fi
    exit 1
fi
if ! "$local_build"; then
    if ! mv -f "$archive" "$output/GestureWindow.zip"; then
        mv "$target" "$staging/$bundle_name"
        if [[ -e "$staging/previous.app" ]]; then
            mv "$staging/previous.app" "$target"
        fi
        exit 1
    fi
    printf '%s\n' "$output/GestureWindow.zip"
fi
printf '%s\n' "$target"
