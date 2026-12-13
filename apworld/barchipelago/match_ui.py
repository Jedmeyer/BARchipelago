"""The client's "Match Setup" tab: build a start script (map, players, AIs, teams), save it
to BAR's data folder and start the game with it.

The lobby itself lives in match_setup.MatchSetup; this file only shows and edits it.
Only imported when the client runs with its window (client.py, run_gui).
"""

from __future__ import annotations

from pathlib import Path
from typing import TYPE_CHECKING, Callable

from kivy.metrics import dp
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.checkbox import CheckBox
from kivy.uix.label import Label
from kivy.uix.scrollview import ScrollView
from kivy.uix.spinner import Spinner
from kivy.uix.textinput import TextInput

from .launcher import pick_engine, start_engine
from .match_setup import (
    DEFAULT_AI,
    MAX_ALLY_TEAMS,
    SIDES,
    JoinSetup,
    LobbyPreset,
    apply_preset,
    START_POSITIONS,
    MapEntry,
    MatchSetup,
    Slot,
    fill_with_ai,
    list_ais,
    list_games,
    list_maps,
    parse_join_script,
    parse_script,
    read_presets,
    render_join_script,
    render_script,
)

if TYPE_CHECKING:
    from .client import BARContext

ROW_HEIGHT = dp(36)
TEAM_LABELS = [f"Team {i + 1}" for i in range(MAX_ALLY_TEAMS)]
DEFAULT_SCRIPT = "script.txt"
DEFAULT_JOIN_SCRIPT = "client_script.txt"


def _text_color() -> tuple:
    """The theme's text color, so labels stay readable in light and dark themes."""
    try:
        from kivy.app import App

        color = App.get_running_app().theme_cls.onSurfaceColor
        return tuple(color)
    except Exception:
        return (1, 1, 1, 1)


def label(text: str, width: float | None = None, bold: bool = False) -> Label:
    widget = Label(text=text, color=_text_color(), bold=bold, halign="left", valign="middle",
                   size_hint_y=None, height=ROW_HEIGHT)
    if width is not None:
        widget.size_hint_x, widget.width = None, width
    widget.bind(size=lambda w, size: setattr(w, "text_size", size))
    return widget


def row(*widgets, height: float = ROW_HEIGHT) -> BoxLayout:
    box = BoxLayout(orientation="horizontal", size_hint_y=None, height=height, spacing=dp(6))
    for w in widgets:
        box.add_widget(w)
    return box


def button(text: str, on_press: Callable[[], None], width: float = dp(120)) -> Button:
    widget = Button(text=text, size_hint_x=None, width=width)
    widget.bind(on_release=lambda *_: on_press())
    return widget


def spinner(values: list[str], text: str, on_change: Callable[[str], None], width: float | None = None) -> Spinner:
    widget = Spinner(text=text, values=values, sync_height=True)
    if width is not None:
        widget.size_hint_x, widget.width = None, width
    widget.bind(text=lambda _, value: on_change(value))
    return widget


def text_input(text: str, on_change: Callable[[str], None], width: float | None = None, hint: str = "") -> TextInput:
    widget = TextInput(multiline=False, write_tab=False, hint_text=hint,
                       padding=[dp(6), dp(8), dp(6), dp(6)])
    widget.text = text  # after multiline=False, or long names get wrapped at the default width
    if width is not None:
        widget.size_hint_x, widget.width = None, width
    widget.bind(text=lambda _, value: on_change(value))
    return widget


class MatchSetupPanel(ScrollView):
    """The whole tab. `ctx` gives the data folder and the chosen engine version."""

    def __init__(self, ctx: BARContext, **kwargs):
        super().__init__(do_scroll_x=False, **kwargs)
        self.ctx = ctx
        self.setup = MatchSetup()
        self.maps: list[MapEntry] = []
        self.ais: list[tuple[str, str]] = [DEFAULT_AI]
        self.script_name = DEFAULT_SCRIPT
        self.join = JoinSetup()
        self.join_script_name = DEFAULT_JOIN_SCRIPT
        self.presets: list[LobbyPreset] = []
        self.preset_file: Path | None = None
        self._picking = False  # True while the tab fills the preset list itself

        self.body = BoxLayout(orientation="vertical", size_hint_y=None, spacing=dp(6),
                              padding=[dp(12), dp(10)])
        self.body.bind(minimum_height=self.body.setter("height"))
        self.add_widget(self.body)
        self._build()
        self.refresh_installed()
        self.load(quiet=True)
        self.load_join(quiet=True)

    # ---- layout ---------------------------------------------------------------------

    def _build(self) -> None:
        b = self.body
        self.game_spinner = spinner([], "", self._set_game)
        self.map_spinner = spinner([], "", self._set_map)
        b.add_widget(row(label("Game", dp(110)), self.game_spinner,
                         button("Refresh", self.refresh_installed, dp(90))))
        b.add_widget(row(label("Map", dp(110)), self.map_spinner))

        self.start_spinner = spinner(list(START_POSITIONS), "Choose in game", self._set_start, dp(170))
        self.online_box = CheckBox(size_hint_x=None, width=dp(32), color=_text_color())
        self.online_box.bind(active=lambda _, value: self._set_online(value))
        self.port_input = text_input("8452", self._set_port, dp(80))
        b.add_widget(row(label("Start positions", dp(110)), self.start_spinner,
                         self.online_box, label("Host for other players on UDP port"),
                         self.port_input))

        self.preset_file_label = label("No preset file chosen")
        self.preset_spinner = spinner([], "Pick a preset", self._pick_preset, dp(200))
        b.add_widget(row(label("Lobby preset", dp(110)), self.preset_file_label,
                         button("Browse...", self.browse_preset, dp(100)), self.preset_spinner,
                         button("Import", self.import_preset, dp(90))))
        self.options_label = label("")
        b.add_widget(row(label("", dp(110)), self.options_label,
                         button("Clear options", self.clear_options, dp(130))))

        b.add_widget(row(label("Players  (the first one is you)", bold=True),
                         button("Add player", self.add_player)))
        self.player_rows = BoxLayout(orientation="vertical", size_hint_y=None, spacing=dp(4))
        self.player_rows.bind(minimum_height=self.player_rows.setter("height"))
        b.add_widget(self.player_rows)

        self.fill_input = text_input("8", lambda _: None, dp(50))
        b.add_widget(row(label("AI", bold=True), button("Add AI", self.add_ai),
                         button("Fill teams 1 and 2 to", self.fill_ai, dp(170)), self.fill_input,
                         label("each", dp(40))))
        self.ai_rows = BoxLayout(orientation="vertical", size_hint_y=None, spacing=dp(4))
        self.ai_rows.bind(minimum_height=self.ai_rows.setter("height"))
        b.add_widget(self.ai_rows)

        self.summary_label = label("", bold=True)
        b.add_widget(self.summary_label)

        self.script_input = text_input(self.script_name, self._set_script_name, dp(220), "script.txt")
        b.add_widget(row(label("Start script", dp(110)), self.script_input,
                         button("Load", self.load, dp(80)), button("Save", self.save, dp(80)),
                         button("Save and launch", self.save_and_launch, dp(150))))

        b.add_widget(label("Or join another player's game  (they host and pick the map, players and AI)",
                           bold=True))
        self.join_host_input = text_input("", self._set_join_host, hint="Host's IP or address")
        # a pasted "host:port" fills the Port box; once you leave the box, show only the host
        self.join_host_input.bind(focus=lambda w, focused: focused or setattr(w, "text", self.join.host))
        self.join_port_input = text_input(str(self.join.port), self._set_join_port, dp(80))
        b.add_widget(row(label("Host", dp(110)), self.join_host_input, label("Port", dp(40)),
                         self.join_port_input))
        self.join_name_input = text_input("", self._set_join_name, hint="As written in the host's script")
        self.join_password_input = text_input("", self._set_join_password, dp(160), "Only if the host set one")
        self.join_password_input.password = True
        b.add_widget(row(label("Your name", dp(110)), self.join_name_input, label("Password", dp(70)),
                         self.join_password_input))
        self.join_script_input = text_input(self.join_script_name, self._set_join_script_name, dp(220),
                                            DEFAULT_JOIN_SCRIPT)
        b.add_widget(row(label("Join script", dp(110)), self.join_script_input,
                         button("Load", self.load_join, dp(80)), button("Save", self.save_join, dp(80)),
                         button("Save and join", self.save_and_join, dp(150))))

        self.status_label = Label(text="", color=_text_color(), halign="left", valign="top",
                                  size_hint_y=None, markup=True)
        self.status_label.bind(width=lambda w, width: setattr(w, "text_size", (width, None)),
                               texture_size=lambda w, size: setattr(w, "height", max(ROW_HEIGHT, size[1])))
        b.add_widget(self.status_label)

    def _slot_row(self, slot: Slot) -> BoxLayout:
        def set_name(value: str) -> None:
            slot.name = value
            self._changed()

        def set_team(value: str) -> None:
            slot.ally_team = TEAM_LABELS.index(value)
            self._changed()

        def set_side(value: str) -> None:
            slot.side = value
            self._changed()

        def set_ai(value: str) -> None:
            slot.ai, _, slot.ai_version = value.partition(" ")
            self._changed()

        def remove() -> None:
            self.setup.slots.remove(slot)
            self._rebuild_rows()

        widgets = [text_input(slot.name, set_name, hint="Name")]
        if slot.is_ai:
            choices = [f"{name} {version}".strip() for name, version in self.ais]
            current = f"{slot.ai} {slot.ai_version}".strip()
            if current not in choices:
                choices.append(current)
            widgets.append(spinner(choices, current, set_ai, dp(150)))
        widgets += [
            spinner(TEAM_LABELS, TEAM_LABELS[min(slot.ally_team, MAX_ALLY_TEAMS - 1)], set_team, dp(100)),
            spinner(list(SIDES), slot.side if slot.side in SIDES else SIDES[0], set_side, dp(100)),
            button("Remove", remove, dp(80)),
        ]
        return row(*widgets)

    def _rebuild_rows(self) -> None:
        self.player_rows.clear_widgets()
        self.ai_rows.clear_widgets()
        for slot in self.setup.slots:
            (self.ai_rows if slot.is_ai else self.player_rows).add_widget(self._slot_row(slot))
        self._changed()

    def _show_setup(self) -> None:
        """Copy the whole MatchSetup into the widgets (after loading or a fresh start)."""
        s = self.setup
        if s.game_type and s.game_type not in self.game_spinner.values:
            self.game_spinner.values = [*self.game_spinner.values, s.game_type]
        self.game_spinner.text = s.game_type
        names = [m.name for m in self.maps]
        if s.map_name and s.map_name not in names:
            self.map_spinner.values = [*self.map_spinner.values, s.map_name]
        self.map_spinner.text = s.map_name
        self.start_spinner.text = next((k for k, v in START_POSITIONS.items() if v == s.start_pos_type),
                                       "Choose in game")
        self.online_box.active = s.online
        self.port_input.text = str(s.port)
        self._rebuild_rows()

    # ---- edits ----------------------------------------------------------------------

    def _set_game(self, value: str) -> None:
        self.setup.game_type = value
        self._changed()

    def _set_map(self, value: str) -> None:
        self.setup.map_name = value
        self._changed()

    def _set_start(self, value: str) -> None:
        self.setup.start_pos_type = START_POSITIONS.get(value, self.setup.start_pos_type)

    def _set_online(self, value: bool) -> None:
        self.setup.online = value
        self._changed()

    def _set_port(self, value: str) -> None:
        self.setup.port = int(value) if value.strip().isdigit() else 0
        self._changed()

    def _set_script_name(self, value: str) -> None:
        self.script_name = value.strip() or DEFAULT_SCRIPT

    def _set_join_host(self, value: str) -> None:
        self.join.set_address(value)
        if self.join_port_input.text != str(self.join.port):  # "host:port" was pasted
            self.join_port_input.text = str(self.join.port)

    def _set_join_port(self, value: str) -> None:
        self.join.port = int(value) if value.strip().isdigit() else 0

    def _set_join_name(self, value: str) -> None:
        self.join.name = value

    def _set_join_password(self, value: str) -> None:
        self.join.password = value

    def _set_join_script_name(self, value: str) -> None:
        self.join_script_name = value.strip() or DEFAULT_JOIN_SCRIPT

    def _next_name(self, base: str) -> str:
        taken = {s.name.lower() for s in self.setup.slots}
        number = 1
        while f"{base} {number}".lower() in taken:
            number += 1
        return f"{base} {number}"

    def add_player(self) -> None:
        if self.setup.players:
            name = self._next_name("Player")
        else:  # the first player is this machine's player
            name = self.ctx.username or self.ctx.auth or "Player"
        self.setup.slots.append(Slot(name, 0, "Armada"))
        self._rebuild_rows()

    def add_ai(self) -> None:
        ai, version = self.ais[0]
        self.setup.slots.append(Slot(self._next_name(ai), 1, "Cortex", True, ai, version))
        self._rebuild_rows()

    def fill_ai(self) -> None:
        text = self.fill_input.text.strip()
        if not text.isdigit() or not 1 <= int(text) <= 16:
            self.set_status("Fill: type how many commanders each team should have (1 to 16).", error=True)
            return
        added = fill_with_ai(self.setup, int(text), 2, self.ais[0])
        self._rebuild_rows()
        self.set_status(f"Added {added} AI." if added else "Both teams already have that many.")

    def _changed(self) -> None:
        self.summary_label.text = self.setup.summary()
        self._show_options()
        problems = self.setup.problems()
        guessed = next((m for m in self.maps if m.name == self.setup.map_name and m.guessed), None)
        notes = []
        if guessed:
            notes.append(f"The map name was worked out from {guessed.file}; if BAR can't find the map, "
                         "open BAR's lobby once so it records the real name, then press Refresh.")
        if problems:
            self.set_status("\n".join(problems + notes), error=True)
        else:
            self.set_status("\n".join(notes) or "Ready.")

    # ---- lobby presets --------------------------------------------------------------

    def _show_options(self) -> None:
        count, boxes = len(self.setup.modoptions), len(self.setup.start_boxes)
        parts = [f"{count} modoption{'s' * (count != 1)} set" if count else "Default modoptions"]
        if boxes:
            parts.append(f"{boxes} start box{'es' * (boxes != 1)}")
        self.options_label.text = ", ".join(parts)

    def browse_preset(self) -> None:
        path = choose_file("Choose a Chobby lobby preset", (("Lobby presets", (".json",)),),
                           str(self.preset_file or ""))
        if path:
            self.load_presets(Path(path))

    def load_presets(self, path: Path) -> None:
        """Read a preset file and list its presets; with only one, import it straight away."""
        try:
            presets = read_presets(path.read_text(encoding="utf-8-sig"))
        except OSError as e:
            self.set_status(f"Couldn't read {path}: {e.strerror or e}", error=True)
            return
        except ValueError as e:
            self.set_status(f"{path.name} isn't a lobby preset file: {e}", error=True)
            return
        self.preset_file, self.presets = path, presets
        self.preset_file_label.text = path.name
        self._picking = True  # filling the list isn't a pick
        self.preset_spinner.values = [p.name for p in presets]
        self.preset_spinner.text = presets[0].name if len(presets) == 1 else "Pick a preset"
        self._picking = False
        if len(presets) == 1:
            self.import_preset()
        else:
            self.set_status(f"{len(presets)} presets in {path.name}: pick one from the list.")

    def _pick_preset(self, name: str) -> None:
        if not self._picking and any(p.name == name for p in self.presets):
            self.import_preset()

    def import_preset(self) -> None:
        """Apply the preset picked in the list (again, if it's already been imported)."""
        preset = next((p for p in self.presets if p.name == self.preset_spinner.text), None)
        if preset is None:
            self.set_status("Press Browse to choose a preset file first." if not self.presets
                            else "Pick a preset from the list.", error=True)
            return
        apply_preset(self.setup, preset)
        self._show_setup()
        count = len(preset.modoptions)
        notes = [f"Imported {preset.name}: {count} modoption{'s' * (count != 1)}"
                 + (f", {len(preset.start_boxes)} start boxes" if preset.start_boxes else "")
                 + (f", map {preset.map_name}" if preset.map_name else "") + "."]
        if preset.map_name and preset.map_name not in [m.name for m in self.maps]:
            notes.append(f"{preset.map_name} isn't in your maps folder; download it in BAR's lobby first.")
        used = {s.ally_team for s in self.setup.slots}
        if preset.start_boxes and len(used) != len(preset.start_boxes):
            notes.append(f"The preset has {len(preset.start_boxes)} start boxes and you have {len(used)} "
                         f"teams; Team 1 gets the first box, Team 2 the second, and so on.")
        if preset.skipped:
            notes.append(f"Left out (a start script can't hold them): {', '.join(preset.skipped)}")
        self.set_status("\n".join(notes), error=False)

    def clear_options(self) -> None:
        self.setup.modoptions.clear()
        self.setup.start_boxes.clear()
        self._changed()
        self.set_status("Back to default modoptions and no start boxes.")

    # ---- files and launching ------------------------------------------------------

    def _in_data_dir(self, name: str) -> Path:
        path = Path(name)
        return path if path.is_absolute() else self.ctx.data_dir / path

    @property
    def script_path(self) -> Path:
        return self._in_data_dir(self.script_name)

    @property
    def join_script_path(self) -> Path:
        return self._in_data_dir(self.join_script_name)

    def refresh_installed(self) -> None:
        data_dir = self.ctx.data_dir
        self.maps = list_maps(data_dir)
        games = list_games(data_dir)
        engine = pick_engine(data_dir, self.ctx.engine_version)
        self.ais = list_ais(engine.parent if engine else None)
        self.map_spinner.values = [m.name for m in self.maps]
        self.game_spinner.values = games
        if not self.setup.game_type and games:
            self.setup.game_type = games[-1]
            self.game_spinner.text = games[-1]
        if not self.maps:
            self.set_status(f"No maps found in {data_dir / 'maps'}.", error=True)
        elif not games:
            self.set_status(f"No BARchipelago game found in {data_dir / 'games'}.", error=True)
        else:
            self._changed()

    def load(self, quiet: bool = False) -> None:
        path = self.script_path
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            if not quiet:
                self.set_status(f"Couldn't read {path}", error=True)
            self._start_fresh()
            return
        loaded = parse_script(text)
        if not loaded.slots and not loaded.map_name:
            self.set_status(f"{path.name} isn't a host start script; starting a new setup.", error=not quiet)
            self._start_fresh()
            return
        self.setup = loaded
        self._show_setup()
        if not quiet:
            self.set_status(f"Loaded {path}")

    def _start_fresh(self) -> None:
        games = list(self.game_spinner.values)
        self.setup = MatchSetup(game_type=games[-1] if games else "")
        self.add_player()
        self.add_ai()
        self._show_setup()

    def save(self) -> bool:
        try:
            text = render_script(self.setup)
        except ValueError:
            self._changed()
            return False
        path = self.script_path
        try:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8", newline="\n")
        except OSError as e:
            self.set_status(f"Couldn't write {path}: {e}", error=True)
            return False
        self.set_status(f"Saved {path}" + self._join_hint())
        return True

    def save_and_launch(self) -> None:
        if self.save():
            self._launch(self.script_path, self._join_hint())

    def _launch(self, script: Path, extra: str = "") -> None:
        data_dir = self.ctx.data_dir
        engine = pick_engine(data_dir, self.ctx.engine_version)
        if not engine:
            self.set_status(f"No engine found under {data_dir / 'engine'}; open BAR once so it downloads one.",
                            error=True)
            return
        try:
            start_engine(engine, data_dir, script)
        except OSError as e:
            self.set_status(f"Couldn't start {engine}: {e}", error=True)
            return
        note = "" if self.ctx.session_active else "\nNot connected to a slot yet: unlocks arrive once you connect."
        self.set_status(f"Started {engine.parent.name} with {script.name}." + note + extra)

    # ---- joining another player's game ----------------------------------------------

    def _show_join(self) -> None:
        self.join_host_input.text = self.join.host
        self.join_port_input.text = str(self.join.port)
        self.join_name_input.text = self.join.name
        self.join_password_input.text = self.join.password

    def load_join(self, quiet: bool = False) -> None:
        path = self.join_script_path
        try:
            loaded = parse_join_script(path.read_text(encoding="utf-8", errors="replace"))
        except OSError:
            loaded = None
            if not quiet:
                self.set_status(f"Couldn't read {path}", error=True)
                return
        if loaded is None:
            if not quiet:
                self.set_status(f"{path.name} isn't a join script (it should have IsHost=0).", error=True)
                return
            loaded = JoinSetup(name=self.ctx.username or self.ctx.auth or "")
        self.join = loaded
        self._show_join()
        if not quiet:
            self.set_status(f"Loaded {path}")

    def save_join(self) -> bool:
        try:
            text = render_join_script(self.join)
        except ValueError:
            self.set_status("\n".join(self.join.problems()), error=True)
            return False
        path = self.join_script_path
        if path.resolve() == self.script_path.resolve() and parse_script(self._read(path)).slots:
            self.set_status(f"{path.name} is your host script; pick another name for the join script.",
                            error=True)
            return False
        try:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8", newline="\n")
        except OSError as e:
            self.set_status(f"Couldn't write {path}: {e}", error=True)
            return False
        self.set_status(f"Saved {path}")
        return True

    def save_and_join(self) -> None:
        if self.save_join():
            self._launch(self.join_script_path,
                         f"\nJoining {self.join.host}:{self.join.port} as {self.join.name.strip()}. "
                         "The host has to start first, and needs the same map and game version.")

    @staticmethod
    def _read(path: Path) -> str:
        try:
            return path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            return ""

    def _join_hint(self) -> str:
        others = self.setup.players[1:]
        if not (self.setup.online and others):
            return ""
        names = ", ".join(p.name for p in others)
        return (f"\n{names}: join with a script that has HostIP=<your public IP>; HostPort={self.setup.port}; "
                f"IsHost=0; and MyPlayerName=<their name>;")

    def set_status(self, text: str, error: bool = False) -> None:
        color = "ff6b6b" if error else None
        self.status_label.text = f"[color={color}]{text}[/color]" if color else text


def choose_file(title: str, filetypes: tuple, suggest: str = "") -> str | None:
    """The system's open-file dialog: Archipelago's own helper when it's there (it handles
    Linux and macOS), else tkinter. None when cancelled."""
    try:
        from Utils import open_filename
    except ImportError:
        import tkinter
        from tkinter import filedialog

        root = tkinter.Tk()
        root.withdraw()
        try:
            return filedialog.askopenfilename(title=title, initialfile=suggest or None,
                                              filetypes=[(t, " ".join(ext)) for t, ext in filetypes]) or None
        finally:
            root.destroy()
    return open_filename(title, filetypes, suggest) or None


def add_match_setup_tab(manager, ctx: BARContext) -> None:
    """Add the tab to the client window (a kvui GameManager)."""
    if not hasattr(manager, "add_client_tab"):
        raise RuntimeError("this Archipelago version has no client tabs; update Archipelago to use Match Setup")
    manager.add_client_tab("Match Setup", MatchSetupPanel(ctx))
