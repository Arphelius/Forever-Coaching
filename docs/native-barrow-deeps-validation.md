# Barrow Deeps native recorder validation

The raw capture is `WoWCombatLog-121426_200955.txt`. The available installed SavedVariables snapshot contains the matching session keys, character, and damage totals. The separate filename `ForeverCoaching(1).lua` was not present in the accessible attachment directories. Analysis used the installed matching snapshot.

## Chillhowl comparison

| Observation | Result |
| --- | ---: |
| Raw encounter window | 21:20:30.7522 to 21:24:50.4672 on 14 December |
| Raw elapsed seconds | 259.715 |
| Raw ENCOUNTER_END duration field | 259.730 s |
| Recorded encounter duration, key 42 | 259.725 s |
| Archive duration, session 3:20 | 259 s |
| Damage snapshot duration, session 3:20 | 261 s |
| Raw credited damage, 286 events | 108,719 |
| Native damage | 108,719 |
| Raw second damage field, before the final credited amount | 113,336 |
| Positive overkill, absorbed, resisted in selected damage events | 0 |
| Blocked in selected damage events | 1 |

The parser selected successful direct, periodic, swing and eligible shield/range/split damage events by exact source GUID and encounter lines. It excluded the duplicate advanced-log `SWING_DAMAGE_LANDED` events and checked the 13 summoned totem GUIDs separately. No separately attributed damage events from those totems occurred inside the encounter. All selected personal events targeted Chillhowl. This capture validates the credited amount field for this encounter. It does not establish how the meter aggregates pets or handles positive overkill or absorbs in other encounters.

| Spell ID | Raw credited damage | Meter damage |
| --- | ---: | ---: |
| 6603 | 27,903 | 27,903 |
| 15208 | 17,991 | 17,991 |
| 439440 | 16,526 | 16,526 |
| 10448 | 13,501 | 13,501 |
| 10610 | 9,922 | 9,922 |
| 10414 | 9,787 | 9,787 |
| 17364 | 9,035 | 9,035 |
| 350026 | 4,054 | 4,054 |

The recorded 416.548 DPS divides by the meter's 261 seconds. Dividing by the independent encounter duration gives about 418.59 DPS. The readings answer different questions and the recorder preserves both clocks.

## Archive and row availability

- The snapshot retains 30 epoch-3 sessions whose original location is Barrow Deeps. Twenty-three have readable personal damage. Of those, 13 snapshots are exactly two seconds longer than the archive duration, two are three seconds longer, one is one second longer, and seven agree.
- This recurring offset and the exact Chillhowl damage match disprove the assumption that a difference by itself proves an incomplete or older sample. Blizzard documents independent archive and by-ID duration fields but does not define the offset's cause. The sample and archive clocks stay separate. More live timestamped samples are needed to distinguish API clock semantics from finalization.
- IDs 3:14, 3:15, 3:19, 3:25, 3:27 and 3:28 have no identified local damage row. Five have no retained period links. ID 3:19 has one link and cross-context scope. The saved row outcome alone cannot prove nonparticipation, restricted identity, or a late row. The new build records row counts and restricted identity evidence on each retry.
- Session 3:26 was rejected by the old duration mismatch check. Its saved metadata lacks the rejected snapshot, so this build cannot recover its old totals. A readable positive by-ID snapshot now survives archive clock disagreement with both durations shown in diagnostics.
- Session 3:30 is 2,305 seconds and 103,352 damage, with cross-context updates after the raid. Session 3:19 was also marked cross-context. These are stored as observations of meter windows, never as individual boss or PvP performance.

## Raid diagnostics and storage

`/fcnativeraid` and `/fcnative summary raid` show the latest raid instance. Both accept a name fragment or a recorded visit number. Reentry gets a separate visit and the instance summary can span those visits. Older raid attempts and sessions still appear by instance, even if the build that captured them had no raid visit IDs.

Raid visits retain up to 12 visits with 160 compact periods each, independently of the 40 detailed personal periods. The existing independent encounter and unique meter session limits remain 160 and 80. The summary distinguishes encounter outcomes, readable meter statistics, mixed and cross-context windows, and incomplete reads. Verified boss-only totals stay at zero until the addon can verify that attribution with live evidence. The offline Chillhowl reconciliation does not establish a general live association rule.

[Forever damage meter API reference](https://wowaddons.gg/forever-api/C_DamageMeter)
