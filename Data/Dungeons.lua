-- Dungeon and raid entrances: where a ghost comes back to life (a wing of a dungeon is an entry of its own).
--   { cont = continent, x = world X (north), y = world Y (west), { instanceID, minLevel, maxLevel, raid, nameEN, nameDE }, ... }
--   or { map = uiMapID, x, y = position on that zone's map (0..1), ... } where the tables give no world spot.
-- German names are Mundi's for the classic instances; the others come from the game at runtime.
-- Entrances and levels taken from OpenMap (https://github.com/openmap-world/openmap,
-- OpenMap/Data/Forever/Places.lua: instances, generated there from the game's tables of build 1.60.1).
-- Used under the MIT License:
--
-- MIT License
--
-- Copyright (c) 2026 OpenMap contributors
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.


local _, ns = ...

ns.DUNGEONS = {
	{ cont = 0, x = -231.0, y = 1571.6, { 33, 20, 30, false, "Shadowfang Keep", "Burg Schattenfang" } },
	{ cont = 0, x = -8762.4, y = 848.0, { 34, 24, 32, false, "Stormwind Stockade", "Das Verlies" } },
	{ cont = 0, x = -11207.8, y = 1681.2, { 36, 17, 26, false, "Deadmines", "Die Todesminen" } },
	{ cont = 1, x = -751.1, y = -2209.2, { 43, 15, 24, false, "Wailing Caverns", "Die Höhlen des Wehklagens" } },
	{ cont = 1, x = -4459.4, y = -1660.2, { 47, 29, 38, false, "Razorfen Kraul", "Kral der Klingenhauer" } },
	{ cont = 1, x = 4249.1, y = 748.4, { 48, 24, 32, false, "Blackfathom Deeps", "Tiefschwarze Grotte" } },
	{ cont = 0, x = -6060.2, y = -2955.0, { 70, 41, 51, false, "Uldaman" } },
	{ cont = 0, x = -5162.7, y = 931.6, { 90, 29, 38, false, "Gnomeregan" } },
	{ cont = 0, x = -10170.1, y = -3996.0, { 109, 50, 60, false, "Sunken Temple", "Der Tempel von Atal'Hakkar" } },
	{ cont = 1, x = -4662.9, y = -2535.9, { 129, 37, 46, false, "Razorfen Downs", "Hügel der Klingenhauer" } },
	{ cont = 0, x = 2892.2, y = -811.3, { 189, 30, 38, false, "Scarlet Monastery - Graveyard", "Scharlachrotes Kloster - Friedhof" }, { 189, 33, 41, false, "Scarlet Monastery - Library", "Scharlachrotes Kloster - Bibliothek" }, { 189, 36, 44, false, "Scarlet Monastery - Armory", "Scharlachrotes Kloster - Waffenkammer" }, { 189, 38, 46, false, "Scarlet Monastery - Cathedral", "Scharlachrotes Kloster - Kathedrale" } },
	{ cont = 1, x = -6790.6, y = -2891.3, { 209, 44, 54, false, "Zul'Farrak" } },
	{ cont = 0, x = -7522.5, y = -1233.0, { 229, 55, 60, false, "Lower Blackrock Spire", "Untere Schwarzfelsspitze" }, { 229, 59, 60, false, "Upper Blackrock Spire", "Obere Schwarzfelsspitze" }, { 409, 60, 60, true, "Molten Core", "Geschmolzener Kern" }, { 469, 60, 60, true, "Blackwing Lair", "Pechschwingenhort" } },
	{ cont = 0, x = -7178.1, y = -928.6, { 230, 52, 60, false, "Blackrock Depths", "Schwarzfelstiefen" } },
	{ cont = 1, x = -4753.3, y = -3752.4, { 249, 60, 60, true, "Onyxia's Lair", "Onyxias Hort" } },
	{ cont = 0, x = 1274.8, y = -2552.6, { 289, 58, 60, false, "Scholomance" } },
	{ cont = 0, x = -11916.1, y = -1224.6, { 309, 60, 60, true, "Zul'Gurub" } },
	{ cont = 0, x = 3392.3, y = -3378.5, { 329, 58, 60, false, "Stratholme" } },
	{ cont = 1, x = -1432.7, y = 2925.0, { 349, 46, 55, false, "Maraudon" } },
	{ cont = 1, x = 1816.8, y = -4423.4, { 389, 13, 18, false, "Ragefire Chasm", "Der Flammenschlund" } },
	{ cont = 1, x = -3908.0, y = 1130.0, { 429, 54, 60, false, "Dire Maul - East", "Düsterbruch - Ost" }, { 429, 56, 60, false, "Dire Maul - West", "Düsterbruch - West" }, { 429, 56, 60, false, "Dire Maul - North", "Düsterbruch - Nord" } },
	{ cont = 1, x = -8114.5, y = 1526.4, { 509, 60, 60, true, "Ruins of Ahn'Qiraj", "Ruinen von Ahn'Qiraj" }, { 531, 60, 60, true, "Ahn'Qiraj Temple", "Tempel von Ahn'Qiraj" } },
	{ map = 1416, x = 0.085, y = 0.593, { 2959, 28, 35, false, "City of Dalaran" } },
	{ map = 1434, x = 0.213, y = 0.278, { 2970, 35, 42, false, "The Drowned City" } },
	{ map = 1447, x = 0.386, y = 0.332, { 2974, 55, 60, false, "Blackmaw Hold" } },
	{ map = 1445, x = 0.753, y = 0.141, { 2994, 48, 55, false, "Alcaz Prison" } },
	{ map = 1437, x = 0.478, y = 0.562, { 2998, 26, 33, false, "Excavation Site: Wetlands" } },
	{ map = 1458, x = 0.725, y = 0.114, { 2999, 15, 22, false, "Ruins of Lordaeron", "Ruinen von Lordaeron" } },
	{ map = 1449, x = 0.481, y = 0.061, { 3001, 58, 60, false, "Shaper's Terrace" } },
	{ map = 2548, x = 0.375, y = 0.373, { 3039, 40, 47, false, "Krol'dok Stronghold" } },
	{ map = 1455, x = 0.277, y = 0.479, { 3065, 13, 20, false, "The Hall of Thanes" } },
}
