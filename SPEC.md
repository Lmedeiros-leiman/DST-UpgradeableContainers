# Frytura's Expandable Containers: spec

A Don't Starve Together mod that lets players grow chests and backpacks by feeding them materials. The rules follow how the Workshop mod "Upgradeable Chest" (2484725102) plays, except where this spec changes them on purpose for balance (backpack weight and caps, Salt Box and Scaled Chest costs, the Elastispacer rule, refund decay), each behind an option. This mod is written from scratch: its behavior comes from that mod's Workshop page and from playing it, its code only from the DST game scripts. Taking a container apart returns part of the materials, depending on how it was taken apart.

## Containers and materials

| Container | Base grid | Ring upgrade: one item in each slot listed |
|---|---|---|
| Chest (`treasurechest`) | 3x3 | boards in every border slot |
| Scaled Chest (`dragonflychest`) | 3 wide, 4 tall | boards in every border slot, a dragon scale in the center slot (option "Scaled Chest": boards only, or off) |
| Ice Box (`icebox`) | 3x3 | gears in every slot of the top row, blue gem in the center slot, cut stone in the other border slots |
| Salt Box (`saltbox`) | 3x3 | salt crystals in every border slot: 1 each, then 2 each once the grid is 2 longer in a direction, so from the second ring on (option "Salt Box": 1 then 2, or always 1), blue gem in the center slot |
| Tin Fishin' Bin (`fish_box`) | 5 wide, 4 tall | rope in every border slot |

The center slot is the slot at row `ceil(rows / 2)`, column `ceil(cols / 2)`.

Slots count from the top left, row by row, like vanilla.

## Chest upgrades

Upgrades happen when the last player closes the container. The mod checks the slots and does at most one upgrade per close.

- **Ring** (default mode): every border slot (and the center slot for Ice Box, Salt Box and Scaled Chest) holds enough of its material. That many items leave each of those slots, and the grid grows by one slot on every side: 3x3 becomes 5x5. Every item keeps its place relative to the others, so an item at row r, column c moves to row r+1, column c+1.
- **Row/column** mode: the right-most column all holding the material adds one column on the right. The bottom row all holding it adds one row at the bottom. Ice Box: gears in the first slot of that column or row, cut stone in the rest. Salt Box: blue gem in the first slot, salt crystals in the rest. Scaled Chest: a dragon scale in the first slot of a row, boards everywhere else. Others: the ring material in every slot. When both the column and the row qualify, only the column grows.
- **Both**: the ring check runs first, then the column, then the row.

A size limit applies per side: a container grows by at most 2, 4 or 6 slots in each direction (option "Largest chest size": 5x5, 7x7 or 9x9 for a chest; the Scaled Chest then reaches 9 by 10 and the Tin Fishin' Bin 11 by 10). An upgrade that would pass the limit doesn't happen, and nothing is consumed.

Each container remembers its upgrades in order (`ring`, `col`, `row`), so it can undo the last one and know what each one cost.

Cost of one step, for a grid of `cols` x `rows` before the step:

- ring: `2*cols + 2*rows - 4` border slots (plus the center slot for Ice Box, Salt Box and Scaled Chest), times the items per slot (they depend on the grid too: `later_counts`);
- column: `rows` slots; row: `cols` slots.

A chest at 9x9 has cost 3 + 8 + 16 + 24 = 51 boards in all. A Salt Box at 9x9 costs 8 + 32 + 48 = 88 salt and 3 blue gems in upgrades; a Scaled Chest at 9 by 10, 54 boards and 3 dragon scales.

### Elastispacer

The vanilla chest upgrade kit (Elastispacer, `chestupgrade_stacksize`: infinite stacks) and rings exclude each other (option "Elastispacer + upgrades", not together by default). Using the kit on a chest with rings does nothing: the mod wraps `ACTIONS.UPGRADE.fn` so that, when the vanilla checks would pass, it consumes nothing, leaves the chest as it is, returns success (no generic "can't do that"), and the player says one of their KIT lines (see below). The chest keeps the kit's tag, so the action stays on offer and the refusal can be heard. A kitted chest takes no rings. Undoing every ring lets the kit work again. Chests that already had both keep them.

### Material hints

While a container can still grow, each empty slot the next upgrade needs shows a faded picture of its material (40% opacity, the same `SetBGImage2` construction sites use), under any item put there (option "Show needed materials", default on). A slot that needs more than one (Salt Box past 5x5) says "x2", then "1/2" in the crafting menu's red over the first one, until it has enough. Row/column mode shows the right column and the bottom row; "both" shows the ring while it fits. Backpacks show it on every slot that needs the material (every page, or page 1 with the cost option on "first page"). Nothing shows at the size limit, with the container's upgrades off, or on a kitted chest (even with the Elastispacer rule off, where rings still work). Vanilla closes the chest when the kit goes on, so the hints are gone the next time it opens. Client only.

### Upgrade effects

Each container has its own gesture, 1 to 1.5 s for an upgrade and under a second for an undo, all vanilla art and sound. No two share an effect or a sound (a chest sounds the same with the Elastispacer). None uses fire, ash, a shock, a shadow creature or a death's puff, which mean danger or loss in this game:

| Container | Upgrade | Hammer undo |
|---|---|---|
| Chest | hammered on: shakes harder each time, then the lid pops and drops shut | a knock on wood and a splinter, the lid hops and clatters shut |
| Scaled Chest | breathes in like a sleepy Dragonfly, yawns, and the lid drops shut in a puff of dust and golden sparkles | sags with a knock on scales and loses a few |
| Either with the Elastispacer | the same on its rebuild animation, with a moon burst | as without it |
| Ice Box | the door springs open crackling, two knocks, and it slams with a burst of snow | shut too hard: ice breaks off, the gears clink |
| Salt Box | too full, pops its lid in a spray of salt and packs it down | lumps of salt crack off |
| Tin Fishin' Bin | hauled wider by the rope, a fish splashes, the lid rolls shut | the rope slips, it draws in and drops back with a gulp and bubbles |
| Backpack | pulls in grass, is knotted and pulled tight | a knot gives, it slumps and sheds straw |
| Piggyback | crouches, swells with an oink, and flops back into a little mud | a grunt, and a layer of hide peels off |
| Insulated Pack | the gears catch, it shivers, fluffs up and vents cold air | a part clunks loose, and it sheds fur |
| Chef Pouch | patted, plumps up in turmeric and paprika, a lid closes | pressed flat, dried pepper jumps out |
| Krampus Sack | slurps the rope down and swells against its chains, then shifts once more | coughs the rope back up |

Each gesture is a list of timed cues in `effects.lua`: an animation of the container's own from a frame and at a speed, a stretch of its size, sounds, effects. Every sound has several takes, except the Tin Fishin' Bin's lid: the build sounds have one each and got tiresome. A build animation only runs from where the container is whole again, so it never vanishes. Opening, hitting, burning or kitting the chest, or picking the pack up, ends the gesture and puts the size and speed back. Backpacks have a single pose, so theirs is stretching and effects, just after they land (or it would look like part of the fall). `uc_*` effects are the game's own animations in another color, from a later frame or without their sound, added to its effect list. A chest from another mod gets the gesture of its animation bank if it's one of these; any other container stretches a little with a pat and a puff of dust. Played once when the upgrade or undo happens: not on load, not on `SetSteps`, and not when the Elastispacer closes the chest, which has its own dust. Option "Upgrade effects", default on.

## Backpack upgrades

| Backpack | Slots per page (N) | Material |
|---|---|---|
| Backpack (`backpack`) | 8 | rope |
| Insulated Pack (`icepack`) | 8 | electrical doodad (`transistor`) |
| Chef Pouch (`spicepack`) | 6 | nitre |
| Piggyback (`piggyback`) | 12 | pig skin |
| Krampus Sack (`krampus_sack`) | 14 | rope |

- Fill every slot the backpack has, on every page, with at least one of the material each, then unequip the backpack. One item leaves each slot and the backpack gains a page. So page 2 costs N, page 3 costs 2N, and so on: a Backpack at 6 pages took 120 rope (option "Expand backpacks": every slot, default, or first page only, where every page costs N). Refunds follow the option in force when the pages come off, not what was paid.
- Pages stop at a slot cap common to every backpack (option "Backpack slot limit": 32, 48 default, 64, or max: as many as fit in 110 slots): `floor(cap / N)` pages, never past 110 slots. The Krampus Sack rounds up instead (within 110), so its last page may pass the cap: at 48 that's Backpack and Insulated Pack 6 pages, Chef Pouch 8, Piggyback 4, Krampus Sack 4 (56 slots).
- A page is N more real container slots: a backpack with p pages has `N * p` slots. Items on hidden pages behave exactly like items in a vanilla backpack (they spoil, count for crafting, and get picked up into the first empty slot).
- The backpack's panel shows one page at a time. The previous-page arrow and a "2/5" label sit above the panel, the next-page arrow below it. Switching pages is a client-only view change: the server is not asked, nothing moves.
- With the integrated backpack (the inventory bar option, always on with a controller), the bar shows one page too, with the same buttons next to it.
- With a controller, in the open inventory: moving the cursor right from the last backpack slot turns to the next page and puts the cursor on its first slot; moving left from the first slot goes back a page, to its last slot. On the last (or first) page the cursor moves as in vanilla.
- The mouse wheel over the page number or an arrow turns the page: up for the previous, down for the next. The camera doesn't zoom meanwhile, as over the game's crafting menu.
- With a controller and the inventory open, the camera's rotate buttons (L1 and R1 by default) turn to the previous and next page from any slot; the cursor keeps its place. The game locks the camera and the character while the inventory is open, so the buttons are free then. Their icons replace the pager's arrows. In a control scheme whose modifier is one of those two buttons, they don't turn pages and the arrows stay; the ends of the row still do.

### Insulated Pack

Only page 1 keeps food cold (option "Insulated Pack: cold pages", first page by default): the pack gets a `preserver` whose rate is the fridge's (`PERISH_FRIDGE_MULT`, 0.5) for slots 1..8 and 1 past them; the preserver takes precedence over the pack's `fridge` tag. Like vanilla, the pack doesn't cool thermal stones or freeze food (`nocool`). Its page-1 slots are tinted blue on every client, in the panel and in the integrated bar. Big food stores stay the job of the Ice Box, Salt Box and Polar Bearger Bin.

### Weight

Nothing comes free: every extra page slows whoever wears the backpack. Up to 48 slots the first pages cost the most; past that a growing weight comes on top, so the biggest packs are all but fixed: a store to teleport (a Telelocator Staff takes its wearer along, pack and all), not one to walk with. With `k` extra pages,

    curve = full + (base - full) * r^k
    over  = max(0, slots - 48) / 48
    speed = base - scale * (base - curve + 0.35 * over^1.5)

rounded to 0.01 (the only precision the game sends to clients), never below 0.15, the speed of carrying a statue (`TUNING.HEAVY_SPEED_MULT`). `base` is the backpack's vanilla multiplier (1; 0.9 for the Piggyback). `scale` is the option "Backpack slowdown": off 0, light 0.5, normal 1, heavy 1.3.

| Backpack (full, r) | Speed by page (normal) |
|---|---|
| Backpack, Insulated Pack (0.50, 0.72) | 1.00 · 0.86 · 0.76 · 0.69 · 0.63 · 0.60, then 0.55 · 0.48 · 0.41 · 0.34 · 0.25 · 0.16 · 0.15 |
| Chef Pouch (0.46, 0.78) | 1.00 · 0.88 · 0.79 · 0.72 · 0.66 · 0.62 · 0.58 · 0.55, then 0.52 · 0.47 · 0.42 · 0.37 · 0.31 · 0.25 · 0.19 · 0.15 to the 18th |
| Piggyback (0.66, 0.63) | 0.90 · 0.81 · 0.76 · 0.72, then 0.65 · 0.56 · 0.45 · 0.32 · 0.18 |
| Krampus Sack (0.58, 0.60) | 1.00 · 0.83 · 0.73 · 0.65 (56 slots), then 0.53 · 0.39 · 0.23 |

At equal slots the Krampus Sack is lightest, then the Piggyback, then the Backpack, then the Chef Pouch; a 16-slot Backpack (0.86) walks slower than a vanilla Piggyback (12 slots, 0.90). At caps 32 to 64 the Krampus Sack holds more than the Piggyback but is heavier.

The page weight is part of the backpack's equipment speed, without rewriting its stored `walkspeedmult` (another mod may set that, e.g. by what the pack holds): each paged pack reports `walkspeedmult * speed / base` from `GetWalkSpeedMult`, on the server per instance and on clients through the `inventoryitem` replica, from the replicated stored speed and page count. Equipment multipliers multiply each other (a cane at 1.25 with a 0.60 backpack walks at 0.75), and what softens slow gear in vanilla softens the pages too, applied after them as vanilla does: the `vigorbuff` tag (+0.25 per slow item), WX-78's circuit skill (`inventory_EquippableWalkSpeedMultModifier`), Woodie's were-forms (the inventory closes). Speed boosts stack normally (cane, Wormwood's bloom, Wurt on marsh, Webber on webs).

Two vanilla rules skip equipment speed entirely: riding (any mount, Walter on Woby) and mighty Wolfgang. There the mod puts an external speed multiplier on the wearer (`locomotor:SetExternalSpeedMultiplier(pack, "uc_weight", m)`) charging part of the page weight `w = 1 - speed / base`: `m = 1 - share * w`. The option "Riders, mighty Wolfgang" sets where `share` starts (none 0, half 0.5 default, all 1); above none it grows with the weight, `share + (1 - share) * w / (1 - 0.15 / base)`, up to all of it, so a beefalo is no way around the heaviest packs: with a 6-page Backpack it keeps 0.71 of its speed, with 10 pages 0.41. The Piggyback's own vanilla 0.9 stays bypassed there, as in vanilla. Wimpy Wolfgang feels a quarter more of the page weight the same way (option "Wimpy Wolfgang is slower", default on). The multiplier is recomputed on equip and unequip, `mounted`, `dismounted` and `mightiness_statechange`; it goes away with the pack.

A ridden mount shows the weight (`mount.lua`): its running animation plays at that same `m`, steps and their sounds included. The mod hooks the running states of the `wilson` and `wilson_client` stategraphs for that, Woby's sprint too. With packs that would leave the mount a quarter of its speed or less (`rules.MOUNT_LIMIT`), nobody can climb on: the action is still offered, and trying makes the character say why, after the game's own reasons to refuse (wraps `Rider:Mount`). Putting such a pack on in the saddle brings the rider down. At normal slowdown and "half" that is a Backpack of 12 pages, a Piggyback of 9, a Chef Pouch of 15 or a Krampus Sack of 8 (past its cap): only with the slot limit at Max. With the option at "none" mounts feel nothing and take any pack.

A joke at the far end of the curve (option "Heavy packs crack the ground", default on): while a player walks wearing a pack whose own speed is 0.52 or less (`rules.CRATERS.least`), a small Antlion crater opens under them now and then. The heavier the pack, the bigger the craters and the more often, up to a limit (`rules.CRATERS`): from 0.35 of the Antlion's own size about every 35 seconds of walking (give or take 40%) at 0.52, to 0.65 about every 15 seconds at 0.20, and no more past that. Time walked counts, not distance, so riding or running faster doesn't bring them sooner. The pack's weight decides, whoever wears or rides with it: at normal slowdown it takes a Backpack of 8 pages or a Chef Pouch of 9, so a slot limit of 64 or Max; at heavy, a Backpack of 5; at light, only a Chef Pouch of 18; never with the slowdown off. The crater is only a picture with the Antlion's look, dust and sound and a short shake for players within 12: it does no damage, breaks, picks or tosses nothing, doesn't trip anyone, can be built on, is tagged as an effect so nothing takes it for an obstacle, fades away after 45 seconds and isn't saved. None opens on boats, docks, shores, or next to what the Antlion itself keeps clear of. At the first one after putting the pack on, the wearer says their vanilla tremor line, unless "Characters complain" is off. The watch runs every 2 seconds, only while such a pack is worn.

Wortox can wear any backpack. A backpack with extra pages, other than the Krampus Sack, shortens his soul hops by its weight (option "Wortox: shorter soul hops", default on). The penalty is the pack's vanilla speed over its speed with its pages (`rules.hop_penalty`; both sides compute it from the replicated page count, so they agree):

- Ground hop: the hop action's reach (vanilla 36) is divided by the penalty, so he walks closer before hopping. The mod wraps `PlayerActionPicker:SortActionList`, which builds the action on both sides.
- Map hop: each soul carries him 1/penalty as far, so the same trip costs more souls. Nothing extra: vanilla builds the map action from that same BLINK action and prices its souls by its reach.
- Controller hop: the reticule aims 12 away (up to 20 when that's blocked); the mod pulls its spot in to 1/penalty of that distance along the same line, to the farthest spot `CanBlinkTo` accepts (wraps `reticule.targetfn`). Twin-stick free aim moves the reticule without that function, so it isn't shortened.
- Past `HOP_LIMIT` (1.5, speed under 0.67 for a 1.00 pack) he can't hop at all: the mod wraps his `CanSoulhop`, which both sides use to offer the hop and map hop actions, and his server-side `TryToPortalHop`. Putting such a pack on makes him say a line about it, whatever "Characters complain" says.

The penalty follows the actual speed, so the "Backpack slowdown" option moves it too (off: full hops).

Exploring shapes it ("Weight + map" in the same option, the default; no skill needed). With `explored` the share of the map he has seen (`GetSeeableTilePercent`, the same number vanilla's Capricious Movement reads on both sides), the reach penalty is `1 + (penalty - 1) * (0.10 + 1.40 * (1 - explored)^2)`: unexplored the weight counts 1.5 times, it falls fast at first (half the map explored: 0.45 times) and ends at 0.10 times with the whole map. The cut past `HOP_LIMIT` uses the raw penalty and doesn't move. Capricious Movement still cheapens map hops on top, as in vanilla. "Weight only": the plain penalty. Off: hops as in vanilla.

| Pack (normal weight), reach | 1 extra page | 2 | 3 | 4 |
|---|---|---|---|---|
| Backpack, Insulated Pack: unexplored / half / whole map | 80% / 93% / 98% | 68% / 88% / 97% | 60% / 83% / 96% | no hop |
| Chef Pouch | 83% / 94% / 99% | 71% / 89% / 97% | 63% / 85% / 96% | no hop |
| Piggyback | 86% / 95% / 99% | 78% / 92% / 98% | 73% / 90% / 98% | |

Anyone who puts on an upgraded backpack that leaves them at least 20% slower than walking free (option "Characters complain": off, 10%, 20%, 30%) says a line about the weight, once, half a second later if the pack is still on; not when a player loads in already wearing it, and not again within 30 seconds of their last backpack line (`rules.PACK_LINE_COOLDOWN`, shared with Wortox's no-hop line), so swapping packs doesn't repeat it. The Piggyback's own 10% counts. Each character has 3 lines of their own (picked in a judged tournament from 5 written against their speech file), GENERIC covers characters from other mods, and mimes (Wes) get empty lines so the game plays his mime. The KIT lines (the Elastispacer refused, above) follow the same keys, picked by a blind council of three models that wrote 4 candidates each and ranked all 12. Lines are spoken by index through the talker's chatter net vars (added to every player), so each client reads them in its own language; every language has the same keys and counts, and lines not translated yet fall back to English.

## Taking upgrades back

Each way a container comes apart returns part of the upgrade materials. The base container itself follows vanilla.

A chest with the vanilla chest upgrade kit can collapse into a pile instead of breaking (hammer, staff or fire, when it holds many overstacks). That counts as coming apart: the refund drops, and the next frame the chest goes back to its base size; items that no longer fit drop next to the pile.

### Refund rate per upgrade

Each upgrade returns

    rate = base * max(0.40, 1 - 0.15 * depth)

of what it cost, where `depth` counts the upgrades before it: 1 per ring or page, 0.25 per column or row (a ring is four lines). So rings and pages return 100%, 85%, 70%, 55%, then 40% of `base`. With "Later upgrades return less" off, every upgrade returns `base`. `base` depends on how the container came apart:

| How | Option | Default base | Base container (vanilla) |
|---|---|---|---|
| Deconstruction Staff | "Deconstruction Staff returns" | 80% | 100% of the recipe |
| Monster, Woodie's charge or explosion (all finish `workable`), or a hammer with the undo off | "Hammer returns" | 50% | 50% of the recipe |
| Fire | "Fire leaves" | 20% | nothing |
| Player's hammer (one step down) | uses the hammer rate of that step | | |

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

Option "Return raw ingredients": off; normal (staff 25%, hammer 25%, fire 10%, default); high (50%, 50%, 20%).

### Hammer undo

A player who hammers down an upgraded chest (2 blows, like any chest) takes off its last upgrade instead of breaking it, and the chest is whole again; one with no upgrades left breaks as in vanilla. The refund of that upgrade drops next to it. As in vanilla, each blow makes a chest drop what it holds (the Tin Fishin' Bin keeps it; what no longer fits drops). A chest on fire breaks at once. Monsters and explosions also break it at once, with the refund of every upgrade.

A player can hammer a backpack on the ground with extra pages too: each blow takes off the last page, its items move to free slots or drop, and the backpack never breaks. Hammering is the right button, so the left one still picks it up. The backpack gets no `workable` and no `HAMMER_workable` tag, because the game treats things with those as structures (monsters smash them, the Pig King's games won't start near them): the mod answers `IsActionValid` for it and wraps `ACTIONS.HAMMER.fn` and `validfn`. Woodie's charge breaks a chest at once, like a monster.

Option "Undo with a hammer", default on. Off: a hammer breaks the whole chest and does nothing to backpacks.

### Fire

Chests and backpacks that burn push `onburnt` before the game empties and removes their container. On that event the mod drops the fire refund next to the container. Each dropped stack that can burn starts smoldering with the chance set in "Fire leftovers smolder" (0% default, 10%, 30%, 50%). The container's upgrade list is then cleared and saved that way, so hammering the burnt remains returns only the vanilla burnt loot.

A rebuilt container comes back at its base size, including a chest rebuilt from a collapsed pile.

### Krampus Sack

The Krampus Sack has no recipe, so the Deconstruction Staff ignores it in vanilla. With "Krampus Sack: staff returns" above off, the staff can target a Krampus Sack with more than one page, lying on the ground. Everything in it drops, the sack goes back to one page and stays, and the pages return materials at the staff rate times that option (25%, 50% default, 75%, 100%).

To let the staff target it, the mod adds a deconstruction-only recipe for `krampus_sack` (`AddDeconstructRecipe`, never craftable) with no ingredients, and `no_deconstruction` true unless the sack has extra pages.

### Examples (defaults)

Chest at 9x9 (48 boards in upgrades), expected values:

| How | Upgrades return | Base chest |
|---|---|---|
| Staff | ~31 boards, ~17 logs | 3 boards |
| Broken at once (monster, explosion) | ~19 boards, ~29 logs | 2 boards |
| Fire | ~8 boards, ~16 logs | nothing |

## Network and client layout

- Each hooked prefab gets two `net_byte` values, allocated on the server and client even when local layout resolution or options disable upgrades. Chests send absolute total columns and rows (zeroes mean the base layout); packs send absolute total pages (zero means the base page). Clients never add server-provided extras to their own base size.
- Packs also send their slots per page with the page count, so a client whose own layout differs still builds the server's slot count.
- Client widget data is applied before the container's classified attaches, so its slot count matches the server. If a client's definition is unsupported, it builds a centered plain chest grid at the vanilla chest spacing, or pages of the server's slots per page.
- `containers.MAXITEMSLOTS` is raised to at least 110 (the Tin Fishin' Bin at 11 by 10; every backpack cap fits under it). It doesn't depend on options, so clients and servers always agree. Each container entity keeps that many slot net vars; only slots that change send anything.
- Upgraded chest panels use the vanilla background scaled to the grid. Slots shrink when the grid passes 600 widget units tall or 900 wide, and the top edge stays where the vanilla panel's top is.
- Ice Box, Salt Box and Tin Fishin' Bin also accept their upgrade materials in any slot.

## Compatibility phase 1

Geometry is resolved lazily, once per prefab, on each side. The source is `def.params` (a table or a `containers.params` key) when supplied, otherwise `containers.params[prefab]`. Chest columns, rows, equal slot spacing and center offset come from a regular row-major position list. Pack page size comes from its slot count. The hardcoded built-in dimensions remain in `def.declared` for old saves.

Missing params skip the prefab silently. Unsupported layouts disable upgrades for that prefab for the session and print one line. Reasons include a non-grid or incomplete chest layout, mismatched chest slot count, `usespecificslotsforitems`, `slotposfn` or `slotscalefn`, unknown kinds, missing required materials, invalid pack weight values, and a pack whose second page would exceed `MAX_SLOTS`. `posfn` is retained and left alone.

`rules.fits` checks both the configured per-side chest limit and the shared 110-slot ceiling. This prevents a 5x5 base from taking three rings to 11x11. Row and column upgrades can still reach 11x10 when the total is 110.

The public registry is `GLOBAL.UPGRADEABLECONTAINERS_DEFS`. Other mods can add chest or pack definitions before prefab registration; a registry entry replaces a built-in entry, and `false` opts out. The `other_mods` option controls registered containers; a registered vanilla prefab also observes its built-in toggle. The mod copies params per instance, never replaces a shared params table, and uses the neutral widget key `upgradeablecontainers` when a definition supplies `params`.

After server widget setup, the mod checks that the instance received the expected widget and slot count. If the base setup at spawn is swallowed (another mod replaced the widget), upgrades for that prefab are off for the session, with one log line. A resize swallowed later leaves the old layout and items in place, consumes no material, records no step, and is logged once. A prefab whose upgrades are off this session keeps its saved steps untouched for the next save, and items past its base size go to free slots or the owner. Upgrade materials are wrapped into an existing item filter per instance, including filters on packs.

Packs without an `equippable` component can gain pages on `onclose`; a pack with `equippable` only upgrades when unequipped. Without `equippable` there is no weight.

## Save data

Component `upgradeablecontainer`, saved as `{ steps = { "ring", "col", ... }, base = { cols = ..., rows = ... } }` for chests or `{ steps = { "page", ... }, base = { n = ... } }` for packs. Base data is saved even with no steps when the resolved base differs from the built-in one. `base` is recorded for a future migration; loading doesn't read it yet: the saved steps are applied on the current base, and steps past the slot ceiling are dropped from the end, never invented. Refunds price the steps on the current base, so a layout change between purchase and refund (e.g. another mod's option toggled) changes what comes back. Steps that can't be applied on load are written back unchanged.

The entity's `OnPreLoad` applies the saved size before the container loads items. Records whose slots exceed the new size are copied into a fresh item table, first preserving valid slots and then filling free valid slots without overwriting records. Remaining records are spawned on the next tick and given to the container's grand owner, or dropped at the owner's or container's position.

## Hooks for other mods

The mod depends on no other mod and listens to no other mod's events. It only announces its own, server side, on the container and then on `TheWorld`, without knowing who listens: `upgradeablecontainer_upgraded`, `upgradeablecontainer_downgraded` and `upgradeablecontainer_refunded`. The component offers `GetSteps()` and `SetSteps(steps)`. Fields and timing: README, "For other mods".

## Options (server)

In the order of the screen, under its section titles. Options that only matter together are one option.

| Option (`name`) | Values | Default |
|---|---|---|
| **Chests** | | |
| Chest (`chest`), Ice Box (`icebox`), Tin Fishin' Bin (`fish_box`) | on, off | on |
| Scaled Chest (`dragonflychest`) | boards + scale, boards only, off | boards + scale |
| Salt Box (`saltbox`) | 1 salt then 2, always 1 salt, off | 1 salt then 2 |
| Largest chest size (`max_size`) | 5x5, 7x7, 9x9 | 9x9 |
| How chests grow (`mode`) | full border, row or column, both | full border |
| Elastispacer + upgrades (`kit_exclusive`) | not together, allowed | not together |
| **Backpacks** | | |
| Expand backpacks (`packs`) | fill all pages, fill first page, off | fill all pages |
| Backpack slot limit (`pack_cap`) | 32, 48, 64, max (110) | 48 |
| Backpack slowdown (`pack_slow`) | off, light, normal, heavy | normal |
| Heavy packs crack the ground (`craters`) | on, off | on |
| Insulated Pack: cold pages (`insulated_first_page`) | first page, all pages | first page |
| **Who the slowdown affects** | | |
| Riders, mighty Wolfgang (`mount_weight`) | none, half, all | half |
| Wimpy Wolfgang is slower (`wimpy_wolfgang`) | on, off | on |
| Wortox: shorter soul hops (`wortox_hops`) | weight + map, weight only, off | weight + map |
| Characters complain (`heavy_lines`) | off, 10%, 20%, 30% slower | 20% |
| **Getting materials back** | | |
| Undo with a hammer (`hammer_downgrade`) | on, off | on |
| Deconstruction Staff returns (`refund_staff`) | 0, 25, 50, 60, 80, 100% | 80% |
| Hammer returns (`refund_hammer`) | 0, 25, 50, 75, 100% | 50% |
| Fire leaves (`refund_fire`) | 0, 10, 20, 30, 50% | 20% |
| Later upgrades return less (`refund_decay`) | on, off | on |
| Return raw ingredients (`raw`) | off, normal, high | normal |
| Fire leftovers smolder (`smolder`) | 0, 10, 30, 50% | 0% |
| Krampus Sack: staff returns (`krampus_factor`) | off (the staff ignores the sack), 25, 50, 75, 100% | 50% |
| **Visuals and other mods** | | |
| Show needed materials (`hints`) | on, off | on |
| Upgrade effects (`effects`) | on, off | on |
| Containers from other mods (`other_mods`) | on, off | on |

`dragonflychest`, `saltbox` and `packs` hold `true` for the full cost, a string for the cheaper one and `false` for off. An off container keeps the full cost for the refunds of upgrades it already has.

Turning a container's upgrades off stops new upgrades on it; containers already upgraded keep their size.

## Strings

Picked from each client's language, English for any other: first the code a language pack (or the game's own language) passed to `LoadPOFile` (`LanguageTranslator.defaultlang`; on Steam most languages only exist as language-pack mods, so `LOC` reports English for them), then the game's locale. The choice runs again after every mod has loaded. Common pack codes (`br`, `rus`, `chs`, `cht` and the like) map to the same tables.

- Option names and hovers: English and Brazilian Portuguese.
- Page button hovers and every spoken line (HEAVY, KIT, WORTOX): English, Brazilian Portuguese, Spanish (also Latin American `mex`), Russian, Simplified Chinese (also `zhr`) and Traditional Chinese. Each was translated for meaning, after reading how the game's own translation (`scripts/languages/*.po`) renders that character's voice and names items. A list missing in a language falls back to English.

## CPU

Nothing of the mod's own runs per tick or on a timer, except the upgrade effects for a second or two after an upgrade or an undo, the crater watch (every 2 seconds, while a pack heavy enough is worn) and the mount's slower steps (each tick it runs, while its rider wears extra pages). (A refund stack that smolders, off by default, uses the game's smolder timer until it lights or cools.) Code runs when a container closes, a backpack is unequipped, a container comes apart or burns, on save and load, and on a page click (client only).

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
| `scripts/upgradeablecontainers/effects.lua` | server: animation, dust and sound of an upgrade and of the hammer undo |
| `scripts/upgradeablecontainers/strings.lua` | strings in six languages |
| `tests/run.lua` | outside-the-game tests (Lua 5.1) |
| `tests/ingame.lua` | server-side checks run from a local dedicated server's console |
| `modicon.tex`, `modicon.xml` | mod icon, 128x128 DXT5: the chest in its closed pose with a pile of boards in front, rendered from the game's own anim files by `tools/icon.py`; `modicon.png` is the same at 512x512 for the Workshop preview (not shipped) |

## Testing

- **Outside the game (`lua5.1 tests/run.lua`):** border and center slots for every container and size, ring/column/row checks and their limits, step costs (51 boards to 9x9, salt and scales), slot remapping, refund rates and decay, random rounding with a fixed random source, raw returns, grid positions and scale, page math and caps, weight curves and the riding/mighty/wimpy multiplier, hints, string keys per language.
- **In game, server side (`tests/ingame.lua`):** ring growth and remapping to 9x9, a wrong border slot, Ice Box, Salt Box (1 per slot, then 2) and Scaled Chest (scale) upgrades, the Elastispacer rule both ways, the Insulated Pack's cold page, backpack pages to the cap and their speed, Wolfgang mighty and wimpy, per-character lines and Wes's mime, Wortox's hops, hammering chests and backpacks down, breaking a chest at once, staff, Krampus Sack staff, fire, collapse, the upgrade and undo effects, and sizes and slots after save and reload.
- **In game, client side:** `CHECKLIST.md`, by hand.
