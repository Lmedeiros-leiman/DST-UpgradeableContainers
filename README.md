# Upgradeable Containers

A Don't Starve Together mod that grows chests and backpacks when you fill them with materials. Taking an upgraded container apart gives back part of what the upgrades cost: more with the Deconstruction Staff, less with a hammer, little from fire.

The rules follow how the Workshop mod "Upgradeable Chest" plays. This mod doesn't share its code: it was written from scratch, from that mod's Workshop page and the DST game scripts. Every number and rule is in [SPEC.md](SPEC.md).

## How to play

**Chests.** Put one material in every border slot and close the lid. The grid grows by a ring: 3x3, 5x5, 7x7, 9x9.

| Container | Material |
|---|---|
| Chest, Scaled Chest | boards |
| Ice Box | gears along the top row, a blue gem in the center slot, cut stone in the other border slots |
| Salt Box | salt crystals, a blue gem in the center slot |
| Tin Fishbin | rope |

**Backpacks.** Fill page 1 with the material (one in each slot) and unequip the backpack: it gains a page, up to 10. Arrows above the backpack switch pages. With a controller, open the inventory and push the cursor past the last backpack slot (or before the first) to turn the page.

| Backpack | Material |
|---|---|
| Backpack, Krampus Sack | rope |
| Insulated Pack | electrical doodads |
| Spicepack | nitre |
| Piggyback | pig skin |

**Weight.** Every extra page slows you down: 10% for the first, 4% for each later one, so a 10-page backpack walks at 0.58 (never slower than carrying a statue). The Piggyback starts at its usual 0.90 and loses 2% per page. Put on a heavy one and your character will let you know. Wortox can wear any backpack, but an upgraded one other than the Krampus Sack keeps him from soul hopping.

**Undo.** Leave only a hammer inside and close the container (backpacks: unequip it). The last upgrade comes off, 5 hammer uses are spent, and part of its materials goes back into the container.

**Taking it apart.** With default options, the first upgrade returns 80% of its materials with the Deconstruction Staff, 50% with a hammer or an explosion, and 20% when the container burns. Each later upgrade returns a bit less, down to half of that. Part of what's lost comes back as raw ingredients (logs for boards, cut grass for rope). Stacks dropped by fire may already be smoldering.

The staff can also take the extra pages off a Krampus Sack lying on the ground. The sack stays, back at one page.

## Options

All server options; see `modinfo.lua`. Each container type can be turned off, along with each refund, the max size, the upgrade mode (ring, row/column, both), max backpack pages, the hammer undo and the Krampus Sack staff.

## For other mods

Nothing here depends on another mod. Any mod can read the state and listen to the events; this one doesn't know who does.

**State.** The component `upgradeablecontainer` (server only) holds the upgrades as a list of steps, oldest first: `"ring"`, `"col"` or `"row"` for chests, `"page"` for backpacks. It saves them as `{ steps = { ... } }` and applies them on load before the container loads its items.

- `GetSteps()` returns a copy of the list.
- `SetSteps(steps)` sets the list and resizes the container, with no cost and no refund. Call it while the container is closed. Items whose slot no longer exists move to a free slot or drop.

A container that burns or comes apart loses its steps right after its refund drops, so a burnt chest has none.

**Events.** Each is pushed on the container and then on `TheWorld`, server side. `data.inst` is the container and `data.steps` the list after the change.

| Event | When | Extra data |
|---|---|---|
| `upgradeablecontainer_upgraded` | a container grew | `step`: the step added |
| `upgradeablecontainer_downgraded` | the hammer inside undid a step | `step`: the step removed; `refund`: `{ [prefab] = count }` put into the container |
| `upgradeablecontainer_refunded` | the staff, a hammer, an explosion or fire took all upgrades off | `way`: `"staff"`, `"hammer"` or `"fire"`; `lost`: the steps before; `refund`: `{ [prefab] = count }` dropped |

When a hammer or an explosion removes the container, the refund comes after the removal, so only `TheWorld` listeners get `upgradeablecontainer_refunded`; listen there for refunds. When the container survives (a Krampus Sack, a chest collapsed into a pile), it still has its old slot count during the event and shrinks right after.

**Other changes.** `containers.MAXITEMSLOTS` is raised to 140 (a Krampus Sack with 10 pages). Upgraded containers get their own copy of `containers.params[prefab]`, so mods that change those params should do it at load.

## Development

| To | Run |
|---|---|
| Test the rules | `lua5.1 tests/run.lua` |
| Test in game, server side | start a local dedicated server with the mod, then in its console: `dofile("<mod root>/tests/ingame.lua")`, then `c_reset()`, then `rawset(_G, "UCTEST_PHASE", 2) dofile("<mod root>/tests/ingame.lua")` |
| Check the client by hand | [CHECKLIST.md](CHECKLIST.md) |
| Build an upload | `tools/pack.sh`, upload `build/upgradeable-containers/`, then `tools/pack.sh --record test` (or `live`) |
| Check uploads against Steam | `tools/status.sh` |

## License

GPL-3.0. See [LICENSE](LICENSE).
