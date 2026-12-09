from typing import ClassVar

import settings
from BaseClasses import ItemClassification, LocationProgressType, Region, Tutorial
from worlds.AutoWorld import WebWorld, World
from worlds.LauncherComponents import Component, Type, components, launch_subprocess

from .constants import GAME_NAME, GOAL_LOCATION_KEYS, VICTORY_ITEM, VICTORY_LOCATION
from .data import LOCATIONS, UNLOCKS
from .items import FILLER_KEYS, ITEM_NAME_TO_ID, ITEM_NAME_TO_KEY, BARItem, classification_for
from .locations import LOCATION_NAME_TO_ID, BARLocation
from .options import BAROptions
from .rules import EXCLUDED_LOCATIONS, LOCATION_RULES


def launch_client(*args: str) -> None:
    from .client import launch

    launch_subprocess(launch, name="BARClient", args=args)


components.append(Component("Beyond All Reason Client", func=launch_client, component_type=Type.CLIENT))


class BARSettings(settings.Group):
    # A plain string, not settings.UserFolderPath: that type resolves relative paths
    # against the Archipelago folder and may prompt when the folder is missing.
    class DataPath(str):
        """Beyond All Reason's data folder: the one containing infolog.txt.
        The client reads checks from infolog.txt and writes unlocks to archipelago/ in here.
        Environment variables like %LOCALAPPDATA% are expanded."""

    data_path: DataPath = DataPath(r"%LOCALAPPDATA%\Programs\Beyond-All-Reason\data")


class BARWebWorld(WebWorld):
    theme = "partyTime"
    tutorials = [
        Tutorial(
            "Multiworld Setup Guide",
            "How to set up Beyond All Reason for Archipelago.",
            "English",
            "setup_en.md",
            "setup/en",
            ["Jedmeyer"],
        )
    ]


class BARWorld(World):
    """
    Beyond All Reason is an open-source real-time strategy game. Factories, units and
    buildings start locked and are unlocked by items from the multiworld, while
    milestones in your matches send checks.
    """

    game = GAME_NAME
    web = BARWebWorld()
    settings: ClassVar[BARSettings]
    settings_key = "beyond_all_reason_options"
    options_dataclass = BAROptions
    options: BAROptions
    topology_present = False

    item_name_to_id = ITEM_NAME_TO_ID
    location_name_to_id = LOCATION_NAME_TO_ID

    def create_item(self, name: str) -> BARItem:
        return BARItem(name, classification_for(ITEM_NAME_TO_KEY[name]), ITEM_NAME_TO_ID[name], self.player)

    def get_filler_item_name(self) -> str:
        return UNLOCKS[self.random.choice(FILLER_KEYS)].name

    def create_regions(self) -> None:
        menu = Region("Menu", self.player, self.multiworld)
        self.multiworld.regions.append(menu)

        for key in LOCATION_RULES:
            loc = LOCATIONS[key]
            location = BARLocation(self.player, loc.name, loc.ap_id, menu)
            if key in EXCLUDED_LOCATIONS:
                location.progress_type = LocationProgressType.EXCLUDED
            menu.locations.append(location)

        victory = BARLocation(self.player, VICTORY_LOCATION, None, menu)
        victory.place_locked_item(BARItem(VICTORY_ITEM, ItemClassification.progression, None, self.player))
        menu.locations.append(victory)

    def create_items(self) -> None:
        # One of every non-resource unlock; resources pad out the rest
        pool = [self.create_item(unlock.name) for unlock in UNLOCKS.values() if unlock.type != "RESOURCE"]

        open_slots = len(LOCATION_RULES) - len(pool)
        if open_slots < 0:
            raise Exception(
                f"[{GAME_NAME}] {len(pool)} unlock items but only {len(LOCATION_RULES)} locations. "
                f"Add location rules in rules.py or trim unlocks.lua."
            )
        pool += [self.create_item(self.get_filler_item_name()) for _ in range(open_slots)]
        self.multiworld.itempool += pool

    def set_rules(self) -> None:
        for key, rule in LOCATION_RULES.items():
            location = self.get_location(LOCATIONS[key].name)
            location.access_rule = lambda state, rule=rule: rule.test(state, self.player)

        # Goal: win on every goal map. Victory is reachable once all of them are.
        goal_names = [LOCATIONS[key].name for key in GOAL_LOCATION_KEYS]
        self.get_location(VICTORY_LOCATION).access_rule = lambda state: all(
            state.can_reach_location(name, self.player) for name in goal_names
        )
        self.multiworld.completion_condition[self.player] = lambda state: state.has(VICTORY_ITEM, self.player)
