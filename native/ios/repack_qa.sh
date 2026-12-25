#!/usr/bin/env bash
# Refresh only the automation pack after a harness change. The iOS bridge
# is already statically linked in the source-checked simulator executable.
set -euo pipefail
temp="$(mktemp -d "$RUNNER_TEMP/qa.XXXXXXXX")"
game="$temp/game"
godot="$temp/Godot.app/Contents/MacOS/Godot"
native="$GITHUB_WORKSPACE/native/ios"
cd "$temp"
curl -fsSL --retry 3 -o engine.zip https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_macos.universal.zip
echo 'c58a24e31d720be9d62f60cb5627c4e695fb72f21b0cfe1bc9ccaa9a3b3ba63e  engine.zip' | shasum -a 256 -c -
ditto -x -k engine.zip .
curl -fsSL --retry 3 -o cpp.tgz https://codeload.github.com/godotengine/godot-cpp/tar.gz/e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77
echo 'd4c03daf46c8bef4544614182b0762c3e32789151c7f8f44e8eb2053d5cddeba  cpp.tgz' | shasum -a 256 -c -
mkdir "$game" cpp
tar -xzf cpp.tgz --strip-components=1 -C cpp
xcrun --sdk macosx clang++ -std=c++17 -dynamiclib -Icpp/gdextension "$native/FirinBridge.cpp" -o "$game/libFirinEditor.dylib"
cp -R "$GITHUB_WORKSPACE"/{project.godot,main.tscn,export_presets.cfg,scripts,assets,tests/ios_capture.gd} "$game/"
cp "$native/FirinStore.gdextension.in" "$game/FirinStore.gdextension"
printf '\n[autoload]\nIOSCapture="*res://ios_capture.gd"\n' >> "$game/project.godot"
"$godot" --headless --path "$game" --import 2>&1 | tee import.log
"$godot" --headless --path "$game" --export-pack iOS "$temp/QA.pck" 2>&1 | tee pack.log
if grep -E '^(SCRIPT ERROR:|ERROR:)' import.log pack.log; then exit 1; fi
for name in FirinStore.gdextension extension_list.cfg ios_capture.gdc; do
    LC_ALL=C grep -aFq "$name" QA.pck
done
cp QA.pck "$RUNNER_TEMP/sim/QA.pck"
