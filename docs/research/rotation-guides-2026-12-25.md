# Rotation guides, 25 December 2026

`Data/RotationGuides.lua` writes thirteen chapters for every specialization: opener, one target, two targets, pack,
low health (where it changes what you press), cooldowns, moving, interrupts, staying alive, resources, helping the
group, kiting and PvP. Hybrid builds have their own lists.

- **Damage and tank priorities** follow rotations run in simulation with the open-source engine
  [wowsims/forever](https://github.com/wowsims/forever) (MIT), for leveling, dungeons and level 60. Thresholds such as
  40 Rage for Heroic Strike or 30% Mana for Arcane Shot come from there.
- **The Retribution seal swap** (Unsealed Wrath) was seen in play: three of four top logged Retribution paladins did it.
- **Healer, movement, defence, group and PvP advice** is not simulated. It is reasoned from what each spell does in
  `ForeverSpellCatalog`.
- **Spells and talents** are checked against that catalog by `tests/RotationGuides.Tests.cjs`, so a removed or
  misspelled one fails the test.

New text is English. Other languages show it in English until it is translated.
