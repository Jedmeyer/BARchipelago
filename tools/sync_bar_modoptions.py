"""Copy BAR's modoptions.lua into the mod root.

The BAR lobby loads only the BARchipelago archive (not the BAR archive it depends
on) when it reads game options for the skirmish screen, so the mod has to carry
its own modoptions.lua. In game, ours also shadows BAR's, so it should match the
BAR version you play against. Re-run this after BAR updates.

Usage:
    python tools/sync_bar_modoptions.py              # from BAR's GitHub (master)
    python tools/sync_bar_modoptions.py <ref>        # a branch, tag or commit
    python tools/sync_bar_modoptions.py --file PATH  # from a local copy
"""

import sys
import urllib.request
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
TARGET = REPO_ROOT / "modoptions.lua"
URL = "https://raw.githubusercontent.com/beyond-all-reason/Beyond-All-Reason/{ref}/modoptions.lua"


def main(argv):
    if len(argv) >= 2 and argv[0] == "--file":
        source = argv[1]
        text = Path(source).read_text(encoding="utf-8")
    else:
        ref = argv[0] if argv else "master"
        source = URL.format(ref=ref)
        with urllib.request.urlopen(source, timeout=30) as response:
            text = response.read().decode("utf-8")

    if "return options" not in text:
        raise SystemExit(f"{source} doesn't look like BAR's modoptions.lua")

    header = (
        "-- Copied from Beyond All Reason by tools/sync_bar_modoptions.py; don't edit by hand.\n"
        f"-- Source: {source}\n"
    )
    TARGET.write_text(header + text, encoding="utf-8", newline="\n")
    print(f"Wrote {TARGET} ({text.count(chr(10)) + 1} lines) from {source}")


if __name__ == "__main__":
    main(sys.argv[1:])
