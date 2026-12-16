# Changelog

## 1.6.0 - 2026-12-16

- **Dungeon map**: opening the world map inside a classic dungeon or raid shows Blizzard's map of it, floor by floor, with its bosses numbered (the dungeon atlas pictures). Arrows switch floors; "World map" or choosing another map on the map shows that one, and the Mundi button's menu brings the dungeon back. Option "Dungeon map inside instances", on by default. The game gives addons no position inside instances, so there is no arrow for you on it.
- **Dungeon entrances**: a click on an entrance now shows the dungeon's map right on the world map, the same way (an entrance with several wings, like Scarlet Monastery, gets a button per wing). Shift-click opens the dungeon atlas window as before; so do entrances of Forever's new dungeons, which have no map.
- **Mundi button** moved to the top left of the world map, below the buttons other addons put there, in the same size.
- **Search** is no longer a field in the map's corner: "Search the map..." in the Mundi button's menu folds it out to the right of the button. Escape, or clicking elsewhere with the field empty, folds it back in.
- Minimap detail on the world map covered only part of very large zone maps (the Barrens: the east and south east stayed painted and blurry when zoomed in). The whole zone gets it now.

## 1.5.1 - 2026-12-12

- Options, Actions page: a description that wraps to several lines no longer runs into the next row; each row is now as tall as its text.

## 1.5.0 - 2026-12-12

- **Flights in the travel planner**: the way now also takes flights between the flight masters your character knows. Mundi notes them each time you open a flight master's map, so open one once per character. Several flights in a row are listed as one step with the time they take: the times Sundry has measured, if you use it, otherwise worked out from the length of the flight. The flight network comes from OpenMap (MIT License).
- The zone tooltip on the continent map follows the cursor smoothly (it moved only ten times a second).
- Ship and zeppelin routes no longer write "to Eastern Kingdoms" and the like on the map; hover the end of a route to see where it goes.

## 1.4.0 - 2026-12-11

- **Mundi button on the world map**: top right on the map. Left click opens a menu to switch Mundi's map features on and off, plan a way and open the dungeon atlas; right click opens the options.
- **Search field on the world map**, next to the button: zones, dungeons, raids and harbours light up on the map you are looking at and are listed with where they are. "Fishing" finds the zones where fish bite for your skill. The map is never switched.
- **Dungeon and raid entrances**: an icon at every entrance with its level range, coloured for your level; the tooltip lists every instance and wing there. A click opens it in the dungeon atlas.
- **Dungeon atlas**: a window with Blizzard's own map of every classic dungeon and raid, floor by floor, the bosses numbered on it, and a list of all instances with their levels (`/mundi atlas`). Forever's new dungeons are listed too; the game has no maps of them.
- **Travel planner**: open the map of the zone you want to go to and choose "Plan the way here" in the Mundi button's menu. The way is drawn on the map and listed step by step: walking through zones, boats, zeppelins and the Deeprun Tram, with live departure times where Mundi knows the ship's clock.
- **Zone tooltip on the continent map** (option): level range, exploration "x of y" with the missing areas lit up on the map, the zone's fishing skill next to yours, and its dungeons.
- **Arrows at zone crossings**: on the zone maps, where you can walk into the next zone. The game has no list of these, so Mundi learns each crossing the first time you use it (for all your characters); only crossings you have really used are shown. The travel planner uses them too.
- **Minimap**: docks and live ships, and a departure reminder (sound and note 30 seconds before your ship leaves while you stand at its dock). Compass letters N, E, S, W at the edge.
- **Breadcrumb trail** (off by default): small dots where you have been lately, on the world map and the minimap.
- With a rotating round minimap, Mundi's pins on it now turn with you.
- Entrances, dungeon maps and fishing levels come from OpenMap (MIT License); the fishing levels are the cMaNGOS project's (classic-db).

## 1.3.0 - 2026-12-11

- **Ships live**: the world map shows where each boat, zeppelin and airship is right now, and the docks' tooltips count down to the next departure (or say the ship is at the dock and when it leaves). A ship's clock is set when you ride it, or by players with NauticusClassic nearby, in your guild or group: Mundi asks them for the times it doesn't know and never sends its own measurements. Clocks are saved per realm. Options: on/off, asking other players on/off. Timetables from NauticusClassicResurrected (MIT License).
- **Boats and zeppelins on the world map**: an icon on every harbour and zeppelin tower on the world, continent and zone maps; the tooltip names where the ships from there go. The routes are drawn in the faction's colour (blue Alliance, red Horde, yellow neutral), dashed where they cross the open sea, with a note where a route leaves the map. Hovering a dock lights up its routes. Includes Forever's new routes (Stormwind Harbor, Southshore, Zephras Isle, Powderfuse Port). Options: on/off, routes on/off, own faction and neutral or all. Docks and routes come from OpenMap (MIT License).

## 1.2.0 - 2026-11-29

- **Welcome window** on the first start, in five steps: look; size, frame and zoom buttons; header preset; header in detail (position, button left and right, the three texts, background, full width, fade); button collector and layout editor. Every choice shows on the minimap at once, and the header stays visible while its pages are open. `/mundi setup` opens it again.
- **What's new** after an update: a small window lists the changes (can be switched off).
- **Named profiles**: choose the profile in the options, switching works at once without a reload (moved elements go back to their places of the new profile). Create, copy, delete, export and import profiles as text (Actions > Profiles, `/mundi profiles`). "Own settings for this character" becomes a profile named after the character.
- **Presets** on the Actions page: classic, minimal and metal look; header for levelling (experience, zone, clock), max level (gold, zone, durability) or zone and clock.
- **New header field: experience** in percent with the rested bonus in blue; the tooltip shows experience, what is left, rested experience and experience per hour in this session. At the highest level it shows the level.
- **Unexplored areas on the world map**: covered (Blizzard), revealed or darkened. The table of map pieces comes from OpenMap (MIT License).
- **Round map**: choose "Round (Blizzard)" to keep Blizzard's round minimap and only use Mundi's header.
- **Minimap detail on the world map**: zooming into a zone, the game's minimap pictures fade in over the painted map, the closer the stronger. Zone maps get extra zoom steps beyond Blizzard's closest, where the minimap detail covers the map completely. The tile table comes from OpenMap (MIT License).
- **Zoom per zone**: the zoom you last used in a zone comes back when you return.
- **More header texts**: hearthstone (destination or cooldown), group finder queue, guild and friends online, item level and speed, each with a tooltip.
- **More header buttons** for the left and right field: bags, character, friends, guild, achievements and Mundi's options.
- **Gold**: with Sundry loaded (bank view on) the gold tooltip uses Sundry's list, so both addons show the same characters and the warband bank.
- **Other addons**: a note in chat when SexyMap, BasicMinimap or ElvUI also change the minimap; with MinimapButtonButton or a similar collector, Mundi's own button collector steps aside once.
- The Actions page scrolls.

## 1.1.1 - 2026-11-28

- Removed the resource alert from 1.1.0 again. Blizzard no longer lets addons read the names of the tracking dots on the minimap (they come back as secret values), so the alert could never fire. Its saved settings are cleared on login.

## 1.0.0 - 2026-11-25

First release.

### Minimap
- Square minimap (140 to 400 pixels) that keeps all of Blizzard's own elements: zone name, clock, calendar, tracking, mail, addon compartment, day and night, coordinates, zoom buttons and mouse-wheel zoom. Edit Mode still moves and scales it.
- Frame styles from Blizzard's own art (gold dialog frame, tooltip, metal, simple metal, thin line) with thickness and distance.
- Zoom buttons on mouseover, always or never; auto zoom out; lower opacity in combat.
- Right and middle click actions: tracking menu, calendar, addon button window, layout editor, options or Blizzard's ping.
- Instance info (group size and difficulty) with a tooltip of your saved instances.

### Header
- One bar with a square field at each end (tracking, calendar, day/night, addon compartment or Mundi's addon button) and three text fields: zone name, clock, local or server time, gold, latency, frame rate, coordinates, durability or free bag slots.
- Tooltips and clicks on the text fields: gold of all your characters and this session's gain (click: bags), latency, bandwidth and addon memory, durability per item (click: character), free slots per bag (click: bags), local and server time (click: calendar).
- Header only on mouseover (mail stays visible), header background can be hidden.

### Layout editor
- `/mundi layout`: drag every minimap element to any spot around the map, change its size and layer, switch single elements off and change every setting right there, in Blizzard's Edit Mode look.

### Addon button collector
- One minimap button collects the buttons of other addons into a window (Blizzard panel or compact tooltip style), with drag to reorder, a button picker and `/mundi add <FrameName>` for buttons the search misses.

### World map
- Level ranges: next to the zone name under the cursor and in the middle of every zone on a continent map, coloured by your level like quests.
- Resize grip for the windowed map, player and cursor coordinates under the map, fade while moving.
- Optional: scroll into cave maps at the closest zoom.

### General
- Options in the game's own settings (Esc > Options > AddOns > Mundi), own settings per character (optional), key bindings, addon compartment entry, English and German.
