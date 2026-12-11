-- The dungeon atlas: Blizzard's own map of each classic dungeon and raid (the client's files, a picture per
-- floor: 4 x 3 tiles of 256 px, the picture 1002 x 668 of its 1024 x 768) and where its bosses are (floor by floor).
--   [instanceID] = { floors = { { tiles = { 12 file IDs, row by row }, name = floor (English), wing = which
--     wing's floor }, ... }, bosses = { { name (English), floor, x, y (0..1 on the picture) }, ... } }
-- Taken from OpenMap (https://github.com/openmap-world/openmap, OpenMap/Data/Forever/DungeonMaps.lua and
-- DungeonBosses.lua), generated there from the game's tables and the WoW Forever install's files.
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

ns.DUNGEON_ATLAS = {
	[33] = { -- Shadowfang Keep
		floors = {
			{ tiles = { 448226, 448230, 448231, 448232, 448233, 448234, 448235, 448236, 448237, 448227, 448228, 448229 }, name = "The Courtyard" },
			{ tiles = { 448238, 448242, 448243, 448244, 448245, 448246, 448247, 448248, 448249, 448239, 448240, 448241 }, name = "Dining Hall" },
			{ tiles = { 448250, 448254, 448255, 448256, 448257, 448258, 448259, 448260, 448261, 448251, 448252, 448253 }, name = "The Vacant Den" },
			{ tiles = { 448262, 448266, 448267, 448268, 448269, 448270, 448271, 448272, 448273, 448263, 448264, 448265 }, name = "Lower Observatory" },
			{ tiles = { 448274, 448278, 448279, 448280, 448281, 448282, 448283, 448284, 448285, 448275, 448276, 448277 }, name = "Upper Observatory" },
			{ tiles = { 448286, 448290, 448291, 448292, 448293, 448294, 448295, 448296, 448297, 448287, 448288, 448289 }, name = "Lord Godfrey's Chamber" },
			{ tiles = { 448298, 448302, 448303, 448304, 448305, 448306, 448307, 448308, 448309, 448299, 448300, 448301 }, name = "The Wall Walk" },
		},
		bosses = {
			{ "Commander Springvale", 1, 0.2804, 0.5973 },
			{ "Baron Silverlaine", 2, 0.3044, 0.7740 },
		},
	},
	[34] = { -- Stormwind Stockade
		floors = {
			{ tiles = { 455959, 455963, 455964, 455965, 455966, 455967, 455968, 455969, 455970, 455960, 455961, 455962 } },
		},
		bosses = {
		},
	},
	[36] = { -- Deadmines
		floors = {
			{ tiles = { 449591, 449595, 449596, 449597, 449598, 449599, 449600, 449601, 449602, 449592, 449593, 449594 }, name = "The Deadmines" },
			{ tiles = { 449603, 449607, 449608, 449609, 449610, 449611, 449612, 449613, 449614, 449604, 449605, 449606 }, name = "Ironclad Cove" },
		},
		bosses = {
			{ "Rhahk'Zor", 1, 0.3653, 0.6123 },
			{ "Sneed", 1, 0.5020, 0.8683 },
			{ "Gilnid", 2, 0.1248, 0.7590 },
			{ "Captain Greenskin", 2, 0.6076, 0.3748 },
			{ "Mr. Smite", 2, 0.5518, 0.2536 },
			{ "Cookie", 2, 0.6763, 0.4017 },
			{ "Edwin VanCleef", 2, 0.6076, 0.4489 },
		},
	},
	[43] = { -- Wailing Caverns
		floors = {
			{ tiles = { 448454, 448458, 448459, 448460, 448461, 448462, 448463, 448464, 448465, 448455, 448456, 448457 } },
		},
		bosses = {
			{ "Lady Anacondra", 1, 0.3060, 0.4303 },
			{ "Lord Cobrahn", 1, 0.1667, 0.5676 },
			{ "Kresh", 1, 0.3852, 0.3607 },
			{ "Lord Pythas", 1, 0.1913, 0.3955 },
			{ "Skum", 1, 0.6230, 0.7439 },
			{ "Lord Serpentis", 1, 0.6161, 0.5389 },
			{ "Verdan the Everliving", 1, 0.5546, 0.4652 },
			{ "Mutanus the Devourer", 1, 0.3456, 0.1373 },
		},
	},
	[47] = { -- Razorfen Kraul
		floors = {
			{ tiles = { 448106, 448110, 448111, 448112, 448113, 448114, 448115, 448116, 448117, 448107, 448108, 448109 } },
		},
		bosses = {
			{ "Roogug", 1, 0.4271, 0.5630 },
			{ "Aggem Thorncurse", 1, 0.8019, 0.5164 },
			{ "Death Speaker Jargba", 1, 0.8730, 0.4221 },
			{ "Overlord Ramtusk", 1, 0.5710, 0.3053 },
			{ "Agathelos the Raging", 1, 0.0806, 0.6885 },
			{ "Charlga Razorflank", 1, 0.2172, 0.3135 },
		},
	},
	[48] = { -- Blackfathom Deeps
		floors = {
			{ tiles = { 447578, 447582, 447583, 447584, 447585, 447586, 447587, 447588, 447589, 447579, 447580, 447581 }, name = "The Pool of Ask'Ar" },
			{ tiles = { 447590, 447594, 447595, 447596, 447597, 447598, 447599, 447600, 447601, 447591, 447592, 447593 }, name = "Moonshrine Sanctum" },
			{ tiles = { 447602, 447606, 447607, 447608, 447609, 447610, 447611, 447612, 447613, 447603, 447604, 447605 }, name = "The Forgotten Pool" },
		},
		bosses = {
			{ "Ghamoo-ra", 1, 0.3333, 0.6069 },
			{ "Lady Sarevess", 1, 0.1119, 0.3896 },
			{ "Gelihast", 1, 0.5433, 0.5642 },
			{ "Twilight Lord Kelris", 2, 0.5239, 0.8082 },
			{ "Aku'mai", 2, 0.8552, 0.8642 },
			{ "Old Serra'kis", 3, 0.5866, 0.3090 },
		},
	},
	[70] = { -- Uldaman
		floors = {
			{ tiles = { 448430, 448434, 448435, 448436, 448437, 448438, 448439, 448440, 448441, 448431, 448432, 448433 }, name = "Hall of the Keepers" },
			{ tiles = { 448442, 448446, 448447, 448448, 448449, 448450, 448451, 448452, 448453, 448443, 448444, 448445 }, name = "Khaz'Goroth's Seat" },
		},
		bosses = {
			{ "Revelosh", 1, 0.5342, 0.7254 },
			{ "The Lost Dwarves", 1, 0.5847, 0.9201 },
			{ "Ironaya", 1, 0.3730, 0.7398 },
			{ "Obsidian Sentinel", 1, 0.2894, 0.5974 },
			{ "Ancient Stone Keeper", 1, 0.4754, 0.4406 },
			{ "Galgann Firehammer", 1, 0.2678, 0.3279 },
			{ "Grimlok", 1, 0.2199, 0.2561 },
			{ "Archaedas", 2, 0.5533, 0.5041 },
		},
	},
	[90] = { -- Gnomeregan
		floors = {
			{ tiles = { 449580, 449584, 449585, 449586, 449587, 449588, 449589, 449590, 449627, 449581, 449582, 449583 }, name = "The Hall of Gears" },
			{ tiles = { 449628, 449632, 449633, 449634, 449635, 449636, 449637, 449638, 449639, 449629, 449630, 449631 }, name = "The Dormitory" },
			{ tiles = { 449640, 449644, 449645, 449646, 449647, 449648, 449649, 449650, 449651, 449641, 449642, 449643 }, name = "Launch Bay" },
			{ tiles = { 449652, 449656, 449657, 449658, 449659, 449660, 449661, 449662, 449663, 449653, 449654, 449655 }, name = "Tinkers' Court" },
		},
		bosses = {
			{ "Grubbis", 1, 0.7787, 0.6701 },
			{ "Viscous Fallout", 2, 0.7596, 0.4652 },
			{ "Electrocutioner 6000", 2, 0.2432, 0.6844 },
			{ "Crowd Pummeler 9-60", 3, 0.4317, 0.8832 },
			{ "Mekgineer Thermaplugg", 4, 0.3115, 0.3033 },
		},
	},
	[109] = { -- Sunken Temple
		floors = {
			{ tiles = { 452514, 452518, 452519, 452520, 452521, 452522, 452523, 452524, 452525, 452515, 452516, 452517 } },
		},
		bosses = {
			{ "Avatar of Hakkar", 1, 0.2432, 0.4590 },
			{ "Jammal'an the Prophet", 1, 0.7609, 0.4590 },
			{ "Shade of Eranikus", 1, 0.6708, 0.8770 },
		},
	},
	[129] = { -- Razorfen Downs
		floors = {
			{ tiles = { 448094, 448098, 448099, 448100, 448101, 448102, 448103, 448104, 448105, 448095, 448096, 448097 } },
		},
		bosses = {
			{ "Tuten'kash", 1, 0.5943, 0.3402 },
			{ "Mordresh Fire Eye", 1, 0.8607, 0.4672 },
			{ "Glutton", 1, 0.3429, 0.6680 },
			{ "Amnennar the Coldbringer", 1, 0.4454, 0.6045 },
		},
	},
	[189] = { -- Scarlet Monastery
		floors = {
			{ tiles = { 449760, 449764, 449765, 449766, 449767, 449768, 449769, 449770, 449771, 449761, 449762, 449763 }, name = "Graveyard" },
			{ tiles = { 449772, 449776, 449777, 449778, 449779, 449780, 449781, 449782, 449783, 449773, 449774, 449775 }, name = "Library" },
			{ tiles = { 449784, 449788, 449789, 449790, 449791, 449792, 449793, 449794, 449795, 449785, 449786, 449787 }, name = "Armory" },
			{ tiles = { 449796, 449800, 449801, 449802, 449803, 449804, 449805, 449806, 449807, 449797, 449798, 449799 }, name = "Cathedral" },
		},
		bosses = {
		},
	},
	[209] = { -- Zul'Farrak
		floors = {
			{ tiles = { 449820, 449824, 449825, 449826, 449827, 449828, 449829, 449830, 449831, 449821, 449822, 449823 } },
		},
		bosses = {
			{ "Hydromancer Velratha", 1, 0.3362, 0.4484 },
			{ "Gahz'rilla", 1, 0.2809, 0.3828 },
			{ "Antu'sul", 1, 0.6462, 0.2766 },
			{ "Theka the Martyr", 1, 0.5314, 0.2623 },
			{ "Witch Doctor Zum'rah", 1, 0.4426, 0.1762 },
			{ "Chief Ukorz Sandscalp", 1, 0.4221, 0.3299 },
		},
	},
	[229] = { -- Blackrock Spire
		floors = {
			{ tiles = { 447662, 447666, 447667, 447668, 447669, 447670, 447671, 447672, 447673, 447663, 447664, 447665 }, name = "Tazz'Alor", wing = "Lower Blackrock Spire" },
			{ tiles = { 447674, 447678, 447679, 447680, 447681, 447682, 447683, 447684, 447685, 447675, 447676, 447677 }, name = "Skitterweb Tunnels", wing = "Lower Blackrock Spire" },
			{ tiles = { 447686, 447690, 447691, 447692, 447693, 447694, 447695, 447696, 447697, 447687, 447688, 447689 }, name = "Hordemar City", wing = "Lower Blackrock Spire" },
			{ tiles = { 447698, 447702, 447703, 447704, 447705, 447706, 447707, 447708, 447709, 447699, 447700, 447701 }, name = "Hall of Blackhand", wing = "Lower Blackrock Spire" },
			{ tiles = { 447710, 447714, 447715, 447716, 447717, 447718, 447719, 447720, 447721, 447711, 447712, 447713 }, name = "Halycon's Lair", wing = "Lower Blackrock Spire" },
			{ tiles = { 447722, 447726, 447727, 447728, 447729, 447730, 447731, 447732, 447733, 447723, 447724, 447725 }, name = "Chamber of Battle", wing = "Lower Blackrock Spire" },
			{ tiles = { 447734, 447738, 447739, 447740, 447741, 447742, 447743, 447744, 447745, 447735, 447736, 447737 }, wing = "Upper Blackrock Spire" },
		},
		bosses = {
			{ "War Master Voone", 1, 0.5246, 0.5451 },
			{ "Shadow Hunter Vosh'gajin", 2, 0.5533, 0.6926 },
			{ "Mother Smolderweb", 2, 0.6207, 0.7414 },
			{ "Highlord Omokk", 3, 0.3866, 0.5902 },
			{ "Urok Doomhowl", 4, 0.4549, 0.5574 },
			{ "Quartermaster Zigris", 5, 0.5396, 0.8443 },
			{ "Halycon", 5, 0.3798, 0.8402 },
			{ "Gizrul the Slavener", 5, 0.3948, 0.7930 },
			{ "Overlord Wyrmthalak", 6, 0.5751, 0.6004 },
			{ "Pyroguard Emberseer", 6, 0.3033, 0.2664 },
		},
	},
	[230] = { -- Blackrock Depths
		floors = {
			{ tiles = { 447638, 447642, 447643, 447644, 447645, 447646, 447647, 447648, 447649, 447639, 447640, 447641 }, name = "Detention Block" },
			{ tiles = { 447650, 447654, 447655, 447656, 447657, 447658, 447659, 447660, 447661, 447651, 447652, 447653 }, name = "Shadowforge City" },
		},
		bosses = {
			{ "High Interrogator Gerstahn", 1, 0.4740, 0.9221 },
			{ "Lord Roccor", 1, 0.5560, 0.6701 },
			{ "Houndmaster Grebmar", 1, 0.5350, 0.5735 },
			{ "Ring of Law", 1, 0.4978, 0.6458 },
			{ "Lord Incendius", 1, 0.5642, 0.3115 },
			{ "Fineous Darkvire", 1, 0.6352, 0.2111 },
			{ "Bael'Gar", 1, 0.2514, 0.5348 },
			{ "Pyromancer Loregrain", 2, 0.5492, 0.9488 },
			{ "Warder Stilgiss", 2, 0.6025, 0.6598 },
			{ "General Angerforge", 2, 0.3634, 0.8238 },
			{ "Golem Lord Argelmach", 2, 0.3648, 0.6516 },
			{ "Hurley Blackbreath", 2, 0.5057, 0.7048 },
			{ "Phalanx", 2, 0.4582, 0.5647 },
			{ "Ribbly Screwspigot", 2, 0.5255, 0.6254 },
			{ "Plugger Spazzring", 2, 0.4772, 0.6571 },
			{ "Ambassador Flamelash", 2, 0.5383, 0.4857 },
			{ "The Seven", 2, 0.5383, 0.2480 },
			{ "Magmus", 2, 0.7964, 0.1189 },
			{ "Emperor Dagran Thaurissan", 2, 0.9098, 0.1189 },
		},
	},
	[249] = { -- Onyxia's Lair
		floors = {
			{ tiles = { 448070, 448074, 448075, 448076, 448077, 448078, 448079, 448080, 448081, 448071, 448072, 448073 } },
		},
		bosses = {
			{ "Onyxia", 1, 0.6724, 0.3099 },
		},
	},
	[289] = { -- Scholomance
		floors = {
			{ tiles = { 448178, 448182, 448183, 448184, 448185, 448186, 448187, 448188, 448189, 448179, 448180, 448181 }, name = "The Reliquary" },
			{ tiles = { 448190, 448194, 448195, 448196, 448197, 448198, 448199, 448200, 448201, 448191, 448192, 448193 }, name = "Chamber of Summoning" },
			{ tiles = { 448202, 448206, 448207, 448208, 448209, 448210, 448211, 448212, 448213, 448203, 448204, 448205 }, name = "The Upper Study" },
			{ tiles = { 448214, 448218, 448219, 448220, 448221, 448222, 448223, 448224, 448225, 448215, 448216, 448217 }, name = "Headmaster's Study" },
		},
		bosses = {
		},
	},
	[309] = { -- Zul'Gurub
		floors = {
			{ tiles = { 515607, 515611, 515612, 515613, 515614, 515615, 515616, 515617, 515618, 515608, 515609, 515610 } },
		},
		bosses = {
			{ "High Priest Venoxis", 1, 0.5100, 0.5374 },
			{ "Bloodlord Mandokir", 1, 0.6048, 0.7994 },
		},
	},
	[329] = { -- Stratholme
		floors = {
			{ tiles = { 448322, 448326, 448327, 448328, 448329, 448330, 448331, 448332, 448333, 448323, 448324, 448325 }, name = "Crusader's Square", wing = "Stratholme - Main Gate" },
			{ tiles = { 448334, 448338, 448339, 448340, 448341, 448342, 448343, 448344, 448345, 448335, 448336, 448337 }, name = "The Gauntlet", wing = "Stratholme - Service Entrance" },
		},
		bosses = {
			{ "Hearthsinger Forresten", 1, 0.6052, 0.3135 },
			{ "Timmy the Cruel", 1, 0.5000, 0.1783 },
			{ "Balnazzar", 1, 0.2049, 0.8217 },
			{ "The Unforgiven", 1, 0.7350, 0.2049 },
			{ "Postmaster Malown", 1, 0.5581, 0.6841 },
			{ "Baroness Anastari", 2, 0.7459, 0.4693 },
			{ "Nerub'enkan", 2, 0.5724, 0.4611 },
			{ "Maleki the Pallid", 2, 0.6749, 0.2275 },
			{ "Magistrate Barthilas", 2, 0.5669, 0.1619 },
			{ "Ramstein the Gorger", 2, 0.4563, 0.1988 },
		},
	},
	[349] = { -- Maraudon
		floors = {
			{ tiles = { 449676, 449680, 449681, 449682, 449683, 449684, 449685, 449686, 449687, 449677, 449678, 449679 }, name = "Caverns of Maraudon" },
			{ tiles = { 449688, 449692, 449693, 449694, 449695, 449696, 449697, 449698, 449699, 449689, 449690, 449691 }, name = "Zaetar's Grave" },
		},
		bosses = {
			{ "Noxxion", 1, 0.3620, 0.0984 },
			{ "Razorlash", 1, 0.1667, 0.3443 },
			{ "Tinkerer Gizlock", 1, 0.5096, 0.5307 },
			{ "Lord Vyletongue", 1, 0.3784, 0.7049 },
			{ "Celebras the Cursed", 2, 0.2459, 0.1434 },
			{ "Landslide", 2, 0.4085, 0.4877 },
			{ "Rotgrip", 2, 0.4139, 0.8176 },
			{ "Princess Theradras", 2, 0.2582, 0.7889 },
		},
	},
	[389] = { -- Ragefire Chasm
		floors = {
			{ tiles = { 449736, 449740, 449741, 449742, 449743, 449744, 449745, 449746, 449747, 449737, 449738, 449739 } },
		},
		bosses = {
		},
	},
	[409] = { -- Molten Core
		floors = {
			{ tiles = { 448058, 448062, 448063, 448064, 448065, 448066, 448067, 448068, 448069, 448059, 448060, 448061 } },
		},
		bosses = {
			{ "Lucifron", 1, 0.6586, 0.3750 },
			{ "Magmadar", 1, 0.6943, 0.2368 },
			{ "Gehennas", 1, 0.3309, 0.4853 },
			{ "Garr", 1, 0.3151, 0.6896 },
			{ "Shazzrah", 1, 0.5584, 0.8526 },
			{ "Baron Geddon", 1, 0.5239, 0.7763 },
			{ "Sulfuron Harbinger", 1, 0.8283, 0.8255 },
			{ "Golemagg the Incinerator", 1, 0.6887, 0.5764 },
			{ "Majordomo Executus", 1, 0.8415, 0.6528 },
			{ "Ragnaros", 1, 0.5623, 0.5340 },
		},
	},
	[429] = { -- Dire Maul
		floors = {
			{ tiles = { 449508, 449512, 449513, 449514, 449515, 449516, 449517, 449518, 449519, 449509, 449510, 449511 }, name = "Gordok Commons", wing = "Dire Maul - North" },
			{ tiles = { 449520, 449524, 449525, 449526, 449527, 449528, 449529, 449530, 449531, 449521, 449522, 449523 }, name = "Capital Gardens", wing = "Dire Maul - West" },
			{ tiles = { 449532, 449536, 449537, 449538, 449539, 449540, 449541, 449542, 449543, 449533, 449534, 449535 }, name = "Court of the Highborne", wing = "Dire Maul - West" },
			{ tiles = { 449544, 449548, 449549, 449550, 449551, 449552, 449553, 449554, 449555, 449545, 449546, 449547 }, name = "Prison of Immol'Thar", wing = "Dire Maul - West" },
			{ tiles = { 449556, 449560, 449561, 449562, 449563, 449564, 449565, 449566, 449567, 449557, 449558, 449559 }, name = "Warpwood Quarter", wing = "Dire Maul - East" },
			{ tiles = { 449568, 449572, 449573, 449574, 449575, 449576, 449577, 449578, 449579, 449569, 449570, 449571 }, name = "The Shrine of Eldretharr", wing = "Dire Maul - East" },
		},
		bosses = {
			{ "Guard Mol'dar", 1, 0.6954, 0.7602 },
			{ "Stomper Kreeg", 1, 0.6120, 0.6926 },
			{ "Guard Fengus", 1, 0.4945, 0.7807 },
			{ "Guard Slip'kik", 1, 0.2664, 0.5717 },
			{ "Captain Kromcrush", 1, 0.3183, 0.5061 },
			{ "Cho'Rush the Observer", 1, 0.3195, 0.3037 },
			{ "King Gordok", 1, 0.3195, 0.2295 },
			{ "Tendris Warpwood", 2, 0.3361, 0.5369 },
			{ "Illyanna Ravenoak", 2, 0.2036, 0.7766 },
			{ "Magister Kalendris", 3, 0.3388, 0.4508 },
			{ "Immol'thar", 4, 0.3497, 0.5758 },
			{ "Prince Tortheldrin", 4, 0.6230, 0.2316 },
			{ "Lethtendris", 5, 0.4385, 0.4816 },
			{ "Zevrim Thornhoof", 6, 0.5751, 0.7439 },
			{ "Hydrospawn", 6, 0.5369, 0.7152 },
			{ "Alzzin the Wildshaper", 6, 0.5669, 0.2889 },
		},
	},
	[469] = { -- Blackwing Lair
		floors = {
			{ tiles = { 447770, 447774, 447775, 447776, 447777, 447778, 447779, 447780, 447781, 447771, 447772, 447773 }, name = "Dragonmaw Garrison" },
			{ tiles = { 447782, 447786, 447787, 447788, 447789, 447790, 447791, 447792, 447793, 447783, 447784, 447785 }, name = "Halls of Strife" },
			{ tiles = { 447794, 447798, 447799, 447800, 447801, 447802, 447803, 447804, 447805, 447795, 447796, 447797 }, name = "Crimson Laboratories" },
			{ tiles = { 447806, 447810, 447811, 447812, 447813, 447814, 447815, 447816, 447817, 447807, 447808, 447809 }, name = "Nefarian's Lair" },
		},
		bosses = {
			{ "Razorgore the Untamed", 1, 0.4193, 0.6024 },
			{ "Vaelastrasz the Corrupt", 1, 0.3328, 0.2754 },
			{ "Broodlord Lashlayer", 3, 0.5058, 0.6175 },
			{ "Firemaw", 3, 0.4644, 0.4295 },
			{ "Ebonroc", 3, 0.3491, 0.2096 },
			{ "Flamegor", 4, 0.3554, 0.3712 },
			{ "Chromaggus", 4, 0.3942, 0.7265 },
			{ "Nefarian", 4, 0.7037, 0.7246 },
		},
	},
	[509] = { -- Ruins of Ahn'Qiraj
		floors = {
			{ tiles = { 449748, 449752, 449753, 449754, 449755, 449756, 449757, 449758, 449759, 449749, 449750, 449751 } },
		},
		bosses = {
			{ "Kurinnaxx", 1, 0.5635, 0.3574 },
			{ "General Rajaxx", 1, 0.5840, 0.4913 },
			{ "Moam", 1, 0.3286, 0.3605 },
			{ "Buru the Gorger", 1, 0.6979, 0.6205 },
			{ "Ayamiss the Hunter", 1, 0.6168, 0.9051 },
			{ "Ossirian the Unscarred", 1, 0.4291, 0.6959 },
		},
	},
	[531] = { -- Ahn'Qiraj Temple
		floors = {
			{ tiles = { 450110, 450114, 450115, 450116, 450117, 450118, 450119, 450120, 450121, 450111, 450112, 450113 }, name = "The Hive Undergrounds" },
			{ tiles = { 450122, 450126, 450127, 450128, 450129, 450130, 450131, 450132, 450133, 450123, 450124, 450125 }, name = "The Temple Gates" },
			{ tiles = { 450134, 450138, 450139, 450140, 450141, 450142, 450143, 450144, 450145, 450135, 450136, 450137 }, name = "Vault of C'Thun" },
		},
		bosses = {
			{ "Silithid Royalty", 1, 0.2845, 0.4974 },
			{ "Battleguard Sartura", 1, 0.4456, 0.3359 },
			{ "Fankriss the Unyielding", 1, 0.6230, 0.2190 },
			{ "Viscidus", 1, 0.7215, 0.1790 },
			{ "Princess Huhuran", 1, 0.4353, 0.5036 },
			{ "Ouro", 1, 0.3020, 0.8190 },
			{ "The Prophet Skeram", 2, 0.4579, 0.5220 },
			{ "C'thun", 3, 0.5707, 0.6251 },
		},
	},
}
