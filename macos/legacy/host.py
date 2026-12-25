"""Bridge the paired iPhone and the Mac: python3 host.py DEVICE_UDID"""
import argparse
import json
import os
from pathlib import Path
import platform
import subprocess
import tempfile
import time
import uuid


def transfer(direction, source, destination, device):
    subprocess.run([
        "xcrun", "devicectl", "device", "copy", direction, "--quiet",
        "--timeout", "10", "--device", device, "--domain-type", "appDataContainer",
        "--domain-identifier", "cl.taoista.taocontrol.poc",
        "--source", str(source), "--destination", str(destination),
    ], check=True)


def run(device):
    memory = int(subprocess.check_output(["sysctl", "-n", "hw.memsize"]))
    last_request = None
    last_sample = 0
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        while True:
            try:
                transfer("from", "Documents/request.txt", folder / "request.txt", device)
                request = str(uuid.UUID((folder / "request.txt").read_text())).upper()
                if request != last_request or time.monotonic() - last_sample >= 5:
                    snapshot = dict(host=platform.node(), load=os.getloadavg()[0],
                                    memoryGiB=memory / 2**30, cores=os.cpu_count(),
                                    timestamp=time.time(), request=request)
                    path = folder / "system.json"
                    path.write_text(json.dumps(snapshot))
                    transfer("to", path, "Documents/system.json", device)
                    last_request = request
                    last_sample = time.monotonic()
            except (subprocess.CalledProcessError, OSError, ValueError) as exc:
                print(f"En espera del iPhone: {exc}", flush=True)
                time.sleep(3)
            time.sleep(1)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("device")
    run(parser.parse_args().device)
