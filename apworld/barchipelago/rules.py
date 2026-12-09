"""Access rules for each location, written in terms of APUnlock / APLocation enum keys.

A location is only created in a seed if it has an entry in LOCATION_RULES, so the
mod has to be able to send it and some combination of unlocks has to make it
reachable. Locations without a rule yet (Legion kills, the zombies match, ...) just aren't
in the multiworld until one is added here.
"""

from __future__ import annotations

from typing import TYPE_CHECKING, Iterable

from .data import LOCATIONS, UNLOCKS

if TYPE_CHECKING:
    from BaseClasses import CollectionState


class Rule:
    def test(self, state: CollectionState, player: int) -> bool:
        raise NotImplementedError

    def keys(self) -> set[str]:
        raise NotImplementedError

    def __and__(self, other: Rule) -> Rule:
        return All(self, other)

    def __or__(self, other: Rule) -> Rule:
        return Any(self, other)


class Free(Rule):
    def test(self, state, player):
        return True

    def keys(self):
        return set()


class Has(Rule):
    def __init__(self, unlock_key: str):
        if unlock_key not in UNLOCKS:
            raise KeyError(f"Unknown unlock key {unlock_key}")
        self.key = unlock_key
        self.name = UNLOCKS[unlock_key].name

    def test(self, state, player):
        return state.has(self.name, player)

    def keys(self):
        return {self.key}


class All(Rule):
    def __init__(self, *rules: Rule):
        self.rules = rules

    def test(self, state, player):
        return all(rule.test(state, player) for rule in self.rules)

    def keys(self):
        return set().union(*(rule.keys() for rule in self.rules))


class Any(Rule):
    def __init__(self, *rules: Rule):
        self.rules = rules

    def test(self, state, player):
        return any(rule.test(state, player) for rule in self.rules)

    def keys(self):
        return set().union(*(rule.keys() for rule in self.rules))


def any_of(keys: Iterable[str]) -> Rule:
    keys = list(keys)
    if not keys:
        raise ValueError("any_of() needs at least one unlock key")
    return Any(*(Has(key) for key in keys))


def packs(prefix: str) -> list[str]:
    """Every unlock whose key starts with prefix, e.g. 'ARM_BOT_UNIT_PACK_'."""
    return [key for key in UNLOCKS if key.startswith(prefix)]


# ---------------------------------------------------------------------------
# Build tree
#
# Assumptions (check them against the game):
#   * The commander builds every T1 factory and T1 defenses / eco.
#   * Each T2 factory is built by a T1 constructor of the same type
#     (con bot -> T2 bot lab, con vehicle -> T2 vehicle plant, ...).
#   * The seaplane platform is built by the T1 construction ship.
#   * The gantry is built by any T2 constructor.
#   * The hover start (always_allowed.lua for Armada, the COR_FACTION unlock for
#     Cortex) needs nothing else.
#
# FACTORY_TYPES maps a location type (BOT/VEH/AIR/SEA) to unlock key parts.
# The con packs are the packs that contain that factory's constructor; None means
# no unlock currently contains one, so the next tier for that type is unreachable.
# ---------------------------------------------------------------------------

FACTORY_TYPES = {
    #       unlock part, T1 con pack,             T2 con pack
    "ARM": {
        "BOT": ("BOT", "ARM_BOT_UNIT_PACK_3", "ARM_T2_BOT_UNIT_PACK_1"),  # armck, armack
        "VEH": ("VEH", "ARM_VEH_UNIT_PACK_1", "ARM_T2_VEH_UNIT_PACK_2"),  # armbeaver, armacv
        "AIR": ("AIR", "ARM_AIR_UNIT_PACK_1", "ARM_T2_AIR_UNIT_PACK_1"),  # armca, armaca
        "SEA": ("NAV", "ARM_NAV_UNIT_PACK_2", "ARM_T2_NAV_UNIT_PACK_1"),  # armcs, armacsub
    },
    "COR": {
        "BOT": ("BOT", "COR_BOT_UNIT_PACK_4", "COR_T2_BOT_UNIT_PACK_1"),  # corck, corack
        "VEH": ("VEH", "COR_VEH_UNIT_PACK_2", "COR_T2_VEH_UNIT_PACK_2"),  # corcv, coracv
        "AIR": ("AIR", "COR_AIR_UNIT_PACK_1", "COR_T2_AIR_UNIT_PACK_1"),  # corca, coraca
        "SEA": ("NAV", "COR_NAV_UNIT_PACK_2", "COR_T2_NAV_UNIT_PACK_1"),  # corcs, coracsub
    },
}


GANTRY = {"ARM": "ARM_GANTRY", "COR": "COR_GANTRY"}

# Armada is the starting faction. Every Cortex location also needs the faction unlock,
# which carries Cortex's start set (hover platform, con, mex, wind, LLT, ...).
FACTION_UNLOCK = {"ARM": None, "COR": "COR_FACTION"}

# Kills: the commander alone can fight, so these need nothing. The Legion ones need a
# Legion opponent, which a seed can't guarantee, so they're left out for now.
KILL_LOCATIONS = [f"KILL_{faction}_{kind}" for faction in ("ARM", "COR") for kind in ("UNIT", "MEX", "ECO", "FACTORY", "COM")]

# Map wins need a big lobby on a specific map. They're in logic from the start, but
# excluded so only filler lands there. They're also part of the goal (constants.py).
# MATCH_HYDRA_4FFA_ZOMBIES_WIN is left out until the mod can detect the zombies setup.
MAP_WIN_LOCATIONS = ["MATCH_SUPREME_8V8_WIN", "MATCH_SALMIAKKI_8V8_WIN", "MATCH_MEDDITERRANEAN_16FFA_WIN"]


def gated(rule: Rule, faction: str) -> Rule:
    gate = FACTION_UNLOCK[faction]
    if gate is None:
        return rule
    return Has(gate) if isinstance(rule, Free) else Has(gate) & rule


# Unlock key prefix -> what lets you build that pack's units, faction gate included.
# Filled by build_rules(); used by can_build().
PRODUCERS: dict[str, Rule] = {}


def can_build(*units: str) -> Rule:
    """Some unlock that contains one of these units, plus whatever builds that unlock's units."""
    options = []
    for key, unlock in UNLOCKS.items():
        if unlock.type != "UNIT_UNLOCK" or not set(units) & set(unlock.units):
            continue
        prefix = next((p for p in PRODUCERS if key.startswith(p)), None)
        if prefix is None:
            raise KeyError(f"No producer rule for {key}")
        producer = PRODUCERS[prefix]
        options.append(Has(key) if isinstance(producer, Free) else producer & Has(key))
    if not options:
        raise KeyError(f"No unlock contains any of {units}")
    return Any(*options)


# Eco unlocks hold both factions' units (like AMEX). Storage 1 is built by the
# commander; hardened storage, fusions and Advanced Fusions by a T2 constructor.
ECO_UNLOCKS_T2 = ("AMEX", "STORAGE_T2", "ECO_T2", "ECO_T3")


def eco_rules() -> dict[str, Rule]:
    t2_con = {"ARM": PRODUCERS["ARM_T2_ULT_"], "COR": PRODUCERS["COR_T2_ULT_"]}
    PRODUCERS["STORAGE_T1"] = Free()
    for key in ECO_UNLOCKS_T2:
        PRODUCERS[key] = t2_con["ARM"] | t2_con["COR"]

    rules: dict[str, Rule] = {}
    for faction, con in t2_con.items():
        rules[f"FIRST_{faction}_T2_ECO"] = con & any_of(ECO_UNLOCKS_T2)
        rules[f"FIRST_{faction}_FUS"] = con & Has("ECO_T2")
        rules[f"FIRST_{faction}_AFUS"] = con & Has("ECO_T3")
    return rules


# Meta checks (ap_goals_meta.lua), as the units they need. Kills of enemy things
# (geothermals, ships) assume the enemy builds them, like the kill checks do.
AIR_TRANSPORTS = ("armatlas", "corvalk", "corhvytrans")
BOMBERS = ("armthund", "armpnix", "armliche", "armsb", "corshad", "corhurc", "corsb")
EMP_UNITS = ("armspid", "armstil", "armemp", "corbw")
NUKE_SILOS = ("armsilo", "corsilo")
ANTI_NUKES = ("armscab", "armantiship", "cormabm", "corantiship")


def meta_rules() -> dict[str, Rule]:
    return {
        "SUPREME_FLAG": can_build("armepoch", "corblackhy"),
        "SUPREME_MARAS": can_build("armmar"),
        "META_COM_BOMB": Free(),         # the commander's own self-destruct
        "META_COM_DROP": can_build(*AIR_TRANSPORTS),
        "META_GEO_BOMB": can_build(*BOMBERS),
        "META_FAT_FRONT": can_build("armfboy"),
        "META_GAUNT_FRONT": can_build("armguard"),
        "META_LT_DROP": can_build(*AIR_TRANSPORTS),  # Sentry is in the start set, Guard in COR_FACTION
        "META_STUN_NAVY": can_build(*EMP_UNITS),
        "META_MAP_MEX_CONTROL": Free(),  # mexes are in the start set
        "META_RECLAIM_WRECK": Free(),    # the commander reclaims
        "META_DEFCON_1": can_build(*NUKE_SILOS),
        "META_AN_REMINDER": can_build(*ANTI_NUKES),
        "META_MAX_GREED": can_build("armafus", "corafus"),
    }


def build_rules() -> dict[str, Rule]:
    rules: dict[str, Rule] = {}

    for faction, types in FACTORY_TYPES.items():
        faction_rules, producers = build_faction_rules(faction, types)
        for key, rule in faction_rules.items():
            rules[key] = gated(rule, faction)
        for prefix, rule in producers.items():
            PRODUCERS[prefix] = gated(rule, faction)

    rules.update(eco_rules())
    rules.update(meta_rules())

    # 1v3: the commander alone can win it (against AIs, say), so it needs nothing
    for key in KILL_LOCATIONS + MAP_WIN_LOCATIONS + ["MATCH_1V3_WIN"]:
        rules[key] = Free()

    unknown = set(rules) - set(LOCATIONS)
    if unknown:
        raise KeyError(f"Rules for unknown locations: {sorted(unknown)}")
    return rules


def build_faction_rules(faction: str, types: dict) -> tuple[dict[str, Rule], dict[str, Rule]]:
    rules: dict[str, Rule] = {}
    producers: dict[str, Rule] = {}  # unlock key prefix -> what lets you build that pack's units
    t1_constructors: dict[str, Rule] = {}
    t2_constructors: list[Rule] = []

    # Hover start: platform, con and a combat hover come with the faction.
    # The hover con (or the commander) also builds the T1 defense packs.
    rules[f"FIRST_{faction}_HOV_FACTORY"] = Free()
    rules[f"FIRST_{faction}_HOV_UNIT"] = Free()
    producers[f"{faction}_HOV_UNIT_PACK_"] = Free()
    producers[f"{faction}_DEFENSE_PACK_"] = Free()

    # The LLT and the mex come with the faction, and the commander builds them
    rules[f"FIRST_{faction}_T1_DEFENSE"] = Free()
    rules[f"FIRST_{faction}_T1_ECO"] = Free()

    # Win a match as this faction
    rules[f"MATCH_{faction}_WIN"] = Free()

    for loc_type, (part, t1_con_pack, t2_con_pack) in types.items():
        t1_factory = Has(f"{faction}_{part}_FACTORY")
        rules[f"FIRST_{faction}_{loc_type}_FACTORY"] = t1_factory
        rules[f"FIRST_{faction}_{loc_type}_UNIT"] = t1_factory & any_of(packs(f"{faction}_{part}_UNIT_PACK_"))
        producers[f"{faction}_{part}_UNIT_PACK_"] = t1_factory

        if t1_con_pack is None:
            continue
        t1_constructors[loc_type] = t1_factory & Has(t1_con_pack)
        t2_factory = t1_constructors[loc_type] & Has(f"{faction}_T2_{part}_FACTORY")
        rules[f"FIRST_ADV_{faction}_{loc_type}_FACTORY"] = t2_factory
        rules[f"FIRST_{faction}_T2_{loc_type}_UNIT"] = t2_factory & any_of(packs(f"{faction}_T2_{part}_UNIT_PACK_"))
        producers[f"{faction}_T2_{part}_UNIT_PACK_"] = t2_factory

        if t2_con_pack is not None:
            t2_constructors.append(t2_factory & Has(t2_con_pack))

    # Seaplane platform: assumed to be built by the T1 construction ship
    if "SEA" in t1_constructors:
        seaplane_platform = t1_constructors["SEA"] & Has(f"{faction}_SEA_AIR_FACTORY")
        rules[f"FIRST_{faction}_SEA_AIR_FACTORY"] = seaplane_platform
        rules[f"FIRST_{faction}_SEA_AIR_UNIT"] = seaplane_platform & any_of(packs(f"{faction}_SEA_AIR_UNIT_PACK_"))
        producers[f"{faction}_SEA_AIR_UNIT_PACK_"] = seaplane_platform

    if t2_constructors:
        any_t2_con = Any(*t2_constructors)
        gantry = any_t2_con & Has(GANTRY[faction])
        rules[f"FIRST_T3_{faction}_FACTORY"] = gantry
        rules[f"FIRST_{faction}_T3_UNIT"] = gantry & any_of(packs(f"{faction}_T3_UNIT_PACK_"))
        rules[f"FIRST_{faction}_T2_DEFENSE"] = any_t2_con & any_of(
            packs(f"{faction}_T2_DEFENSE_PACK_") + packs(f"{faction}_T2_ULT_")
        )
        producers[f"{faction}_T3_UNIT_PACK_"] = gantry
        producers[f"{faction}_T2_DEFENSE_PACK_"] = any_t2_con
        producers[f"{faction}_T2_ULT_"] = any_t2_con

    # "Build a unit from <pack>": the pack plus whatever builds its units
    for key, unlock in UNLOCKS.items():
        if unlock.type != "UNIT_UNLOCK" or "_PACK" not in key or not key.startswith(f"{faction}_"):
            continue
        prefix = next((p for p in producers if key.startswith(p)), None)
        if prefix is None:
            raise KeyError(f"No producer rule for {key}; add its prefix to build_faction_rules()")
        producer = producers[prefix]
        rules[f"USE_{key}"] = Has(key) if isinstance(producer, Free) else producer & Has(key)

    return rules, producers


LOCATION_RULES: dict[str, Rule] = build_rules()

# Unlocks some rule depends on; these are classified as progression.
PROGRESSION_UNLOCKS: set[str] = set().union(*(rule.keys() for rule in LOCATION_RULES.values()))

# In logic, but only filler may be placed there
EXCLUDED_LOCATIONS: set[str] = set(MAP_WIN_LOCATIONS)
