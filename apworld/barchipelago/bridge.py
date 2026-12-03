"""Game-side plumbing for the BAR client: reading checks from infolog.txt and writing
received unlocks for the relay widget. No Archipelago imports, so it can be tested alone.

Protocol (must match luaui/widgets/archipelago_relay.lua):
  * Checks: the mod echoes "[AP_CHECK] <location name>" to <data dir>/infolog.txt.
  * Unlocks: <data dir>/archipelago/received_unlocks.txt holds every unlock received
    so far as APUnlock enum keys, one per line, in the order received. The widget
    forwards lines it hasn't sent yet this match.
"""

from __future__ import annotations

import os
import re
from pathlib import Path

from .data import LOCATIONS, UNLOCKS

INFOLOG_NAME = "infolog.txt"
UNLOCKS_FILE = Path("archipelago") / "received_unlocks.txt"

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


def ensure_unlocks_file(data_dir: Path) -> None:
    """Create an empty unlocks file if there isn't one yet; never touches an existing one."""
    path = Path(data_dir) / UNLOCKS_FILE
    if not path.exists():
        write_unlocks(data_dir, [])


def write_unlocks(data_dir: Path, keys: list[str]) -> bool:
    """Replace the unlocks file in one step so the widget never reads half a file.

    Returns False if the file was busy (e.g. mid-read by the game); retry later.
    """
    path = Path(data_dir) / UNLOCKS_FILE
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text("".join(f"{key}\n" for key in keys), encoding="utf-8", newline="\n")
    try:
        os.replace(tmp, path)
    except PermissionError:
        return False
    return True
