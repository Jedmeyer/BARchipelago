"""Archipelago client for Beyond All Reason.

Runs next to the game. It tails BAR's infolog.txt for "[AP_CHECK] ..." lines and sends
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
    INFOLOG_NAME,
    LOCATION_NAME_TO_ID,
    UNLOCKS_FILE,
    InfologTail,
    ensure_unlocks_file,
    unlock_keys_for,
    write_unlocks,
)
from .constants import GAME_NAME, VICTORY_LOCATION

POLL_SECONDS = 0.5


class BARCommandProcessor(ClientCommandProcessor):
    ctx: BARContext

    def _cmd_bar(self) -> bool:
        """Show where the client reads checks from and writes unlocks to."""
        infolog = self.ctx.data_dir / INFOLOG_NAME
        unlocks = self.ctx.data_dir / UNLOCKS_FILE
        self.output(f"Data folder: {self.ctx.data_dir} ({'found' if self.ctx.data_dir.is_dir() else 'MISSING'})")
        self.output(f"Infolog: {infolog} ({'found' if infolog.is_file() else 'MISSING'})")
        self.output(f"Unlocks file: {unlocks} ({'found' if unlocks.is_file() else 'not written yet'})")
        self.output(f"Checks seen this session: {len(self.ctx.found_locations)}")
        return True

    def _cmd_datadir(self, *path: str) -> bool:
        """Set BAR's data folder (the one containing infolog.txt) for this session."""
        if not path:
            self.output("Usage: /datadir <BAR data folder>")
            return False
        self.ctx.set_data_dir(Path(os.path.expandvars(" ".join(path).strip('"'))))
        return self._cmd_bar()


class BARContext(CommonContext):
    game = GAME_NAME
    items_handling = 0b111  # receive every item, including our own and starting items
    command_processor = BARCommandProcessor

    def __init__(self, server_address: str | None, password: str | None, data_dir: Path):
        super().__init__(server_address, password)
        self.data_dir = data_dir
        self.infolog = InfologTail(data_dir / INFOLOG_NAME)
        self.found_locations: set[int] = set()
        self.goal_sent = False
        # Only rewrite the unlocks file once we've heard from the server, so starting
        # the client doesn't wipe the unlocks of a match already in progress.
        self.unlocks_dirty = False

    def set_data_dir(self, data_dir: Path) -> None:
        self.data_dir = data_dir
        self.infolog = InfologTail(data_dir / INFOLOG_NAME)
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
        if cmd == "Connected":
            # The server only sends ReceivedItems once there's something to send, so
            # make sure the widget has a file to read on a fresh seed too.
            ensure_unlocks_file(self.data_dir)
            asyncio.create_task(self.send_found_checks())
            if self.goal_sent:
                asyncio.create_task(self.send_goal())
        elif cmd == "ReceivedItems":
            self.unlocks_dirty = True
            self.flush_unlocks()

    def flush_unlocks(self) -> None:
        keys, unknown = unlock_keys_for([item.item for item in self.items_received])
        for item_id in unknown:
            logger.warning(f"Received item {item_id} that this client doesn't know; is the apworld up to date?")
        if write_unlocks(self.data_dir, keys):
            self.unlocks_dirty = False

    def on_check_line(self, name: str) -> bool:
        """Handle one [AP_CHECK] name. Returns True if it's a check to send."""
        if name == VICTORY_LOCATION:
            self.goal_sent = True
            asyncio.create_task(self.send_goal())
            return False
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

        self.ui = BARManager(self)
        self.ui_task = asyncio.create_task(self.ui.async_run(), name="UI")


async def game_watcher(ctx: BARContext) -> None:
    while not ctx.exit_event.is_set():
        new_checks = False
        for name in ctx.infolog.poll():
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
        await ctx.exit_event.wait()
        watcher.cancel()
        ctx.server_address = None
        await ctx.shutdown()

    colorama.just_fix_windows_console()
    asyncio.run(main())
    colorama.deinit()
