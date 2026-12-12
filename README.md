# Retreat Plus

A World of Warcraft addon for the **Conquest of Azeroth** server (3.3.5 client). It puts all your **Stones of
Retreat** in one small menu on your minimap: teleport with one click, keep your favorites at hand, and buy the
stones you're still missing.

Same look as [Advancement Plus](https://github.com/torvaldemmerich/Advancement-Plus).

## What it does

- **A minimap button.** Click it to open the menu. Drag it to move it around the minimap.
- **Hearthstone on top**, with where it's bound and its cooldown.
- **Search.** Type part of a name to find a stone; the **x** clears the box.
- **By continent.** Eastern Kingdoms and Kalimdor, each with how many stones you have. Hover a continent and a list
  of its stones opens on the left. Names are shown without the "Stone of Retreat:" prefix.
- **Faction logos.** A Horde or Alliance logo in front of each faction stone. Stones both sides can use have no
  logo.
- **Left-click a stone to teleport.** Right-click it to add it to **Favorites**, which sit below the continents.
  Right-click again to remove it. A short reminder of both sits at the bottom of the menu.
- **Show stones you don't know yet.** A check box at the top, off by default. When it's on, the lists also show the
  stones you don't have, greyed out, and the continent counts read "known / total".
- **Buy the ones you're missing.** Click a stone you don't know:
  - If it's sold for Bazaar Tokens, a prompt shows the price and how many tokens you'll have left. Tick **Send it
    to my bags right after buying** to have it delivered straight away, like the Vanity collection does.
  - A stone in your bags shows **IN BAGS**: click it to use it and learn the teleport.
  - A stone you own in the Vanity collection but haven't delivered shows **DELIVER**: click it to send it to your
    bags.
  - Stones of the other faction and stones that aren't sold are marked as such.
- **Your Bazaar Tokens** are shown at the bottom of the menu.

## Install

1. Download `RetreatPlus-<version>.zip` from the
   [latest release](https://github.com/torvaldemmerich/retreat-plus/releases).
2. Extract it into your game's `Interface\AddOns` folder, so you have `Interface\AddOns\RetreatPlus\RetreatPlus.toc`.
3. Start the game (or `/reload` if it's already running) and make sure **Retreat Plus** is ticked in the AddOns
   list on the character screen.

To update, replace the `RetreatPlus` folder with the one from the new zip. Your favorites and settings are kept.

## Commands

| Command | What it does |
|---|---|
| `/retreat` | Open or close the menu |
| `/retreat minimap` | Hide or show the minimap button |

`/retreatplus` works as well as `/retreat`.

## Good to know

- **Not in combat.** The game protects teleports and item use from addons, so the menu uses the game's secure
  buttons. Those can't change during combat: the menu closes when combat starts and opens again after.
- **Favorites are per character**, since Horde and Alliance characters have different stones.
- **Only Eastern Kingdoms and Kalimdor** are listed, because Outland and Northrend aren't in the game yet.
- **Purchases** use the game's own Vanity collection, paid with Bazaar Tokens.
- **The stone list** comes from the server's own data and is built into the addon when it's released.
- **Not affiliated** with the Conquest of Azeroth team.

## For developers

- `RetreatPlus/`: the addon.
- `tools/gen_data.py`: rebuilds `RetreatPlus/Data.lua` from the Conquest of Azeroth server database and its stone
  faction table.
- `tools/build_release.py`: builds `dist/RetreatPlus-<version>.zip`.
- `tools/install.ps1`: copies the addon into a local game folder.
- `tests/test_stones.lua`: offline test of the stone logic (`lua5.1 tests/test_stones.lua`).

## License

The fonts are under the SIL Open Font License; their licence files are in `RetreatPlus/Fonts/`.
