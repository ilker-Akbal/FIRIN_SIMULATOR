"""Install Godot's stock Android Gradle template, then attach the bridge."""
from argparse import ArgumentParser
from pathlib import Path
from zipfile import ZipFile
import os
import sys

VERSION = "4.7.2.stable"
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "android" / "build"
HOOK = "apply from: '../../native/android/bridge.gradle'"


def stock_template():
    if sys.platform == "win32":
        root = Path(os.environ["APPDATA"]) / "Godot"
    elif sys.platform == "darwin":
        root = Path.home() / "Library/Application Support/Godot"
    else:
        root = Path(os.getenv("XDG_DATA_HOME", Path.home() / ".local/share")) / "godot"
    return root / "export_templates" / VERSION / "android_source.zip"


def install(template):
    stamp = OUT.parent / ".build_version"
    if OUT.is_symlink() or OUT.resolve() != OUT:
        raise SystemExit("Use the project's own android/build directory.")
    if OUT.exists() and any(OUT.iterdir()):
        if (not stamp.is_file() or stamp.read_text().strip() != VERSION
                or not (OUT / "build.gradle").exists()
                or HOOK not in (OUT / "build.gradle").read_text(encoding="utf8")):
            raise SystemExit("Preserve the existing Android template before preparing a clean build.")
        print("Existing Firin Android template:", VERSION)
        return
    with ZipFile(template) as archive:
        if not {"config.gradle", "build.gradle", "src/main/AndroidManifest.xml"} <= set(archive.namelist()):
            raise SystemExit("Expected the stock Godot Android source template.")
        archive.extractall(OUT)
    (OUT / "gradlew").chmod(0o755)
    (OUT / ".gdignore").touch()
    # API 36 requires AGP >=8.9.1. Use the same Gradle 8.11.1 distribution.
    versions = OUT / "config.gradle"
    source = versions.read_text(encoding="utf8")
    versions.write_text(source.replace("androidGradlePlugin: '8.6.1'",
                                       "androidGradlePlugin: '8.10.1'"), encoding="utf8")
    with (OUT / "build.gradle").open("a", encoding="utf8") as build:
        build.write("\n" + HOOK + "\n")
    with (OUT / "gradle.properties").open("a", encoding="utf8") as props:
        props.write("\norg.gradle.workers.max=4\n")
    stamp.write_text(VERSION + "\n", encoding="ascii")
    print("Prepared Firin Android template:", VERSION)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--template", type=Path, help="Stock android_source.zip from Godot 4.7.2")
    options = parser.parse_args()
    install(options.template or stock_template())
