#!/usr/bin/env bash
# Build an independent XCUITest bundle. No app target, signing or upload.
set -euo pipefail
cd "$(mktemp -d "$RUNNER_TEMP/dialogs.XXXXXXXX")"
cp "$GITHUB_WORKSPACE/tests/StoreDialogs.swift" .
if ! ruby -rxcodeproj -e 'exit' 2>/dev/null; then
    gem install --user-install xcodeproj -v 1.27.0 --no-document
fi
ruby -rxcodeproj <<'RUBY'
project = Xcodeproj::Project.new("Dialogs.xcodeproj")
target = project.new_target(:ui_test_bundle, "Dialogs", :ios, "15.0")
target.add_file_references([project.main_group.new_file('StoreDialogs.swift')])
target.build_configurations.each do |config|
  config.build_settings.merge!({
    'SWIFT_VERSION' => '5.0',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.firinsimulator.Dialogs'
  })
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(target)
scheme.add_test_target(target)
scheme.save_as(project.path, 'Dialogs')
RUBY
xcodebuild test -project Dialogs.xcodeproj -scheme Dialogs -destination "platform=iOS Simulator,id=$1" \
    -parallel-testing-enabled NO -derivedDataPath "$PWD/Derived"
