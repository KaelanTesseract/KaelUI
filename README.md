# KaelUI

A calm, light interface for World of Warcraft: Forever (Interface 16001), with ten designs, healing by click and a built-in addon manager.
In eleven languages: English, German, French, Spanish (Spain and Latin America), Brazilian Portuguese, Italian, Russian, Korean and Chinese (simplified and traditional).

## What it does

- **The basics:** player, target and pet with cast bars, action bars, chat, minimap, tooltips, buffs, nameplates, experience and reputation.
- **Group and healing:** party and raid frames in three looks, a spell on each mouse button, what you can remove, who is attacked, who lacks your buff.
- **Windows of our own:** bags, bank, mailbox, auction house, professions, quests and map, character, spellbook, collection, group finder and more, each in several looks.
- **On the way:** an arrow that leads along the roads to your quest, corpse or dungeon; flights over the whole screen; library books; rares, with a 3D picture and the arrow; changing the layer.
- **Fishing:** one key casts and reels in, a guide to what bites where, and fishing spots that guild and group can share.
- **For shamans:** totem times and a totem radar.
- **Damage, healing and threat** in one small window.
- **Ten designs,** with your own colours, letters and sizes; profiles for each character or kind of talents.
- **Addon manager:** switch addons on and off, with a profile for each character.

Nearly every part can be switched off by itself.

**Tested with priest and shaman.** Warrior, rogue, hunter, mage, warlock, paladin and druid haven't been played with it yet:
please [report](https://github.com/KaelanTesseract/KaelUI/issues) what is wrong there.

## What's new

Every version and what it changed: [CHANGELOG.md](CHANGELOG.md).

## Installing

Get KaelUI from [CurseForge](https://www.curseforge.com/wow/addons/kaelui), with the CurseForge app or as a zip. The zip is also under
[Releases](https://github.com/KaelanTesseract/KaelUI/releases).

By hand: unpack the zip into `World of Warcraft\_forever_\Interface\AddOns`: all folders that begin with `KaelUI`, side by side. Restart the game. At the
first start KaelUI asks a few questions. Switch off other addons that do the same (unit frames, bags, action bars).

## Recommended addons

KaelUI works without them; if they are installed, it works together with them.

- [Craftman's Helper](https://www.curseforge.com/wow/addons/craftmans-writ-helper): helps with the Craftsman's Writs: which are done, what to buy, the best route. KaelUI gives its lists a page in the auction house, its windows the same looks, and leads you along its route with the arrow. It uses the prices of KaelUI's full scan.
- [QuestieDB](https://www.curseforge.com/wow/addons/questiedb): a collection of places. With it KaelUI knows where about 400 rares can stand, instead of about 60.
- [Glowey's Recipes](https://www.curseforge.com/wow/addons/daylight-recipes): with its recipe data the professions window can say where to get the recipes you don't have yet.
- [JiberishUI Icons](https://www.curseforge.com/wow/addons/jiberish-fabled-icons): other pictures for the classes. You choose them in the settings of KaelUI.

## Using it

| Command | |
|---|---|
| `/kui` | lists the commands |
| `/kui options` | the settings |
| `/kui welcome` | the questions of the first start |
| `/kui addons` | the addon manager |
| `/kui move` | move the displays: drag, arrow keys, right-click resets; again ends it |
| `/kui bars` | arranges the action bars and reloads |
| `/kui chat` | puts the chat windows into tabs and reloads |
| `/kui clicks` | what your clicks on the group's frames do |
| `/kui bank` | your bank as last seen, from anywhere |
| `/kui chars` | what your other characters have |
| `/kui fish` | starts or stops fishing; `/kui fish guide` opens the guide |

## Good to know

- The game keeps much of what happens in fights secret from addons. KaelUI passes it straight to the game's own widgets.
- In dungeons and raids the game gives no positions: there the totem radar shows times instead of places.
- Sharing fishing spots is off until you switch it on. It sends place, fish and number to guild and group, never a name.

## Tests

`tests/run.sh` (or `tests/run.ps1`; luajit, or Neovim's `nvim -l`) runs each suite in its own process, against mocks of the game's widgets.

## License

MIT. What comes from others is listed in [CREDITS.txt](CREDITS.txt).
