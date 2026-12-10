# In-game checklist (client)

`tests/ingame.lua` covers the server side. These need a game client connected to a server running the mod (a dedicated server, so the client isn't also the host). Spawn with `c_spawn` and `c_give`.

## Chests

- [ ] Chest at 5x5, 7x7 and 9x9: every slot is on screen at 1080p and at the smallest window size you play; the panel doesn't cover the inventory bar; the background frame wraps the slots.
- [ ] Tin Fishbin at its largest (11 by 10) fits the screen.
- [ ] Put an item in a slot of an upgraded chest, close, reopen: it's in the same slot. Take it out, put it back by dragging.
- [ ] Two players open the same upgraded chest: both see the same grid. The upgrade happens only after the second one closes.
- [ ] Walk away from an upgraded chest (out of sight), come back, open it: right size.
- [ ] Ice Box: you can place gears, blue gems and cut stone into it.
- [ ] Vanilla chest upgrade kit (infinite stacks) on an upgraded chest: still opens at the right size with the upgraded background.

## Backpacks

- [ ] Backpack with 3 pages: arrows and "1/3" above the panel. Arrows switch pages; the left arrow is greyed out on page 1, the right one on the last page.
- [ ] Items on page 2 stay there after switching away and back, after unequipping and re-equipping, and after leaving and rejoining.
- [ ] Picking up an item with page 1 full puts it on page 2.
- [ ] Integrated backpack option on (Options > Integrated Backpack): the bar shows one page with arrows next to it; switching pages updates the bar; picking up items while on page 2 shows them where they land.
- [ ] With a controller, inventory open, backpack with 3 pages: right from the last backpack slot shows page 2 with the cursor on its first slot; left from there goes back to page 1, cursor on the last slot; right on page 3's last slot and left on page 1's first slot move the cursor as in vanilla.
- [ ] Rejoin while wearing an upgraded backpack: every page shows its items.
- [ ] Crafting uses materials from a page that isn't on view.

## Refunds

- [ ] Hammer inside: chest shrinks by a ring, materials appear inside.
- [ ] Deconstruction Staff on an upgraded chest, on a Krampus Sack with pages (sack stays, one page), and on a Krampus Sack with one page (staff can't target it).
- [ ] Set fire to an upgraded chest: materials drop as it burns, some smoldering.

## Strings

- [ ] With the game in Brazilian Portuguese: options and arrow hovers in Portuguese.
