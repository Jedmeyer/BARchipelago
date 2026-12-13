# Getting Started

BARchipelago turns Beyond All Reason into an Archipelago game. Almost every unit starts
locked. You unlock units by receiving items, and you send checks by building, fighting
and winning matches.

## What you need

- [Beyond All Reason](https://www.beyondallreason.info/), installed and opened at least once
- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases), the latest release
- From the [BARchipelago releases](https://github.com/Jedmeyer/BARchipelago/releases):
  - `barchipelago.apworld`
  - `BARchipelago-<version>.sdz`

## 1. Install the APWorld

Double-click `barchipelago.apworld`, or open the Archipelago Launcher and choose
**Install APWorld**. Restart the launcher afterwards.

## 2. Install the mod in BAR

1. Open BAR's data folder, the one that contains `infolog.txt`. By default it's:

   ```
   %LOCALAPPDATA%\Programs\Beyond-All-Reason\data
   ```

2. If there's no `games` folder in it, create one.
3. Put `BARchipelago-<version>.sdz` in `games`. Don't unzip it.

Don't use GitHub's **Source code (zip)** download. Its files are inside an extra folder,
so BAR won't find the mod.

## 3. Make your player YAML

Create a file such as `Players/YourName.yaml` in your Archipelago folder:

```yaml
name: YourName
game: Beyond All Reason
Beyond All Reason: {}
```

Generate and host the seed the way you would for any other Archipelago game.

## 4. Connect the client

1. In the Archipelago Launcher, open **Beyond All Reason Client**.
2. Connect to the room, for example `/connect archipelago.gg:12345`.
3. Type `/bar` to check the client found BAR's data folder. If your BAR is installed
   somewhere else, set it with `/datadir <path to data folder>`.

Leave the client open while you play. It hands your unlocks to the game and sends your
checks to the server.

## 5. Start a match

BARchipelago isn't in BAR's lobby. Set up the match in the client's **Match Setup** tab:

1. **Game**: the BARchipelago version, picked from your `games` folder.
2. **Map**: picked from your `maps` folder.
3. **Players**: the first player is you. Add a row for each friend joining, and use the
   same name they'll type in their own script.
4. **AI**: add AIs one at a time, or use **Fill teams 1 and 2 to** to fill both sides,
   for example 8 each for an 8v8.
5. Give each row a **team** (players on the same team are allies) and a faction.
6. Press **Save and launch**. This writes `script.txt` in the data folder and starts BAR
   with it.

To reuse game settings from BAR's lobby, press **Browse...** next to **Lobby preset** and
choose a saved Chobby preset file (`.json`). If it holds several presets, pick one from the
list. That brings in the preset's modoptions, map and start boxes: Team 1 gets the first
box, Team 2 the second, and so on. **Import** applies the picked preset again, and
**Clear options** goes back to the defaults.

The tab opens whatever `script.txt` already holds. To keep several setups, type another
file name next to **Start script**, then use **Load** and **Save**.

Once the match loads, a status line near the top of the screen shows whether the game is
connected to the client. Units you haven't unlocked are greyed out in the build menus.

Without the tab, type `/launch` or `/launch <script>` in the client to start a script
you wrote yourself. Type `/engine` to list your engine versions or pick one.

## Playing with friends

- Everyone needs the same `.sdz`, map and BAR version. Each player runs their own
  Archipelago client.
- The host ticks **Host for other players** in Match Setup, adds a player row for each
  friend, and lets UDP 8452 through their router and firewall.
- Everyone else fills in **Or join another player's game** at the bottom of Match Setup:
  the host's address and port, their own name exactly as the host typed it, and a
  password only if the host set one. **Save and join** writes `client_script.txt` and
  starts BAR. The host has to start first.
- Joining doesn't need the map, players or AI filled in: the host sends all of that.

## If something goes wrong

- **No status line, and everything can be built.** The mod didn't load. Check the `.sdz`
  is in `data\games` and that `GameType` matches its version.
- **Units stay locked.** Make sure the client is open and connected, then type `/bar` in
  it.
- **Sync errors in multiplayer.** Players have different BAR versions. Open the normal BAR
  lobby on every machine so each one updates, then try again.
- In every case, `infolog.txt` in the data folder shows what happened. Search it for
  `[AP]`.
