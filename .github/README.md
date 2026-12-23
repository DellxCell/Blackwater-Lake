# Blackwater Lake

The first ever Custom Survival map for **Black Ops 7 Zombies**, made for **Kronos**.

Survive at the lake, cabin and cliffs of Ashes of the Damned, in Survival or Cursed Survival, solo or with a squad of up to 4.

![The pyramid floating over Blackwater Lake](../Screenshots/pyramid.png)

**Website:** https://dellxcell.github.io/Blackwater-Lake/

## Download

Install it from the **Kronos Workshop**, or get the zip from **[Releases](https://github.com/DellxCell/Blackwater-Lake/releases)** and follow [Install](#install) below.

| Mode | Where to find it | Players |
| --- | --- | --- |
| Survival | Zombies > Survival > Blackwater Lake | Solo, or a squad of up to 4 |
| Cursed Survival | Zombies > Cursed Survival > Blackwater Lake | Solo, or a squad of up to 4 |

## Features

**At the lake**
- **Pack-a-Punch** out on the snowy deck of the cabin
- **Der Wunderfizz** inside the cabin
- **Rampage Inducer** on the barrel by the cabin wall: turn it on when you want the rounds to speed up
- **T.E.D.D. Tasks** in Cursed Survival, from the console at the lake cabin; your reward waits in the T.E.D.D. reward box in the cabin's main room
- **Exfil:** after a successful exfil the match ends and moves on by itself, like on Kronos' own Survival maps

**Also**
- **Mister Peeks Mayhem:** pick the Mr. Peeks relic in Cursed Survival and Kronos' Mister Peeks Mayhem runs at the lake. Mr. Peeks shows up above the cabin entrance; shoot him to drop an egg
- **Restore Power:** the Restore Power objective shows on the HUD, with its timer during the pump and vines step
- **Klaus:** summon Klaus at the lake and he fights alongside you
- **Custom loading intro:** a 15-second picture intro of the cabin, pool room, living room, pyramid and cabin entrance plays while the map loads

## Save & Quit

Solo matches at the lake can be saved with **Save & Quit** and picked up later, even after you restart the game. It works in Survival, in Cursed Survival, and in Cursed Survival with the Mr. Peeks relic. It's part of the mod, so there's nothing extra to install.

- **Continue Saved Game** lists your save as **Blackwater Lake - Survival** or **Blackwater Lake - Cursed Survival**, with the lake's own picture.
- **Resume** puts you back at the lake in the mode you saved. If the power was on, it stays on.
- **Its own save:** the lake is part of Ashes of the Damned, but its save is separate. You can keep one lake save and one Ashes save at the same time, and neither replaces the other. Survival and Cursed Survival at the lake share the one lake save.
- **Ashes Survival saves reopen where you made them.** Kronos forgets the location of an Ashes of the Damned Survival save when the game restarts, and Resume then drops you back to the menus. This mod remembers the location for saves you make while it's installed.
- **Finish round 1 first.** The game saves at the end of each round, so a match picks up from the last round you finished. In round 1 there's nothing to save yet: Save & Quit tells you so and the match goes on.
- **Keep the mod turned on to see your lake save.** With the mod off it isn't listed, but it isn't lost. Turn the mod back on and it's there again.

### Lake saves from version 1.0 or older

Blackwater Lake never had a separate save mod, so there's nothing to remove, and updating to 1.1 doesn't touch your saves. Older versions kept a lake save in the Ashes of the Damned file, though, so it's listed as Ashes of the Damned. To turn it into a lake save:

1. With 1.1 installed, start a new Survival match at the lake, finish round 1, and use **Save & Quit**. This creates the lake's own save.
2. Close Black Ops 7.
3. Open `C:\Kronos\cod25\kronos\saves`. Copy `zm_sat_firefly.json` somewhere safe, then delete `blackwater_lake.json` and rename `zm_sat_firefly.json` to `blackwater_lake.json`.
4. Start the game. **Continue Saved Game** now lists your old match as Blackwater Lake.

Only do this if you made the old save in a Survival match at the lake. A normal Ashes Survival save looks the same in that file.

## Screenshots

| Pack-a-Punch on the cabin deck | Der Wunderfizz inside the cabin |
| --- | --- |
| ![Pack-a-Punch on the cabin deck](../Screenshots/pack-a-punch.png) | ![Der Wunderfizz inside the cabin](../Screenshots/wunderfizz.png) |

| Rampage Inducer | T.E.D.D. Tasks console |
| --- | --- |
| ![Rampage Inducer on the barrel, with the lake cabin behind it](../Screenshots/rampage-inducer.png) | ![T.E.D.D. Tasks console in the cabin](../Screenshots/tedd-tasks.png) |

![T.E.D.D. reward box in the cabin](../Screenshots/tedd-reward-box.png)

## Requirements

- Black Ops 7 with **Kronos** set up (run the Kronos launcher at least once)
- No other files needed: it doesn't replace any Kronos or game files

## Install

**From the Kronos Workshop:** find Blackwater Lake and install it. If you already have it, press **UPDATE** when 1.1 shows up.

**By hand:**

1. Download **[Blackwater-Lake-1.1.zip](https://github.com/DellxCell/Blackwater-Lake/releases/download/v1.1/Blackwater-Lake-1.1.zip)** from the [latest release](https://github.com/DellxCell/Blackwater-Lake/releases/latest).
2. Close Black Ops 7 and KronosLauncher completely.
3. If you're updating, delete the old `C:\Kronos\cod25\kronos\mods\blackwater_lake` folder first. Kronos keeps compiled copies of the old scripts in it and can go on using them. Your saves aren't in that folder.
4. Extract the zip into `C:\Kronos\cod25\kronos\mods`. You should end up with `C:\Kronos\cod25\kronos\mods\blackwater_lake\mod.json`, plus the `scripts`, `lua` and `images` folders next to it.
5. Launch the game through Kronos as usual.

The release also lists the mod's files one by one, without folders. Those are for the Kronos Workshop, which puts each file in its folder for you. To install by hand, use the zip.

> [!NOTE]
> Blackwater Lake is a Kronos mod in its own folder. It doesn't replace any Kronos or game files, so nothing shows as "Outdated" in the launcher, and no DLLs or system files are involved. To remove it, delete `C:\Kronos\cod25\kronos\mods\blackwater_lake`.

> [!IMPORTANT]
> **Upgrading from the old version (the one you copied into the Kronos folder, released November 8):** first press **Update Now** in the Kronos launcher to put the original Kronos files back, then delete these old Blackwater files from `C:\Kronos\cod25\kronos`, and install the mod as above:
>
> - `custom_scripts\zm_blackwater_lake.gsc` and `custom_scripts\zm_blackwater_lake.gscc`
> - `Assets\Lua\blackwater_intro_post.lua`
> - `Assets\Images\blackwater_intro_01.png` to `blackwater_intro_05.png`, `blackwater_lake_save.png` and `blackwater_lake_save_tile.png`
>
> If the old files stay, Kronos skips the mod's copies.

## Known issues

- Squad play hasn't been fully tested yet.
- Dropped loot showing a grey rarity outline in Cursed Survival also happens on a clean Kronos install without any mods, so it isn't caused by Blackwater Lake. The [Cursed Survival Rarity Outline Fix](https://github.com/DellxCell/Cursed-Survival-Rarity-Outline-Fix) fixes it.

---

Made by **DellxCell** (The Hamster).
