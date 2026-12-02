from BaseClasses import Location

from .data import LOCATIONS
from .items import GAME_NAME


class BARLocation(Location):
    game = GAME_NAME


LOCATION_NAME_TO_ID: dict[str, int] = {loc.name: loc.ap_id for loc in LOCATIONS.values()}

# Sent by ap_core's GameOver as "[AP_CHECK] Scenario Victory". It's an event location
# (no id), so the client must turn that line into a goal StatusUpdate, not a check.
VICTORY_LOCATION = "Scenario Victory"
VICTORY_ITEM = "Victory"
