# Native Combat Engine, Phase 1

## Checking recording health

Run `/fcnative health` after entering a raid and after the first pull. Check the
instance type, player identity, visit number, last period and registration
warnings. A visit starts on the first observed activity. The last period
should advance after combat ends. A missing meter can still leave a personal
timeline. Times are server timestamps in seconds.

The recorder checks combat state once a second. If it misses an edge, it
marks the recovered period incomplete. The latest fault, its timestamp and
the failure count are kept in `ForeverCoachingDB.nativeCombat.health`.
These diagnostics summarize the account. The active recorder and current
visit belong to the current session.

Use `/reload` out of combat or log out normally after a raid. Changes in
memory can be lost if the client terminates before saving. A logout event
does not confirm that the file reached disk.

With combat logging enabled, the local importer can also read a completed
Hyjal Summit run from a version 22 log. It groups subzones by instance 2981
and recognizes Tracker Stillwind as the final encounter. My Logs lists
observed attempts even when there were no personal actions on a pull.
Keep the original log because later imports can replace the private import
file. Imported runs do not reconstruct native meter sessions or talent ranks.

## SavedVariables schema 2

`ForeverCoachingDB.nativeCombat` contains three independent record types.

| Collection | Limit | Contents |
| --- | ---: | --- |
| `sessions` | 80 | Blizzard archive ID, recorder epoch, character, observed instance and visit, latest positive archive duration, readable personal totals and rates, per-ability breakdowns, and meter update links |
| `records` | 40 | Personal combat start and end, instance and character context, observed casts, cooldowns, resource samples, personal death observations, and encounter keys |
| `encounters` | 160 | Unique attempt key, Blizzard encounter ID and name, character, instance, visit, start and end when observed, and kill/wipe outcome |

Five dungeon visits retain up to 500 compact personal periods each, including
timestamps and a bounded record of positive meter events before and after combat.
Each native session retains at most 32 period links and 32 encounter links.

The migration keeps the original schema-1 period and visit records, including
their stored totals and diagnostic reasons. It copies identifiable legacy boss
attempts into the independent encounter history by attempt key. Legacy period
totals stay in legacy history and are excluded from new meter-session summaries.
Imported reviews and progression data are stored separately.

## Session capture and association

Archived IDs are keyed by recorder epoch and Blizzard ID. The recorder opens
a new epoch at login or meter reset. It seeds the archive as a baseline to
avoid recording existing entries again. On a UI reload, recent IDs from the
same login/reset lineage also remain excluded if the startup archive appears
late. The public API provides no persistent native session identity across
client restarts. Already saved snapshots survive these transitions.

The recorder captures readable archive metadata in batches and reads personal
statistics by positive archive ID outside combat. A new archive row can exist
before its duration or player row becomes readable. The record stays incomplete
until usable data arrives. A later unreadable response preserves the last valid
snapshots. Each recorded statistic retains the meter duration at which it was
read so older values remain identifiable after the archive duration grows.
Current and Overall are available to the meter diagnostic for inspection.
Their totals are excluded from stored session statistics.

A session is **evolving** until a successor appears in a readable archive and
the older session shows a quiet interval. **Settled** describes this observed
transition. A later update can revise the stored record. The API does not expose
an authoritative finalization timestamp. Source rows that remain restricted,
absent, or evicted are unavailable. A readable explicit zero stays zero.

Repeated updates of an ID within a personal period establish a **verified
update link**. A short or single update gives a **partial update link**.
These links establish where the ID was observed. They do not prove which events
contributed to the session totals. One session can link to several periods
and one period can observe several IDs. An ID that appears only after a period
remains unassociated unless direct updates establish another link.

Encounter events associate directly with personal periods. Meter sessions
related through those periods carry **boss-overlap-unverified** or **mixed**
scope. Session totals are stored once and are never split across periods or
reported as boss-only statistics. Encounter outcomes remain available without
meter data. An end-only event records the outcome with a missing start.

## Live verification

- `/fcnativebuild` should report `1.2-dev-sessions.1`.
- `/fcnative summary` reports retained meter sessions, usable damage snapshots,
  personal combat periods, boss encounters, and association counts separately.
- `/fcnative summary dungeon [name or visit ID]` or `/fcnativedungeon` scopes
  the same counts to a saved visit. The counts reflect the retained history.
- `/fcnative session [ID]` shows available metrics, snapshot duration,
  association state, scope, and readable ability counts.
- `/fcnative` shows the latest personal observation record.
- `/fcmeterdebug start` arms a single-pull trace. After combat,
  `/fcmeterdebug` shows archive snapshots, update events and API readability.

Automated tests reproduce Blackrock Spire IDs 133, 134, 135 and 160 from
records #327, #329, #330 and the multi-period Drakkisath encounter. They also
reproduce the unrelated 17-second archive entry from Scholomance #225.
Remaining live checks include how often the per-ID player row arrives after
the archive entry, whether the archive reliably identifies a successor,
and which settled snapshots remain readable after extended consecutive combat.
