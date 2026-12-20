"""Run from the imported project root with Godot 4.6 on PATH (Linux CI)."""

import os
from pathlib import Path
import signal
import subprocess
import tempfile


def main():
    root = Path(__file__).resolve().parents[1]
    phases = (
        "seed", "cut-before-rename", "before", "cut-after-rename", "after",
        "missing", "damaged", "blocked", "recovered",
    )
    with tempfile.TemporaryDirectory(prefix="al-layl-restart-") as tmp:
        # All Godot files, including automatic logs, stay inside the test sandbox.
        env = dict(os.environ, HOME=tmp, XDG_DATA_HOME=tmp, XDG_CONFIG_HOME=tmp,
                   XDG_CACHE_HOME=tmp, AL_LAYL_RESTART=tmp)
        for phase in phases:
            cut = phase.startswith("cut-")
            result = subprocess.run(
                ["godot", "--headless", "--script", "tests/save_restart.gd", "--", phase],
                cwd=root, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, timeout=30, check=False,
            )
            expected = -signal.SIGKILL if cut else 0
            marker = f"Save restart {phase} passed"
            if result.returncode != expected or marker not in result.stdout or "ERROR:" in result.stdout:
                raise SystemExit(f"Phase {phase} returned {result.returncode}\n{result.stdout}")
            print(marker)
    print("Nine fresh processes, two interrupted writes, three stores verified.")


if __name__ == "__main__":
    main()
