"""Smoke test a clean simulator first. The capture script runs only on a second install."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import time

APP = Path(sys.argv[1])
OUT = Path(sys.argv[2]) / "captures"
OUT.mkdir(exist_ok=True)
QA = Path(sys.argv[3])
BUNDLE = "com.firinsimulator.bakery"


def sim(*args, timeout=120):
    return subprocess.check_output(["xcrun", "simctl", *map(str, args)], timeout=timeout, text=True).strip()


def launch(device, log=None):
    flags = [] if log is None else [f"--stdout={log}.out", f"--stderr={log}.err"]
    process = sim("launch", *flags, device, BUNDLE)
    print(process, flush=True)
    return process


def check_qa(device, size):
    process = launch(device, QA.parent / "audit")
    data = Path(sim("get_app_container", device, BUNDLE, "data"))
    deadline = time.monotonic() + 820
    backgrounded = False
    try:
        while time.monotonic() < deadline:
            if next(data.rglob("ios-failed.txt"), None) or next(data.rglob("ios-done.txt"), None):
                break
            # The engine viewport cannot see UIKit overlays. Capture the
            # same screen from the OS before any simulated purchases.
            for marker in data.rglob("ios-native-*.txt"):
                if marker.stem.endswith("-done"):
                    continue
                ack = marker.with_name(marker.stem + "-done.txt")
                if not ack.exists():
                    sim("io", device, "screenshot", OUT / f"{size}-{marker.stem}.png")
                    ack.write_text("OK")
            if not backgrounded and next(data.rglob("ios-background-ready.txt"), None):
                sim("launch", device, "com.apple.Preferences")
                time.sleep(3)
                if process != launch(device):
                    raise RuntimeError("App restarted instead of resuming")
                backgrounded = True
            time.sleep(0.4)
    finally:
        for path in data.rglob("ios-*"):
            if path.is_file() and (path.suffix == ".png" or path.name in
                                   ("ios-done.txt", "ios-checks.txt", "ios-failed.txt")):
                shutil.copy2(path, OUT / f"{size}-{path.name}")
        sim("io", device, "screenshot", OUT / f"{size}-qa.png")
    done = OUT / f"{size}-ios-done.txt"
    if not backgrounded or not done.is_file() or not done.read_text().startswith("PASS"):
        raise RuntimeError(f"{size} did not finish QA successfully")


def run(size, name, runtime):
    device = sim("create", "Firin-" + size, name, runtime)
    try:
        print(size, name, runtime, flush=True)
        sim("boot", device)
        sim("bootstatus", device, "-b", timeout=600)
        sim("install", device, APP)
        launch(device, QA.parent / "game")
        shot = OUT / f"{size}-launch.png"
        # Cold simulator startup can still be showing the flat splash screen.
        # Keep the actual full-resolution image for manual inspection.
        deadline = time.monotonic() + 160
        while time.monotonic() < deadline:
            time.sleep(15)
            sim("io", device, "screenshot", shot)
            if shot.stat().st_size > 200000:
                break
        sim("terminate", device, BUNDLE)
        sim("uninstall", device, BUNDLE)
        sim("install", device, QA_APP)
        check_qa(device, size)
    finally:
        for path in QA.parent.glob("*.*"):
            if path.suffix in (".err", ".out"):
                for line in path.read_text(errors="replace").splitlines():
                    if "SCRIPT ERROR:" in line or "ERROR:" in line or "Godot Engine v" in line:
                        print(line[:220], flush=True)
        sim("shutdown", device)


subprocess.run(["codesign", "--force", "--sign", "-", APP], check=True)
QA_APP = QA.parent / "Firin.app"
shutil.copytree(APP, QA_APP)
shutil.copyfile(QA, QA_APP / "Firin.pck")
subprocess.run(["codesign", "--force", "--sign", "-", QA_APP], check=True)
runtimes = json.loads(sim("list", "runtimes", "--json"))["runtimes"]
runtime = next(item["identifier"] for item in reversed(runtimes)
               if item["isAvailable"] and item["name"].startswith("iOS 26."))
types = json.loads(sim("list", "devicetypes", "--json"))["devicetypes"]
failed = []
for size, model in [("iphone", "iPhone 17 Pro Max"), ("ipad", "iPad Pro 13-inch (M5)")]:
    if len(sys.argv) > 4 and sys.argv[4] != size:
        continue
    try:
        run(size, next(item["identifier"] for item in types if item["name"] == model), runtime)
    except Exception as exc:
        print(size, repr(exc), flush=True)
        failed.append(size)
if failed:
    raise SystemExit("Simulator checks incomplete: " + ", ".join(failed))
