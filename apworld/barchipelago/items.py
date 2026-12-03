from BaseClasses import Item, ItemClassification

from .constants import GAME_NAME
from .data import UNLOCKS
from .rules import PROGRESSION_UNLOCKS


class BARItem(Item):
    game = GAME_NAME


def classification_for(key: str) -> ItemClassification:
    if key in PROGRESSION_UNLOCKS:
        return ItemClassification.progression
    if UNLOCKS[key].type == "RESOURCE":
        return ItemClassification.filler
    return ItemClassification.useful


ITEM_NAME_TO_ID: dict[str, int] = {unlock.name: unlock.ap_id for unlock in UNLOCKS.values()}
ITEM_NAME_TO_KEY: dict[str, str] = {unlock.name: key for key, unlock in UNLOCKS.items()}

# Repeatable items used to pad the pool up to the location count
FILLER_KEYS: list[str] = [key for key, unlock in UNLOCKS.items() if unlock.type == "RESOURCE"]
