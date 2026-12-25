# Rotation guides, 25 December 2026

`Data/RotationGuides.lua` writes fourteen chapters for every specialization: what must always be on (auras, seals, stances,
aspects, armors, poisons, demons, totems), opener, one target, two targets, pack,
low health (where it changes what you press), cooldowns, moving, interrupts, staying alive, resources, helping the
group, kiting and PvP. Hybrid builds have their own lists.

- **Damage and tank priorities** follow rotations run in simulation with the open-source engine
  [wowsims/forever](https://github.com/wowsims/forever) (MIT), for leveling, dungeons and level 60. Thresholds such as
  40 Rage for Heroic Strike or 30% Mana for Arcane Shot come from there.
- **The Retribution seal swap** (Unsealed Wrath) was seen in play: three of four top logged Retribution paladins did it.
- **Second pass, same day**: every list was compared with the client's spell text, the ability shares of up to 60 top
  Warcraft Logs parses per specialization, the simulations and the public guides below. Where they disagree, the client
  text wins, then play and simulation, then a guide. Guides are read by hand for how players play (recommended); no
  text or tables are copied.
  - Read in full: the 28 Method pages (`https://www.method.gg/wow-forever/class-guides/<spec>-<class>/rotation-and-playstyle`),
    updated between 9 November and 23 December 2026.
  - Not readable (the site refuses, or returns no guide text): Icy Veins, Wowhead, Mobalytics. Only what a search
    result says about them was seen, so they confirm nothing here.
  - Changed from observed play: Fire mages fill with Scorch, Subtlety spends on Rupture and Death Mark before Slice and
    Dice, Enhancement presses Fire Nova on cooldown, Retribution uses Consecration on cooldown, Fury rarely stance
    dances for Overpower, ranged Survival weaves melee hits, Destruction mostly skips Corruption.
  - Changed from guides and spell text: Shield Block, then Revenge, then Shield Slam; no Renew before a pull; Prayer of
    Mending on cooldown; Seal of Fury as the paladin tank's taunt; Shifting Power at 55 Energy or less; Maul from 35 Rage.
  - Open disagreement: Method keeps Slice and Dice up for Subtlety and fills with Fireball for Fire; top parses do not.
- **Healer, movement, defence, group and PvP advice** is not simulated. It is reasoned from what each spell does in
  `ForeverSpellCatalog`.
- **Spells and talents** are checked against that catalog by `tests/RotationGuides.Tests.cjs`, so a removed or
  misspelled one fails the test.

New text is English. Other languages show it in English until it is translated.
