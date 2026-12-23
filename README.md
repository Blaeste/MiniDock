<p align="center">
  <img src="logo-512.png" alt="MiniDock logo" width="128" height="128">
</p>

<h1 align="center">MiniDock</h1>

<p align="center"><b>Minimap Button Bag</b></p>

<p align="center">All your minimap buttons in one clean dock, for <b>Retail (Midnight, 12.1.7)</b> and <b>WoW Forever</b> (1.60.1).</p>

<p align="center"><a href="https://www.curseforge.com/wow/addons/minidock">Download on CurseForge</a></p>

---

MiniDock gathers the addon buttons scattered around your minimap into a single compact panel. Open it with one click (or just by hovering), use your shortcuts, and keep your minimap clean. You decide, button by button, what goes into the dock, what stays on the minimap and what is hidden.

The in-game interface is in English and French (it follows the game's language; `/dock lang` to choose).

![The dock: your minimap buttons in one place](gallery/md-1-dock.png)

## Features

- **One dock for every button**: LibDBIcon buttons and classic minimap buttons are detected and moved into a grid panel.
- **Automatic detection**: scans at login, a few more times afterwards, when an addon is loaded on demand and when a new LibDBIcon button is created. Built-in minimap elements are ignored.
- **Three states per button**: *Dock*, *Minimap* (back to its exact original position) or *Hidden* (it stays hidden even if its addon shows it again).
- **Buttons stay put**: a docked button can't be moved back onto the minimap by its addon.
- **3, 4, 5, 6 or 8 columns**: the panel resizes itself to fit the buttons it holds.
- **Clear icons, at your size**: square tiles with rounded corners, without the golden minimap ring, from 24 to 56 with a live preview. On the minimap, buttons keep their usual look.
- **Your own order**: drag an icon in the dock to move it, the others make room as you go. One click sorts it back from A to Z.
- **Looks like the game**: metal frame, dark stone, gold titles; the dock and the options window are drawn with the game's own art.
- **Smart placement**: the panel opens on the side of the screen with room, never over the MiniDock button.
- **Hover mode** (optional): opens when the mouse reaches the MiniDock button, closes shortly after it leaves.
- **Close after a click** (optional): the dock closes when you use one of its buttons.
- **Close by itself** (optional): a dock opened with a click closes 5 seconds after the mouse leaves it.
- **Discreet button** (optional): the MiniDock button only shows when the mouse is over the minimap.
- **Key bindings**: open the dock or the options with a key (Escape > Key Bindings > AddOns > MiniDock). MiniDock also has a page in the game's AddOns options.
- **Clean detection**: map markers from gathering, rare and quest addons (GatherLite, RareNet, QuestForever...) are left alone, only real addon buttons go into the dock.
- **Minimap button**: left-click = dock, right-click = options, drag = move around the minimap. Gold counter of docked buttons.
- **Options window**: every detected button with its icon, a rescan button, movable, closes with Escape.
- **Private**: no network, no chat, settings saved locally only.

## Installation

1. Download the latest release zip from the [Releases](../../releases) page.
2. Extract it so that you get `Interface/AddOns/MiniDock/` inside your `World of Warcraft/_retail_/` (Retail) or `World of Warcraft/_forever_/` (WoW Forever) folder.
3. Start the game, click the MiniDock button on your minimap, right-click it to open the options.

## Commands

| Command | Description |
| --- | --- |
| `/dock` or `/minidock` | Open / close the dock |
| `/dock options` (or `/dock config`) | Open / close the options window |
| `/dock scan` | Rescan for new minimap buttons |
| `/dock size 24-56` | Icon size in the dock |
| `/dock sort` | Sort the dock icons from A to Z |
| `/dock fade` | Turn the discreet button on or off |
| `/dock lang auto\|fr\|en` | Interface language (applied after `/reload`) |
| `/dock help` | Lists the commands |

## Screenshots

| Options | Tooltips still work in the dock |
|---|---|
| ![Options: dock, minimap or hidden for each button, discreet button, close by itself](gallery/md-2-options.png) | ![Tooltips still work in the dock](gallery/md-3-tooltip.png) |

## More addons from the same author

- [Bag Rat](https://github.com/Blaeste/BagRat): bags, bank and inventory sorting, with quest items marked keep or toss.

## License

MIT © Blaeste
