<p align="center">
  <img src="docs/logo.png" alt="Mundi logo" width="128" height="128">
</p>

<h1 align="center">Mundi</h1>

<p align="center"><em>The Map, but squared</em></p>

<p align="center">
  A square minimap for <strong>World of Warcraft: Forever</strong> that looks like Blizzard made it,<br>
  with one button that collects all addon minimap buttons into a window.
</p>

---

## What it does

Mundi keeps Blizzard's own minimap and only changes what has to change for a square map. Everything the
game puts around the minimap stays where you expect it: zone name, clock, calendar, tracking menu, mail,
addon compartment, day and night indicator, coordinates, zoom buttons and the mouse-wheel zoom. Edit Mode
still moves and scales the minimap.

The only own file is the Mundi logo. The frame is drawn from Blizzard's own nine-slice art (the same pieces used by
dialogs, tooltips and panels), the windows use Blizzard's frame templates and the options live in the game's
own settings window (Esc > Options > AddOns > Mundi, with the pages Header, Addon buttons, World map and Actions).

### Minimap
- Square map, size 140 to 400 pixels.
- Frame styles from the game's art: gold dialog frame (default), tooltip, metal, simple metal or a thin line.
  Thickness and distance can be tuned.
- Zoom buttons in the lower right corner: on mouseover (like Blizzard), always or never.
- Show coordinates (Blizzard setting, also reachable here; the map always keeps north up, rotation is switched off), coordinates below or
  inside the map.
- Docks and live ships on the minimap, a departure reminder at the dock, compass letters at the edge.
- Works with LibDBIcon: addons that are not collected place their buttons on the square edge.

### World map

- Caves (opt-in): scroll in once more at the closest zoom over a cave to open its map, scroll out once more to return. Switching maps from an addon taints the world map, so this is off by default; inside a cave Blizzard's map opens on the cave anyway.
- Resize grip at the bottom right of the windowed map (window size, not UI scale; right click resets). After resizing, Mundi offers a UI reload so Blizzard applies the size itself without taint.
- Player and cursor coordinates under the map.
- Fade the map while moving (Blizzard's setting, reachable from Mundi's options).
- Level ranges: next to the zone name under the cursor and in the middle of every zone on a continent map, coloured by your level like quests. Both can be switched off.
- Boats, zeppelins and airships: an icon on every harbour and zeppelin tower (tooltip: where the ships go), and the routes they sail as lines in their faction's colour, dashed over the open sea. Hovering a dock lights up its routes. Own faction and neutral or all; the routes can be switched off.
- Ships live: where each boat, zeppelin and airship is right now, and the docks' tooltips count down to the next departure. A ship's clock is set when you ride it, or by players with NauticusClassic nearby, in your guild or group (Mundi only asks them, it never sends its own measurements).
- Mundi button (top left on the map, with the other addons' buttons): a menu to switch the map features on and off, plan a way and open the dungeon atlas. "Search the map..." in it folds out a search field for zones, dungeons, raids, harbours and fishing zones; matches light up, the map is never switched.
- Dungeon map: inside a classic dungeon or raid the world map shows the dungeon's own map, floor by floor, with the bosses.
- Dungeon and raid entrances with their level ranges; a click shows the dungeon's map on the world map, Shift-click opens the dungeon atlas (Blizzard's maps of the classic dungeons, floor by floor, with the bosses).
- Travel planner: the way to the zone shown, on foot, by ship, zeppelin, tram and flight (the flight masters you know, flight times from Sundry when it is installed), drawn on the map with live departure times.
- Zone tooltip on the continent map: level range, exploration with the missing areas lit up, fishing skill, dungeons.
- Arrows at zone crossings, learned as you travel. Breadcrumb trail (off by default).

### Addon button collector
- One classic minimap button with the Mundi logo (or a bag, gears, scroll, map or chest) collects the buttons of other addons (LibDBIcon buttons and other named
  buttons on the minimap). Map pins of Questie, HandyNotes, GatherMate and similar are left alone.
- Left click opens a window with the buttons, right click opens the options, shift + right click opens the
  button picker, drag moves the button along the edge of the map.
- Window: Blizzard panel with title or compact tooltip style, one button per row with its name, button
  size, spacing, next to the button or free to drag, close after a click, close when the mouse leaves,
  closes with Escape.
- Drag the buttons inside the window to rearrange them; the order is saved. Buttons that stay on the
  minimap keep their own LibDBIcon dragging along the edge.
- Button picker: choose which buttons are collected and which stay on the minimap.
- `/mundi add <FrameName>` collects a button the automatic search did not catch.

### Extras
- Instance info (group size and difficulty) in dungeons and raids, since Forever has no difficulty banner.
- Auto zoom out after a few seconds.
- Header (zone, clock, calendar, buttons) only on mouseover; mail stays visible.
- Lower opacity in combat.
- Right and middle click on the map: tracking menu, calendar, addon button window, layout editor, options or just the Blizzard ping.
- Header text fields with tooltips and clicks: gold of all your characters and this session's gain, latency and addon memory, durability per item (click: character), free slots per bag (click: bags), local and server time (click: calendar).
- Instance info tooltip with your saved instances (bosses killed, time to reset).
- Named profiles that switch at once, with copy, delete, export and import as text (`/mundi profiles`).
- Presets for the look (classic, minimal, metal) and the header (levelling, max level, zone and clock).
- A welcome window on the first start (`/mundi setup`) and a "What's new" window after updates.
- Header: one bar with a square field at each end and three text fields in between. Each field holds one function (tracking, calendar, day/night, addon compartment or the Mundi addon button) as a bare icon that is part of the header; everything else stays a normal, movable element. The text fields show zone name, clock, local or server time, gold, latency, frame rate, coordinates, durability, free bag slots or experience (with rested bonus and experience per hour in the tooltip). The header background can be hidden.
- Layout editor (`/mundi layout`): drag every minimap button and display (mail, tracking, calendar, clock, zoom, ...) to any spot around the map, change its size (mouse wheel) and layer (Shift + mouse wheel), and change every setting of the map, header and other elements right there, with Blizzard's Edit Mode look.
- Optionally hide Blizzard's addon compartment, which mostly duplicates the collected buttons.
- Key bindings for the addon button window and the options; entry in the addon compartment.

## Installation

Copy this folder into `World of Warcraft\_forever_\Interface\AddOns\` and name it `Mundi`
(the folder name has to match `Mundi.toc`).

## Commands

| Command | What it does |
| --- | --- |
| `/mundi` | Open the options (Esc > Options > AddOns > Mundi) |
| `/mundi help` | List all commands |
| `/mundi layout` | Open the layout editor |
| `/mundi buttons` | Show or hide the addon button window |
| `/mundi manage` | Choose which addon buttons are collected |
| `/mundi scan` | Search for addon buttons again |
| `/mundi add <FrameName>` | Collect a button by its frame name |
| `/mundi atlas` | Open the dungeon atlas |
| `/mundi reset` | Reset all settings (asks first) |

## Languages

German and English.

## License

MIT, see [LICENSE](LICENSE).

## Credits

The tables of minimap tiles (`Data/MinimapTiles.lua`, minimap detail on the world map) the map pieces of unexplored areas (`Data/MapReveal.lua`) and the docks and routes of boats and zeppelins (`Data/Transports.lua`), the dungeon entrances (`Data/Dungeons.lua`), the dungeon maps and bosses (`Data/DungeonAtlas.lua`) and the flight network (`Data/Flights.lua`) and the fishing levels (`Data/Fishing.lua`, collected there from the cMaNGOS project's classic-db) come from [OpenMap](https://github.com/openmap-world/openmap), MIT License, copyright (c) 2026 OpenMap contributors.

The ships' timetables (`Data/Ships.lua`) and the way their times are kept and shared come from [NauticusClassicResurrected](https://github.com/sam-k-taylor/NauticusClassicResurrected), MIT License, copyright (c) 2020 psynct.
