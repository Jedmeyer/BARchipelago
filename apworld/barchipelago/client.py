"""Archipelago client for Beyond All Reason.

Runs next to the game. It tails archipelago/checks.txt (written and flushed by the relay
widget) and BAR's infolog.txt (buffered, so slower) for "[AP_CHECK] ..." lines and sends
those checks to the server, and writes every received unlock to the file the relay
widget polls (see bridge.py for the file formats).

Start it from the Archipelago Launcher ("Beyond All Reason Client"), or with
--data-dir to point at BAR's data folder instead of the configured one.
"""

from __future__ import annotations

import asyncio
import os
from pathlib import Path

from CommonClient import ClientCommandProcessor, CommonContext, get_base_parser, gui_enabled, logger, server_loop
from NetUtils import ClientStatus

from .bridge import (
    CHECKS_FILE,
    INFOLOG_NAME,
    LOCATION_NAME_TO_ID,
    SESSION_FILE,
    UNLOCKS_FILE,
    InfologTail,
    clear_session,
    reset_unlocks_for_seed,
    unlock_keys_for,
    write_session,
    write_unlocks,
)
from .constants import GAME_NAME, GOAL_LOCATION_KEYS, VICTORY_LOCATION
from .data import LOCATIONS
from .launcher import ENGINE_EXE, find_engines, pick_engine, resolve_script, script_game_type, start_engine

POLL_SECONDS = 1.0
HEARTBEAT_SECONDS = 2.0  # the widget treats the session as over after ~10s without one
GOAL_LOCATION_IDS = frozenset(LOCATIONS[key].ap_id for key in GOAL_LOCATION_KEYS)


class BARCommandProcessor(ClientCommandProcessor):
    ctx: BARContext

    def _cmd_bar(self) -> bool:
        """Show where the client reads checks from and writes unlocks to."""
        infolog = self.ctx.data_dir / INFOLOG_NAME
        unlocks = self.ctx.data_dir / UNLOCKS_FILE
        self.output(f"Data folder: {self.ctx.data_dir} ({'found' if self.ctx.data_dir.is_dir() else 'MISSING'})")
        checks = self.ctx.data_dir / CHECKS_FILE
        self.output(f"Checks file: {checks} ({'found' if checks.is_file() else 'not written yet; start a match'})")
        self.output(f"Infolog: {infolog} ({'found' if infolog.is_file() else 'MISSING'})")
        self.output(f"Unlocks file: {unlocks} ({'found' if unlocks.is_file() else 'not written yet'})")
        state = "active" if self.ctx.session_active else "inactive (not connected to a slot)"
        self.output(f"Session file: {self.ctx.data_dir / SESSION_FILE} ({state})")
        self.output(f"Checks seen this session: {len(self.ctx.found_locations)}")
        done = GOAL_LOCATION_IDS & self.ctx.checked_locations
        self.output(f"Goal: {len(done)}/{len(GOAL_LOCATION_IDS)} goal wins")
        for key in GOAL_LOCATION_KEYS:
            mark = "x" if LOCATIONS[key].ap_id in done else " "
            self.output(f"  [{mark}] {LOCATIONS[key].name}")
        return True

    def _cmd_datadir(self, *path: str) -> bool:
        """Set BAR's data folder (the one containing infolog.txt) for this session."""
        if not path:
            self.output("Usage: /datadir <BAR data folder>")
            return False
        self.ctx.set_data_dir(Path(os.path.expandvars(" ".join(path).strip('"'))))
        return self._cmd_bar()

    def _cmd_engine(self, version: str = "") -> bool:
        """List BAR's engine versions, or pick the one /launch uses (default: the newest)."""
        engines = find_engines(self.ctx.data_dir)
        if not engines:
            self.output(f"No {ENGINE_EXE} found under {self.ctx.data_dir / 'engine'}")
            return False
        if version:
            exe = pick_engine(self.ctx.data_dir, version)
            if not exe:
                self.output(f"No engine version matches {version!r}")
                return False
            self.ctx.engine_version = exe.parent.name
            self.output(f"/launch will use {exe.parent.name}")
            return True
        current = pick_engine(self.ctx.data_dir, self.ctx.engine_version)
        for exe in engines:
            mark = "*" if exe == current else " "
            self.output(f" {mark} {exe.parent.name}")
        return True

    def _cmd_launch(self, *script: str) -> bool:
        """Start BAR with a start script: /launch [script], default script.txt in the data folder."""
        data_dir = self.ctx.data_dir
        engine = pick_engine(data_dir, self.ctx.engine_version)
        if not engine:
            self.output(f"No {ENGINE_EXE} found under {data_dir / 'engine'}; open BAR once so it downloads one")
            return False
        script_path = resolve_script(data_dir, " ".join(script).strip('"') or None)
        if not script_path.is_file():
            self.output(f"Start script not found: {script_path}")
            return False
        game_type = script_game_type(script_path)
        if game_type and "barchipelago" not in game_type.lower():
            self.output(f"Note: {script_path.name} starts {game_type!r}, not BARchipelago")
        if not self.ctx.session_active:
            self.output("Note: not connected to a slot yet; unlocks start arriving once you /connect")
        try:
            start_engine(engine, data_dir, script_path)
        except OSError as e:
            self.output(f"Couldn't start {engine}: {e}")
            return False
        self.output(f"Started {engine.parent.name} with {script_path}")
        return True


def check_sources(data_dir: Path) -> list[InfologTail]:
    # The widget's own file arrives right away; infolog.txt is a fallback for when the
    # widget can't write files. A check seen in both is only sent once.
    return [InfologTail(data_dir / CHECKS_FILE), InfologTail(data_dir / INFOLOG_NAME)]


class BARContext(CommonContext):
    game = GAME_NAME
    items_handling = 0b111  # receive every item, including our own and starting items
    command_processor = BARCommandProcessor

    def __init__(self, server_address: str | None, password: str | None, data_dir: Path):
        super().__init__(server_address, password)
        self.data_dir = data_dir
        self.tails = check_sources(data_dir)
        self.found_locations: set[int] = set()
        # From RoomInfo. CommonContext.seed_name isn't filled in by the server on 0.6.x.
        self.room_seed: str | None = None
        # Only rewrite the unlocks file once we've heard from the server, so starting
        # the client doesn't wipe the unlocks of a match already in progress.
        self.unlocks_dirty = False
        self.engine_version: str | None = None  # set with /engine; None means the newest

    @property
    def session_active(self) -> bool:
        return bool(self.server and self.slot and self.room_seed)

    def set_data_dir(self, data_dir: Path) -> None:
        clear_session(self.data_dir)
        self.data_dir = data_dir
        self.tails = check_sources(data_dir)
        if not data_dir.is_dir():
            logger.warning(f"{data_dir} doesn't exist; it should be the folder containing BAR's infolog.txt")
        elif self.slot:
            # Already connected: write what we have so the widget can pick it up
            self.unlocks_dirty = True

    async def server_auth(self, password_requested: bool = False) -> None:
        if password_requested and not self.password:
            await super().server_auth(password_requested)
        await self.get_username()
        await self.send_connect()

    def on_package(self, cmd: str, args: dict) -> None:
        if cmd == "RoomInfo":
            self.room_seed = args.get("seed_name")
        elif cmd == "Connected":
            # The server only sends ReceivedItems once there's something to send, so
            # a new seed's file has to be started here or the last seed's would stay.
            if reset_unlocks_for_seed(self.data_dir, self.room_seed):
                logger.info(f"Started a fresh unlocks file for seed {self.room_seed}")
            self.write_heartbeat()
            asyncio.create_task(self.send_found_checks())
            self.check_goal()
        elif cmd == "RoomUpdate":
            # CommonContext has already merged the newly checked locations
            self.check_goal()
        elif cmd == "ReceivedItems":
            self.unlocks_dirty = True
            self.flush_unlocks()

    def flush_unlocks(self) -> None:
        keys, unknown = unlock_keys_for([item.item for item in self.items_received])
        for item_id in unknown:
            logger.warning(f"Received item {item_id} that this client doesn't know; is the apworld up to date?")
        if write_unlocks(self.data_dir, self.room_seed, keys):
            self.unlocks_dirty = False

    def write_heartbeat(self) -> None:
        if self.session_active:
            write_session(self.data_dir, self.room_seed, self.auth or self.username or "")
        else:
            clear_session(self.data_dir)

    async def disconnect(self, allow_autoreconnect: bool = False) -> None:
        clear_session(self.data_dir)
        await super().disconnect(allow_autoreconnect)

    def on_check_line(self, name: str) -> bool:
        """Handle one [AP_CHECK] name. Returns True if it's a check to send."""
        if name == VICTORY_LOCATION:
            return False  # sent on any win by mod versions before 0.2; the goal is now GOAL_LOCATION_KEYS
        location_id = LOCATION_NAME_TO_ID.get(name)
        if location_id is None:
            logger.warning(f"Unknown check from the game: {name!r}")
            return False
        if location_id in self.found_locations:
            return False
        self.found_locations.add(location_id)
        return True

    async def send_found_checks(self) -> None:
        if not self.server or not self.slot:
            return  # sent on connect instead
        # Only this seed's locations; others in the mod just aren't part of it
        to_send = (self.found_locations & self.server_locations) - self.checked_locations
        if to_send:
            await self.send_msgs([{"cmd": "LocationChecks", "locations": sorted(to_send)}])

    def check_goal(self) -> None:
        """Send the goal once the server has every goal location checked, from any match."""
        if self.finished_game or not GOAL_LOCATION_IDS <= self.checked_locations:
            return
        asyncio.create_task(self.send_goal())

    async def send_goal(self) -> None:
        if not self.server or not self.slot or self.finished_game:
            return
        await self.send_msgs([{"cmd": "StatusUpdate", "status": ClientStatus.CLIENT_GOAL}])
        self.finished_game = True
        logger.info("Goal complete!")

    def run_gui(self) -> None:
        from kvui import GameManager

        class BARManager(GameManager):
            logging_pairs = [("Client", "Archipelago")]
            base_title = "Beyond All Reason Client"

            def build(self):
                container = super().build()
                try:
                    from .match_ui import add_match_setup_tab

                    add_match_setup_tab(self, self.ctx)
                except Exception as e:  # the client still works without the tab
                    logger.warning(f"Match Setup tab unavailable: {e}")
                return container

        self.ui = BARManager(self)
        self.ui_task = asyncio.create_task(self.ui.async_run(), name="UI")


async def game_watcher(ctx: BARContext) -> None:
    since_heartbeat = HEARTBEAT_SECONDS
    while not ctx.exit_event.is_set():
        since_heartbeat += POLL_SECONDS
        if since_heartbeat >= HEARTBEAT_SECONDS:
            since_heartbeat = 0.0
            ctx.write_heartbeat()
        new_checks = False
        for tail in ctx.tails:
            for name in tail.poll():
                new_checks |= ctx.on_check_line(name)
        if new_checks:
            await ctx.send_found_checks()
        if ctx.unlocks_dirty:
            ctx.flush_unlocks()
        await asyncio.sleep(POLL_SECONDS)


def default_data_dir() -> Path:
    try:
        from . import BARWorld

        configured = str(BARWorld.settings.data_path)
    except Exception:
        configured = r"%LOCALAPPDATA%\Programs\Beyond-All-Reason\data"
    return Path(os.path.expandvars(configured))


def launch(*launch_args: str) -> None:
    import colorama

    parser = get_base_parser(description="Beyond All Reason Archipelago client.")
    parser.add_argument("--data-dir", default=None, help="BAR's data folder (the one containing infolog.txt).")
    args = parser.parse_args(launch_args)
    data_dir = Path(args.data_dir) if args.data_dir else default_data_dir()

    async def main() -> None:
        ctx = BARContext(args.connect, args.password, data_dir)
        logger.info(f"Watching {data_dir / INFOLOG_NAME}")
        if not data_dir.is_dir():
            logger.warning(
                f"{data_dir} doesn't exist. Find the folder containing BAR's infolog.txt and run "
                "/datadir <folder>, or set beyond_all_reason_options: data_path in host.yaml"
            )
        ctx.server_task = asyncio.create_task(server_loop(ctx), name="ServerLoop")
        watcher = asyncio.create_task(game_watcher(ctx), name="GameWatcher")
        if gui_enabled:
            ctx.run_gui()
        ctx.run_cli()
        try:
            await ctx.exit_event.wait()
        finally:
            watcher.cancel()
            clear_session(ctx.data_dir)
        ctx.server_address = None
        await ctx.shutdown()

    colorama.just_fix_windows_console()
    asyncio.run(main())
    colorama.deinit()
