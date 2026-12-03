from BaseClasses import Location

from .constants import GAME_NAME, VICTORY_ITEM, VICTORY_LOCATION  # noqa: F401 (re-exported)
from .data import LOCATIONS


class BARLocation(Location):
    game = GAME_NAME


LOCATION_NAME_TO_ID: dict[str, int] = {loc.name: loc.ap_id for loc in LOCATIONS.values()}
