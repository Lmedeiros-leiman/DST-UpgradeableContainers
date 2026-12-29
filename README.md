# Frytura's Expandable Containers

A Don't Starve Together mod that grows chests and backpacks when you fill them with materials. Taking an upgraded container apart gives back part of what the upgrades cost: more with the Deconstruction Staff, less with a hammer, little from fire.

It started from the Workshop mod "Upgradeable Chest" (2484725102), a great mod that gets overpowered in places:

- extra backpack pages cost a little rope and slow you down not at all;
- Salt Box rings cost less than building more Salt Boxes;
- a Scaled Chest grows to 90 fireproof slots for boards alone, so its one dragon scale is all it ever costs;
- upgraded chests still take the Elastispacer, so 81 slots get infinite stacks.

This is Frytura's take on keeping it interesting:

- every backpack page weighs you down, the first ones the most, and pages stop at a slot cap;
- after its first upgrade the Salt Box takes 2 salt per slot, and the Scaled Chest takes a scale per ring;
- a chest takes rings or the Elastispacer, not both;
- later upgrades return less when taken apart.

Every one of those rules is a server option you can turn off or relax: no slowdown, backpacks up to 110 slots, refunds without decay, the Elastispacer on top of rings, the original costs.

This mod doesn't share the original's code: it was written from scratch, from that mod's Workshop page and the DST game scripts. Every number and rule is in [SPEC.md](SPEC.md).

## How to play

**Chests.** Put the material in every border slot and close the lid. The grid grows by a ring: 3x3, 5x5, 7x7, 9x9. Empty slots show a faded picture of what the next upgrade needs.

| Container | Material |
|---|---|
| Chest | boards |
| Scaled Chest | boards, a dragon scale in the center slot |
| Ice Box | gears along the top row, a blue gem in the center slot, cut stone in the other border slots |
| Salt Box | 1 salt crystal in each border slot (2 from the second upgrade on), a blue gem in the center slot |
| Tin Fishin' Bin | rope |

When it works you see it: a chest is hammered on and pops its lid, a Scaled Chest yawns, an Ice Box slams in a burst of snow, a Piggyback swells up, and so on, one for each container.

A chest takes either rings or the Elastispacer, not both.

**Backpacks.** Fill every slot of every page with the material (one in each slot) and unequip the backpack: it gains a page, and each new page costs more than the last, up to 48 slots, 56 for the Krampus Sack (Backpack 6 pages, Chef Pouch 8, Piggyback 4, Krampus Sack 4). Arrows above and below the backpack switch pages, and so does the mouse wheel over the page number. With a controller, open the inventory and press L1 or R1 (the camera's rotate buttons), or push the cursor past the last backpack slot (or before the first).

| Backpack | Material |
|---|---|
| Backpack, Krampus Sack | rope |
| Insulated Pack | electrical doodads |
| Chef Pouch | nitre |
| Piggyback | pig skin |

Only the Insulated Pack's first page keeps food cold; its slots are tinted blue.

**Weight.** Every extra page slows you down, the first ones the most: with the default options a full Backpack walks at 0.60, a full Piggyback at 0.72, a full Krampus Sack at 0.65. Raise the slot limit past 48 and a growing weight comes on top, down to the speed of carrying a statue: packs that size are for teleporting, not walking. Riding and mighty Wolfgang, who ignore slow gear in vanilla, still feel half of it, and all of it with the heaviest packs: the mount's steps slow down, and past about 90 slots you can't climb on; wimpy Wolfgang feels a quarter more. Put on a heavy one and your character will let you know, in their own words. Wortox can wear any backpack, but an upgraded one other than the Krampus Sack shortens his soul hops by its weight (half again as much on an unexplored map, down to a tenth once he has explored it all), and a very heavy one (past 1.5x) keeps him from hopping at all.

**Undo.** Hammer the chest: its last upgrade comes off instead of the chest breaking, and part of the materials drops. Keep going to take off the rest; with none left, it breaks as usual. Like any hammered chest, it drops what it holds. For a backpack, drop it and hammer it: each blow takes off a page, and the backpack itself never breaks.

**Taking it apart.** With default options, the first upgrade returns 80% of its materials with the Deconstruction Staff, 50% with a hammer or when a monster or an explosion breaks it, and 20% when the container burns. Each later ring or page returns 15% less of that rate, down to 40% of it (staff: 80, 68, 56, 44, then 32%). Part of what's lost comes back as raw ingredients (logs for boards, cut grass for rope). An option makes stacks dropped by fire start smoldering.

The staff can also take the extra pages off a Krampus Sack lying on the ground. The sack stays, back at one page.

## Options

All server options, in five groups on the mod's configuration screen; the defaults and values are in [SPEC.md](SPEC.md#options-server).

- **Chests:** turn each one off, pick the cheaper Scaled Chest or Salt Box cost, the largest size, growing by full border or by row and column, and whether the Elastispacer and upgrades go together.
- **Backpacks:** off, or fill every page or only the first for a new one; the slot limit; the slowdown; craters under the heaviest ones; which Insulated Pack pages are cold.
- **Who the slowdown affects:** riders, Wolfgang, Wortox's hops, and when characters complain.
- **Getting materials back:** the hammer undo, and what the staff, a hammer and fire return.
- **Visuals and other mods:** the material pictures, the upgrade effects, and containers added by other mods.

For an easier game, change three: "Expand backpacks" to "Fill first page", "Backpack slot limit" to "Max" and "Backpack slowdown" to "Off".

**Languages.** Speech and page buttons in English, Portuguese, Spanish, Russian and Chinese (simplified and traditional), each written after the game's own translation of that character. Options in English and Portuguese.

**Removing the mod.** Upgrades stay only while the mod runs. Without it, containers load at their vanilla size and items in the extra slots drop next to them (from a worn backpack, where its wearer stood); the upgrade materials are not refunded. Take containers apart with the mod on first if that matters.

**Not with "Upgradeable Chest".** Don't run both: they resize the same containers. Containers upgraded by that mod don't carry their size over to this one.

## For other mods

Nothing here depends on another mod. Any mod can read the state and listen to the events; this one doesn't know who does.

To make a container upgradeable, add its rule to the shared registry at top level in your `modmain.lua`, on both server and client:

```lua
local G = GLOBAL
local defs = G.rawget(G, "UPGRADEABLECONTAINERS_DEFS") or {}
G.rawset(G, "UPGRADEABLECONTAINERS_DEFS", defs)
defs.my_chest = { kind = "chest", border = "boards" }
defs.my_pack  = { kind = "pack", material = "rope", full = 0.50, r = 0.72 }
defs.some_vanilla_prefab = false -- opt out
```

Set `all_clients_require_mod = true` so every client registers the same rule. Chests need `border`; optional material fields are `top`, `center`, `line_first`, `col_first` and `row_first`, with per-material `counts` (whole numbers from 1 to 999) and `later_counts` (the same, once the grid has grown by 2 in a direction). Packs need `material` and `full` (the walk speed the pages approach, absolute: a pack's own speed is 1, the Piggyback's 0.9); `r` defaults to the Backpack curve, and `round_up` lets the last page pass the configured cap. Either kind can set `params` to a widget params table or to the name of an entry in `containers.params`.

The mod reads chest columns, rows and spacing from the real row-major slot positions. It reads pack page size from the real slot count. It never changes shared `containers.params` entries. A registry rule replaces the built-in rule for that prefab; `false` opts out. The `Containers from other mods` option controls these rules, and a registered vanilla prefab also needs its built-in option enabled.

Unsupported layouts are skipped with one log line per prefab. This includes specific-item slots, dynamic slot positions or scale, non-grid chest positions, mismatched chest slot counts, malformed rules, and packs whose second page would exceed 110 slots. A client that cannot resolve an upgraded layout uses a centered plain grid, or the server's slots per page, so the slots remain reachable. Containers that redo their widget setup after spawn (Chester-style forms) aren't supported.

**State.** The component `upgradeablecontainer` (server only) holds the upgrades as a list of steps, oldest first: `"ring"`, `"col"` or `"row"` for chests, `"page"` for backpacks. It saves them with the resolved base geometry as `{ steps = { ... }, base = { ... } }` and applies them on load before the container loads its items. The saved `base` is a record for now: on load the steps are applied to the container's current layout (saves from 0.1.x, which hold only `steps`, too), and steps past the slot ceiling are dropped from the end.

- `GetSteps()` returns a copy of the list.
- `SetSteps(steps)` sets the list and resizes the container, with no cost and no refund. Call it while the container is closed. Items whose slot no longer exists move to a free slot or drop.

A container that burns or comes apart loses its steps right after its refund drops, so a burnt chest has none.

**Events.** Each is pushed on the container and then on `TheWorld`, server side. `data.inst` is the container and `data.steps` the list after the change.

| Event | When | Extra data |
|---|---|---|
| `upgradeablecontainer_upgraded` | a container grew | `step`: the step added |
| `upgradeablecontainer_downgraded` | a player's hammer took off a step | `step`: the step removed; `refund`: `{ [prefab] = count }` dropped |
| `upgradeablecontainer_refunded` | the staff, a monster, an explosion, fire, or a hammer with the undo option off took all upgrades off | `way`: `"staff"`, `"hammer"` or `"fire"`; `lost`: the steps before; `refund`: `{ [prefab] = count }` dropped |

When a hammer or an explosion removes the container, the refund comes after the removal, so only `TheWorld` listeners get `upgradeablecontainer_refunded`; listen there for refunds. When the container survives (a Krampus Sack, a chest collapsed into a pile), it still has its old slot count during the event and shrinks right after.

**Other changes.** `containers.MAXITEMSLOTS` is raised to at least 110 (a Tin Fishin' Bin at 11 by 10). Each prefab and size gets its own widget params table, shared by instances of that size; shared `containers.params` tables are not changed. Register a rule before prefab registration so the hook can be installed.

## Development

| To | Run |
|---|---|
| Test the rules | `lua5.1 tests/run.lua` |
| Test in game, server side | start a local dedicated server with the mod, then in its console: `dofile("<mod root>/tests/ingame.lua")`, then `c_reset()`, then `rawset(_G, "UCTEST_PHASE", 2) dofile("<mod root>/tests/ingame.lua")` |
| Check the client by hand | [CHECKLIST.md](CHECKLIST.md) |
| Build an upload | `tools/pack.sh`, upload `build/upgradeable-containers/` with `modicon.png` as the preview image, then `tools/pack.sh --record test` (or `live`) |
| Check uploads against Steam | `tools/status.sh` |
| Rebuild the mod icon | `tools/icon.py "<DST install>/data"` (needs Pillow and ImageMagick) |

## License

GPL-3.0. See [LICENSE](LICENSE).
