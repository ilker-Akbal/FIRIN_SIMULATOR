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
from datetime import datetime, timezone
from pathlib import Path
import plistlib
import os
import uuid
profile = plistlib.loads(Path("profile.plist").read_bytes())
bundle = "com.firinsimulator.bakery"
team = "4WNJT722WH"
if (team not in profile["TeamIdentifier"]
        or profile["Entitlements"]["application-identifier"] != team + "." + bundle
        or profile["Entitlements"].get("get-task-allow") or profile["ExpirationDate"] <= datetime.now(timezone.utc).replace(tzinfo=None)
        or profile.get("ProvisionedDevices") or profile.get("ProvisionsAllDevices")):
    raise SystemExit("An unexpired App Store profile for the bakery is required")
if str(uuid.UUID(profile["UUID"])) != profile["UUID"].lower() or not profile["Name"]:
    raise SystemExit("Invalid profile identifier or name")
Path("ExportOptions.plist").write_bytes(plistlib.dumps(dict(
    method="app-store-connect", destination="export", signingStyle="manual", teamID=team,
    testFlightInternalTestingOnly=os.environ["MODE"] == "testflight",
    signingCertificate="Apple Distribution", provisioningProfiles={bundle:profile["Name"]},
    manageAppVersionAndBuildNumber=False, uploadSymbols=True)))
print(profile["UUID"])
PY
)"
# Match the profile name exactly in Xcode. Keep the original UUID spelling
# for installation and require that UUID in the exported IPA.
profile_name="$(plutil -extract Name raw "$temp/profile.plist")"
for profiles in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles" "$HOME/Library/MobileDevice/Provisioning Profiles"; do
    mkdir -p "$profiles"
    cp "$temp/app.mobileprovision" "$profiles/$profile_uuid.mobileprovision"
done
security create-keychain -p "$keypass" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keypass" "$keychain"
if ! security import "$temp/app.p12" -k "$keychain" -P "$IOS_P12_PASSWORD" -T /usr/bin/codesign >/dev/null 2>&1; then
    # Verify the original PKCS#12 before translating it for Keychain.
    # Only encrypted containers touch disk on the disposable runner.
    ssl="$(brew --prefix openssl@3)/bin/openssl"
    "$ssl" pkcs12 -in "$temp/app.p12" -passin env:IOS_P12_PASSWORD -noout || {
        echo "Unable to validate the supplied distribution PKCS#12 and password."
        exit 1
    }
    echo "PKCS#12 verified. Importing the same identity in Keychain-compatible format."
    export importpass="$(openssl rand -hex 32)"
    # Read the public certificate separately. OpenSSL cannot rewind a
    # pipe to find the certificate after consuming the private key.
    "$ssl" pkcs12 -in "$temp/app.p12" -passin env:IOS_P12_PASSWORD -nokeys -out "$temp/certificates.pem"
    "$ssl" pkcs12 -in "$temp/app.p12" -passin env:IOS_P12_PASSWORD -passout env:importpass \
        -nocerts -aes256 -out "$temp/import.pem"
    "$ssl" pkcs12 -export -inkey "$temp/import.pem" -in "$temp/certificates.pem" -passin env:importpass \
        -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 \
        -passout env:importpass -out "$temp/keychain.p12"
    security import "$temp/keychain.p12" -k "$keychain" -P "$importpass" -T /usr/bin/codesign >/dev/null
    unset importpass
    rm -f "$temp/keychain.p12" "$temp/certificates.pem" "$temp/import.pem"
fi
rm -f "$temp/app.p12"
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keypass" "$keychain" >/dev/null
security list-keychains -d user -s "$keychain"
unset IOS_P12_BASE64 IOS_P12_PASSWORD IOS_PROFILE_BASE64 keypass
