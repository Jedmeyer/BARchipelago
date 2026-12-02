"""Access rules for each location, written in terms of APUnlock / APLocation enum keys.

A location is only created in a seed if it has an entry in LOCATION_RULES, so the
mod has to be able to send it and some combination of unlocks has to make it
reachable. Locations without a rule yet (combat, match, map, meta, seaplanes, T2
eco, ...) just aren't in the multiworld until one is added here.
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
#   * The gantry is built by any T2 constructor.
#   * Hover factory, hover con and the starter buildings in always_allowed.lua
#     need nothing.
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


def build_rules() -> dict[str, Rule]:
    rules: dict[str, Rule] = {}

    for faction, types in FACTORY_TYPES.items():
        t2_constructors: list[Rule] = []

        for loc_type, (part, t1_con_pack, t2_con_pack) in types.items():
            t1_factory = Has(f"{faction}_{part}_FACTORY")
            rules[f"FIRST_{faction}_{loc_type}_FACTORY"] = t1_factory
            rules[f"FIRST_{faction}_{loc_type}_UNIT"] = t1_factory & any_of(packs(f"{faction}_{part}_UNIT_PACK_"))

            if t1_con_pack is None:
                continue
            t2_factory = t1_factory & Has(t1_con_pack) & Has(f"{faction}_T2_{part}_FACTORY")
            rules[f"FIRST_ADV_{faction}_{loc_type}_FACTORY"] = t2_factory
            rules[f"FIRST_{faction}_T2_{loc_type}_UNIT"] = t2_factory & any_of(packs(f"{faction}_T2_{part}_UNIT_PACK_"))

            if t2_con_pack is not None:
                t2_constructors.append(t2_factory & Has(t2_con_pack))

        # Hover start: platform, con and a combat hover are always allowed
        rules[f"FIRST_{faction}_HOV_FACTORY"] = Free()
        rules[f"FIRST_{faction}_HOV_UNIT"] = Free()

        # Nettle / Thistle and the mex are always allowed, and the commander builds them
        rules[f"FIRST_{faction}_T1_DEFENSE"] = Free()
        rules[f"FIRST_{faction}_T1_ECO"] = Free()

        if t2_constructors:
            any_t2_con = Any(*t2_constructors)
            rules[f"FIRST_{faction}_T2_DEFENSE"] = any_t2_con & any_of(
                packs(f"{faction}_T2_DEFENSE_PACK_") + packs(f"{faction}_T2_ULT_")
            )
            rules[f"FIRST_{faction}_T3_UNIT"] = (
                any_t2_con & Has(GANTRY[faction]) & any_of(packs(f"{faction}_T3_UNIT_PACK_"))
            )

    unknown = set(rules) - set(LOCATIONS)
    if unknown:
        raise KeyError(f"Rules for unknown locations: {sorted(unknown)}")
    return rules


LOCATION_RULES: dict[str, Rule] = build_rules()

# Unlocks some rule depends on; these are classified as progression.
PROGRESSION_UNLOCKS: set[str] = set().union(*(rule.keys() for rule in LOCATION_RULES.values()))
