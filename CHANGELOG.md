# KaelUI

## 0.1.4

Please restart the game once after this update: `/reload` is not enough, because there are new files.

### New: the ankh, for shamans

- A small picture shows how long until Reincarnation is ready again, and how many ankhs you have left (red when there is none). Move it with `/kui move`; settings, the page of your class: always, only while it isn't ready, or not at all.

### New: a full scan at every visit

- Opening the auction house starts a full scan by itself, so prices are fresh. A search of your own breaks it off; it starts again when you go to "Sell" or "My auctions". Settings, "Windows": "Auto full scan".

### New: what making it yourself saves

- Auction house, "Favorites": where making a thing is cheaper than buying it, the list and the materials now say how much you save on each one.

### New: who won the roll

- After you choose need, greed or pass, the card stays until the roll is over. Then it shows for eight seconds who got the thing, with what number, and your own.
- A right click closes a card you have already decided on.

### New: together with Craftman's Helper

If you also have the addon [Craftman's Helper](https://www.curseforge.com/wow/addons/craftmans-writ-helper) by Emsw0rth (it helps with the Craftsman's Writs), the two now work as one:

- The auction house has a page "Writs" with its lists. A click there searches in our window.
- It uses the prices of our full scan where they are newer than its own.
- Its windows, the list of the next stops and its tutorial have the looks of KaelUI.
- Our arrow leads to the next stop of its route and names it.
- The professions window has a button "Writs" that opens it.

Settings: "Windows" joins the two or not, "The game's windows" switches the looks.

### Fixed

- Letters: tabs, buttons, lists and texts in the chat and in the game's windows no longer fall back to the game's letters, neither after a click nor by themselves.
- Raid: that somebody is being resurrected shows at once, also when the game reports it under another name or doesn't report the cast ("Rez", then "Rezzed").
- Names in Cyrillic, Korean and Chinese letters no longer show as empty boxes: on nameplates, tooltips, in chat, groups, meters and our windows.
- Auction house: "cheaper to make" no longer covers the price, and the offers are always listed from the cheapest up.

## 0.1.3

After the update, restart the game once: `/reload` is not enough this time.

### New: the cheapest way to level a profession

Where: your professions, "Cheapest way to level" at the top right, or `/kui plan`.

- It works out which recipes to make from your skill up to 75, 150, 225 or 300, always anew from the prices you saw last. At the auction house "Ask for fresh prices" gets them all.
- For Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking and First Aid, with every recipe a trainer teaches or a vendor sells.
- Choose what becomes of the things you make: disenchanted, to the vendor, to the auction house, or whatever brings the most. Each shows what the whole way costs.
- A shopping list with what you still lack. One click puts it on your favorites at the auction house.
- A click on a step leads you to the trainer or vendor of its recipe.

### New: favorites at the auction house

Where: the auction house, "Favorites" beside "Buy".

- Right click a thing under "Buy" and it is on your list; right click it there to take it off. A thing that stacks can be linked from the bags too, with Shift and a click.
- The list shows what everything costs now, and what is not on offer. Click a favorite and buy it on the right.
- It remembers how many you want of each.
- If a favorite can be made (a potion, for one), its materials and their prices are below the offers, and the list says "cheaper to make". Click a material to buy it, as many as you need.
- The list is the same for all your characters. The favorites of the game's own auction house are taken over once.

### Changed

- Party and raid show harmful effects you can't remove too now (two of each kind), larger and with their stacks. Only what you can remove draws the coloured ring. The old way: settings, "Party and raid", "Harmful effects".
- The tooltip of a creature that can be skinned shows the skill it takes: green if you have it, red if not. Settings, "Tooltips": only with skinning, always or never.
- The note that a friend came online or went offline has the look of the rest.

## 0.1.2

After the update, restart the game once: `/reload` is not enough this time.

### New: rares

Where: Options, Quality of Life, "Rares".

- A rare in sight is told with a sound and a card that shows it in 3D. A sign hops over its head, and the arrow leads you back if you lose sight of it.
- The list shows the rares with a known place, the nearest first. Click one and the arrow leads you from one of its places to the next.
- Their places are on the world map too; a click there starts the arrow.
- KaelUI knows the places of about 60 rares and remembers those you see. With the addon QuestieDB installed there are about 400.

### Fishing

- The world map shows about 100 fishing spots in 18 areas from the start; before, only those you or others had found.

### Group and raid

- The tiles say "Ghost" for those who have released their spirit and "Dead" for those who have not.
- A sign and a word show who is being summoned, has accepted or has declined. In combat only the sign, so that the health stays readable.
- The same for eating and drinking, outside of combat.
- New: a small window with the mana of all healers, for the raid only or for party and raid. It turns yellow below 40 % and red below 20 %, and shows who is drinking or dead.
- New: the pets of hunters, warlocks or both as tiles of their own; click healing works on them too.
- Both are off at first. Where: Options, Group and healing, "Healers and pets".

### New: eleven languages

Where: Options, General, "Language". Without a choice KaelUI follows the game.

- New: French, Spanish (Spain and Latin America), Brazilian Portuguese, Italian, Russian, Korean and Chinese (simplified and traditional).
- Russian, Korean and Chinese are shown in the game's own letters.
- The translations have not been checked by native speakers yet. If something reads wrong, please report it on GitHub.
- Searches now find words with capital accented and Russian letters.

### New: help window

Where: `/kui help`, or the button in Options, General.

- First steps, where to find what, every command and where to report a problem.
- The search looks through all of it, and "Go there" takes you straight to it.

### New: what's new after an update

- After each update a window explains the new features, once. It can be switched off.

### Fixed

- Defeated bosses: in dungeons the boss is shown in 3D now. The game keeps from addons who a boss is, so only the text came.
- The arrow gave an error every second while it should lead to your own mark on the map ("Your AddOns are experiencing a large number of errors"). It leads there now.

### The game's windows

- The note that the world around you will refresh now has the look of KaelUI.

### Nameplates

Where: Options, Nameplates, "Names of friendly players".

- The names of friendly players can be in their class colour, green, white or a colour of your own.

## 0.1.1

After the update, restart the game once: `/reload` is not enough this time.

### New: what is missing to the highest skill

Where: the professions window, "To the highest skill" at the top right.

- Shows for each profession how high your skill can go with gear, and how far you are.
- Lists the gear and enchantments that are missing, with their bonus and where they come from. What you already have is listed on its own.
- Shows who teaches your next rank and, where the spot is known, the way there.
- Lists what helps for a while: lures, food and drink.
- Sources that disagree are marked "Not certain".

### Nameplates

Where: Options, Nameplates, "My effects (dots)".

- Your own effects now show over every enemy, not only over your target.
- You can also choose only the target, or none.

### Experience bar

Where: Options, General. Both are off at first.

- "XP of finished quests" shows what the quests bring that you can hand in.
- "XP of the quest log" shows what all quests in your log bring.

### Fishing guide

- Auction prices beside each catch, and what a catch brings on average in each water.
- "Best paid" puts the waters first that pay best.
- The prices come from a full scan at the auction house.

## 0.1.0

The first version.

- **The basics:** player, target, pet, cast bars, action bars, chat, minimap, tooltips, buffs, nameplates, experience and reputation.
- **Group and healing:** party and raid frames in three looks, healing by click, a card with your clicks, what you can remove, who is attacked, who lacks your buff, ready check.
- **Windows of our own:** bags, bank, guild bank, mailbox, auction house, vendors, loot, quests, map, spellbook and talents, professions, trainer, character, other players, collection, transmogrification, macros, calendar, friends and guild, group finder, trade.
- **On the way:** an arrow that leads along the roads to your quest, corpse or dungeon; flights over the whole screen; library books; changing the layer; a view for when you are away.
- **Fishing:** one key casts and reels in, a guide to what bites where, fishing spots on the map that guild and group can share (off at first).
- **For shamans:** totem times and a totem radar. **For all:** lights for free and instant spells, reminders of missing buffs.
- **Damage, healing and threat** in one small window.
- **Ten designs,** from "Simple" to "Comic", with your own colours, letters and sizes.
- **Addon manager:** switch addons on and off, with a profile for each character.
- **Interface profiles** for each character or kind of talents; copy them or hand one on as a text.
- English and German.

Tested with priest and shaman. The other classes haven't been played with it yet: please report what is wrong there.
