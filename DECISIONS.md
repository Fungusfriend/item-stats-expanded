# Decisions

Why Item Stats Expanded is the way it is: the reason, what was rejected, and who decided. What the mod does is in the
README. Decisions that apply to every Fungusfriend mod (licensing, layout, testing) are in
[pz-tools `DECISIONS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/DECISIONS.md). The original spec is in
[docs/SPEC.md](docs/SPEC.md).

One entry per decision. Add new entries at the end. When a decision changes, add a new entry and mark the old one
superseded rather than editing it. "By" is "Fungusfriend" for Fungusfriend's own instructions, and "Claude, accepted
by Fungusfriend" when Claude Code proposed it and Fungusfriend agreed.

A superseded entry gets a strikethrough on its heading and, as its first line, a **Status:** line saying when and by
what it was superseded, with a link. Don't otherwise change the heading: GitHub builds the anchor from the heading
text, so an emoji or added word would break links to the entry.

```markdown
### ~~Old decision~~

- **Status:** ❌ Superseded 2026-12-19 by [New decision](#new-decision).
- **Date:** ...
```

---

### Earned and believable information

- **Date:** 2026-12-19
- **Decision:** A stat shows only when the character has the skill level or knowledge (trait, recipe, readable
  label) for it, and its precision grows with skill. Obscure stats need more skill, and some never reach an exact
  value. The mod never hides what vanilla shows.
- **Reason:** Rewards skill growth and adheres to realistic knowledge gain.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### First pass: framework, melee, firearms, and food

- **Date:** 2026-12-19
- **Decision:** The first version has the framework (precision tiers, bars, keys, options) and three categories:
  melee weapons, firearms, and food. Agriculture, electronics, butchering, fishing, first aid, trapping,
  blacksmithing, and misc stats come later.
- **Reason:** Eases testing and repo setup. Development of the mod will show through commit history.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Numbers on vanilla's bars by porting vanilla's layout

- **Date:** 2026-12-19
- **Decision:** Write numbers beside the bars vanilla tooltips draw. Lua can't read the rows the game builds (the
  reflection helpers only work in debug mode), so the mod ports the row composition of `InventoryItem.DoTooltip`,
  `HandWeapon.DoTooltip`, and `Food.DoTooltip` to find each bar.
- **Reason:** Best middle ground. Duplicating vanilla bars would result in a poor player experience. Porting large
  amounts of vanilla code would reduce mod compatibility.
- **Rejected:** Duplicating vanilla's bars. Porting large amounts of vanilla code and replacing tooltips.
- **By:** Fungusfriend

### Poison: natural and added, added at high skill

- **Date:** 2026-12-19
- **Decision:** Cooking reveals natural poison (default level 5) and, at a higher level (default 9), poison another
  player added. Wild berries and mushrooms use Foraging (default 5). All three are sandbox options. The tooltip says
  "not poisonous" only when the character could spot both kinds.
- **Reason:** Rewards high cooking skill. Skilled and experienced chefs could reasonably detect poison through
  inspection or knowledge of ingredients.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Sandbox options per category

- **Date:** 2026-12-19
- **Decision:** Each category has an on/off option and a skill-level offset, plus one offset for all categories.
  Per-stat skill levels stay in code.
- **Reason:** The mod should be configurable, but not so granular that it's a pain to configure.
- **Rejected:** A sandbox option for every skill threshold (potentially hundreds of sandbox options).
- **By:** Fungusfriend

### Tooltip: run the previous render with a bigger box

- **Date:** 2026-12-20
- **Decision:** While the mod has rows to add, it still calls the previous `ISToolTipInv:render`, with `setWidth` and
  `setHeight` shadowed on the tooltip panel for that call so the box is drawn bigger, and draws its rows when the call
  returns. `mod.info` also lists tooltip mods in `loadModBefore=`, starting with `\ItemPersonalization`.
- **Reason:** Drawing the tooltip with a port of vanilla's `render` skipped other mods' wrappers loaded earlier, such as
  Item Personalization's. `loadModBefore=` adds the order to the Mods screen for mods known to change tooltips, though
  the game doesn't enforce it.
- **Rejected:** Drawing the mod's rows in a separate box joined below the tooltip, which collides with Item
  Personalization's box.
- **By:** Claude, accepted by Fungusfriend

### Every stat can reach an exact value

- **Date:** 2026-12-20
- **Decision:** Every stat reaches an exact value at some level. Melee crit multiplier and knockback, and firearm crit
  chance and knockback, become exact at level 10.
- **Reason:** No stat is known yet that should never be exact.
- **Rejected:** Capping crit multiplier, crit chance, and knockback below exact.
- **By:** Fungusfriend

### Mod options: visible help text for Distance units, and one reset button

- **Date:** 2026-12-22
- **Decision:** The help for Distance units is always-visible text below it (`addDescription`) instead of a tooltip. Key
  binds and tick boxes keep their tooltips. One "Reset to defaults" button sets all of the mod's options back to their
  defaults on the page; the player still has to apply.
- **Reason:** The game never shows a combo box's tooltip (a vanilla bug, read in the code of build 27379912), so players
  couldn't see the help. It does show the others.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Key binds are named with translated text

- **Date:** 2026-12-22
- **Decision:** The two key binds are registered with `getText(...)` of their name, not the translation key like the
  other options.
- **Reason:** With a translation key as the name, the key can't be changed: pressing one is a Lua error, and Clear does
  nothing (a vanilla bug, `MainOptions.keyPressHandler` in build 27379912, reproduced offline with the game's own Lua).
  The game loads translations before it runs mod Lua, the page leaves translated text as it is, and `ModOptions.ini`
  stores the option's id, not its name, so saved keys carry over. The cost is one "Missing translation" line per key in
  the console of a debug session.
- **Rejected:** Changing the buttons' internal name after the page is built, which needs a hook into the options screen.
- **By:** Claude, accepted by Fungusfriend
