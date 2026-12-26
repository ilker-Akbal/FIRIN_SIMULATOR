#!/usr/bin/env bash
# Run only on macOS in a fresh temporary directory. Never edit the source game.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
native="$root/native/ios"
temp="$RUNNER_TEMP/firin-ios"
game="$temp/game"
xcode="$temp/Xcode"
packages="$temp/Packages"
output="$temp/output"
godot="$temp/Godot.app/Contents/MacOS/Godot"
project=(-project "$xcode/Firin.xcodeproj" -scheme Firin -clonedSourcePackagesDirPath "$packages"
         -derivedDataPath "$temp/Derived")
fetch() {
    curl -fsSL --retry 3 -o "$2" "$1"
    printf '%s  %s\n' "$3" "$2" | shasum -a 256 -c -
}
run_godot() {
    "$godot" --headless --path "$game" "$@" 2>&1 | tee "$temp/godot.log"
    if grep -E '^(SCRIPT ERROR:|ERROR:)' "$temp/godot.log"; then exit 1; fi
}
if [[ "$1" == prepare ]]; then
    [[ "$MODE" == unsigned || "$MODE" == archive || "$MODE" == appstore || "$MODE" == testflight ]]
    if [[ "$MODE" != unsigned ]]; then
        [[ "$TEST_ADS_VERIFIED" == true && "$BUILD_NUMBER" =~ ^[1-9][0-9]{0,3}$ && "$BUILD_NUMBER" -ge 5 ]] ||
            { echo "Confirm test traffic and an unused build number first."; exit 1; }
    fi
    if [[ "$MODE" == unsigned && "$SIMULATOR" == true ]]; then
        [[ "$(uname -m)" == x86_64 ]]
    else
        [[ "$(uname -m)" == arm64 ]]
    fi
    test -d "$DEVELOPER_DIR"
    xcodebuild -version
    ios_sdk="$(xcrun --sdk iphoneos --show-sdk-version)"
    echo "iPhoneOS SDK $ios_sdk at $(xcrun --sdk iphoneos --show-sdk-path)"
    if [[ "$MODE" == unsigned && "$SIMULATOR" == true ]]; then
        # The 4.7.2 template contains only an Intel simulator slice.
        [[ "$ios_sdk" == 26.* ]]
        xcrun simctl list runtimes
    else
        [[ "$(xcodebuild -version | awk 'NR==1 {print int($2)}')" -ge 27 ]]
        [[ "$ios_sdk" =~ ^[0-9]+\. && "${ios_sdk%%.*}" -ge 27 ]] ||
            { echo "ITMS-90725: device archives require SDK 27 or newer"; exit 1; }
    fi
    mkdir -p "$game" "$xcode" "$packages" "$output"
    cd "$temp"
    base="https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable"
    fetch "$base/Godot_v4.7.2-stable_macos.universal.zip" engine.zip c58a24e31d720be9d62f60cb5627c4e695fb72f21b0cfe1bc9ccaa9a3b3ba63e
    ditto -x -k engine.zip .
    fetch "$base/Godot_v4.7.2-stable_export_templates.tpz" templates.tpz f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011
    template="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
    mkdir -p "$template"
    unzip -p templates.tpz templates/ios.zip > "$template/ios.zip"
    echo "fd3280d10dc75356dded006f6f8813f40a5aebd32d128592b781256d8ffbdff4  $template/ios.zip" | shasum -a 256 -c -
    fetch "https://codeload.github.com/godotengine/godot-cpp/tar.gz/e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77" cpp.tgz d4c03daf46c8bef4544614182b0762c3e32789151c7f8f44e8eb2053d5cddeba
    mkdir cpp
    tar -xzf cpp.tgz --strip-components=1 -C cpp
    cp -R "$root/assets" "$root/scripts" "$root/main.tscn" "$root/project.godot" "$root/export_presets.cfg" "$game/"
    cp "$native/FirinStore.gdextension.in" "$game/FirinStore.gdextension"
    cp "$native/FirinBridge.cpp" cpp/src/classes/firin.cpp
    xcrun --sdk macosx clang++ -std=c++17 -dynamiclib -Icpp/gdextension "$native/FirinBridge.cpp" -o "$game/libFirinEditor.dylib"
    echo '{"enabled_classes":["Engine","Object","OS"]}' > cpp/bridge.json
    python3 -m venv tools
    tools/bin/pip --disable-pip-version-check install 'scons==4.9.1'
    sdk="$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain"
    scons=("$temp/tools/bin/scons" -C cpp -j4 platform=ios target=template_release
           build_profile="$temp/cpp/bridge.json" ios_min_version=15.0 IOS_TOOLCHAIN_PATH="$sdk")
    "${scons[@]}" arch=arm64 ios_simulator=no
    mkdir device simulator
    cp cpp/bin/libgodot-cpp.ios.template_release.arm64.a device/libFirinStore.a
    libs=(-library "$temp/device/libFirinStore.a")
    if [[ "$MODE" == unsigned && "$SIMULATOR" == true ]]; then
        "${scons[@]}" arch=x86_64 ios_simulator=yes
        cp cpp/bin/libgodot-cpp.ios.template_release.x86_64.simulator.a simulator/libFirinStore.a
        libs+=(-library "$temp/simulator/libFirinStore.a")
    fi
    xcodebuild -create-xcframework "${libs[@]}" -output "$game/FirinStore.xcframework"
    run_godot --import
    run_godot --export-release iOS "$xcode/Firin.ipa"
    args=(--number "${BUILD_NUMBER:-5}")
    if [[ "$MODE" == testflight ]]; then args+=(--internal-qa); fi
    if [[ "$MODE" != unsigned ]]; then args+=(--signed --verified-test-traffic); fi
    python3 "$native/prepare.py" "$xcode" "${args[@]}"
    plutil -lint "$xcode/Firin/Firin-Info.plist" "$xcode/PrivacyInfo.xcprivacy"
    fetch "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/LICENSE.txt" godot-license.txt b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80
    fetch "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/COPYRIGHT.txt" godot-third-party.txt cb1980c88089573bcacd7221d777c689bb8bbd778799f24c27fca0fe5f774d6d
    fetch "https://raw.githubusercontent.com/googleads/swift-package-manager-google-mobile-ads/13.13.0/LICENSE" spm-license.txt fd112c80352fc42a60f051012c6b9adef055123e395dece30fa8f44880f39e96
    {
        cat godot-license.txt godot-third-party.txt cpp/LICENSE.md
        printf '\nGoogle Mobile Ads and User Messaging Platform package wrappers, Copyright 2021 Google LLC\n'
        cat spm-license.txt
    } > "$xcode/ThirdPartyLicenses.txt"
    xcodebuild "${project[@]}" -resolvePackageDependencies
    python3 "$native/prepare.py" "$xcode" --privacy "$packages"

elif [[ "$1" == archive ]]; then
    cd "$temp"
    args=(CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO)
    if [[ "$MODE" != unsigned ]]; then
        source "$native/sign.sh"
        args=(-quiet "FIRIN_PROFILE=$profile_name")
    fi
    archive="$temp/Firin.xcarchive"
    xcodebuild "${project[@]}" -onlyUsePackageVersionsFromResolvedFile -configuration Release -destination 'generic/platform=iOS' \
        -archivePath "$archive" "${args[@]}" archive
    app="$archive/Products/Applications/Firin.app"
    test -f "$app/Firin.pck"
    sdk_name="$(plutil -extract DTSDKName raw "$app/Info.plist")"
    build_xcode="$(plutil -extract DTXcode raw "$app/Info.plist")"
    min_os="$(plutil -extract MinimumOSVersion raw "$app/Info.plist")"
    echo "Archive DTSDKName=$sdk_name DTXcode=$build_xcode MinimumOSVersion=$min_os"
    [[ "$sdk_name" =~ ^iphoneos([0-9]+)\. && "${BASH_REMATCH[1]}" -ge 27 &&
        "$build_xcode" -ge 2700 && "$min_os" == 15.0 ]] ||
        { echo "Unexpected device toolchain or deployment target"; exit 1; }
    cmp "$xcode/ThirdPartyLicenses.txt" "$app/ThirdPartyLicenses.txt"
    test -f "$app/PrivacyInfo.xcprivacy"
    test -f "$app/FirinGoogleMobileAdsPrivacy.bundle/PrivacyInfo.xcprivacy"
    test -f "$app/FirinUserMessagingPlatformPrivacy.bundle/PrivacyInfo.xcprivacy"
    test "$(xcrun lipo -archs "$app/Firin")" = "arm64"
    test "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" = com.firinsimulator.bakery
    test "$(plutil -extract CFBundleShortVersionString raw "$app/Info.plist")" = 1.0.0
    test "$(plutil -extract CFBundleVersion raw "$app/Info.plist")" = "${BUILD_NUMBER:-5}"
    if [[ "$MODE" == testflight ]]; then
        test "$(plutil -extract FirinInternalQA raw "$app/Info.plist")" = true
    elif plutil -extract FirinInternalQA raw "$app/Info.plist" >/dev/null 2>&1; then
        echo "Unexpected QA flag outside TestFlight"
        exit 1
    fi
    test -z "$(find "$archive" \( -name '*.xcframework' -o -name '*.a' -o -iname '*.p12' -o -iname '*.p8' -o -iname '*.key' -o -iname '*.pem' -o -iname '*password*' -o -iname 'bakery.json*' -o -iname '*ios_capture*' \) -print)"
    python3 - "$app/Firin.pck" <<'PY'
from pathlib import Path
import sys
pack = Path(sys.argv[1]).read_bytes()
if not pack.startswith(b"GDPC") or b"FirinStore" not in pack:
    raise SystemExit("Missing native extension in the game pack")
if any(item in pack for item in [b"ios_capture", b"res://tests/", b"bakery.json.bak", b"BEGIN PRIVATE KEY"]):
    raise SystemExit("Unexpected test or private data in the game pack")
print("Release game pack checked, no QA autoload or test directory")
PY
    if [[ "$MODE" == unsigned ]]; then
        ditto -c -k --keepParent "$archive" "$output/Firin-unsigned-demo.xcarchive.zip"
    else
        codesign --verify --deep --strict "$app"
        xcodebuild -quiet -exportArchive -archivePath "$archive" -exportOptionsPlist "$temp/ExportOptions.plist" \
            -exportPath "$temp/distribution"
        cp "$temp/distribution/Firin.ipa" "$output/Firin.ipa"
        python3 - "$native" "$output/Firin.ipa" "$BUILD_NUMBER" "$profile_uuid" "$MODE" <<'PY'
import plistlib
import sys
import zipfile
sys.path.insert(0, sys.argv[1])
from prepare import BUNDLE, TEAM, ids
with zipfile.ZipFile(sys.argv[2]) as ipa:
    app = "Payload/Firin.app/"
    info = plistlib.loads(ipa.read(app + "Info.plist"))
    profile = ipa.read(app + "embedded.mobileprovision")
    data = plistlib.loads(profile[profile.index(b"<?xml"):profile.index(b"</plist>") + 8])
    if (data["UUID"].lower() != sys.argv[4].lower() or data["TeamIdentifier"] != [TEAM] or
            data["Entitlements"]["application-identifier"] != TEAM + "." + BUNDLE):
        raise SystemExit("Unexpected exported provisioning profile")
    if (info["CFBundleIdentifier"], info["CFBundleShortVersionString"], info["CFBundleVersion"]) != (
            BUNDLE, "1.0.0", sys.argv[3]):
        raise SystemExit("Unexpected IPA identity or version")
    sdk = info.get("DTSDKName", "")
    if (not sdk.startswith("iphoneos") or int(sdk.removeprefix("iphoneos").split(".")[0]) < 27
            or int(info.get("DTXcode", "0")) < 2700 or info.get("MinimumOSVersion") != "15.0"):
        raise SystemExit("Unexpected iOS SDK, Xcode or minimum OS in exported IPA")
    print("IPA", sdk, "Xcode", info["DTXcode"], "minimum iOS", info["MinimumOSVersion"])
    if bool(info.get("FirinInternalQA")) != (sys.argv[5] == "testflight"):
        raise SystemExit("Unexpected internal diagnostics flag")
    print("Verified IPA version", info["CFBundleShortVersionString"], "build", info["CFBundleVersion"],
          "internal diagnostics", bool(info.get("FirinInternalQA")))
    if (info["GADApplicationIdentifier"], info["FirinBannerUnit"], info["FirinRewardedUnit"],
        info["FirinInterstitialUnit"], info["FirinShiftUnit"], info["FirinSpeedUnit"]) != ids(True):
        raise SystemExit("Unexpected IPA ad units")
    if any(p.lower().endswith((".p12", ".p8", ".pem", ".key", ".bak", "bakery.json", "qa.pck"))
           for p in ipa.namelist()) or b"ios_capture" in ipa.read(app + "Firin.pck"):
        raise SystemExit("Private or test files detected")
    for name in ("PrivacyInfo.xcprivacy", "FirinGoogleMobileAdsPrivacy.bundle/PrivacyInfo.xcprivacy",
                 "FirinUserMessagingPlatformPrivacy.bundle/PrivacyInfo.xcprivacy"):
        if not plistlib.loads(ipa.read(app + name)).get("NSPrivacyAccessedAPITypes"):
            raise SystemExit("Missing IPA privacy declarations")
    print("Verified signed IPA", TEAM, BUNDLE, "1.0.0", sys.argv[3],
          "App Store profile, candidate ad IDs, privacy manifests and QA exclusion")
PY
        shasum -a 256 "$output/Firin.ipa"
    fi

elif [[ "$1" == simulate ]]; then
    [[ "$MODE" == unsigned ]]
    cd "$temp"
    xcrun lipo -info "$xcode/Firin.xcframework/ios-arm64_x86_64-simulator/libgodot.a"
    xcodebuild "${project[@]}" -onlyUsePackageVersionsFromResolvedFile -configuration Release -destination 'generic/platform=iOS Simulator' \
        -sdk iphonesimulator ARCHS=x86_64 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
    app="$temp/Derived/Build/Products/Release-iphonesimulator/Firin.app"
    test -f "$app/Firin"
    if [[ -f "$root/tests/ios_capture.gd" ]]; then
        # Only this throwaway simulator copy ever sees the QA script.
        cp "$root/tests/ios_capture.gd" "$game/ios_capture.gd"
        printf '\n[autoload]\nIOSCapture="*res://ios_capture.gd"\n' >> "$game/project.godot"
        run_godot --import
        run_godot --export-pack iOS "$temp/simulator/QA.pck"
    fi
    test -s "$temp/simulator/QA.pck"
    ditto -c -k --keepParent "$app" "$temp/simulator/Firin.app.zip"
else
    exit 2
fi
