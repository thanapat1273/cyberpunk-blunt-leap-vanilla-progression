-- Blunt Leap: kill every hostile NPC within 30 m at once (CET console, one line).
-- Needs the test add-on (addons/TestTools, r6/scripts/BluntLeapTest installed).
--
-- Many deaths in the same moment: the game handles them on several threads
-- at once. Used to check that this no longer crashes the game on the next
-- load (in 1.2.1 it could damage a list on the mod's system). All around V,
-- not only on screen. Change 30 for another radius (metres).

print(Game.GetScriptableSystemsContainer():Get("BluntLeapTestSystem"):KillNearby(30))
