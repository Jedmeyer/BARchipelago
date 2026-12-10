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
3. Put the Barchipelago source code into a folder name `BARchipelago.sdd`

The folder structure should look like
```
...\BEYOND-ALL-REASON\DATA\GAMES
└───BARchipelago.sdd
    ├───apworld
    │   └───barchipelago
    │       └───docs
    ├───luarules
    │   ├───archipelago
    │   └───gadgets
    ├───luaui
    │   └───widgets
    └───tools

```
You don't need the `apworld` folder in the Spring Data Directory.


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

You must keep the client open while you play. It hands your unlocks to the game and sends your
checks to the server.

## 5. Start a match

BARchipelago isn't in BAR's lobby, so you start it with a `script.txt`. For one player
against one AI, save this as `script.txt` in the data folder:

```
[GAME]
{
	GameType=BARchipelago <version>;
	MapName=Shallow Straits v1.0.1;
	IsHost=1;
	HostIP=127.0.0.1;
	HostPort=0;
	MyPlayerName=Player;
	StartPosType=2;

	[PLAYER0]
	{
		Name=Player;
		Team=0;
		Spectator=0;
	}
	[AI0]
	{
		Name=Enemy;
		ShortName=BARb;
		Version=stable;
		Team=1;
		Host=0;
	}
	[TEAM0]
	{
		TeamLeader=0;
		AllyTeam=0;
		Side=Armada;
	}
	[TEAM1]
	{
		TeamLeader=0;
		AllyTeam=1;
		Side=Cortex;
	}
	[ALLYTEAM0]
	{
		NumAllies=0;
	}
	[ALLYTEAM1]
	{
		NumAllies=0;
	}
}
```

Replace `<version>` with the mod's version, for example `0.4`. `MapName` must match a
map you have downloaded. Then run this in PowerShell:

```powershell
$d = "$env:LOCALAPPDATA\Programs\Beyond-All-Reason\data"; & (Get-ChildItem "$d\engine\*\spring.exe" | Select-Object -Last 1) --isolation --write-dir $d "$d\script.txt"
```

Once the match loads, a status line near the top of the screen shows whether the game is
connected to the client. Units you haven't unlocked are greyed out in the build menus.

## Playing with friends

- Everyone needs the same `.sdz`, map and BAR version. Each player runs their own
  Archipelago client.
- The host's `script.txt` needs `HostIP=;` and `HostPort=8452;`, plus a `[PLAYERn]`
  and `[TEAMn]` block for each player.
- The host must let UDP 8452 through their router and firewall.
- Everyone else uses a short `script.txt` that points at the host:

  ```
  [GAME]
  {
  	HostIP=<host's public IP>;
  	HostPort=8452;
  	IsHost=0;
  	MyPlayerName=<your Name from the host's script>;
  }
  ```

## If something goes wrong

- **No status line, and everything can be built.** The mod didn't load. Check the `.sdz`
  is in `data\games` and that `GameType` matches its version.
- **Units stay locked.** Make sure the client is open and connected, then type `/bar` in
  it.
- **Sync errors in multiplayer.** Players have different BAR versions. Open the normal BAR
  lobby on every machine so each one updates, then try again.
- In every case, `infolog.txt` in the data folder shows what happened. Search it for
  `[AP]`.
