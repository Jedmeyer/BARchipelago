"""Build build/barchipelago.apworld from apworld/barchipelago.

An .apworld is a zip whose root holds the world's package folder plus an
archipelago.json manifest. This regenerates data.py from the Lua enums first, so the
build always matches the mod.

    py tools/build_apworld.py
"""

from __future__ import annotations

import json
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACKAGE = ROOT / "apworld" / "barchipelago"
OUT = ROOT / "build" / "barchipelago.apworld"
SKIP_DIRS = {"__pycache__"}
MANIFEST = "archipelago.json"

# Container format numbers Archipelago's own "Build APWorlds" adds to the manifest
# (APWorldContainer in worlds/Files.py). Without compatible_version the loader logs
# "Invalid or missing manifest file" and Archipelago 0.7.0 refuses the apworld.
CONTAINER_VERSION = 7


def main() -> int:
    generated = subprocess.run([sys.executable, str(ROOT / "tools" / "gen_apworld_data.py")])
    if generated.returncode != 0:
        return generated.returncode

    manifest = json.loads((PACKAGE / MANIFEST).read_text(encoding="utf-8"))
    manifest["version"] = CONTAINER_VERSION
    manifest["compatible_version"] = CONTAINER_VERSION

    OUT.parent.mkdir(exist_ok=True)
    count = 0
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zf:
        # Manifest at the zip root, where Archipelago's loader looks first
        zf.writestr(MANIFEST, json.dumps(manifest, indent=4))
        for path in sorted(PACKAGE.rglob("*")):
            rel = path.relative_to(PACKAGE)
            if path.is_dir() or SKIP_DIRS & set(rel.parts) or rel.as_posix() == MANIFEST:
                continue
            # Forward slashes and the package folder at the root, as Archipelago expects
            zf.write(path, path.relative_to(PACKAGE.parent).as_posix())
            count += 1
    print(f"Wrote {OUT.relative_to(ROOT)} ({count} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
