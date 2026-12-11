-- Fishing per zone: [uiMapID] = the zone's base fishing level. A cast lands with (skill - base + 5)%
-- chance, so from base + 95 every cast lands: the "skill for the zone" fishing guides give.
-- The client doesn't carry these (the server rolls each catch). Values as the cMaNGOS project keeps them
-- (classic-db, skill_fishing_base_level), as collected by OpenMap (https://github.com/openmap-world/openmap,
-- OpenMap/Data/Forever/Fishing.lua). Used under the MIT License:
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

ns.FISHING = {
	-- Eastern Kingdoms
	[1416] = 130,   -- Alterac Mountains
	[1417] = 130,   -- Arathi Highlands
	[1420] = -70,   -- Tirisfal Glades
	[1421] = -20,   -- Silverpine Forest
	[1422] = 205,   -- Western Plaguelands
	[1423] = 330,   -- Eastern Plaguelands
	[1424] = 55,    -- Hillsbrad Foothills
	[1425] = 205,   -- The Hinterlands
	[1426] = -70,   -- Dun Morogh
	[1428] = 330,   -- Burning Steppes
	[1429] = -70,   -- Elwynn Forest
	[1430] = 330,   -- Deadwind Pass
	[1431] = 55,    -- Duskwood
	[1432] = -20,   -- Loch Modan
	[1433] = 55,    -- Redridge Mountains
	[1434] = 130,   -- Stranglethorn Vale
	[1435] = 130,   -- Swamp of Sorrows
	[1436] = -20,   -- Westfall
	[1437] = 55,    -- Wetlands
	-- Kalimdor
	[1411] = -70,   -- Durotar
	[1412] = -70,   -- Mulgore
	[1413] = -20,   -- The Barrens
	[1438] = -70,   -- Teldrassil
	[1439] = -20,   -- Darkshore
	[1440] = 55,    -- Ashenvale
	[1441] = 130,   -- Thousand Needles
	[1442] = 55,    -- Stonetalon Mountains
	[1443] = 130,   -- Desolace
	[1444] = 205,   -- Feralas
	[1445] = 130,   -- Dustwallow Marsh
	[1446] = 205,   -- Tanaris
	[1447] = 205,   -- Azshara
	[1448] = 205,   -- Felwood
	[1449] = 205,   -- Un'Goro Crater
	[1450] = 205,   -- Moonglade
	[1451] = 330,   -- Silithus
	[1452] = 330,   -- Winterspring
	-- cities
	[1453] = -20,   -- Stormwind City
	[1454] = -20,   -- Orgrimmar
	[1455] = -20,   -- Ironforge
	[1456] = -20,   -- Thunder Bluff
	[1457] = -20,   -- Darnassus
	[1458] = -20,   -- Undercity
}
