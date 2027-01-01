"""Set the simulated GPS on an Android Studio emulator to a campus test pin."""
import argparse
import csv
import os
from pathlib import Path
import re
import shutil
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campus", choices=["KSAS", "KSAJS"], type=str.upper)
    parser.add_argument("--device", default="emulator-5554")
    args = parser.parse_args()
    if not re.fullmatch(r"emulator-\d+", args.device):
        parser.error("Choose an Android Studio emulator, e.g. emulator-5554")

    sdk = os.getenv("ANDROID_HOME") or os.getenv("ANDROID_SDK_ROOT")
    sdk = Path(sdk) if sdk else Path(os.getenv("LOCALAPPDATA", "")) / "Android/Sdk"
    adb = shutil.which("adb", path=str(sdk / "platform-tools")) or shutil.which("adb")
    if not adb:
        parser.error("Set ANDROID_HOME to your Android SDK folder.")
    pin = "B8" if args.campus == "KSAS" else "PTB"
    with (Path(__file__).resolve().parents[1] / "docs/semakan-pin.csv").open(
        encoding="utf-8-sig", newline=""
    ) as stream:
        point = next(r for r in csv.DictReader(stream)
                     if r["Kampus"] == args.campus and r["ID"] == pin)
    # The emulator console expects longitude first.
    result = subprocess.run(
        [adb, "-s", args.device, "emu", "geo", "fix", point["Longitud"], point["Latitud"]],
        text=True, capture_output=True
    )
    if result.returncode or "OK" not in result.stdout.splitlines():
        parser.error(result.stderr or result.stdout or "Check that the emulator is running.")
    print(args.device, args.campus, point["Destinasi"])


if __name__ == "__main__":
    main()
