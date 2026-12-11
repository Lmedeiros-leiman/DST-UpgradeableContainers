# Upgradeable Containers: spec

A Don't Starve Together mod that lets players grow chests and backpacks by feeding them materials. The rules follow how the Workshop mod "Upgradeable Chest" (2484725102) plays. This mod is written from scratch: its behavior comes from that mod's Workshop page and from playing it, its code only from the DST game scripts. Taking a container apart returns part of the materials, depending on how it was taken apart.

## Containers and materials

| Container | Base grid | Ring upgrade: one item in each slot listed |
|---|---|---|
| Chest (`treasurechest`) | 3x3 | boards in every border slot |
| Scaled Chest (`dragonflychest`) | 3 wide, 4 tall | boards in every border slot |
| Ice Box (`icebox`) | 3x3 | gears in every slot of the top row, blue gem in the center slot, cut stone in the other border slots |
| Salt Box (`saltbox`) | 3x3 | salt crystals in every border slot, blue gem in the center slot |
| Tin Fishbin (`fish_box`) | 5 wide, 4 tall | rope in every border slot |

The center slot is the slot at row `ceil(rows / 2)`, column `ceil(cols / 2)`.

Slots count from the top left, row by row, like vanilla.

## Chest upgrades

Upgrades happen when the last player closes the container. The mod checks the slots and does at most one upgrade per close.

- **Ring** (default mode): every border slot (and the center slot for Ice Box and Salt Box) holds at least one of its material. One item leaves each of those slots, and the grid grows by one slot on every side: 3x3 becomes 5x5. Every item keeps its place relative to the others, so an item at row r, column c moves to row r+1, column c+1.
- **Row/column** mode: the right-most column all holding the material adds one column on the right. The bottom row all holding it adds one row at the bottom. Ice Box: gears in the first slot of that column or row, cut stone in the rest. Salt Box: blue gem in the first slot, salt crystals in the rest. Others: the ring material in every slot. When both the column and the row qualify, only the column grows.
- **Both**: the ring check runs first, then the column, then the row.

A size limit applies per side: a container grows by at most 2, 4 or 6 slots in each direction (option "Max chest size": 5x5, 7x7 or 9x9 for a chest; the Scaled Chest then reaches 9 by 10 and the Tin Fishbin 11 by 10). An upgrade that would pass the limit doesn't happen, and nothing is consumed.

Each container remembers its upgrades in order (`ring`, `col`, `row`), so it can undo the last one and know what each one cost.

Cost of one step, for a grid of `cols` x `rows` before the step:

- ring: `2*cols + 2*rows - 4` border slots (plus the center slot for Ice Box and Salt Box);
- column: `rows` slots; row: `cols` slots.

A chest at 9x9 has cost 3 + 8 + 16 + 24 = 51 boards in all.

## Backpack upgrades

| Backpack | Slots per page (N) | Material |
|---|---|---|
| Backpack (`backpack`) | 8 | rope |
| Insulated Pack (`icepack`) | 8 | electrical doodad (`transistor`) |
| Spicepack (`spicepack`) | 6 | nitre |
| Piggyback (`piggyback`) | 12 | pig skin |
| Krampus Sack (`krampus_sack`) | 14 | rope |

- Fill all N slots of page 1 with at least one of the material each, then unequip the backpack. One item leaves each slot and the backpack gains a page. Up to 10 pages (option "Max backpack pages": 2 to 10, default 10).
- A page is N more real container slots: a backpack with p pages has `N * p` slots. Items on hidden pages behave exactly like items in a vanilla backpack (they spoil, count for crafting, and get picked up into the first empty slot).
- The backpack's panel shows one page at a time. Two buttons (previous, next) and a "2/5" label sit above the panel. Switching pages is a client-only view change: the server is not asked, nothing moves.
- With the integrated backpack (the inventory bar option, always on with a controller), the bar shows one page too, with the same buttons next to it.
- With a controller, in the open inventory: moving the cursor right from the last backpack slot turns to the next page and puts the cursor on its first slot; moving left from the first slot goes back a page, to its last slot. On the last (or first) page the cursor moves as in vanilla. No button is added, so nothing clashes with the game's controller bindings.

### Weight

Nothing comes free: every extra page slows whoever wears the backpack. With `k` extra pages,

    speed = base - first - step * (k - 1)        (k >= 1; base at k = 0)

rounded to 0.01 (the only precision the game sends to clients), never below 0.15, the speed of carrying a statue (`TUNING.HEAVY_SPEED_MULT`). `base` is the backpack's vanilla multiplier: 1, or 0.9 for the Piggyback.

| Pages | Backpack, Insulated Pack, Spicepack, Krampus Sack (normal: 10% + 4%) | Piggyback (2% per page) |
|---|---|---|
| 1 | 1.00 | 0.90 |
| 2 | 0.90 | 0.88 |
| 4 | 0.82 | 0.84 |
| 6 | 0.74 | 0.80 |
| 8 | 0.66 | 0.76 |
| 10 | 0.58 | 0.72 |

Equipment multipliers multiply each other (a cane at 1.25 with a 0.58 backpack walks at 0.73). Characters and buffs that soften slow equipment (the `vigorbuff` tag, WX-78's modules) soften this too, on purpose.

Wortox can wear any backpack, but while he wears one with extra pages, other than the Krampus Sack, he can't soul hop, on the ground or through the map (option "Wortox: no hops in a heavy pack", default on). The mod wraps his `CanSoulhop`, which both sides use to offer the hop and map hop actions, and his server-side `TryToPortalHop`. Putting such a pack on makes him say a line about it, whatever "Heavy backpack lines" says.

Anyone who puts on an upgraded backpack that leaves them at least 20% slower than walking free (option "Heavy backpack lines": off, 10%, 20%, 30%) says a line about the weight, once, half a second later if the pack is still on; not when a player loads in already wearing it. The Piggyback's own 10% counts. Lines are spoken by index through the talker's chatter net vars (added to every player), so each client reads them in its own language; English and Portuguese have the same number of lines.

## Taking upgrades back

Each way a container comes apart returns part of the upgrade materials. The base container itself follows vanilla.

A chest with the vanilla chest upgrade kit can collapse into a pile instead of breaking (hammer, staff or fire, when it holds many overstacks). That counts as coming apart: the refund drops, and the next frame the chest goes back to its base size; items that no longer fit drop next to the pile.

### Refund rate per upgrade

Upgrade number `i` (counting from the first) returns

    rate(i) = base * max(0.5, 1 - 0.0625 * (i - 1))

of what it cost. `base` depends on how the container came apart:

| How | Option | Default base | Base container (vanilla) |
|---|---|---|---|
| Deconstruction Staff | "Staff refund" | 80% | 100% of the recipe |
| Hammer, or an explosion (both finish `workable`) | "Hammer refund" | 50% | 50% of the recipe |
| Fire | "Fire refund" | 20% | nothing |
| Hammer inside the container (one step down) | uses the hammer rate of that step | | |

Amounts per material are summed over all steps, then rounded at random: 4.3 boards give 4, or 5 with 30% chance. On average the return is exact, and a material whose step cost is 1 (gears, blue gem) can come back.

### Raw ingredients

For each unit lost (cost minus returned), part of that material's recipe comes back, one level deep and rounded the same way:

| Material | Recipe |
|---|---|
| boards | 4 logs |
| rope | 3 cut grass |
| cut stone | 3 rocks |
| electrical doodad | 2 gold nuggets, 1 cut stone |

Gears, blue gem, salt crystals, nitre and pig skin have no recipe here; their lost part is gone.

Option "Raw return": off; normal (staff 25%, hammer 25%, fire 10%, default); high (50%, 50%, 20%).

### Hammer inside

Empty the container except for one hammer and close it (chests) or unequip it (backpacks). The hammer loses 5 uses (and breaks if it had 5 or fewer), the last upgrade is undone, and its refund goes into the container; what doesn't fit drops on the ground. A backpack loses its last page. Option "Hammer downgrade", default on.

### Fire

Chests and backpacks that burn push `onburnt` before the game empties and removes their container. On that event the mod drops the fire refund next to the container. Each dropped stack that can burn starts smoldering with the chance set in "Smoldering refund" (0%, 10%, 30% default, 50%). The container's upgrade list is then cleared and saved that way, so hammering the burnt remains returns only the vanilla burnt loot.

A rebuilt container comes back at its base size, including a chest rebuilt from a collapsed pile.

### Krampus Sack

The Krampus Sack has no recipe, so the Deconstruction Staff ignores it in vanilla. With "Krampus Sack staff" on, the staff can target a Krampus Sack with more than one page, lying on the ground. Everything in it drops, the sack goes back to one page and stays, and the pages return materials at the staff rate times "Krampus Sack refund factor" (25%, 50% default, 75%, 100%).

To let the staff target it, the mod adds a deconstruction-only recipe for `krampus_sack` (`AddDeconstructRecipe`, never craftable) with no ingredients, and `no_deconstruction` true unless the sack has extra pages.

### Examples (defaults)

Chest at 9x9 (48 boards in upgrades), expected values:

| How | Upgrades return | Base chest |
|---|---|---|
| Staff | ~35 boards, ~13 logs | 3 boards |
| Hammer | ~22 boards, ~26 logs | 2 boards |
| Fire | ~9 boards, ~16 logs | nothing |

## Network and client layout

- Each upgradeable prefab gets two `net_smallbyte` values: extra columns and extra rows (chests), or pages (backpacks). Clients rebuild the container's widget data from them before the container's classified attaches, so the client's slot count always matches the server's.
- `containers.MAXITEMSLOTS` goes up to 140 (Krampus Sack, 10 pages). It doesn't depend on options, so clients and servers always agree. Each container entity keeps that many slot net vars; only slots that change send anything.
- Upgraded chest panels use the vanilla background scaled to the grid. Slots shrink when the grid passes 600 widget units tall or 900 wide, and the top edge stays where the vanilla panel's top is.
- Ice Box, Salt Box and Tin Fishbin also accept their upgrade materials in any slot, and hammers while "Hammer downgrade" is on.

## Save data

Component `upgradeablecontainer`, saved as `{ steps = { "ring", "col", ... } }` (backpacks: `"page"`). The mod applies the saved size in the entity's `OnPreLoad`, before the container loads its items, so items in upgraded slots load in place.

## Hooks for other mods

The mod depends on no other mod and listens to no other mod's events. It only announces its own, server side, on the container and then on `TheWorld`, without knowing who listens: `upgradeablecontainer_upgraded`, `upgradeablecontainer_downgraded` and `upgradeablecontainer_refunded`. The component offers `GetSteps()` and `SetSteps(steps)`. Fields and timing: README, "For other mods".

## Options (server)

| Option | Values | Default |
|---|---|---|
| Upgrade Chest / Scaled Chest / Ice Box / Salt Box / Tin Fishbin / backpacks | on, off (one option each) | on |
| Max chest size | 5x5, 7x7, 9x9 | 9x9 |
| Upgrade mode | ring, row/column, both | ring |
| Max backpack pages | 2 to 10 | 10 |
| Backpack slowdown (first page, each later one) | off, light (5% + 2%), normal (10% + 4%), heavy (10% + 6%) | normal |
| Piggyback slowdown per page | off, 1%, 2%, 3% | 2% |
| Wortox: no hops in a heavy pack | on, off | on |
| Heavy backpack lines | off, 10%, 20%, 30% slower | 20% |
| Hammer downgrade | on, off | on |
| Staff refund | 0, 25, 50, 60, 80, 100% | 80% |
| Hammer refund | 0, 25, 50, 75, 100% | 50% |
| Fire refund | 0, 10, 20, 30, 50% | 20% |
| Raw return | off, normal, high | normal |
| Smoldering refund | 0, 10, 30, 50% | 30% |
| Krampus Sack staff | on, off | on |
| Krampus Sack refund factor | 25, 50, 75, 100% | 50% |

Turning a container's upgrades off stops new upgrades on it; containers already upgraded keep their size.

## Strings

English and Brazilian Portuguese, picked from the client's language: option names and hovers, the page label, button hovers.

## CPU

Nothing runs per tick or on a timer. Code runs when a container closes, a backpack is unequipped, a container comes apart or burns, on save and load, and on a page click (client only).

## Not in this mod

- Pages for chests (the original's "pageable upgrade" is unfinished there too).
- Listening to any other mod's events. A rebuilt chest is a new chest at base size unless the rebuilding mod calls `SetSteps`.

## Layout

| File | What |
|---|---|
| `modinfo.lua` | options |
| `modmain.lua` | reads options, registers prefab hooks, raises `MAXITEMSLOTS`, Krampus recipe |
| `scripts/upgradeablecontainers/rules.lua` | pure logic: definitions, slot checks, step costs, refunds, raw returns, layout math |
| `scripts/upgradeablecontainers/widgets.lua` | builds container params (slot positions, numslots, item tests) from a size |
| `scripts/components/upgradeablecontainer.lua` | server component: steps, resize, upgrade, downgrade, refunds, save/load |
| `scripts/upgradeablecontainers/pages.lua` | client page view: panel buttons, integrated bar |
| `scripts/upgradeablecontainers/strings.lua` | English and Portuguese strings |
| `tests/run.lua` | outside-the-game tests (Lua 5.1) |
| `tests/ingame.lua` | server-side checks run from a local dedicated server's console |

## Testing

- **Outside the game (`lua5.1 tests/run.lua`):** border and center slots for every container and size, ring/column/row checks and their limits, step costs (51 boards to 9x9), slot remapping, refund rates and decay, random rounding with a fixed random source, raw returns, grid positions and scale, page math.
- **In game, server side (`tests/ingame.lua`):** ring growth and remapping to 9x9, a wrong border slot, Ice Box materials, backpack pages to 10, hammer inside, hammer, staff, Krampus Sack staff, fire, and sizes and slots after save and reload.
- **In game, client side:** `CHECKLIST.md`, by hand.
