"""Run Android Lint after a Flutter build. Pass --offline to use the Gradle cache."""
import argparse
import os
from pathlib import Path
import re
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--offline", action="store_true")
    args = parser.parse_args()
    android = Path(__file__).resolve().parents[1] / "android"
    props = android / "local.properties"
    # Flutter regenerates the SDK locations during Windows builds. Lint
    # expects the drive colon escaped as well as the directory separators.
    if os.name == "nt" and props.exists():
        original = props.read_bytes()
        escaped = re.sub(
            rb"(?m)^((?:sdk\.dir|flutter\.sdk)=[A-Za-z]):(?=\\\\)",
            rb"\1\\:", original,
        )
        if escaped != original:
            props.write_bytes(escaped)

    gradle = android / ("gradlew.bat" if os.name == "nt" else "gradlew")
    command = [str(gradle), ":app:lintRelease", "--console=plain", "--max-workers=2"]
    if args.offline:
        command.append("--offline")
    env = os.environ.copy()
    if os.name == "nt" and not env.get("JAVA_HOME"):
        jbr = Path(env.get("ProgramFiles", r"C:\Program Files")) / "Android/Android Studio/jbr"
        if (jbr / "bin/java.exe").is_file():
            env["JAVA_HOME"] = str(jbr)
    subprocess.run(command, cwd=android, env=env, check=True)


if __name__ == "__main__":
    main()
