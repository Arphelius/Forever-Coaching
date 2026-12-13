# Native Combat Engine, Phase 1

ForeverCoaching saves up to 40 personal combat periods across the account in
`ForeverCoachingDB.nativeCombat`. This is separate from imported reviews and
Journey progress. Each fight gets its own persistent ID. Combat periods that
occur under the same announced boss attempt share an encounter key. A failed
encounter event records a wipe, while a missing result leaves the outcome unknown.
Instance pulls without an encounter announcement are recorded as ordinary pulls
in that dungeon or raid. Whether every boss in Forever fires those events needs
live verification.

The recorder snapshots available meter session IDs at combat start and checks for
a unique new ID after combat. It responds to meter update events and performs
bounded retries. A missing baseline or ambiguous match leaves meter metrics
unavailable. Overlapping unconfirmed pulls temporarily suspend correlation.
Multiple periods in one encounter remain separate so meter totals are never
summed across incompatible windows.

| Data | Availability |
| --- | --- |
| Combat period duration | Elapsed time between the recorder's combat start and end events |
| Class, spec and role | Class token from the client when readable. Spec and role use the existing detector and retain its identity source, including manual fallback |
| Casts, resource and cooldown observations | Partial observations from readable personal FightRecorder events. These cannot establish a full cast sequence, missed cooldowns or resource uptime |
| Damage, healing, DPS, HPS and incoming damage | Readable values on the local player's row of a matched meter session. DPS and HPS use meter rates |
| Interrupts and dispels | Readable corresponding meter values. An absent player row is unavailable |
| Deaths | Meter value if the enum and player data are exposed. A positive firsthand observation is otherwise partial |
| Ability breakdowns | Readable spell IDs and amounts from the meter's per-source API, with an explicit partial state for omitted or capped entries |

An explicit readable zero is stored as zero. Secret values are discarded before
use. No raw combat log access, file reader or external process is required for
these records.

## Live checks

After a world pull, dungeon trash pull, dungeon boss kill, and raid boss wipe,
run `/fcnative`. Check the record ID, encounter outcome, meter session ID and
metric status. Compare the available numbers with the same fight in the native
damage meter. Run two pulls quickly and check that older totals do not appear
on the second. Reload after a fight and confirm the last record can still be
inspected. Native records are available through the diagnostic during Phase 1.

## API references

- [Forever damage-meter APIs and events](https://wowlua.dev/api/C_DamageMeter)
- [Archived session update event](https://wowlua.dev/api/events/DAMAGE_METER_COMBAT_SESSION_UPDATED)
- [Archived session restrictions and returned fields](https://warcraft.wiki.gg/wiki/API:C_DamageMeter.GetCombatSessionFromID)
- [Per-source ability breakdown](https://warcraft.wiki.gg/wiki/API:C_DamageMeter.GetCombatSessionSourceFromID)
