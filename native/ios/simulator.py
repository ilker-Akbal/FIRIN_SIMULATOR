"""One fresh, signed-out simulator per job. No QA code in the clean PCK."""
import json
import os
import platform
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

APP = Path(sys.argv[1])
OUT = Path(sys.argv[2]) / "captures"
OUT.mkdir(exist_ok=True)
QA = Path(sys.argv[3])
SIZE = sys.argv[4]
BUNDLE = "com.firinsimulator.bakery"
TRACE = OUT / f"{SIZE}-simulator.txt"
MODELS = {"iphone": "iPhone 17 Pro Max", "ipad": "iPad Pro 13-inch (M5)", "probe": "iPhone 17 Pro Max"}
diagnostics = ThreadPoolExecutor(max_workers=2)
MODELS["iphone12"] = "iPhone 12"
MODELS["restore"] = "iPhone SE (3rd generation)"
MODELS["cancel"] = MODELS["restore"]
MODELS["reward"] = MODELS["restore"]
MODELS["shift"] = MODELS["restore"]


def note(message):
    line = time.strftime("%H:%M:%S") + " " + message
    print(line, flush=True)
    with TRACE.open("a") as f:
        print(line, file=f)


def sim(*args, timeout=120, probe=False):
    env = os.environ.copy()
    if probe:
        env["SIMCTL_CHILD_FIRIN_APP_TRANSACTION_PROBE"] = "1"
    label = str(args[0])
    start = time.monotonic()
    note(f"{label} begin (timeout {timeout}s)")
    try:
        result = subprocess.run(["xcrun", "simctl", *map(str, args)], capture_output=True,
                                text=True, env=env, timeout=timeout)
    except subprocess.TimeoutExpired:
        note(f"{label} timeout after {timeout}s")
        raise
    note(f"{label} exit={result.returncode} elapsed={time.monotonic()-start:.1f}s")
    if result.returncode:
        # Retain error categories, never arbitrary system/account log text.
        codes = re.findall(r"\b(?:\w+ErrorDomain|[A-Z]\w+Domain|code=-?\d+)\b", result.stderr)
        raise RuntimeError(f"{label} failed " + " ".join(codes[:6]))
    return result.stdout.strip()


def state(device):
    rows = json.loads(sim("list", "devices", "booted", "--json", timeout=180))["devices"]
    current = next(d for entries in rows.values() for d in entries if d["udid"] == device)
    note(f"device state={current['state']} available={current['isAvailable']}")
    return current["state"] == "Booted" and current["isAvailable"]


def best_effort(action, *args, **kwargs):
    try:
        return action(*args, **kwargs)
    except Exception as exc:
        note(f"diagnostic or cleanup {action.__name__}: {type(exc).__name__}")


class InstallError(RuntimeError):
    pass


def install(device, app):
    note("package " + ("clean" if app == APP else "QA"))
    try:
        # During the last cold boot even listing devices briefly blocked,
        # then recovered on the same simulator. Retry discovery in place.
        for attempt in range(2):
            try:
                if not state(device):
                    raise RuntimeError("not booted")
                apps = sim("listapps", device, timeout=180)
                if not apps.strip() or apps.strip() in ("{}", "(null)"):
                    raise RuntimeError("empty application registry")
                note("application registry ready")
                break
            except (RuntimeError, subprocess.TimeoutExpired, StopIteration) as exc:
                if attempt:
                    raise RuntimeError("readiness probe failed twice") from exc
                note("retry readiness on same device")
                time.sleep(10)
        sim("install", device, app, timeout=360)
        installed = Path(sim("get_app_container", device, BUNDLE, "app"))
        if (installed / "Firin.pck").read_bytes() != (app / "Firin.pck").read_bytes():
            raise RuntimeError("installed PCK differs")
        note("installed PCK matches")
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as exc:
        best_effort(state, device)
        raise InstallError(str(exc)) from exc


def screenshot(device, name):
    sim("io", device, "screenshot", OUT / f"{SIZE}-{name}.png", timeout=130)


def diagnose(process, label):
    # Only sample this simulator's Firin process. Keep function names,
    # never raw reports, launch arguments, file paths or system logs.
    pid = str(int(process.rsplit(":", 1)[1]))
    ps = subprocess.run(["ps", "-p", pid, "-o", "state=,etime=,%cpu=,rss=,comm="],
                        text=True, capture_output=True)
    fields = ps.stdout.strip().split(maxsplit=4)
    if len(fields) < 5 or Path(fields[-1]).name != "Firin":
        note("Firin process no longer running")
        for path in (Path.home() / "Library/Logs/DiagnosticReports").glob("Firin-*.ips"):
            content = path.read_text(errors="replace")
            for symbol in re.findall(r'EXC_[A-Z_]+|SIG[A-Z]{3,8}|0x8badf00d|FRONTBOARD|SPRINGBOARD|watchdog', content)[:8]:
                note("crash category " + symbol)
        return
    note(f"{label} state/elapsed/cpu/rss " + " ".join(fields[:4]))
    sample = QA.parent / (label + "-sample.txt")
    result = subprocess.run(["sample", pid, "1", "20", "-mayDie", "-file", sample],
                            capture_output=True, timeout=300)
    note(f"sample {label} exit={result.returncode}")
    if sample.exists():
        stack = sample.read_text(errors="replace").partition("Call graph:")[2].split("Total number in stack")[0]
        frames = [line[:240] for line in stack.splitlines()
                  if "(in " in line and "/" not in line and "@" not in line]
        (OUT / f"{SIZE}-{label}-frames.txt").write_text("\n".join(frames[:400]))


def launch(device, label):
    log = QA.parent / label
    process = sim("launch", "--arch=x86_64", f"--stdout={log}.out", f"--stderr={log}.err",
                  device, BUNDLE, probe=SIZE == "probe")
    data = Path(sim("get_app_container", device, BUNDLE, "data"))
    if not data.is_dir() or not process.startswith(BUNDLE + ":"):
        raise RuntimeError("missing running process or data container")
    return process, data


def collect(data, label):
    # Raw OS output is private to the disposable runner. Only allowlisted
    # diagnostic lines from the app cross the public artifact boundary.
    for suffix in ("out", "err"):
        path = QA.parent / f"{label}.{suffix}"
        lines = path.read_text(errors="replace").splitlines() if path.exists() else []
        safe = []
        for line in lines:
            if line.startswith("FirinStore "):
                safe.append(line)
            elif "SCRIPT ERROR:" in line or "ERROR:" in line:
                safe.append("SCRIPT ERROR" if "SCRIPT ERROR:" in line else "ENGINE ERROR")
            elif line.startswith("Godot Engine v"):
                safe.append(line.split(" - ")[0])
        (OUT / f"{SIZE}-{path.name}").write_text("\n".join(safe) + "\n")
    if data:
        stages = data / "tmp/FirinStages.log"
        if stages.exists():
            shutil.copyfile(stages, OUT / f"{SIZE}-{label}-storekit.txt")
        for path in data.rglob("ios-*"):
            if path.is_file() and (path.suffix == ".png" or path.name in
                                   ("ios-done.txt", "ios-checks.txt", "ios-failed.txt")):
                shutil.copy2(path, OUT / f"{SIZE}-{path.name}")


def clean_launch(device):
    data = None
    try:
        process, data = launch(device, "game")
        stages = data / "tmp/FirinStages.log"
        expected = ("probe: AppTransaction.shared begin" if SIZE == "probe" else
                    "loaded scene visible with active key window")
        started = time.monotonic()
        sampled = False
        previous = ""
        while True:
            latest = stages.read_text() if stages.exists() else ""
            if expected in latest:
                break
            if latest != previous:
                previous = latest
                started = time.monotonic()
                note("Startup stage " + latest.splitlines()[-1])
            if not sampled and time.monotonic() - started > 30:
                diagnostics.submit(best_effort, diagnose, process, "cold")
                sampled = True
            if time.monotonic() - started > 180:
                screenshot(device, "startup-stall")
                note("missing startup stage " + expected)
                return False
            time.sleep(1)
        note(expected)
        # Retain the actual OS screen for inspection, including system UI.
        time.sleep(20)
        screenshot(device, "launch")
        return True
    finally:
        collect(data, "game")


def check_qa(device):
    data = None
    try:
        process, data = launch(device, "audit")
        progress = time.monotonic()
        previous = ""
        backgrounded = False
        sampled = False
        while True:
            log = next(data.rglob("ios-checks.txt"), None)
            report = log.read_text() if log else ""
            if report != previous:
                previous = report
                progress = time.monotonic()
                if report.strip():
                    note("QA stage " + report.splitlines()[-1])
            if next(data.rglob("ios-failed.txt"), None) or next(data.rglob("ios-done.txt"), None):
                break
            if not sampled and time.monotonic() - progress > 55:
                diagnostics.submit(best_effort, diagnose, process, "audit-stall")
                sampled = True
            if time.monotonic() - progress > 180:
                last = previous.splitlines()[-1] if previous else "no initial QA stage"
                raise RuntimeError("No QA progress for 180s, last stage: " + last)
            for marker in data.rglob("ios-native-*.txt"):
                if marker.stem.endswith("-done"):
                    continue
                ack = marker.with_name(marker.stem + "-done.txt")
                if not ack.exists():
                    screenshot(device, marker.stem)
                    ack.write_text("OK")
            if not backgrounded and next(data.rglob("ios-background-ready.txt"), None):
                sim("launch", device, "com.apple.Preferences")
                time.sleep(5)
                if process != sim("launch", "--arch=x86_64", device, BUNDLE):
                    raise RuntimeError("App restarted instead of resuming")
                backgrounded = True
            time.sleep(0.5)
        if not backgrounded or not next(data.rglob("ios-done.txt"), None):
            raise RuntimeError("QA assertions failed or missing lifecycle")
        if "FirinStore resume" not in (data / "tmp/FirinStages.log").read_text():
            raise RuntimeError("Missing native resume event")
        note("QA and native resume complete")
    finally:
        collect(data, "audit")
        best_effort(screenshot, device, "qa")


def check_reward(device):
    # Only Google's sample unit on a new, signed-out Simulator. No ad taps.
    import plistlib
    info = plistlib.loads((QA_APP / "Info.plist").read_bytes())
    if any(info.get(key) != "ca-app-pub-3940256099942544/1712485313"
           for key in ("FirinRewardedUnit", "FirinShiftUnit")):
        raise RuntimeError("Demo rewarded ad required")
    install(device, QA_APP)
    _, data = launch(device, "reward")
    try:
        stages = data / "tmp/FirinStages.log"
        deadline = time.monotonic() + 480
        timeouts = 0
        while time.monotonic() < deadline:
            trace = stages.read_text() if stages.exists() else ""
            if "QA reward visible" in trace:
                if SIZE == "shift":
                    checks = next(data.rglob("ios-checks.txt")).read_text()
                    if "PASS dispatched shift placement" not in checks or "FAIL " in checks:
                        raise RuntimeError("Checkout reward did not pass dispatch checks")
                note("Google demo rewarded impression callback")
                time.sleep(2)
                screenshot(device, "rewarded")
                return
            failures = [line for line in trace.splitlines() if "QA reward failed" in line or "QA reward timeout" in line]
            if len(failures) != timeouts:
                timeouts = len(failures)
                note(f"Prior Google sample load failures: {timeouts}")
            if any(not line.endswith(("failed 5", "reward timeout")) for line in failures):
                break
            if next(data.rglob("ios-failed.txt"), None) or next(data.rglob("ios-done.txt"), None):
                break
            time.sleep(0.5)
        raise RuntimeError("No rewarded impression callback")
    finally:
        collect(data, "reward")


def check_dialogs(device):
    install(device, QA_APP)
    data = Path(sim("get_app_container", device, BUNDLE, "data"))
    script = Path(__file__).with_name("run_dialogs.sh")
    # XCTest writes system logs and screenshots. Keep those outside captures.
    log = QA.parent / "xctest.log"
    with log.open("w") as stream:
        driver = subprocess.Popen(["bash", script, device], stdout=stream, stderr=subprocess.STDOUT)
        previous = ""
        progress = time.monotonic()
        sheet_time = None
        attempts = 0
        try:
            while True:
                path = next(data.rglob("ios-checks.txt"), None)
                report = path.read_text() if path else ""
                if report != previous:
                    progress = time.monotonic()
                    previous = report
                    note(report.splitlines()[-1])
                    if "User action " in report and report.endswith("Native overlay=true\n"):
                        sheet_time = progress + 18
                    else:
                        sheet_time = None
                # A StoreKit callback can arrive before XCTest returns from
                # tap(). Keep the underlying card up until the driver is done.
                if path and "User action " in report:
                    ack = path.with_name("ios-cancel-tapped.txt")
                    if not ack.exists() and next(data.parent.glob("*/tmp/firin-cancel-tapped"), None):
                        ack.write_text("OK")
                        note("Cancel tap completed by the system UI driver")
                # XCUIScreen blocks during GPU initialization. Use simctl
                # only after StoreKit begins the user-requested operation.
                if sheet_time and time.monotonic() >= sheet_time and attempts < 4:
                    marker = next(data.parent.glob("*/tmp/firin-dialog-driver"), None)
                    if marker is None:
                        raise RuntimeError("No UI test driver on the fresh simulator")
                    image = marker.with_name("sheet.png")
                    if not image.exists():
                        attempts += 1
                        temp = marker.with_name("pending.png")
                        # A cold system account sheet can stall the Intel
                        # simulator for over two minutes before its first frame.
                        sim("io", device, "screenshot", temp, timeout=290)
                        shutil.copyfile(temp, OUT / f"{SIZE}-sheet-{attempts}.png")
                        temp.replace(image)
                    sheet_time = time.monotonic() + 8
                if next(data.rglob("ios-done.txt"), None) or next(data.rglob("ios-failed.txt"), None):
                    break
                if driver.poll() is not None and driver.returncode:
                    raise RuntimeError("XCUITest driver exited with " + str(driver.returncode))
                if time.monotonic() - progress > (400 if report else 480):
                    raise RuntimeError("No progress during dialog check")
                time.sleep(0.5)
            if not next(data.rglob("ios-done.txt"), None) or driver.wait(timeout=160):
                raise RuntimeError("Incomplete StoreKit dialog check")
        finally:
            if driver.poll() is None:
                driver.terminate()
            collect(data, "dialogs")
            for line in log.read_text(errors="replace").splitlines():
                tap = re.search(r"FirinUI (?:tapped (?:Cancel on host [0-4]|recognized Cancel)|unexpected orientation|text recognition unavailable|account sheet not identified)", line)
                if tap:
                    note(tap.group())
                elif ("error:" in line or "Error)" in line or "failed to" in line) and "@" not in line:
                    # Only toolchain failures, no arbitrary XCTest UI text.
                    if any(tag in line for tag in ("xcodebuild:", "StoreDialogs.swift:", "Error)", "gem install")):
                        note(line[:220])


def run(name, runtime, attempt):
    device = sim("create", "Firin-" + SIZE, name, runtime)
    try:
        note(f"{name} {runtime} clean attempt {attempt}")
        sim("boot", device)
        sim("bootstatus", device, "-b", timeout=600)
        if SIZE in ("reward", "shift"):
            check_reward(device)
            return
        if SIZE in ("cancel", "restore"):
            check_dialogs(device)
            return
        install(device, APP)
        clean = clean_launch(device)
        if SIZE != "probe":
            best_effort(sim, "terminate", device, BUNDLE)
            sim("uninstall", device, BUNDLE)
            install(device, QA_APP)
            check_qa(device)
        if not clean:
            raise RuntimeError("Clean launch did not reach visible game")
    except Exception as exc:
        note(f"{type(exc).__name__}: {exc}")
        best_effort(state, device)
        best_effort(screenshot, device, f"failure-{attempt}")
        raise
    finally:
        best_effort(sim, "shutdown", device)
        best_effort(sim, "delete", device)


# The hosted Simulator rasterizes GLES fragment shaders on the CPU
# (GLRendererFloat). Keep logical UI dimensions, safe areas, camera and
# scene geometry intact. Only this disposable simulator copy sees the
# lower-cost 3D pass. Both game packs remain byte-for-byte unchanged.
(APP / "override.cfg").write_text("""[rendering]
anti_aliasing/quality/msaa_3d=0
scaling_3d/scale=0.25
shading/overrides/force_vertex_shading=true
lights_and_shadows/directional_shadow/size=128
lights_and_shadows/directional_shadow/size.mobile=128
lights_and_shadows/directional_shadow/soft_shadow_filter_quality.mobile=0
""")
note("Simulator-only software GLES override, quarter-scale 3D")
if SIZE != "probe":
    # Match the QA viewport during cold start on high-density displays.
    # The screen transform still maps the logical UI to UIKit points.
    with (APP / "override.cfg").open("a") as config:
        config.write('\n[display]\nwindow/stretch/mode="viewport"\n')
    note("Simulator draws the game at its logical viewport size")
subprocess.run(["codesign", "--force", "--sign", "-", APP], check=True)
QA_APP = QA.parent / "Firin.app"
shutil.copytree(APP, QA_APP)
shutil.copyfile(QA, QA_APP / "Firin.pck")
if SIZE in ("cancel", "restore", "reward", "shift"):
    with (QA_APP / "override.cfg").open("a") as config:
        action = "buy" if SIZE == "cancel" else SIZE
        config.write(f'\n[firin_qa]\ndialog="{action}"\n')
subprocess.run(["codesign", "--force", "--sign", "-", QA_APP], check=True)
def inventory(kind):
    # CoreSimulator may still be starting before any device exists.
    for attempt in range(2):
        try:
            return json.loads(sim("list", kind, "--json", timeout=180))[kind]
        except subprocess.TimeoutExpired:
            if attempt:
                raise
            note(f"retry CoreSimulator {kind} discovery before device creation")


runtimes = inventory("runtimes")
note("Simulator host " + platform.machine())
if platform.machine() == "arm64":
    subprocess.run(["arch", "-x86_64", "/usr/bin/true"], check=True)
runtime = next(item["identifier"] for item in reversed(runtimes)
               if item["isAvailable"] and item["name"].startswith("iOS 26.")
               and "x86_64" in item.get("supportedArchitectures", ["x86_64"]))
types = inventory("devicetypes")
model = next(item["identifier"] for item in types if item["name"] == MODELS[SIZE])
try:
    run(model, runtime, 1)
except InstallError:
    note("Installation failed before game checks, retry once on a new simulator")
    run(model, runtime, 2)
