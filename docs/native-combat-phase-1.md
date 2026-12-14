# Native Combat Engine, Phase 1

ForeverCoaching saves up to 40 personal combat periods across the account in
`ForeverCoachingDB.nativeCombat`. This is separate from imported reviews and
Journey progress. Each fight gets its own persistent ID. Combat periods that
occur under the same announced boss attempt share an encounter key. A failed
encounter event records a wipe, while a missing result leaves the outcome unknown.
Instance pulls without an encounter announcement are recorded as ordinary pulls
in that dungeon or raid. Whether every boss in Forever fires those events needs
live verification.

The recorder retains up to 16 unsettled periods for a 20-second publication
window. It tracks positive session update IDs and readable archive durations,
including metadata seen before a rolling archive evicts a row. It compares
publication timing and duration against every unsettled period before assigning
an ID. A candidate needs a positive duration within three seconds of the combat
period. An already finalized opening row needs a Current reset, an early event
for that ID, and a growing duration. Archive changes that become visible during
a subsequent pull need independent event evidence. Competing periods and IDs
remain unassigned. A previously assigned ID cannot be assigned again while it
remains in the archive or its recent history.

The recorder reads player statistics by the assigned ID outside combat and
retries during settlement. A local-player flag or the recorded player's readable
GUID identifies a source row. Absent rows and restricted identity or amounts do
not become zero. If Blizzard evicts the underlying source data, cached
metadata can still identify a session, but cannot recover its statistics.
Current and Overall are never copied into per-period statistics.

Boss totals are available only when combat start, combat end and meter duration
each agree with the announced encounter to within three seconds. Separate
combat periods retain their encounter identity and outcome even when their
totals cannot be attributed to the complete boss attempt. Prior boss records
are checked on login using the same rules. The Dec 13 regression is Ravasaur
Hunters, with a 52.991-second raw encounter, roughly 19 seconds of combat before
it, roughly 36 seconds after it, and an 89-second meter result. The old result
was incorrectly labeled as boss output.

The December 14 Scholomance snapshot contains a 75.652-second combat period
that updated ID 39 but was assigned ID 40 with a 17-second duration. The
duration gate rejects this substitution. The Ravenian and Lady Illucia Barov
have valid raw encounter windows (29.163 and 23.352 seconds), but their
assigned archive rows contained zero seconds. These windows retain encounter
outcomes while waiting for a positive compatible archive duration. The latest
on-disk snapshot predates the subsequent Blackrock Spire visit, so tests model
its reported late-publication and missing-personal-row patterns.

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

- `/fcnative summary` covers the character's retained detailed records.
- `/fcnative summary dungeon` covers the most recent visit recorded by the
  updated addon. Append a dungeon name or a visit ID to select a prior visit.
  Five visits retain up to 500 compact periods each, beyond the 40 detailed
  records. A reload or world transition starts a new visit.
- The match rate uses all recorded periods as its denominator and excludes
  unverified boss windows from successful matches. Ability coverage counts
  records with a nonempty recorded or partial breakdown. Boss attempts are
  counted once even when they span multiple combat periods.
- Build `1.2-dev-summary.3` retains diagnostic reasons in the compact visit
  rows, even after detailed combat records roll out. It records the combat
  timestamps, up to six positive meter event IDs with first and last offsets
  and ownership, archive read status, conflicting candidate IDs, matching
  delay, and why a matched record had no readable personal damage. Dungeon
  summaries group those reasons. Older rows still count toward the summary
  and are reported as having no saved reason when applicable.

### Meter session trace

On the installed Forever 1.60.1.71346 client, the Blizzard meter is built in and
its per-character settings were found locally. The installed Interface folder
does not contain an extracted copy of Blizzard's UI Lua or a Details! install.
The Forever UI source shows that the archive picker lists session IDs with an
optional duration. It queries Current and Overall separately by type. The session
update event reports a damage-meter type and a session ID and can fire for the
current session as well as for the overall view. Details! likewise separates
typed views from ID lookups and enumerates history through the native API.

The first live world-pull test reached the end of retries without matching an
archive. That observation alone cannot distinguish a missing archive entry, a
late entry, or a positive ID already present in the pull-start snapshot.

1. Reload once to load the diagnostic build, then enter `/fcmeterdebug start`
   out of combat.
2. Fight one ordinary mob without starting a second pull. Wait 12 seconds.
3. Enter `/fcmeterdebug` and share the chat output. If possible, also check
   whether that pull appears in Blizzard's meter history dropdown.

The trace runs for one pull and stays in memory. It captures the archive before
combat, at combat start, at combat end, and 12 seconds later. Typed views are
also sampled on the first relevant in-combat update and one second after
combat. Current and Expired show readable personal damage and DPS, the separate
meter clock and the readable spell-row count. This helps distinguish a view
retaining the previous pull from a view that resets or changes after combat.

Blizzard retrieves its typed views via `GetCombatSessionFromType` and drill-downs
via `GetCombatSessionSourceFromType`. Its Current timer uses
`GetSessionDurationSeconds`. Expired is an API enum but is absent from the
Forever window's session picker. The API return for a typed view contains no
session ID or start timestamp. A readable value, a similar duration, or a
generic meter update alone cannot establish that the view belongs to our pull.
The typed and by-ID probes are read-only and never contribute statistics to the
record. The overall total and player identifiers are excluded from the report.

## API references

- [Forever damage-meter APIs and events](https://wowlua.dev/api/C_DamageMeter)
- [Archived session update event](https://wowlua.dev/api/events/DAMAGE_METER_COMBAT_SESSION_UPDATED)
- [Archived session restrictions and returned fields](https://warcraft.wiki.gg/wiki/API:C_DamageMeter.GetCombatSessionFromID)
- [Per-source ability breakdown](https://warcraft.wiki.gg/wiki/API:C_DamageMeter.GetCombatSessionSourceFromID)
- [Blizzard's Forever meter window source](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_DamageMeter/DamageMeterSessionWindow.lua)
- [Blizzard's generated Forever DamageMeter definitions](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/DamageMeterDocumentation.lua)
- [Details! native-meter access](https://github.com/Tercioo/Details-Damage-Meter/blob/master/boot.lua)
