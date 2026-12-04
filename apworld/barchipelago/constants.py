GAME_NAME = "Beyond All Reason"

# Event location (no id) holding the Victory item. It's reachable once every goal
# location is, and the client sends the goal once the server has every goal location
# checked, so the wins can come from different matches.
VICTORY_LOCATION = "Scenario Victory"
VICTORY_ITEM = "Victory"

# APLocation keys (locations.lua) that all have to be checked to finish the seed
GOAL_LOCATION_KEYS = (
    "MATCH_SALMIAKKI_8V8_WIN",
    "MATCH_MEDDITERRANEAN_16FFA_WIN",
    "MATCH_SUPREME_8V8_WIN",
    "MATCH_1V3_WIN",
)
