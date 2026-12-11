-- Boats, zeppelins and airships: their docks and the way each one really sails, in world yards per
-- continent (0 Eastern Kingdoms, 1 Kalimdor, 2991 Zephras Isle).
--   docks[i]  = { kind, faction, continent, x, y, to = { dock, ... }, name = { English, German } }
--               faction "A", "H" or "N" (both); without a name the tooltip uses the zone's name from the game
--   routes[i] = { kind, faction, { dock, ... }, { { continent, { x1, y1, x2, y2, ... } }, ... } }
--               the way from dock to dock in pieces per continent; between two pieces it crosses the open sea
-- Positions and ways taken from OpenMap (https://github.com/openmap-world/openmap,
-- OpenMap/Data/Forever/Places.lua: transports and sailings, generated there from the game's tables of
-- build 1.60.1.70245). Docks merged, factions and names added for Mundi. Used under the MIT License:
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

ns.TRANSPORTS = {
	docks = {
		{ "boat", "N", 1, -1005.6, -3841.6, to = { 2 }, name = { "Ratchet", "Ratschet" } }, -- [1]
		{ "boat", "N", 0, -14277.7, 582.9, to = { 1 }, name = { "Booty Bay", "Beutebucht" } }, -- [2]
		{ "zeppelin", "H", 0, -12464, 231.6, to = { 4, 9 }, name = { "Grom'gol Base Camp", "Basislager von Grom'gol" } }, -- [3]
		{ "zeppelin", "H", 1, 1360.9, -4631.3, to = { 3, 9 }, name = { "Orgrimmar", "Orgrimmar" } }, -- [4]
		{ "boat", "A", 0, -3905.2, -585.8, to = { 6 }, name = { "Menethil Harbor", "Hafen von Menethil" } }, -- [5]
		{ "boat", "A", 1, -4016.4, -4740.6, to = { 5 }, name = { "Theramore", "Theramore" } }, -- [6]
		{ "boat", "A", 1, 8532, 1023.7, to = { 8 }, name = { "Rut'theran Village", "Rut'theran" } }, -- [7]
		{ "boat", "A", 1, 6594.4, 759.8, to = { 7 }, name = { "Auberdine", "Auberdine" } }, -- [8]
		{ "zeppelin", "H", 0, 2062.6, 235.3, to = { 3, 4 }, name = { "Undercity", "Unterstadt" } }, -- [9]
		{ "boat", "A", 1, -4197.3, 3286.6, to = { 11 }, name = { "Feathermoon Stronghold", "Mondfederfeste" } }, -- [10]
		{ "boat", "A", 1, -4347.8, 2444.4, to = { 10 } }, -- [11]
		{ "boat", "A", 0, -3709.5, -575.1, to = { 13 }, name = { "Menethil Harbor", "Hafen von Menethil" } }, -- [12]
		{ "boat", "A", 0, -1102.6, -554.7, to = { 14 }, name = { "Southshore", "Süderstade" } }, -- [13]
		{ "boat", "A", 1, 6406.2, 823.1, to = { 12 }, name = { "Auberdine", "Auberdine" } }, -- [14]
		{ "boat", "N", 1, -6932.6, -4950.8, to = { 16 } }, -- [15]
		{ "boat", "N", 0, -8232.3, -5800.8, to = { 15 } }, -- [16]
		{ "airship", "A", 0, 544.8, 424.2, to = { 18 } }, -- [17]
		{ "airship", "A", 2991, 1848.3, 569.1, to = { 17 } }, -- [18]
		{ "airship", "H", 1, -802, 366.5, to = { 20 } }, -- [19]
		{ "airship", "H", 2991, 1952.5, 1019.1, to = { 19 } }, -- [20]
		{ "boat", "A", 1, 6548.3, 942.2, to = { 22 }, name = { "Auberdine", "Auberdine" } }, -- [21]
		{ "boat", "A", 0, -8654.5, 1344.4, to = { 21 }, name = { "Stormwind Harbor", "Hafen von Sturmwind" } }, -- [22]
	},
	routes = {
		-- Booty Bay - Ratchet
		{ "boat", "N", { 1, 2 }, { { 1, { -1006, -3842, -935, -3918, -950, -3981, -1092, -4125, -1209, -4534, -1312, -4778, -1449, -4948, -1653, -5107, -1867, -5197 } }, { 0, { -14336, 1558, -14367, 1302, -14338, 1081, -14367, 867, -14343, 635, -14278, 583 } } } },
		-- Grom'gol - Orgrimmar
		{ "zeppelin", "H", { 3, 4 }, { { 0, { -12464, 232, -12565, 142, -12678, 177, -12730, 296, -12603, 1010 } }, { 1, { 1132, -5493, 1167, -5201, 1127, -4527, 1223, -4465, 1299, -4508, 1361, -4631 } } } },
		-- Menethil Ships
		{ "boat", "A", { 5, 6 }, { { 0, { -3905, -586, -3831, -529, -3790, -422, -3809, -232, -3999, 44, -4026, 376, -4008, 516 } }, { 1, { -4301, -5732, -4264, -4823, -4201, -4719, -4101, -4692, -4016, -4741 } } } },
		-- Rut'theran - Auberdine
		{ "boat", "A", { 7, 8 }, { { 1, { 8532, 1024, 8505, 932, 8448, 851, 8348, 803, 8138, 765, 7612, 747, 7304, 650, 6968, 578, 6766, 564, 6655, 589, 6593, 672, 6594, 760 } } } },
		-- Undercity - Grom'gol
		{ "zeppelin", "H", { 3, 9 }, { { 0, { -12407, 212, -12366, 34, -12302, -86, -12185, -257, -12008, -391, -11373, -402 } }, { 0, { 2299, -1002, 2298, -207, 2199, 102, 2130, 201, 2063, 235 } } } },
		-- Orgrimmar - Undercity
		{ "zeppelin", "H", { 4, 9 }, { { 1, { 1318, -4658, 1295, -4556, 1263, -4536, 1224, -4564, 1219, -4625, 1268, -4962, 1260, -5494 } }, { 0, { 3170, 1873, 3050, 1770, 2731, 1578, 2319, 1227, 2124, 1023, 1989, 780, 1950, 600, 1946, 465, 1988, 343, 2062, 293 } } } },
		-- Feathermoon - Feralas
		{ "boat", "A", { 10, 11 }, { { 1, { -4197, 3287, -4200, 2900, -4238, 2588, -4267, 2484, -4348, 2444 } } } },
		-- Menethil - Southshore - Auberdine
		{ "boat", "A", { 12, 13, 14 }, { { 0, { -3709, -575, -3740, -495, -3725, -388, -3628, -292, -3474, -274, -3179, -339, -2988, -429, -2778, -597, -2544, -951, -2041, -1075, -1606, -952, -1307, -802, -1134, -676, -1103, -555, -1160, -341, -1537, -125, -1743, 38 } }, { 1, { 5808, 1312, 5837, 1116, 5904, 961, 5982, 841, 6077, 746, 6190, 703, 6299, 698, 6376, 761, 6406, 823 } } } },
		-- Steamwheedle Port - Powderfuse Port
		{ "boat", "N", { 15, 16 }, { { 1, { -6933, -4951, -7046, -4972, -7127, -5056, -7298, -5355, -7340, -5490, -7341, -5746 } }, { 0, { -8230, -6340, -8226, -6110, -8159, -5918, -8176, -5843, -8232, -5801 } } } },
		-- Alterac Mountains - Zephras Isle
		{ "airship", "A", { 17, 18 }, { { 0, { 545, 424, 488, 559, 403, 640, 223, 675, -11, 779, -472, 1153 } }, { 2991, { 1202, 482, 1413, 626, 1525, 624, 1742, 480, 1802, 327, 1882, 255, 1983, 254, 2028, 315, 2000, 370, 1926, 429, 1848, 569 } } } },
		-- Mulgore - Zephras Isle
		{ "airship", "H", { 19, 20 }, { { 1, { -802, 367, -1034, 518, -1786, -70 } }, { 2991, { 1123, 536, 1332, 593, 1582, 717, 1924, 946, 1953, 1019 } } } },
		-- Stormwind - Auberdine
		{ "boat", "A", { 21, 22 }, { { 1, { 6548, 942, 6448, 1023, 6405, 1116, 6397, 1272, 6485, 1814 } }, { 0, { -8951, 1780, -8948, 1564, -8883, 1423, -8794, 1343, -8711, 1328, -8654, 1344 } } } },
	},

}
