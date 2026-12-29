# In-game checklist (client)

`tests/ingame.lua` covers the server side. These need a game client connected to a server running the mod (a dedicated server, so the client isn't also the host). Spawn with `c_spawn` and `c_give`.

## Chests

- [ ] Chest at 5x5, 7x7 and 9x9: every slot is on screen at 1080p and at the smallest window size you play; the panel doesn't cover the inventory bar; the background frame wraps the slots.
- [ ] Tin Fishin' Bin at its largest (11 by 10) fits the screen.
- [ ] Put an item in a slot of an upgraded chest, close, reopen: it's in the same slot. Take it out, put it back by dragging.
- [ ] Two players open the same upgraded chest: both see the same grid. The upgrade happens only after the second one closes.
- [ ] Walk away from an upgraded chest (out of sight), come back, open it: right size.
- [ ] Ice Box: you can place gears, blue gems and cut stone into it.
- [ ] Empty chest: border slots show faded boards (Ice Box: gears, blue gem, cut stone; Scaled Chest: a scale in the center). Items put on them cover the picture; at 9x9 no picture shows. Salt Box: no counter at 3x3; at 5x5 each salt slot says "x2"; with one salt in, "1/2" in red, readable next to the item's own number; with two, nothing.
- [ ] Grow each chest, about 1.4 s each: the Chest is hammered on, shakes harder, then its lid pops and drops; the Scaled Chest breathes in, yawns, and shuts with dust and golden sparkles; the Ice Box springs open, knocks twice and slams with snow; the Salt Box pops its lid in a spray of salt; the Tin Fishin' Bin is hauled wider and a fish splashes. Each in front of the chest, never disappearing, then it sits closed; opening it halfway through works and leaves it at its normal size. No sound is too loud, too quiet or tiresome the fifth time. A close that upgrades nothing shows nothing. Same with a skinned chest.
- [ ] Hammer an upgraded chest, shorter: the Chest's lid hops and drops a splinter, the Scaled Chest sags and sheds scales, the Ice Box breaks off ice, the Salt Box lumps of salt, the Tin Fishin' Bin draws in and bubbles, each with its own sound.
- [ ] Chest with a ring, Elastispacer on it: nothing is used, your character says a line about the chest being grown already. Plain chest with the Elastispacer: no faded materials, and boards in the border don't grow it.

## Backpacks

- [ ] Backpack with 3 pages: "1/3" and an up arrow above the panel, a down arrow below it, none covering the frame or the slots. Up is the previous page, down the next; the up arrow is faded on page 1, the down one on the last page.
- [ ] Items on page 2 stay there after switching away and back, after unequipping and re-equipping, and after leaving and rejoining.
- [ ] Picking up an item with page 1 full puts it on page 2.
- [ ] Integrated backpack option on (Options > Integrated Backpack): the bar shows one page with arrows next to it; switching pages updates the bar; picking up items while on page 2 shows them where they land.
- [ ] With a controller, inventory open, backpack with 3 pages: right from the last backpack slot shows page 2 with the cursor on its first slot; left from there goes back to page 1, cursor on the last slot; right on page 3's last slot and left on page 1's first slot move the cursor as in vanilla.
- [ ] Mouse wheel over the page number or an arrow, in the panel and in the integrated bar: down is the next page, up the previous, and the camera doesn't zoom. Away from it, the wheel zooms as usual.
- [ ] Ride a beefalo with a 9-page Backpack (slot limit at Max): its steps are visibly slower, in time with their sound. Repeat with lag compensation (movement prediction) on and off. With 12 pages the character can't climb on and says why; put on in the saddle, the pack brings them down.
- [ ] Controller, inventory open: L1 and R1 turn pages from any slot, the cursor keeps its place, and their icons replace the arrows. With the inventory closed they rotate the camera and the arrows are back. In a control scheme whose modifier is L1 or R1 (Options > Controls), the arrows stay and holding it never turns a page.
- [ ] Rejoin while wearing an upgraded backpack: every page shows its items.
- [ ] Crafting uses materials from a page that isn't on view.
- [ ] Insulated Pack with 2 pages: page 1 slots are blue, page 2 slots are not; in the integrated bar too.
- [ ] Backpack with pages: empty slots on every page show faded rope; at the cap they don't. Rope on page 1 only: unequipping adds no page.
- [ ] Integrated backpack: "< 1/3 >" sits beside the row, readable, no taller than a slot, without covering the equip slots or the bar's arrow. Left is the previous page, right the next. The arrows are the carved wooden ones of the crafting menu and turn gold under the mouse.
- [ ] Take off each backpack as it gains a page: just after it lands, the Backpack pulls in grass and is knotted and pulled tight, the Piggyback swells (oink) and flops into mud, the Insulated Pack shivers and vents cold air, the Chef Pouch puffs turmeric and paprika, the Krampus Sack slurps in rope and rattles its chains, each with its own sound. None looks like danger or like the fall. By swapping it for armor too. Hammered on the ground, in the same order: slumps and sheds straw, peels off hide (grunt), clunks and sheds fur, drops dried pepper, coughs up rope. Picked up mid-swell, the Piggyback is its normal size when dropped again. Nothing when no page is gained.
- [ ] Put on a 6-page Backpack as Wilson, Wolfgang and Wes: each says their own line in a speech bubble (Wes mimes).
- [ ] As Wilson, take the 6-page Backpack off and put it back on right away: no second line. Wait 30 seconds and put it on again: he speaks.
- [ ] Wortox in a Backpack with 2 extra pages: a right-click hop on a far spot makes him walk closer than without the pack before hopping; the map hop shows more souls for the same spot. With 4 extra pages: no hop on right-click or map, and he says why when he puts it on.

## Refunds

- [ ] Two blows with a hammer: the chest shrinks by a ring and materials drop. With a hammer in hand, right click on a dropped backpack with pages takes one off; left click still picks it up.
- [ ] Deconstruction Staff on an upgraded chest, on a Krampus Sack with pages (sack stays, one page), and on a Krampus Sack with one page (staff can't target it).
- [ ] Set fire to an upgraded chest: materials drop as it burns; with "Smoldering refund" above 0%, some smolder.

## Other mods

- [ ] With the Scaled Chest buff on: 5x5 grows to 7x7, then 9x9; the frame wraps the slots; a third ring is refused without consuming materials.
- [ ] Chef Pouch accepts nitre; closing it adds a page; the pager is visible; controller navigation turns pages.
- [ ] Piggyback page weight still applies when another mod recalculates its own walkspeed multiplier as items move in and out.
- [ ] Toggle the Scaled Chest buff while upgraded chests are saved: items remain in valid slots.
- [ ] Connect a client with a container registered by a test mod and confirm it builds the same slot layout.

## Strings

- [ ] Mods screen: the icon shows a chest in the center of the wooden 3x3 frame, surrounded by eight boards, with no dark or white fringe around the frame.
- [ ] With the game in Brazilian Portuguese: options and arrow hovers in Portuguese.
- [ ] With the game in Spanish, Russian, Simplified and Traditional Chinese: arrow hovers and speech bubbles in that language, text fits the bubble, no missing glyphs.
