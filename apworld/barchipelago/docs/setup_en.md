# Beyond All Reason Setup Guide

## Required software

- [Beyond All Reason](https://www.beyondallreason.info/)
- The BARchipelago mod
- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases), with `barchipelago.apworld` installed

## Setup

1. Find BAR's data folder: the folder that contains `infolog.txt`. By default it's
   `%LOCALAPPDATA%\Programs\Beyond-All-Reason\data`. If yours is elsewhere, set
   `beyond_all_reason_options: data_path` in Archipelago's `host.yaml`, or start the
   client with `--data-dir <folder>`.
2. Open the Archipelago Launcher and start **Beyond All Reason Client**. Connect to your
   room.
3. Start a match with the BARchipelago mod. Unlocks arrive within a second or so,
   including mid-match, and checks are sent as you complete them.

## How the client talks to the game

- Checks: the mod writes `[AP_CHECK] <location>` lines to `infolog.txt`, which the
  client follows.
- Unlocks: the client writes everything you've received to
  `archipelago/received_unlocks.txt` in the data folder, which the mod's widget reads.

Type `/bar` in the client to see the paths it's using.
