"""Game-side plumbing for the BAR client: reading checks from infolog.txt and writing
received unlocks for the relay widget. No Archipelago imports, so it can be tested alone.

Protocol (must match luaui/widgets/archipelago_relay.lua):
  * Checks: the widget writes "[AP_CHECK] <location name>" to <data dir>/archipelago/checks.txt
    (rewritten each match, flushed per line) and echoes it to <data dir>/infolog.txt.
  * Unlocks: <data dir>/archipelago/received_unlocks.txt starts with "seed=<seed name>",
    then holds every unlock received so far as APUnlock enum keys, one per line, in
    the order received. The widget forwards lines it hasn't sent yet this match.
  * Session: <data dir>/archipelago/session.txt is rewritten every few seconds while
    the client is connected ("seed=", "slot=", "heartbeat=<unix time>") and deleted
    when it disconnects or exits. The widget only applies unlocks while the heartbeat
    keeps changing and the seed matches the unlocks file.
"""

from __future__ import annotations

import os
import re
import time
from pathlib import Path

from .data import LOCATIONS, UNLOCKS

INFOLOG_NAME = "infolog.txt"
UNLOCKS_FILE = Path("archipelago") / "received_unlocks.txt"
SESSION_FILE = Path("archipelago") / "session.txt"
CHECKS_FILE = Path("archipelago") / "checks.txt"

CHECK_RE = re.compile(r"\[AP_CHECK\] (.+?)\s*$")
HEAD_BYTES = 256  # compared between polls to notice BAR starting a fresh infolog

LOCATION_NAME_TO_ID: dict[str, int] = {loc.name: loc.ap_id for loc in LOCATIONS.values()}
ITEM_ID_TO_UNLOCK_KEY: dict[int, str] = {unlock.ap_id: key for key, unlock in UNLOCKS.items()}


class InfologTail:
    """Follows infolog.txt and returns the [AP_CHECK] location names added since the last poll.

    BAR rewrites infolog.txt every launch, so a shrinking file or a changed first few
    hundred bytes means a new log, and reading starts again from the top.
    """

    def __init__(self, path: Path, from_start: bool = False):
        self.path = Path(path)
        self.pos = 0
        self.head = b""
        self.partial = b""
        if not from_start:
            self._skip_existing()

    def _skip_existing(self) -> None:
        # Checks from before the client started may belong to another seed. Any
        # check skipped here fires again the next time it happens in a match.
        try:
            with self.path.open("rb") as f:
                self.head = f.read(HEAD_BYTES)
                f.seek(0, os.SEEK_END)
                self.pos = f.tell()
        except FileNotFoundError:
            pass

    def _restart(self) -> None:
        self.pos = 0
        self.head = b""
        self.partial = b""

    def poll(self) -> list[str]:
        try:
            with self.path.open("rb") as f:
                head = f.read(HEAD_BYTES)
                f.seek(0, os.SEEK_END)
                size = f.tell()
                if size < self.pos or head[: len(self.head)] != self.head:
                    self._restart()
                self.head = head
                if size == self.pos:
                    return []
                f.seek(self.pos)
                data = f.read()
                self.pos += len(data)
        except FileNotFoundError:
            self._restart()
            return []

        lines = (self.partial + data).split(b"\n")
        self.partial = lines.pop()  # incomplete last line, finished next poll
        names = []
        for raw in lines:
            match = CHECK_RE.search(raw.decode("utf-8", errors="replace"))
            if match:
                names.append(match[1])
        return names


def unlock_keys_for(item_ids: list[int]) -> tuple[list[str], list[int]]:
    """Map received item ids to APUnlock keys. Returns (keys, unknown ids)."""
    keys, unknown = [], []
    for item_id in item_ids:
        key = ITEM_ID_TO_UNLOCK_KEY.get(item_id)
        if key is None:
            unknown.append(item_id)
        else:
            keys.append(key)
    return keys, unknown


def _write_atomic(path: Path, text: str) -> bool:
    """Replace `path` in one step so the widget never reads half a file.

    Returns False if the file was busy (e.g. mid-read by the game); retry later.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(text, encoding="utf-8", newline="\n")
    try:
        os.replace(tmp, path)
    except PermissionError:
        return False
    return True


def read_unlocks_seed(data_dir: Path) -> str | None:
    """The seed the unlocks file was written for, or None if there's no file or header."""
    try:
        with (Path(data_dir) / UNLOCKS_FILE).open(encoding="utf-8") as f:
            first = f.readline().strip()
    except FileNotFoundError:
        return None
    return first[len("seed="):] if first.startswith("seed=") else None


def reset_unlocks_for_seed(data_dir: Path, seed: str) -> bool:
    """Start an empty unlocks file if the current one belongs to a different seed.

    A file for the same seed is left alone, so reconnecting mid-match doesn't make
    the widget resend (and re-grant) everything.
    """
    if read_unlocks_seed(data_dir) == seed:
        return False
    write_unlocks(data_dir, seed, [])
    return True


def write_unlocks(data_dir: Path, seed: str, keys: list[str]) -> bool:
    lines = [f"seed={seed}"] + keys
    return _write_atomic(Path(data_dir) / UNLOCKS_FILE, "".join(f"{line}\n" for line in lines))


def write_session(data_dir: Path, seed: str, slot: str) -> bool:
    text = f"seed={seed}\nslot={slot}\nheartbeat={int(time.time())}\n"
    return _write_atomic(Path(data_dir) / SESSION_FILE, text)


def clear_session(data_dir: Path) -> None:
    try:
        (Path(data_dir) / SESSION_FILE).unlink()
    except (FileNotFoundError, PermissionError):
        pass  # a stale file stops counting as active once its heartbeat stops changing
