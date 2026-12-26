#!/usr/bin/env bash
# Run from the project root on a Mac. Only the fresh simulator uses this bundle ID.
set -euo pipefail
root="$PWD"
cd "$(mktemp -d "${RUNNER_TEMP:-$TMPDIR}/firin-storekit.XXXXXXXX")"
cp "$root/tests/storekit/"{Host.swift,Local.storekit,PurchaseTests.swift} .
# Keep the complete StoreKit bridge. The test target replaces only the ad
# dependencies and C++ event sink, without linking the game or touching a save.
sed -e '/^import GoogleMobileAds$/d' -e '/^import UserMessagingPlatform$/d' \
    "$root/native/ios/FirinNative.swift" > FirinNative.swift
if ! ruby -rxcodeproj -e 'exit' 2>/dev/null; then
    gem install --user-install xcodeproj -v 1.27.0 --no-document
fi
ruby -rxcodeproj <<'RUBY'
project = Xcodeproj::Project.new('StoreCheck.xcodeproj')
host = project.new_target(:application, 'Host', :ios, '16.0')
tests = project.new_target(:unit_test_bundle, 'Purchases', :ios, '16.0')
tests.add_dependency(host)
host.add_file_references([project.main_group.new_file('Host.swift')])
host.resources_build_phase.add_file_reference(project.main_group.new_file('Local.storekit'))
tests.add_file_references(%w[FirinNative.swift PurchaseTests.swift].map { |file| project.main_group.new_file(file) })
[host, tests].each do |target|
  target.build_configurations.each do |config|
    config.build_settings.merge!({
      'SWIFT_VERSION' => '5.0',
      'SUPPORTED_PLATFORMS' => 'iphonesimulator',
      'GENERATE_INFOPLIST_FILE' => 'YES',
      'PRODUCT_BUNDLE_IDENTIFIER' => 'com.firinsimulator.bakery'
    })
    next if target == host
    config.build_settings.merge!({
      'PRODUCT_BUNDLE_IDENTIFIER' => 'com.firinsimulator.bakery.Purchases',
      'TEST_HOST' => '$(BUILT_PRODUCTS_DIR)/Host.app/Host',
      'BUNDLE_LOADER' => '$(TEST_HOST)'
    })
  end
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(host, tests, launch_target: true)
scheme.save_as(project.path, 'Purchases')
RUBY
runtime="$(xcrun simctl list runtimes --json | ruby -rjson -e '
  ios = JSON.parse(STDIN.read).fetch("runtimes").reverse.find { |r| r["isAvailable"] && r["name"].start_with?("iOS 26.") }
  puts ios.fetch("identifier")')"
device="$(xcrun simctl create Firin-Local-StoreKit 'iPhone SE (3rd generation)' "$runtime")"
trap 'xcrun simctl delete "$device"' EXIT
echo "Local Xcode StoreKit test on $runtime"
xcrun simctl bootstatus "$device" -b
xcodebuild test -project StoreCheck.xcodeproj -scheme Purchases \
    -destination "platform=iOS Simulator,id=$device" -parallel-testing-enabled NO \
    -derivedDataPath "$PWD/Derived"
