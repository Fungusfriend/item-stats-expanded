# Item Stats Expanded: original spec

This is the original spec for Item Stats Expanded, as written on December 19, 2026, when the repo was created.
Decisions made since are in [DECISIONS.md](../DECISIONS.md), and footnotes mark the points changed or added since.
What the mod does now is in the [README](../README.md).

## Goal and principles

The goal of this mod is to expand item tooltips to show variables that are useful to know but are normally invisible to the game's UI. These newly-shown item stats will assist in comparing two items that seem similar.

**Earned Information:** The mod should follow the game's philosophy on earned information, where a character needs to have achieved a certain level of skill or have gained the knowledge (e.g. by reading a magazine or watching a VHS) to reveal certain bits of info. For example, to identify poisonous mushrooms and berries, you need the Herbalist skill, the Wilderness Survival magazine, or to reach Foraging level 5[^1]. In cases where the game doesn't already use this philosophy, apply it (but never take away information vanilla already provides). For example, in the base game, nutrition information on food is only shown if you have the Nutritionist skill or Cooking level 10. The mod should reveal the values gradually (with increasing precision) as Cooking skill rises. For weapons, the relevant crafting level and weapon level should reveal information. For example, the visibility of stats for wooden bats should be influenced by the player's Carving level and Long Blunt level. For stone maces, it should be influenced by the player's Masonry, Knapping, and Short Blunt level[^2].

**Believable information:** Only reveal information that could reasonably be gleaned by examining the item or by having knowledge of similar items. High levels of precision require high levels of skill, and some levels of precision are unachievable to even the most highly skilled of characters[^3]. The more obscure, item-specific, or skill-dependent a factor is, the higher the skill requirement to reveal it.

## Stats by category

**Melee weapon stats:** Reveal each of these stats on melee weapons when the appropriate level of weapon skill, crafting skill, or Maintenance skill is reached:

- Which skill category the weapon belongs in
- Attachment slot (back, belt, etc.)
- Minimum to maximum damage (with and without skill and trait modifiers)
- Minimum reach (where an attack becomes a shove) in feet (or optionally meters, via mod option)
- Maximum reach (where an attack hits for maximum damage) in feet (or optionally meters, via mod option)
- Animation type (use a short descriptor for each animation, such as "knife stab", "spear stab", "fast swing", or "overhead slam")
- Attack speed (with and without weapon skill and fitness modifiers)
- Stamina usage (endurance per hit modifier)
- Critical hit chance
- Critical hit multiplier
- Knockback
- Maximum condition
- Condition loss chance (with and without Maintenance modifier)
- Maximum head condition
- Head condition loss chance (with and without Maintenance modifier)

**Firearm stats:** Reveal each of these stats on firearms when the appropriate level of Aiming skill is reached:

- Minimum to maximum damage
- Minimum range (where an attack becomes a shove) in feet (or optionally meters, via mod option)
- Maximum range (where critical chance goes down to 0%) in feet (or optionally meters, via mod option)
- Accuracy (chance to hit, with and without Aiming modifier)
- Critical hit chance (with and without Aiming modifier)
- Noise radius in feet (or optionally meters, via mod option)
- Knockback

**Food and drink stats:** Reveal these stats at an appropriate Cooking skill:

- Maximum decay time (aka freshness/staleness length), in days
  - At very high skill levels, the *remaining* decay time is shown
- Nutrition: Calories, carbohydrates, proteins, and fats
  - The Nutritionist trait already shows these. Cooking skill provides a guess, with higher levels granting a more precise guess.
- Whether a food is poisonous
- Alcohol content of a drink, at a high Cooking skill: weak/strong, or a percentage[^6]

**Agriculture stats:**[^4] Reveal these stats on seeds at an appropriate Agriculture skill or with the appropriate seed season knowledge:

- Harvestable growth time in days
- Seed-bearing growth time in days
- Crop growth season

**Electronics stats:** Reveal these stats on electrical items at an appropriate Electrical skill:

- Battery life as a numerical percentage (Electrical level 2)

**Butchering stats:** Reveal these stats on animal corpses at an appropriate Butchering skill:

- Maximum decay time (aka freshness/staleness length), in days (Butchering 2)

**Fishing stats:** Reveal these stats on fishing-related items at an appropriate Fishing skill or with the appropriate crafting knowledge:

- Rod effectiveness
- Hook catch rate modifier
- Line break chance
- Bait
  - Chance to be consumed
  - Lure modifier
  - Which types of fish it works best for

**First Aid stats:** Reveal these stats on first aid items at an appropriate First Aid skill:

- Pain applied when used on a wound
- Bandage effectiveness (with and without First Aid modifier):
  - Recovery time
  - Staunching time (how long until it becomes dirty)
- Disinfection power
- Poultice effects
- Forceps - speed modifier and pain reduction modifier
- Splint healing modifier
- Medicinal plant effects

**Trapping stats:** Reveal these stats on trapping-related items at an appropriate Trapping skill or with the appropriate crafting knowledge:

- Traps:
  - Trap strength (HP)
  - Which types of animals a trap can catch
  - Catch rate for each animal
  - Active hours for each animal
  - Best placement zones (forest, farm, town, trailer park, vegetation) for each animal
  - Bait loss chance per hour
- Bait:
  - "Best for" animals
  - Attractiveness for each animal

**Blacksmithing stats:** Reveal these stats on blacksmithing items at an appropriate Blacksmithing skill or with the appropriate crafting knowledge:

- What type of metal it is (copper, iron, steel, etc.)
- Whether the item can be smelted or scrapped
  - What size it counts as (small, medium, large, or the number of units in a crucible)

**Misc item stats:** Reveal these stats regardless of skill:

- Fuel burning time
- Hunger amount on liquids
- How much a backpack affects movement speed

## Display

**Comparable vs numerical stats:** Give players both a colored bar for comparing against other items and a numerical value for absolute effectiveness. The bar's fullness should be determined by where it sits between the highest and lowest values in the game. To the right of the bar, show the numerical value. For already existing bars, add a numerical value if there isn't one.

**Information precision** ranges from general descriptor (like "low", "medium", and "high") to definite ranges (like "500 to 1000 calories") to exact values (like "1.2 meters"). Colored bars are considered imprecise, so if a value already has a bar, don't also include a general descriptor.

**Setting-dependent values:** Information should be scaled to match the in-game settings. For example, if crop growth time is set to be half as long as vanilla, the crop growth time this mod shows should be half what it would be with default vanilla settings.

**Stat bonuses:** If an item's stats are affected by the player's skill (such as Maintenance changing the chance for condition loss or Fitness and the weapon skill changing the attack speed), show it in green. Skill modifiers can be hidden by holding a keybind.

## Keys and options

**Key bindings:** By default, the additional information is only shown while holding the Shift key. Skill modifiers are hidden when holding the Left Alt key, which also shows the additional information (like Shift does) so players don't have to hold both keys at a time.

**Options:** Features and thresholds are toggleable and adjustable via Sandbox options[^5]. Key bindings and whether each bit of information is shown by default can be toggled in each client's Mod Options.

[^1]: Unconfirmed. In build 27379912, vanilla reveals poisonous berries and mushrooms only with the Herbalist recipe, from the Herbalist trait or the Herbalist magazine; Foraging 5 grants only poultice recipes. [TESTING.md](../TESTING.md) case 23 checks it in game. The mod itself reveals them from Foraging 5 (sandbox option, default 5).

[^2]: Changed: the stone mace head is crafted with Masonry only, not Knapping. The mace comes in a short and a long version, depending on the handle, so its stats use Masonry plus Short Blunt or Long Blunt.

[^3]: Changed December 20, 2026: every stat can reach an exact value, by level 10 at the latest, until a stat turns up that shouldn't.

[^4]: Deferred: the first version covers melee weapons, firearms, and food. Agriculture, electronics, butchering, fishing, first aid, trapping, blacksmithing, and misc stats come later.

[^5]: Changed: sandbox options are per category (on or off, and a skill-level offset), plus one offset for all categories and three poison levels. Per-stat thresholds stay in code.

[^6]: Added December 24, 2026. Not in the mod yet.
