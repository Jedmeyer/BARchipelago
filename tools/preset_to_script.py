"""Turn a Chobby lobby preset (JSON) into the parts of a BAR start script.

    python tools/preset_to_script.py <preset.json> [preset name] [-o out.txt]

Prints, for one preset:
  * the [MODOPTIONS] block (empty options are left out: BAR treats them as unset)
  * the map name
  * one [ALLYTEAMn] block per start box, as fractions of the map (Chobby stores 0-200)

With several presets in the file, name the one you want; with one, it's picked for you.
"""

from __future__ import annotations

import argparse
import json
import sys

BAD = set("[]{};=\r\n")


def tdf_value(value: object) -> str:
    if isinstance(value, bool):
        return "1" if value else "0"
    return str(value)


def modoptions_block(options: dict, indent: str = "\t") -> str:
    lines, skipped = [], []
    for key in sorted(options, key=str.lower):
        value = tdf_value(options[key])
        if value == "":
            continue
        if any(c in BAD for c in key + value):
            skipped.append(key)
            continue
        lines.append(f"{indent}\t{key.lower()}={value};")
    if skipped:
        print(f"// left out (characters a start script can't hold): {', '.join(skipped)}", file=sys.stderr)
    return f"{indent}[MODOPTIONS]\n{indent}{{\n" + "\n".join(lines) + f"\n{indent}}}"


def allyteam_blocks(boxes: list[dict], indent: str = "\t") -> str:
    out = []
    for i, box in enumerate(boxes):
        def frac(side: str) -> str:
            return f"{box[side] / 200:g}"
        out.append(
            f"{indent}[ALLYTEAM{i}]\n{indent}{{\n"
            f"{indent}\tNumAllies=0;\n"
            f"{indent}\tStartRectLeft={frac('left')};\n"
            f"{indent}\tStartRectTop={frac('top')};\n"
            f"{indent}\tStartRectRight={frac('right')};\n"
            f"{indent}\tStartRectBottom={frac('bottom')};\n"
            f"{indent}}}"
        )
    return "\n".join(out)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("preset_file")
    parser.add_argument("name", nargs="?", help="which preset, if the file has several")
    parser.add_argument("-o", "--out", help="write here instead of printing")
    args = parser.parse_args()

    with open(args.preset_file, encoding="utf-8") as f:
        presets = json.load(f)
    if "Modoptions" in presets:  # a single preset, not wrapped in a name
        presets = {"preset": presets}
    if args.name:
        preset = presets[args.name]
    elif len(presets) == 1:
        preset = next(iter(presets.values()))
    else:
        sys.exit(f"Several presets in the file; pick one of: {', '.join(presets)}")

    parts = [modoptions_block(preset.get("Modoptions", {}))]
    if preset.get("Map"):
        parts.insert(0, f"\t// map: MapName={preset['Map']};")
    if preset.get("Start Boxes"):
        parts.append("\t// start boxes (one ally team each)\n" + allyteam_blocks(preset["Start Boxes"]))
    text = "\n".join(parts) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(f"Wrote {args.out}")
    else:
        print(text, end="")


if __name__ == "__main__":
    main()
