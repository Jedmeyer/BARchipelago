from dataclasses import dataclass

from Options import PerGameCommonOptions


@dataclass
class BAROptions(PerGameCommonOptions):
    # Add per-seed options here (e.g. goal, which factions' checks to include).
    pass
