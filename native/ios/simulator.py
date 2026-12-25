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


def launch(device):
    print(sim("launch", device, BUNDLE), flush=True)
    time.sleep(9)


def run(size, name, runtime):
    device = sim("create", "Firin-" + size, name, runtime)
    try:
        print(size, name, runtime, flush=True)
        sim("boot", device)
        sim("bootstatus", device, "-b", timeout=210)
        sim("install", device, APP)
        launch(device)
        sim("io", device, "screenshot", OUT / f"{size}-launch.png")
        sim("terminate", device, BUNDLE)
        if not QA.is_file():
            return
        sim("uninstall", device, BUNDLE)
        sim("install", device, QA_APP)
        launch(device)
        data = Path(sim("get_app_container", device, BUNDLE, "data"))
        for _ in range(80):
            if next(data.rglob("ios-done.txt"), None):
                break
            time.sleep(1)
        sim("io", device, "screenshot", OUT / f"{size}-qa.png")
        for path in data.rglob("ios-*"):
            if path.is_file() and path.suffix in (".png", ".txt"):
                shutil.copy2(path, OUT / f"{size}-{path.name}")
        if not (OUT / f"{size}-ios-done.txt").exists():
            raise RuntimeError(f"{size} timed out waiting for QA")
    finally:
        sim("shutdown", device)


subprocess.run(["codesign", "--force", "--sign", "-", APP], check=True)
if QA.is_file():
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
    try:
        run(size, next(item["identifier"] for item in types if item["name"] == model), runtime)
    except Exception as exc:
        print(size, repr(exc), flush=True)
        failed.append(size)
if failed:
    raise SystemExit("Simulator checks incomplete: " + ", ".join(failed))
