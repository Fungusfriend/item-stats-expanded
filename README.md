# Item Stats Expanded

> [!CAUTION]
> Work in progress: this mod has not been tested in game yet. Expect bugs.

Project Zomboid (Build 42) mod. Item tooltips show stats the game keeps hidden, so you can tell apart items that look
alike. What you see depends on what your character knows: skills, traits, and recipes unlock each stat, and higher
skill makes it more precise.

The original spec, with notes on what changed since, is in [docs/SPEC.md](docs/SPEC.md).

## Principles

- **Earned information.** Each stat needs a skill level (or a trait, recipe, or readable label). A weapon's stats use
  its weapon skill and the crafting skills of the recipes that make it, whichever is highest: a wooden bat uses Long
  Blunt and Carving, a stone mace Short or Long Blunt and Masonry. The mod never hides what vanilla already shows.
- **Believable information.** Precision grows with skill, in four steps:
  1. **Bar**: a colored bar, filled by where the value sits between the lowest and highest values of all items of
     that kind (modded items included).
  2. **Coarse**: the bar plus a range, such as "10 to 15".
  3. **Fine**: a narrower range.
  4. **Exact**: the number.

  Obscure stats need more skill.
- **Sandbox-aware.** Values that depend on sandbox settings use them: food freshness follows the food rot speed.
- **Skill bonuses in green.** Where your skills change a stat (damage, attack speed, crit chance, accuracy, condition
  loss), the value with your bonuses follows the base value in green, in parentheses.

## What it shows

### Melee weapons

Skill category, attachment slot, damage (min–max), minimum reach (where an attack turns into a shove) and maximum
reach, swing animation, attack speed, stamina use, crit chance, crit multiplier, knockback, max condition, chance to
lose condition per hit, and the same two for the weapon head, if it has one.

### Firearms (Aiming)

Damage (min–max), minimum range, maximum range (where crit chance falls to 0%), accuracy, crit chance, noise radius,
and knockback. The Marksman trait counts toward crit chance.

### Food (Cooking)

- Days an item lasts until stale and until rotten, scaled by the sandbox food rot speed (`FoodRotSpeed`). At high
  Cooking, the days remaining for an item.
- Calories, carbs, protein, and fat as a guess that narrows as Cooking rises. Exact when vanilla would show them:
  the Nutritionist trait, or a packaged item whose label you can read.
- Whether it's poisonous. Natural poison from Cooking 5, wild berries and mushrooms from Foraging 5 (as in vanilla),
  and poison another player added from Cooking 9 (all sandbox options). It says "not poisonous" only when you could
  spot both kinds; otherwise "no natural poison". Vanilla's own poison warnings (Herbalist, poison you added yourself,
  high Cooking for some items) keep working.

### Numbers beside vanilla's bars

Vanilla tooltips draw bars without numbers (condition, sharpness, damage, range, blood, thirst, stress, and more).
The mod writes the number next to each bar, at the precision your skills allow.

Lua can't read the rows the game draws, so the mod rebuilds vanilla's row list to find where each bar is
([`VanillaLayout_TIS.lua`](Contents/mods/ItemStatsExpanded/42/media/lua/client/ItemStatsExpanded/VanillaLayout_TIS.lua)).
It writes numbers only when its predicted tooltip height matches the height the game drew. If the game, or another
mod, changes the rows, the numbers stop instead of landing on the wrong bar.

## Keys and mod options (Options → Mods, per player)

- **Show item stats (hold)**: Left Shift. The extra stats show only while it's held.
- **Show stats without skill bonuses (hold)**: Left Alt. Shows the stats without the green bonus values. You don't
  need to hold Shift as well.
- **Distance units**: Feet (default) or Meters. One floor tile counts as 1 meter. The help is a line of text below it,
  because the game never shows a combo box's tooltip.
- **Always show melee weapon stats / firearm stats / food stats / numbers beside the game's own bars**: off by
  default. When on, that kind shows without holding a key.
- **Reset to defaults**: a button that sets all of the options above back to their defaults on the page. Press Apply to
  save them.

## Sandbox options (page "Item Stats Expanded")

| Option | Default | Effect |
|---|---|---|
| Melee weapon stats / Firearm stats / Food stats / Numbers beside the game's own bars | On | Turns each kind on or off for everyone. |
| Melee / Firearms / Food: skill levels needed offset (+/-) | 0 | Added to every level that kind's stats need (−10 to 10). |
| All stats: skill levels needed offset (+/-) | 0 | Added on top of each kind's offset. |
| Cooking level to tell poisonous food | 5 | 11 turns it off. |
| Cooking level to spot added poison | 9 | 11 turns it off. |
| Foraging level to tell poisonous wild plants | 5 | 11 turns it off. |

Per-stat levels are in each `Stats_*.lua` file's `STATS` table.

## Load order with other tooltip mods

The game loads mods in the order of the mod list (`Mods=` on a server), and that order decides which tooltip mod
draws inside which. The `loadModBefore=` line in `mod.info` is only a hint: the Mods screen's Auto-sort button uses
it, but a server's `Mods=` must be put in order by hand.

Recommended order:

1. **Mods that take over the whole tooltip for weapons or food**, such as Show Weapon Stats Plus
   (`showweaponstatsplus4213`, `showweaponstatsplus`), and possibly Show Weapon Stats (`showweaponstats`). Put
   them **before** Item Stats Expanded. After it, they draw those tooltips without calling Item Stats Expanded, so
   its rows don't show on those items. Not tested in game yet: if such a mod also sizes the box differently from
   vanilla, Item Stats Expanded's rows don't show in either order.
2. **Item Stats Expanded.**
3. **Mods that add a box or rows around the tooltip**, such as Item Personalization (`ItemPersonalization`). Put them
   **after** Item Stats Expanded, so they draw around its rows. Before it, they still work.

Order doesn't matter for:

- mods that add rows inside the game's own tooltip, such as Starlit Library, TooltipLib's providers, and Nutrition
  Makes Sense;
- mods that hook the tooltip once the game has started, such as TooltipLib, Tempo, and Armor Makes Sense;
- mods that change only tooltips Item Stats Expanded doesn't touch: clothing, books, journals, and VHS tapes.

Not known yet: Better Item Info (`EURY_ITEMINFO`) and [B42] More Item Information (`MoreItemInformation`). Both add
food and weapon rows, and how they hook the tooltip isn't public.

For example, with Show Weapon Stats Plus and Item Personalization:

```ini
Mods=showweaponstatsplus4213;ItemStatsExpanded;ItemPersonalization
```

## How it works

- `ISToolTipInv:render` is wrapped. With nothing to add (no key held, nothing your character knows, an item the mod
  doesn't cover), it calls the previous `render` unchanged. Otherwise, it still calls the previous `render`, with
  `setWidth` and `setHeight` shadowed on the tooltip panel for that call, so vanilla sizes and draws a box with room
  for the extra rows. The shadows also move the box back onto the screen if the extra room pushed it off. The mod
  draws its rows when the call returns. Other mods that wrap `render` run either way, in any load order, and see the
  bigger box.
- `mod.info` has `loadModBefore=\ItemPersonalization`. The game doesn't enforce it: only the Mods screen's load order
  panel uses it, to mark the order and for its Auto-sort button (build 27379912). Loading Item Stats Expanded first
  lets a later tooltip mod wrap it as a whole.
- Formulas (damage, attack speed, crit, hit chance, range, condition loss, food rot speed) are ported from the game's
  Java in `Formulas_TIS.lua`. They leave out what a tooltip can't know: the target, the distance, moodles, injuries,
  and random rolls. Attack speed uses the roll's average.
- A weapon's crafting skills come from the game's craft recipes (required skills and XP awards of every recipe that
  outputs it), so modded weapons get them too.
- Bar ranges come from instancing every script item once, the first time a tooltip needs them.

Java names were checked against build 27379912.

## Known limitations

- A tooltip mod that replaces `ISToolTipInv:render` without calling the previous one, or sizes the box some other way
  than `setWidth` and `setHeight`, gets no extra rows from this mod.
- Moving the box back onto the screen happens after vanilla's own placement, so near a screen edge the box can end up
  where vanilla wouldn't have put it.
- No numbers beside vanilla's bars for fluid containers, items with a durability component, fertilized eggs, recorded
  media, or while the debug Tooltip Info option is on: vanilla's layout for those isn't ported.
- Attack speed ignores moodles, injuries, and the random roll.
- Freshness assumes room temperature; a fridge or freezer slows it.
- Spec categories not covered yet: agriculture, electronics, butchering, fishing, first aid, trapping, blacksmithing,
  fuel, liquids, and backpack speed.

## Layout

Steam Workshop layout: `Contents/mods/ItemStatsExpanded/{common,42}`. To install by hand, copy
`Contents/mods/ItemStatsExpanded` into `%UserProfile%\Zomboid\mods\`.

## Versions

The Workshop item changes only when a version is released. Each release is tagged `vX.Y.Z` and listed under
[Releases](https://github.com/Fungusfriend/item-stats-expanded/releases), with its notes in
[CHANGELOG.md](CHANGELOG.md). `main` can have changes that aren't released yet.

## Testing

See [TESTING.md](TESTING.md) for the in-game cases and results. Offline tests: `.\tests\run-tests.ps1` (needs LuaJIT):
the formulas, precision, and formatting, food and poison rules, weapon rows, the vanilla layout port and bar geometry,
the tooltip helpers, the mod options page, the translations, and `modversion=`. The test that changes the keys on the
game's own options page also needs the game's install folder, found through
[pz-tools](https://github.com/Fungusfriend/pz-tools) next to this repo or passed with `-GameDir`, and is skipped
without it.

## Contributing

Bug reports, fixes, and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/.github/blob/main/CONTRIBUTING.md).

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/ItemStatsExpanded/LICENSE`.

### Exception: code ported from the game

`Formulas_TIS.lua` and `VanillaLayout_TIS.lua` port code from Project Zomboid (Java combat, item, and tooltip code),
which belongs to The Indie Stone. Those files are not licensed under the GPL; their headers say what each ports.

Additional permission under GNU GPL version 3 section 7: If you modify this mod, or any covered work, by combining it
with `Formulas_TIS.lua` or `VanillaLayout_TIS.lua` (or a modified version of them), containing parts covered by the terms of Project Zomboid's licence, the licensors of this mod grant you additional
permission to convey the resulting work.
