# Testing Item Stats Expanded

Not tested in game yet. Offline tests (`.\tests\run-tests.ps1`) cover the formulas, precision tiers, food and poison
rules, the vanilla layout port, bar geometry, and the mod options page with the game stubbed. Changing the two keys
runs on the game's own options page code, read from the install. They can't show that the game returns what the stubs
return, or that the overlay lines up on screen. The cases below do.

## Setup

- Single player first, in a debug session (`-debug`) so skills, traits, and items can be set from the debug menu.
- Deploy: `..\pz-tools\scripts\Deploy-PzMods.ps1 ItemStatsExpanded`.
- Multiplayer (cases 16 and 20 to 22): follow `pz-tools\docs\MP-TEST-SETUP.md`, with `Mods=ItemStatsExpanded` and, in
  `servertest_SandboxVars.lua`, values that differ from the defaults:
  ```lua
  ItemStatsExpanded = {
      MeleeOffset = 2,
      PoisonNaturalCooking = 3,
  },
  ```
- Test items: Baseball Bat, Stone Mace (crafted or spawned), Kitchen Knife, Pistol (M9), Shotgun, a fresh apple,
  canned beans (sealed), wild berries (spawn a poisonous and a safe kind), and bleach.
- Turn god mode off for food cases: it resets hunger and stats.

## Cases

| # | Case | Last run |
|---|---|---|
| 1 | **No errors.** Load a save, hover items with and without Shift. No Lua errors in `console.txt`; search for `ItemStatsExpanded`, `ERROR`, and `tried to call nil`. In a debug session, `Missing translation "Show item stats (hold)"` and `Missing translation "Show stats without skill bonuses (hold)"` are expected, once each: the options page translates the two keys' names a second time. | |
| 2 | **Nothing without the key.** Without Shift, every tooltip looks exactly as without the mod. | |
| 3 | **Show key.** Holding Left Shift over a Baseball Bat adds the mod's rows below vanilla's, under a separator line. Releasing hides them. | |
| 4 | **Skill gating.** With Long Blunt 0 and Carving 0, the bat shows only the always-known rows (category, slot). At Long Blunt 3, damage shows as a range; at 8, exact. Carving 8 with Long Blunt 0 shows the same as Long Blunt 8. | |
| 5 | **Crafting skills.** The stone mace comes in a short and a long version, depending on the handle. The short one's damage precision follows the best of Short Blunt and Masonry; the long one's, the best of Long Blunt and Masonry. Knapping doesn't change either. | |
| 6 | **Bonus values.** With Strength 10 and Long Blunt 8, the bat's damage shows the base range and, after it, a green value in parentheses. Holding Left Alt instead of Shift hides the green values and still shows the rows. | |
| 7 | **Reach units.** Reach reads in ft. Set Options → Mods → Item Stats Expanded → Distance units to Meters: it reads in m, without a restart. | |
| 8 | **Condition loss and Maintenance.** At Maintenance 2 and then 9 (Carving 0), the bat's condition loss chance shows and its green value drops; the base value stays. | |
| 9 | **Firearm.** A Pistol at Aiming 0 gets no rows; at Aiming 1, bars only; at Aiming 7, damage and maximum range as exact numbers and accuracy as a range, with green bonus values. With Marksman the crit chance bonus goes up. | |
| 10 | **Vanilla bar numbers: weapon.** At Long Blunt 10 and Maintenance 10, the bat's Condition and Damage bars get numbers to their right, level with each bar. Check at the Small, Medium, and Large tooltip fonts (Options → Display). | |
| 11 | **Vanilla bar numbers: food.** On a food with thirst or stress changes (a soda, a cooked soup), at Cooking 6 the Thirst and Stress bars get signed numbers beside them. Same three font sizes. | |
| 12 | **Height check.** On a fluid container (a water bottle) no numbers are written beside its bars, and nothing is misplaced. | |
| 13 | **Food freshness.** A fresh apple at Cooking 0 gets no freshness rows; at Cooking 1, bars; at Cooking 6, days as numbers. Start a new game with the fastest food rot speed (`FoodRotSpeed`): the days drop. At Cooking 8 the days left show as a range, at 10 exact. | |
| 14 | **Nutrition guess.** Canned beans at Cooking 3 show calories as a wide range; at Cooking 6, narrower. With the Nutritionist trait, vanilla's exact values show and the mod doesn't add a guess. | |
| 15 | **Natural poison.** Poisonous berries at Foraging 0: no poison row. At Foraging 5: "Poisonous". Safe berries at Foraging 5: "No natural poison". With Herbalist: vanilla's warning, as without the mod. | |
| 16 | **Added poison (MP).** Player A adds bleach to a soup and gives it to player B. B at Cooking 5 sees "No natural poison"; at Cooking 9, "Poisonous". | |
| 17 | **Sandbox toggles.** Turn Food stats off (new game, or restart after the change): food tooltips get no rows from the mod while weapons still do. | |
| 18 | **Always options.** Turn on Always show melee weapon stats: the bat's rows show without Shift; food rows still need it. The setting survives a restart. | |
| 19 | **Modded weapon.** With a mod that adds a craftable weapon, its stats show and follow its recipe's skill. | |
| 20 | **MP: sandbox sync.** On the server with the test values above, a client with Long Blunt 3 sees the bat's damage only as a bar (offset +2). | |
| 21 | **MP: poison level.** A client at Cooking 3 sees "Poisonous" on a poisonous food that isn't a wild plant (PoisonNaturalCooking 3); at Cooking 2, no poison row. | |
| 22 | **MP: no errors.** Both consoles clean after joining and hovering items. | |
| 23 | **Vanilla: Foraging 5 and poison.** Checks whether vanilla, without this mod's help, reveals poisonous wild plants at Foraging 5 (the README says it does). New character without the Herbalist trait. Before anything else, open the Literature window (Recipes): Herbalist must not be listed, and don't read the Herbalist magazine during the test. Set sandbox `PoisonHerbalForaging` to 11 so the mod reveals nothing. Set Foraging to 5 in the debug menu, then hover poisonous berries and a poisonous mushroom. Record whether vanilla's poison warning shows, and whether Herbalist is now listed in the Literature window. If no warning shows, drop "(as in vanilla)" from the README. | |
| 24 | **With Item Personalization, loaded after.** `Mods=ItemStatsExpanded;ItemPersonalization`. On an etched Baseball Bat, hold Shift: the stats section is inside the tooltip box, and the etching box joins below it with no gap or overlap. Without Shift, the etching box joins below vanilla's tooltip. | |
| 25 | **With Item Personalization, loaded before.** `Mods=ItemPersonalization;ItemStatsExpanded`. Same as case 24: both show, with Shift held and without. In the Mods screen's load order panel, Item Stats Expanded shows orange (`loadModBefore`), and Auto-sort puts it first. | |
| 26 | **Screen edges.** Hold Shift over the bat in an inventory slot near the bottom right of the screen: the enlarged tooltip stays fully on screen and doesn't cover the mouse pointer. Repeat with case 24's setup: the etching box flips above the tooltip when there's no room below. | |
| 27 | **Show Weapon Stats Plus, loaded before.** Subscribe to Show Weapon Stats Plus [42.20] (`showweaponstatsplus4213`). `Mods=showweaponstatsplus4213;ItemStatsExpanded`. Hold Shift over the bat: its stats and Item Stats Expanded's rows both show, in one box, with nothing overlapping. If Item Stats Expanded's rows are missing, it doesn't size the box like vanilla: note it, and the README's load order section needs changing. | |
| 28 | **Show Weapon Stats Plus, loaded after.** `Mods=ItemStatsExpanded;showweaponstatsplus4213`. Record what shows on the bat with Shift held. Expected: Item Stats Expanded's rows are missing, which is why the README puts it first. Food tooltips still get the rows. Repeat cases 27 and 28 with Show Weapon Stats (`showweaponstats`). | |
| 29 | **Better Item Info and More Item Information.** For each of `EURY_ITEMINFO` and `MoreItemInformation`, try it before and after Item Stats Expanded, on the bat and on canned beans with Shift held. Record which orders show both mods' rows without overlap, and update the README's load order section and the Workshop page. | |
| 30 | **Mod options page.** Options → Mods → Item Stats Expanded shows two key binds (Left Shift, Left Alt), Distance units (Feet) with its help text right below it, four Always show tick boxes (off), and Reset to defaults. The help text wraps and overlaps nothing. Hovering a key bind or a tick box shows its tooltip. | |
| 31 | **Reset to defaults.** Change both keys (case 32), set Meters, turn on all four Always show options, and apply. Press Reset to defaults: every control goes back to its default, including the key names on the buttons, and Apply turns on. Leave without applying (answer No), then open Options again: the changed values are still there, keys included. Change an option of another mod or of the game and apply: the changed keys still work. Press Reset to defaults again and apply: Left Shift and Left Alt work right away, and the defaults are kept after a game restart. | |
| 32 | **Changing the keys.** In Options → Mods → Item Stats Expanded, click the button of Show item stats, then press K: the button shows K, Apply turns on, and there's no Lua error. Do the same for Show stats without skill bonuses with Y. Apply. Over the bat, K shows the stats, Y shows them without the green values, and Left Shift and Left Alt no longer do anything. Both keys are kept after a game restart. Then click a key's button and press Clear in the dialog: the button shows no key. Click it again and press Default: it shows the default key again. If the game says a key is already assigned (Left Shift and Left Alt are, to its own actions), choose Keep Both. | |
