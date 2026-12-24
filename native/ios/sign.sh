# Sourced only by the explicitly signed job, on a disposable GitHub runner.
[[ "$GITHUB_ACTIONS" == true && "$TEST_ADS_VERIFIED" == true ]]
: "${IOS_P12_BASE64:?Missing distribution certificate}" "${IOS_P12_PASSWORD:?Missing certificate password}"
: "${IOS_PROFILE_BASE64:?Missing App Store provisioning profile}"
umask 077
keychain="$temp/ios-signing.keychain-db"
keypass="$(openssl rand -hex 24)"
printf '%s' "$IOS_PROFILE_BASE64" | base64 -D > "$temp/app.mobileprovision"
printf '%s' "$IOS_P12_BASE64" | base64 -D > "$temp/app.p12"
security cms -D -i "$temp/app.mobileprovision" > "$temp/profile.plist"
profile_uuid="$(python3 - <<'PY'
from datetime import datetime
from pathlib import Path
import plistlib
import uuid
profile = plistlib.loads(Path("profile.plist").read_bytes())
bundle = "com.firinsimulator.bakery"
team = "4WNJT722WH"
if (team not in profile["TeamIdentifier"]
        or profile["Entitlements"]["application-identifier"] != team + "." + bundle
        or profile["Entitlements"].get("get-task-allow") or profile["ExpirationDate"] <= datetime.utcnow()
        or profile.get("ProvisionedDevices") or profile.get("ProvisionsAllDevices")):
    raise SystemExit("An unexpired App Store profile for the bakery is required")
identity = str(uuid.UUID(profile["UUID"])).upper()
Path("ExportOptions.plist").write_bytes(plistlib.dumps(dict(
    method="app-store-connect", destination="export", signingStyle="manual", teamID=team,
    signingCertificate="Apple Distribution", provisioningProfiles={bundle:identity},
    manageAppVersionAndBuildNumber=False, uploadSymbols=True)))
print(identity)
PY
)"
profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
cp "$temp/app.mobileprovision" "$profiles/$profile_uuid.mobileprovision"
security create-keychain -p "$keypass" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keypass" "$keychain"
security import "$temp/app.p12" -k "$keychain" -P "$IOS_P12_PASSWORD" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keypass" "$keychain" >/dev/null
security list-keychains -d user -s "$keychain"
unset IOS_P12_BASE64 IOS_P12_PASSWORD IOS_PROFILE_BASE64 keypass
