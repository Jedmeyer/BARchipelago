"""Build build/barchipelago.apworld from apworld/barchipelago.

An .apworld is a zip whose root holds the world's package folder. This regenerates
data.py from the Lua enums first, so the build always matches the mod.

    py tools/build_apworld.py
"""

from __future__ import annotations

import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACKAGE = ROOT / "apworld" / "barchipelago"
OUT = ROOT / "build" / "barchipelago.apworld"
SKIP_DIRS = {"__pycache__"}


def main() -> int:
    generated = subprocess.run([sys.executable, str(ROOT / "tools" / "gen_apworld_data.py")])
    if generated.returncode != 0:
        return generated.returncode

    OUT.parent.mkdir(exist_ok=True)
    count = 0
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(PACKAGE.rglob("*")):
            if path.is_dir() or SKIP_DIRS & set(path.relative_to(PACKAGE).parts):
                continue
            # Forward slashes and the package folder at the root, as Archipelago expects
            zf.write(path, path.relative_to(PACKAGE.parent).as_posix())
            count += 1
    print(f"Wrote {OUT.relative_to(ROOT)} ({count} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
