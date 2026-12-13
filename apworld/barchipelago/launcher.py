"""Starts BAR's engine with a start script, the same way the BAR launcher would.

The engine lives in <data folder>/engine/<version>/spring.exe (spring on Linux).
Running it with --isolation and --write-dir <data folder> keeps it on that one data
folder, so it finds the same games, maps and settings as the normal BAR install and
writes infolog.txt where the client is watching.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ENGINE_EXE = "spring.exe" if sys.platform == "win32" else "spring"
DEFAULT_SCRIPT = "script.txt"


def _natural_key(name: str) -> list:
    # "recoil_2026.10.1" sorts after "recoil_2026.9.3"
    return [int(part) if part.isdigit() else part.lower() for part in re.split(r"(\d+)", name)]


def find_engines(data_dir: Path) -> list[Path]:
    """Every engine executable under <data folder>/engine, oldest version first."""
    engine_root = data_dir / "engine"
    if not engine_root.is_dir():
        return []
    found = [d / ENGINE_EXE for d in engine_root.iterdir() if (d / ENGINE_EXE).is_file()]
    return sorted(found, key=lambda exe: _natural_key(exe.parent.name))


def pick_engine(data_dir: Path, wanted: str | None = None) -> Path | None:
    """The engine whose version folder contains `wanted`, or the newest one."""
    engines = find_engines(data_dir)
    if wanted:
        matches = [exe for exe in engines if wanted.lower() in exe.parent.name.lower()]
        return matches[-1] if matches else None
    return engines[-1] if engines else None


def resolve_script(data_dir: Path, name: str | None = None) -> Path:
    """A start script by path, or by name relative to the data folder; ".txt" is optional."""
    if not name:
        return data_dir / DEFAULT_SCRIPT
    path = Path(name)
    candidates = [path] if path.is_absolute() else [Path.cwd() / path, data_dir / path]
    for candidate in candidates:
        for option in (candidate, candidate.with_name(candidate.name + ".txt")):
            if option.is_file():
                return option
    return data_dir / path


def script_game_type(script: Path) -> str | None:
    """The GameType= value of a start script, if it has one (client scripts don't)."""
    try:
        text = script.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None
    match = re.search(r"^\s*GameType\s*=\s*([^;\r\n]+);", text, re.IGNORECASE | re.MULTILINE)
    return match.group(1).strip() if match else None


def build_command(engine: Path, data_dir: Path, script: Path) -> list[str]:
    return [str(engine), "--isolation", "--write-dir", str(data_dir), str(script)]


def start_engine(engine: Path, data_dir: Path, script: Path) -> subprocess.Popen:
    """Start the engine without waiting for it; it keeps running if the client closes."""
    kwargs: dict = {
        "cwd": str(engine.parent),
        "stdin": subprocess.DEVNULL,
        "stdout": subprocess.DEVNULL,
        "stderr": subprocess.DEVNULL,
    }
    if sys.platform == "win32":
        kwargs["creationflags"] = subprocess.DETACHED_PROCESS | subprocess.CREATE_NEW_PROCESS_GROUP
    else:
        kwargs["start_new_session"] = True
    return subprocess.Popen(build_command(engine, data_dir, script), **kwargs)
