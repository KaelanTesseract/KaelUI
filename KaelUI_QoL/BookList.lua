-- The library books that lie about in the world. Each is taken along and handed in to the librarian by a quest of its own (once per
-- character): book, that quest, map, where on it (percent), its title, how to spot it there. Two places: the same book twice.
-- (Leaving out the two known titles that WoW Forever doesn't have.)
local _, Q = ...

Q.BOOKS = {
	-- Eastern Kingdoms
	{ 203755, 79092, 1429, 65.4, 70.1, "Archmage Theocritus' Research Journal", "tower" },
	{ 208860, 79093, 1436, 52.7, 53.8, "Rumi of Gnomeregan: The Collected Works", "table", also = { 1432, 35.6, 48.9, "up" } },
	{ 209845, 78142, 1436, 45.4, 70.5, "Bewitchments and Glamours", "shelf" },
	{ 209849, 78147, 1431, 16.7, 28.5, "Crimes Against Anatomy", "crypt" },
	{ 203754, 79091, 1455, 75.7, 10.5, "Archmage Antonidas: The Unabridged Autobiography", "table" },
	{ 209850, 78148, 1432, 77.5, 14.1, "Runes of the Sorcerer-Kings", "cave" },
	{ 209848, 78146, 1437, 33.6, 47.9, "Goaz Scrolls", "ground" },
	{ 210177, 79096, 1421, 43.4, 41.2, "Ataeric: On Arcane Curiosities", "shelf" },
	{ 209844, 78127, 1421, 63.5, 63.1, "The Dalaran Digest, Vol. 23", "shelf" },
	{ 208185, 79095, 1420, 59.5, 52.3, "The Apothecary's Metaphysical Primer", "shelf" },
	{ 215815, 79948, 1416, 48.5, 57.6, "Defensive Magics 101", "tower" },
	{ 215816, 79949, 1417, 73.6, 65.2, "A Web of Lies: Debunking Myths and Legends", "tent" },
	{ 220350, 81954, 1425, 36.0, 72.8, "Venomous Journeys", "ground" },
	{ 213165, 79535, 1434, 41.4, 50.9, "Basilisks: Should Petrification be Feared?", "table_out" },
	{ 220345, 81947, 1435, 70.1, 51.8, "Sanguine Sorcery", "temple" },
	{ 215820, 79951, 1418, 56.7, 39.9, "Mummies: A Guide to the Unsavory Undead", "crypt" },
	{ 220353, 81956, 1419, 55.4, 32.2, "Conjurer's Codex", "ground" },
	{ 220352, 81955, 1427, 37.8, 49.3, "A Mind of Metal", "tent" },
	{ 220349, 81953, 1428, 31.0, 30.0, "Stonewrought Design", "mountain" },
	{ 228133, 84396, 1428, 31.0, 30.0, "Magma or Lava?", "mountain" },
	{ 228141, 84402, 1422, 69.4, 72.6, "Necromancy 101", "up" },
	{ 228132, 84395, 1422, 38.3, 54.6, "Undead Potatoes", "up" },
	{ 228135, 84398, 1423, 71.8, 48.2, "A Study of the Light", "inside" },
	{ 228140, 84401, 1423, 26.6, 14.6, "Scourge: Undead Menace or Misunderstood?", "box" },
	{ 228138, 84400, 1423, 47.3, 42.3, "The Knight and the Lady", "ruin" },
	-- Kalimdor
	{ 207972, 79094, 1454, 38.7, 78.4, "The Lessons of Ta'zo", "stone" },
	{ 209847, 78145, 1413, 56.3, 8.8, "Arcanic Systems Manual", "rig" },
	{ 208800, 79097, 1413, 62.7, 36.3, "Baxtan: On Destructive Magics", "up" },
	{ 209846, 78143, 1413, 46.0, 36.5, "Secrets of the Dreamers", "deep" },
	{ 209851, 78149, 1442, 74.4, 85.7, "Fury of the Land", "barrel" },
	{ 209843, 78124, 1439, 59.6, 22.2, "Nar'thalas Almanac, Vol. 74", "stairs" },
	{ 220348, 81952, 1447, 20.6, 62.1, "Everyday Etiquette", "box" },
	{ 215817, 79950, 1443, 55.1, 26.2, "Demons and You", "table" },
	{ 215822, 79952, 1445, 57.2, 20.8, "RwlRwlRwlRwl!", "ground" },
	{ 215683, 79947, 1441, 34.4, 40.1, "Geomancy: The Stone-Cold Truth", "hut" },
	{ 220346, 81949, 1446, 72.7, 47.8, "Legends of the Tidesages", "shelf" },
	{ 228134, 84397, 1448, 65.2, 3.2, "Northern Kalimdor - A Comprehensive Guide", "tunnel" },
	{ 228136, 84399, 1452, 60.7, 37.7, "Ka-Boom!", "shelf" },
}
