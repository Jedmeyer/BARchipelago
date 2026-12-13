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
3. Open the client's **Match Setup** tab. Pick the game version and map, then add
   players (the first one is you), AIs and teams. Press **Save and launch** to write
   `script.txt` in the data folder and start BAR with it. `/launch [script]` starts a
   script you wrote yourself, and `/engine` lists or picks the engine version.
   **Lobby preset**: press **Browse...**, choose a saved Chobby preset file (`.json`) and
   pick a preset to bring in its modoptions, map and start boxes.
   To join a friend's game instead, fill in **Or join another player's game** at the
   bottom of the tab (host address, port, your name) and press **Save and join**. That
   writes `client_script.txt` and starts BAR; the host has to start first.
   Unlocks arrive within a second or so, including mid-match, and checks are sent as
   you complete them.

## How the client talks to the game

- Checks: the mod writes `[AP_CHECK] <location>` lines to `infolog.txt`, which the
  client follows.
- Unlocks: the client writes everything you've received to
  `archipelago/received_unlocks.txt` in the data folder, which the mod's widget reads.

Type `/bar` in the client to see the paths it's using.
