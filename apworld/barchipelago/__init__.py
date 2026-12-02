from BaseClasses import ItemClassification, LocationProgressType, Region, Tutorial
from worlds.AutoWorld import WebWorld, World

from .data import LOCATIONS, UNLOCKS
from .items import FILLER_KEYS, GAME_NAME, ITEM_NAME_TO_ID, ITEM_NAME_TO_KEY, BARItem, classification_for
from .locations import LOCATION_NAME_TO_ID, VICTORY_ITEM, VICTORY_LOCATION, BARLocation
from .options import BAROptions
from .rules import EXCLUDED_LOCATIONS, LOCATION_RULES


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

        # TODO: decide the real goal. Winning a match is currently always in logic.
        self.multiworld.completion_condition[self.player] = lambda state: state.has(VICTORY_ITEM, self.player)
