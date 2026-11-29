# Battering Ram: Lootable impact kills (optional add-on)

Makes bodies of enemies killed by an impact lootable: an enemy you send flying that dies hitting a wall or the ground (also car kills). Needs Battering Ram 1.2.2 or later.

**You only need one of these two:** this add-on, or the Nexus mod [Impact Kill Looting Fix](https://www.nexusmods.com/cyberpunk2077/mods/28099). Both fix the same game bug; having both is harmless.

## The game bug

The game offers a body's loot, pick-up and takedown options only when the NPC's AI state says Dead (or Unconscious). An NPC killed by an impact can be left with another state (for example "Relaxed"), and the game even sets it back to that a second or two after the death. Its body then offers nothing, although it is dead with loot inside. Battering Ram throws enemies into walls, so it shows far more often than in the base game.

## What it does

When any NPC dies, its AI state is checked a second later and set to Dead if it is not Dead or Unconscious. A watcher on that NPC then sets it back to Dead whenever the game changes it. Ordinary deaths are already Dead and are not touched.

Each watcher is kept on its own NPC. (Battering Ram 1.2.1 had this fix built in, but kept all watchers in one shared list. NPCs dying at the same moment are handled on parallel threads and could damage that list, and the game then crashed on the next save load. That is why it left the main mod in 1.2.2.)

Impact Kill Looting Fix works differently: it changes the condition itself in two of the game's files, so the AI state no longer matters. It replaces those two files (checked: they match game 2.5 apart from that one change), so it can conflict with another mod that replaces the same files. This add-on replaces no game file.

With "Write a log" on in Battering Ram's Mod Settings, each body it fixes writes a line ("Lootable impact kills: NPC #nnnnn ... set to Dead").

## Install

With the game closed, unzip `BatteringRam-LootableImpactKills.zip` into the game folder, or copy the folder `r6/scripts/BluntLeapBodyFix` into the game's `r6/scripts` folder.

## Remove

With the game closed, delete `r6/scripts/BluntLeapBodyFix` from the game folder.
