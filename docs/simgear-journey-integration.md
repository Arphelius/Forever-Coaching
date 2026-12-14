# SimGearForever integration for Journey milestones

The installed Forever build of SimGearForever 0.21.2 computes Best at 60 in
local state inside `BestPanel.lua`. It exposes no public results for that fit
or the current-level outfit. ForeverCoaching preserves existing gear awards and
reports unavailable until the companion supplies a compatible result.

## Proposed version 1 contract

Expose `SimGearForeverAPI.journeyGearVersion = 1` and
`SimGearForeverAPI.GetJourneyGearEvaluation(request)`. The request contains
`guid`, `class`, `spec`, `role`, `level` and `equipped`. The latter maps inventory
slot IDs 1–18, excluding shirt slot 4, to their exact equipped item links or
`false` for a known empty slot. Evaluate the live equipped outfit and active
specialization. Preview and cached results for different gear are invalid.

Return `state` as `pending`, `unavailable`, or `ready`. A ready result echoes the
evaluated snapshot as `context` with the same fields as the request. Return
`current` and, at level 60, `bestAt60` as independent result tables with:

- `state` with the same supported values.
- `validOutfit` as a boolean that includes inventory and equip restrictions.
- `isBestKnownOutfit` as a boolean verdict from the complete valid-outfit
  calculation for the active source filters and specialization.

For `bestAt60`, also return `slots` with one row per requested slot. Each row
has numeric `slotID` and boolean `applicable`. For applicable slots return
`label` as the localized inventory label, `rank` as a positive integer or
nil, and boolean `qualifies` for the currently equipped item. Determine rank
in the context of the actual valid outfit, including shared ring/trinket
positions, unique-equipped restrictions, main-hand and off-hand combinations,
weapon types, dual wield, and two-handed weapons. A best-known valid outfit
qualifies for Almost There even if an individual rank is misleading.

Expose `RegisterJourneyGearCallback(callback)` and call it when results are
invalidated or published, including when source settings change. The callback
takes no arguments. This enables automatic refresh on companion-only changes.

## Imported run improvement

Matching uses character, dungeon or verified raid encounter, difficulty,
confirmed specialization, role, and import source. Raid windows must also
match size, mode, and game version, with durations within 20%. The award
compares the nearest earlier compatible result with a recorded primary metric.
It uses DPS for damage specs, HPS for healers, or lower incoming damage per
second for tanks. The threshold is 1%, with a minimum change of 0.01 per
second. Old imports lacking the relevant measurement remain ineligible.
