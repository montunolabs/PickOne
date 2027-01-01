#!/bin/bash

# Archives the app, signs it for the App Store, and checks the signed result.
# Nothing is uploaded. The distribution certificate must be in the keychain.
#
# usage: build-app-store-ipa.sh BUILD_NUMBER PROFILE.mobileprovision OUTPUT_DIR

set -euo pipefail

if [[ $# -ne 3 ]]; then
    sed -n '3,6s/^# \{0,1\}//p' "$0" >&2
    exit 2
fi

readonly build_number="$1"
readonly profile_path="$2"
readonly output_dir="$3"
readonly team_id="4A669F9FP4"
readonly bundle_id="com.cesarg88.PickOne"

fail() {
    echo "error: $1" >&2
    exit 1
}

[[ "$build_number" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || fail "invalid build number '$build_number'."
[[ ! -e "$output_dir" ]] || fail "$output_dir already exists."
mkdir -p "$output_dir"

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

profile_plist="$work_dir/profile.plist"
security cms -D -i "$profile_path" > "$profile_plist" 2>/dev/null \
    || fail "the provisioning profile cannot be read."
profile_value() { /usr/libexec/PlistBuddy -c "Print :$1" "$profile_plist" 2>/dev/null; }

profile_uuid="$(profile_value UUID)"
[[ "$(profile_value Entitlements:application-identifier)" == "$team_id.$bundle_id" ]] \
    || fail "the provisioning profile is for another app or team."
if profile_value ProvisionedDevices >/dev/null || profile_value ProvisionsAllDevices >/dev/null; then
    fail "the provisioning profile is not an App Store profile."
fi

# Sign with an installed certificate that the profile contains. Never let Xcode pick
# or create one: its cloud-managed certificate produces an invalid signature
# for this team, because the holder's name has accents.
identity=""
installed_identities="$(security find-identity -v -p codesigning)"
index=0
while encoded="$(plutil -extract "DeveloperCertificates.$index" raw -o - "$profile_plist" 2>/dev/null)"; do
    sha1="$(base64 -D <<< "$encoded" | shasum -a 1 | cut -d ' ' -f 1 | tr '[:lower:]' '[:upper:]')"
    if [[ "$installed_identities" == *"$sha1"* ]]; then
        identity="$sha1"
        break
    fi
    index=$((index + 1))
done
[[ -n "$identity" ]] || fail "no certificate of the profile is valid in the keychain."

profiles_dir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles_dir"
cp "$profile_path" "$profiles_dir/$profile_uuid.mobileprovision"

archive="$output_dir/PickOne.xcarchive"
xcodebuild archive \
    -project PickOne.xcodeproj \
    -scheme PickOne \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -archivePath "$archive" \
    -derivedDataPath "$work_dir/DerivedData" \
    CURRENT_PROJECT_VERSION="$build_number" \
    DEVELOPMENT_TEAM="$team_id" \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY="$identity" \
    PROVISIONING_PROFILE_SPECIFIER="$profile_uuid"

write_export_options() {
    plutil -create xml1 "$1"
    plutil -insert destination -string "$2" "$1"
    plutil -insert method -string app-store-connect "$1"
    plutil -insert teamID -string "$team_id" "$1"
    plutil -insert signingStyle -string manual "$1"
    plutil -insert signingCertificate -string "$identity" "$1"
    plutil -insert provisioningProfiles -dictionary "$1"
    plutil -insert "provisioningProfiles.${bundle_id//./\\.}" -string "$profile_uuid" "$1"
    plutil -insert manageAppVersionAndBuildNumber -bool false "$1"
    plutil -insert uploadSymbols -bool true "$1"
}
write_export_options "$work_dir/export.plist" export
write_export_options "$output_dir/upload.plist" upload

xcodebuild -exportArchive \
    -archivePath "$archive" \
    -exportPath "$output_dir/ipa" \
    -exportOptionsPlist "$work_dir/export.plist"

unzip -q "$output_dir/ipa/PickOne.ipa" -d "$work_dir/ipa"
app="$work_dir/ipa/Payload/PickOne.app"

# Also checks the designated requirement, which Apple rejects when it is wrong.
codesign --verify --deep --strict --verbose=2 "$app"
if codesign --display --entitlements - --xml "$app" 2>/dev/null \
    | plutil -extract get-task-allow raw -o - - 2>/dev/null | grep -q true; then
    fail "the app allows debugging."
fi
[[ "$(plutil -extract CFBundleVersion raw -o - "$app/Info.plist")" == "$build_number" ]] \
    || fail "the app has another build number."
Scripts/inspect-app-bundle.sh "$app"

version="$(plutil -extract CFBundleShortVersionString raw -o - "$app/Info.plist")"
echo "Version $version ($build_number) is ready to upload."
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "version=$version" >> "$GITHUB_OUTPUT"
fi
