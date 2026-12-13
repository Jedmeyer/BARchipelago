"""Match setup for the client's Match Setup tab: the lobby, written as a BAR start script.

Plain Python with no Kivy, so the UI (match_ui.py) stays thin and this part can be tested
on its own. It covers:
  * MatchSetup / Slot: who plays, on which side, on which map
  * render_script / parse_script: to and from a start script (script.txt)
  * LobbyPreset / read_presets / apply_preset: Chobby's saved lobby presets (JSON)
  * JoinSetup / render_join_script / parse_join_script: the short script that joins someone
    else's game (client_script.txt)
  * list_maps / list_games / list_ais: what's installed in BAR's data folder
"""

from __future__ import annotations

import json
import re
import zipfile
from dataclasses import dataclass, field
from pathlib import Path

SIDES = ("Armada", "Cortex", "Legion")
START_POSITIONS = {"Fixed": 0, "Random": 1, "Choose in game": 2}
DEFAULT_PORT = 8452
DEFAULT_AI = ("BARb", "stable")
MAX_ALLY_TEAMS = 16
BAD_NAME_CHARS = set("[]{};=\r\n")


# --------------------------------------------------------------------------------------
# The lobby
# --------------------------------------------------------------------------------------

@dataclass
class Slot:
    """One commander: a player, or an AI. `ally_team` is the 0-based side it fights on."""
    name: str
    ally_team: int = 0
    side: str = "Armada"
    is_ai: bool = False
    ai: str = DEFAULT_AI[0]
    ai_version: str = DEFAULT_AI[1]


@dataclass
class MatchSetup:
    game_type: str = ""
    map_name: str = ""
    online: bool = False         # host for other machines (UDP port) or play alone
    port: int = DEFAULT_PORT
    start_pos_type: int = START_POSITIONS["Choose in game"]
    slots: list[Slot] = field(default_factory=list)
    modoptions: dict[str, str] = field(default_factory=dict)  # kept from a loaded script
    # start box per ally team (the 0-based team the tab shows), as map fractions
    # (left, top, right, bottom); used when start positions are "Choose in game"
    start_boxes: dict[int, tuple[float, float, float, float]] = field(default_factory=dict)

    @property
    def players(self) -> list[Slot]:
        return [s for s in self.slots if not s.is_ai]

    @property
    def ais(self) -> list[Slot]:
        return [s for s in self.slots if s.is_ai]

    def problems(self) -> list[str]:
        """Reasons this setup can't be written; empty when it's fine."""
        found = []
        if not self.game_type.strip():
            found.append("Pick a game version.")
        if not self.map_name.strip():
            found.append("Pick a map.")
        if not self.players:
            found.append("Add at least one player; the first one is you.")
        names = [s.name.strip() for s in self.slots]
        for name in names:
            if not name:
                found.append("Every player and AI needs a name.")
                break
        for name in names:
            if BAD_NAME_CHARS & set(name):
                found.append(f"{name!r}: names can't contain [ ] {{ }} ; or =")
        seen = set()
        for name in names:
            if name and name.lower() in seen:
                found.append(f"{name!r} is used twice.")
            seen.add(name.lower())
        for s in self.slots:
            if not 0 <= s.ally_team < MAX_ALLY_TEAMS:
                found.append(f"{s.name}: team must be 1 to {MAX_ALLY_TEAMS}.")
        if self.online and not 0 < self.port < 65536:
            found.append("Port must be between 1 and 65535.")
        return found

    def summary(self) -> str:
        """E.g. "2v2 on Shallow Straits v1.0.1" or "4-way FFA"."""
        sizes: dict[int, int] = {}
        for s in self.slots:
            sizes[s.ally_team] = sizes.get(s.ally_team, 0) + 1
        if not sizes:
            return "empty lobby"
        if len(sizes) > 2 and all(n == 1 for n in sizes.values()):
            shape = f"{len(sizes)}-way FFA"
        else:
            shape = "v".join(str(sizes[t]) for t in sorted(sizes))
        return f"{shape} on {self.map_name}" if self.map_name else shape


def fill_with_ai(setup: MatchSetup, per_team: int, teams: int = 2,
                 ai: tuple[str, str] = DEFAULT_AI) -> int:
    """Add AIs until each of the first `teams` ally teams has `per_team` commanders.
    Returns how many were added."""
    taken = {s.name.lower() for s in setup.slots}
    added = 0
    for team in range(teams):
        count = sum(1 for s in setup.slots if s.ally_team == team)
        while count < per_team:
            number = 1
            while f"{ai[0]} {number}".lower() in taken:
                number += 1
            name = f"{ai[0]} {number}"
            taken.add(name.lower())
            side = SIDES[(count + team) % 2]  # mix Armada and Cortex
            setup.slots.append(Slot(name, team, side, True, ai[0], ai[1]))
            count += 1
            added += 1
    return added


# --------------------------------------------------------------------------------------
# Start scripts
# --------------------------------------------------------------------------------------

START_RECT_KEYS = ("StartRectLeft", "StartRectTop", "StartRectRight", "StartRectBottom")


def render_script(setup: MatchSetup) -> str:
    """The start script for the host (the first player). Raises ValueError if the setup
    has problems()."""
    issues = setup.problems()
    if issues:
        raise ValueError(" ".join(issues))

    players, ais = setup.players, setup.ais
    ordered = players + ais  # team numbers: players first, then AIs
    # Ally teams must be numbered 0..n-1 with no gaps
    used = sorted({s.ally_team for s in ordered})
    ally_index = {team: i for i, team in enumerate(used)}

    lines = ["[GAME]", "{"]

    def put(key: str, value: object, indent: int = 1) -> None:
        lines.append("\t" * indent + f"{key}={value};")

    def open_block(name: str, indent: int = 1) -> None:
        lines.extend(["\t" * indent + f"[{name}]", "\t" * indent + "{"])

    def close_block(indent: int = 1) -> None:
        lines.extend(["\t" * indent + "}", ""])

    put("GameType", setup.game_type.strip())
    put("MapName", setup.map_name.strip())
    put("IsHost", 1)
    put("HostIP", "" if setup.online else "127.0.0.1")
    put("HostPort", setup.port if setup.online else 0)
    put("MyPlayerName", players[0].name.strip())
    put("StartPosType", setup.start_pos_type)
    lines.append("")

    open_block("MODOPTIONS")
    for key, value in setup.modoptions.items():
        put(key, value, 2)
    close_block()

    for i, s in enumerate(players):
        open_block(f"PLAYER{i}")
        put("Name", s.name.strip(), 2)
        put("Team", i, 2)
        put("Spectator", 0, 2)
        close_block()

    for i, s in enumerate(ais):
        open_block(f"AI{i}")
        put("Name", s.name.strip(), 2)
        put("ShortName", s.ai.strip(), 2)
        if s.ai_version.strip():
            put("Version", s.ai_version.strip(), 2)
        put("Team", len(players) + i, 2)
        put("Host", 0, 2)  # AIs run on the host's machine
        close_block()

    for team, s in enumerate(ordered):
        open_block(f"TEAM{team}")
        put("TeamLeader", team if not s.is_ai else 0, 2)
        put("AllyTeam", ally_index[s.ally_team], 2)
        put("Side", s.side, 2)
        close_block()

    for i, team in enumerate(used):
        open_block(f"ALLYTEAM{i}")
        put("NumAllies", 0, 2)
        box = setup.start_boxes.get(team)
        if box:
            for key, value in zip(START_RECT_KEYS, box):
                put(key, f"{value:g}", 2)
        close_block()

    lines[-1:] = ["}"]  # drop the last blank line
    return "\n".join(lines) + "\n"


@dataclass
class LobbyPreset:
    """One of Chobby's saved lobby presets: map, modoptions and start boxes."""
    name: str
    map_name: str = ""
    modoptions: dict[str, str] = field(default_factory=dict)
    start_boxes: list[tuple[float, float, float, float]] = field(default_factory=list)
    skipped: list[str] = field(default_factory=list)  # options a start script can't hold


def read_presets(text: str) -> list[LobbyPreset]:
    """Presets from Chobby's JSON: {"name": {"Map": ..., "Modoptions": {...},
    "Start Boxes": [{"left": 0, "top": 0, "right": 60, "bottom": 60}, ...]}, ...}.
    Also takes a single preset without the name around it. Raises ValueError on bad input."""
    try:
        data = json.loads(text)
    except json.JSONDecodeError as e:
        raise ValueError(f"not valid JSON ({e.msg}, line {e.lineno})") from None
    if not isinstance(data, dict):
        raise ValueError("expected a JSON object of presets")
    if "Modoptions" in data or "Map" in data:
        data = {"preset": data}
    presets = []
    for name, raw in data.items():
        if not isinstance(raw, dict):
            continue
        preset = LobbyPreset(name, str(raw.get("Map") or "").strip())
        for key, value in (raw.get("Modoptions") or {}).items():
            value = ("1" if value else "0") if isinstance(value, bool) else str(value)
            if value == "":
                continue  # empty means unset
            if BAD_NAME_CHARS & set(key + value):
                preset.skipped.append(key)
                continue
            preset.modoptions[key.lower()] = value
        for box in raw.get("Start Boxes") or []:
            try:  # Chobby measures boxes from 0 to 200
                preset.start_boxes.append(tuple(float(box[k]) / 200 for k in ("left", "top", "right", "bottom")))
            except (KeyError, TypeError, ValueError):
                continue
        presets.append(preset)
    if not presets:
        raise ValueError("no presets found")
    return presets


def apply_preset(setup: MatchSetup, preset: LobbyPreset) -> None:
    """Take the preset's map, modoptions and start boxes (replacing the current ones)."""
    if preset.map_name:
        setup.map_name = preset.map_name
    setup.modoptions = dict(preset.modoptions)
    setup.start_boxes = dict(enumerate(preset.start_boxes))
    if preset.start_boxes:
        setup.start_pos_type = START_POSITIONS["Choose in game"]


@dataclass
class JoinSetup:
    """Joining someone else's game: the host sends map, players and game, so the script only
    says where the host is and who you are."""
    host: str = ""
    port: int = DEFAULT_PORT
    name: str = ""
    password: str = ""

    def set_address(self, text: str) -> None:
        """Take "host" or "host:port" (as people tend to paste it)."""
        text = text.strip()
        host, sep, port = text.rpartition(":")
        if sep and port.isdigit() and host and not host.endswith(":"):  # not a bare IPv6 address
            self.host, self.port = host.strip("[]"), int(port)
        else:
            self.host = text

    def problems(self) -> list[str]:
        found = []
        if not self.host:
            found.append("Type the host's address (their public IP, Tailscale IP or host name).")
        elif any(c in BAD_NAME_CHARS or c.isspace() for c in self.host):
            found.append("The host address can't contain spaces or any of [ ] { } ; =")
        if not 1 <= self.port <= 65535:
            found.append("The port must be a number from 1 to 65535.")
        if not self.name.strip():
            found.append("Type your player name: the one the host put in their script.")
        elif any(c in BAD_NAME_CHARS for c in self.name):
            found.append("Your name can't contain any of [ ] { } ; =")
        if any(c in BAD_NAME_CHARS for c in self.password):
            found.append("The password can't contain any of [ ] { } ; =")
        return found


def render_join_script(join: JoinSetup) -> str:
    """The short script that joins a host (often saved as client_script.txt)."""
    if problems := join.problems():
        raise ValueError("; ".join(problems))
    lines = [f"HostIP={join.host};", f"HostPort={join.port};", "IsHost=0;", f"MyPlayerName={join.name.strip()};"]
    if join.password:
        lines.append(f"MyPasswd={join.password};")
    return "[GAME]\n{\n" + "".join(f"\t{line}\n" for line in lines) + "}\n"


def parse_join_script(text: str) -> JoinSetup | None:
    """A join script back into a JoinSetup; None if the text is a host script or not a script."""
    game = parse_tdf(text).get("game", {})
    if not game or "player0" in game or str(game.get("ishost", "0")).strip() != "0":
        return None
    return JoinSetup(host=game.get("hostip", "").strip(), port=_int(game.get("hostport", DEFAULT_PORT)),
                     name=game.get("myplayername", "").strip(), password=game.get("mypasswd", ""))


_TDF_TOKEN = re.compile(r"\[([^\]]*)\]|(\{)|(\})|([^=;{}\[\]\s][^=;{}\[\]]*?)\s*=\s*([^;]*);", re.S)


def parse_tdf(text: str) -> dict:
    """A start script as nested dicts, with lowercase section and key names."""
    text = re.sub(r"//[^\n]*", "", text)
    root: dict = {}
    stack = [root]
    pending: str | None = None
    for m in _TDF_TOKEN.finditer(text):
        section, opened, closed, key, value = m.groups()
        if section is not None:
            pending = section.strip().lower()
        elif opened:
            block: dict = {}
            stack[-1][pending or ""] = block
            stack.append(block)
            pending = None
        elif closed:
            if len(stack) > 1:
                stack.pop()
        elif key is not None:
            stack[-1][key.strip().lower()] = value.strip()
    return root


def _int(value: object, default: int = 0) -> int:
    try:
        return int(str(value).strip())
    except (TypeError, ValueError):
        return default


def parse_script(text: str) -> MatchSetup:
    """A start script back into a MatchSetup, as far as the tab can show it."""
    game = parse_tdf(text).get("game", {})
    teams = {_int(k[4:]): v for k, v in game.items() if k.startswith("team") and isinstance(v, dict)}

    def section(prefix: str) -> list[dict]:
        found = [(_int(k[len(prefix):]), v) for k, v in game.items()
                 if k.startswith(prefix) and k[len(prefix):].isdigit() and isinstance(v, dict)]
        return [v for _, v in sorted(found, key=lambda kv: kv[0])]

    def side_and_ally(team_id: int) -> tuple[str, int]:
        team = teams.get(team_id, {})
        side = team.get("side", "Armada")
        return (side if side in SIDES else side.title()), _int(team.get("allyteam"))

    setup = MatchSetup(
        game_type=game.get("gametype", ""),
        map_name=game.get("mapname", ""),
        start_pos_type=_int(game.get("startpostype"), START_POSITIONS["Choose in game"]),
        modoptions=dict(game.get("modoptions", {})),
    )
    for i, ally in enumerate(section("allyteam")):
        box = [ally.get(k.lower()) for k in START_RECT_KEYS]
        if all(v is not None for v in box):
            try:
                setup.start_boxes[i] = tuple(float(v) for v in box)
            except ValueError:
                pass
    host_ip = game.get("hostip", "127.0.0.1").strip()
    port = _int(game.get("hostport"))
    setup.online = port != 0 and host_ip not in ("127.0.0.1", "localhost")
    setup.port = port or DEFAULT_PORT

    me = game.get("myplayername", "")
    players = [p for p in section("player") if _int(p.get("spectator")) == 0]
    players.sort(key=lambda p: p.get("name") != me)  # the host first
    for p in players:
        side, ally = side_and_ally(_int(p.get("team")))
        setup.slots.append(Slot(p.get("name", ""), ally, side))
    for a in section("ai"):
        side, ally = side_and_ally(_int(a.get("team")))
        setup.slots.append(Slot(a.get("name", ""), ally, side, True,
                                a.get("shortname", DEFAULT_AI[0]), a.get("version", "")))
    return setup


# --------------------------------------------------------------------------------------
# What's installed
# --------------------------------------------------------------------------------------

@dataclass(frozen=True)
class MapEntry:
    name: str            # what MapName= needs, e.g. "Shallow Straits v1.0.1"
    file: str            # e.g. "shallow_straits_v1.0.1.sd7"
    guessed: bool = False  # name worked out from the file name; may not match exactly


MAP_SUFFIXES = (".sd7", ".sdz", ".sdd")


def _lua_value(text: str, i: int):
    """Parse one Lua literal (table, string, number, boolean, nil) starting at text[i].
    Returns (value, next index). Enough for the engine's archive cache."""
    n = len(text)

    def skip(j: int) -> int:
        while j < n:
            if text[j].isspace():
                j += 1
            elif text.startswith("--", j):
                end = text.find("\n", j)
                j = n if end < 0 else end + 1
            else:
                break
        return j

    i = skip(i)
    ch = text[i]
    if ch == "{":
        items: dict = {}
        array: list = []
        i += 1
        while True:
            i = skip(i)
            if text[i] == "}":
                if items and array:
                    return {**dict(enumerate(array, 1)), **items}, i + 1
                return (array if array else items), i + 1
            key = None
            m = re.match(r"([A-Za-z_]\w*)\s*=(?!=)", text[i:i + 200])
            if m:
                key, i = m.group(1), i + m.end()
            elif text[i] == "[":
                key, i = _lua_value(text, i + 1)
                i = skip(i)
                i = text.index("]", i) + 1
                i = text.index("=", i) + 1
            value, i = _lua_value(text, i)
            if key is None:
                array.append(value)
            else:
                items[key] = value
            i = skip(i)
            if text[i] in ",;":
                i += 1
    if ch in "\"'":
        out, j = [], i + 1
        while text[j] != ch:
            if text[j] == "\\":
                j += 1
                esc = text[j]
                if esc.isdigit():
                    digits = re.match(r"\d{1,3}", text[j:]).group()
                    out.append(chr(int(digits)))
                    j += len(digits)
                    continue
                out.append({"n": "\n", "t": "\t", "r": "\r"}.get(esc, esc))
            else:
                out.append(text[j])
            j += 1
        return "".join(out), j + 1
    m = re.match(r"-?(?:0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?)", text[i:])
    if m:
        token = m.group()
        number = int(token, 16) if "x" in token.lower() else (float(token) if any(c in token for c in ".eE") else int(token))
        return number, i + m.end()
    for word, value in (("true", True), ("false", False), ("nil", None)):
        if text.startswith(word, i):
            return value, i + len(word)
    raise ValueError(f"unexpected {text[i:i + 20]!r} at {i}")


def read_archive_cache(data_dir: Path) -> list[dict]:
    """The engine's list of every archive it has scanned (cache/ArchiveCache*.lua), or []."""
    caches = sorted((data_dir / "cache").glob("ArchiveCache*.lua"), key=lambda p: p.stat().st_mtime)
    for cache in reversed(caches):
        try:
            text = cache.read_text(encoding="utf-8", errors="replace")
            value, _ = _lua_value(text, text.index("{"))
            archives = value.get("archives", []) if isinstance(value, dict) else []
            if isinstance(archives, dict):
                archives = [archives[k] for k in sorted(archives)]
            return [a for a in archives if isinstance(a, dict)]
        except (OSError, ValueError, IndexError, KeyError, AttributeError):
            continue
    return []


def _archive_name(info_text: str) -> str | None:
    """`name` plus `version` from a mapinfo.lua or modinfo.lua, the way the engine names
    archives ("Shallow Straits" + "v1.0.1")."""
    name = re.search(r"""\bname\s*=\s*(["'])(.*?)\1""", info_text)
    if not name:
        return None
    version = re.search(r"""\bversion\s*=\s*(["'])(.*?)\1""", info_text)
    full = name.group(2).strip()
    if version and version.group(2).strip() and not full.endswith(version.group(2).strip()):
        full += " " + version.group(2).strip()
    return full


def _read_info(archive: Path, info_name: str) -> str | None:
    """The text of mapinfo.lua / modinfo.lua at the root of an .sdz or .sdd archive."""
    try:
        if archive.is_dir():
            path = archive / info_name
            return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else None
        if archive.suffix.lower() == ".sdz":
            with zipfile.ZipFile(archive) as z:
                for entry in z.namelist():
                    if entry.lower() == info_name:
                        return z.read(entry).decode("utf-8", errors="replace")
    except (OSError, zipfile.BadZipFile, KeyError):
        pass
    return None  # .sd7 (7-Zip) can't be read without extra libraries


def _guess_map_name(file_name: str) -> str:
    # "shallow_straits_v1.0.1.sd7" -> "Shallow Straits v1.0.1"
    words = Path(file_name).stem.replace("_", " ").split()
    return " ".join(w if re.match(r"v?\d", w) else w[:1].upper() + w[1:] for w in words)


def list_maps(data_dir: Path) -> list[MapEntry]:
    """Every map in <data folder>/maps, by the name a start script needs."""
    maps_dir = data_dir / "maps"
    if not maps_dir.is_dir():
        return []
    cached = {}
    for a in read_archive_cache(data_dir):
        data = a.get("archivedata", {})
        if isinstance(data, dict) and data.get("modtype") == 3 and a.get("name"):
            cached[str(a["name"]).lower()] = str(data.get("name", "")).strip()
    found = []
    for path in maps_dir.iterdir():
        if path.suffix.lower() not in MAP_SUFFIXES:
            continue
        name = cached.get(path.name.lower())
        guessed = False
        if not name:
            info = _read_info(path, "mapinfo.lua")
            name = _archive_name(info) if info else None
        if not name:
            name, guessed = _guess_map_name(path.name), True
        found.append(MapEntry(name, path.name, guessed))
    return sorted(found, key=lambda m: m.name.lower())


def list_games(data_dir: Path, contains: str = "barchipelago") -> list[str]:
    """Installed games whose name contains `contains`, newest version last."""
    names = set()
    games_dir = data_dir / "games"
    if games_dir.is_dir():
        for path in games_dir.iterdir():
            if path.suffix.lower() in (".sdz", ".sdd"):
                info = _read_info(path, "modinfo.lua")
                name = _archive_name(info) if info else None
                if name and contains in name.lower():
                    names.add(name)
    for a in read_archive_cache(data_dir):
        data = a.get("archivedata", {})
        if isinstance(data, dict) and data.get("modtype") == 1:
            name = str(data.get("name", "")).strip()
            if name and contains in name.lower():
                names.add(name)
    key = lambda s: [int(p) if p.isdigit() else p.lower() for p in re.split(r"(\d+)", s)]
    return sorted(names, key=key)


def list_ais(engine_dir: Path | None) -> list[tuple[str, str]]:
    """(ShortName, Version) of every skirmish AI that ships with an engine."""
    found = set()
    if engine_dir:
        skirmish = engine_dir / "AI" / "Skirmish"
        if skirmish.is_dir():
            for ai in skirmish.iterdir():
                if ai.is_dir():
                    for version in ai.iterdir():
                        if (version / "AIInfo.lua").is_file():
                            found.add((ai.name, version.name))
    found.add(DEFAULT_AI)
    return sorted(found, key=lambda av: (av != DEFAULT_AI, av[0].lower(), av[1]))
