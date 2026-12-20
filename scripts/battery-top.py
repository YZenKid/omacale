#!/usr/bin/python3
import json
import subprocess
import sys


def main():
    result = subprocess.run(
        ["ps", "-eo", "pid=,comm=,%cpu=", "--sort=-%cpu"],
        check=True,
        capture_output=True,
        text=True,
    )
    apps = []
    seen = set()
    for line in result.stdout.splitlines():
        fields = line.split()
        if len(fields) < 3:
            continue
        try:
            pid = int(fields[0])
            cpu = float(fields[-1])
        except ValueError:
            continue
        name = " ".join(fields[1:-1])
        if pid == 0 or name in seen or name in {"ps", "kworker", "idle_inject"}:
            continue
        seen.add(name)
        apps.append({"pid": pid, "name": name, "cpu": round(cpu, 1)})
        if len(apps) == 5:
            break
    print(json.dumps(apps, separators=(",", ":")))


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.SubprocessError) as error:
        print(json.dumps({"error": str(error)}))
        sys.exit(1)
