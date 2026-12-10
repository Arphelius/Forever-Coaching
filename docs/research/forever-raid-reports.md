# Forever raid reports

The public Warcraft Logs Forever rankings verify [Onyxia (3001)](https://forever.warcraftlogs.com/zone/rankings/3001?metric=progress), [Hyjal Summit (3002)](https://forever.warcraftlogs.com/zone/rankings/3002?metric=progress) and [Barrow Deeps (3003)](https://forever.warcraftlogs.com/zone/rankings/3003?metric=progress). These are Warcraft Logs ranking zone IDs. The in-game catalog can show the installed ForeverDungeonJournal artwork and a fallback boss roster of 1, 13 and 8 bosses respectively. The collector takes encounter IDs and difficulty labels from [Warcraft Logs world data](https://www.warcraftlogs.com/v2-api-docs/warcraft/zone.doc.html).

Run the bounded collector manually from the repository root with Warcraft Logs public API credentials in the terminal environment.

```powershell
node tools/Build-RaidReportCatalog.cjs --request-budget 100 --max-reports 9 --max-pages 1
```

The report and page limits apply per raid zone. Supply `--reports CODE,CODE` for known public reports. The collector discovers the expansion from the existing Forever dungeon zone and checks its zone metadata. It adds zones with explicit raid difficulty categories, plus any verified Forever raid zones supplied with `--raid-zones ID,ID` when the service uses different categories. The collector shares the existing private disk cache and request budget. A budget interruption preserves the catalog. Retry the same command after the budget or service limit resets.

The catalog requires successful, completed boss fights and keeps class, spec, role, difficulty, hard mode, participant count and log game version separate. DPS and HPS use full encounter duration. Tank samples favor longer successful attempts for reviewing incoming damage, deaths and casts. Phase timing and enemy counts appear when exposed by [ReportFight](https://tw.warcraftlogs.com/v2-api-docs/warcraft/reportfight.doc.html). Phase-specific output, tank assignments, actual mitigation rankings and patch equivalence cannot be inferred. Optimized examples are observations from the collected reports.

The report importer emits raid summary codes for My Logs. It compares with the matching raid bracket within 20% of the player's fight duration. Your imported summary currently includes throughput, deaths and cast counts. Detailed local combat log raid capture and per-phase personal comparisons are outside this update.

## Live collection on December 10, 2026

The raid collector reused the client credentials from the prior Windows DPAPI dungeon workflow. The expansion-wide API query returned an empty zone list, but direct lookups verified all three zones and 22 encounter IDs. The public report listing was sparse, so public encounter rankings supplied additional report codes. A bounded collection, resumed through the existing cache, produced 274 examples from seven public reports.

| Raid | Bosses with examples | Examples |
| --- | ---: | ---: |
| Onyxia | 1 of 1 | 25 |
| Hyjal Summit | 13 of 13 | 246 |
| Barrow Deeps | 3 of 8 | 3 |

The catalog contains 172 DPS, 57 healer and 45 tank examples. Coverage is limited to the collected sample. Some public reports return usable spec and role data for only a subset of participants. An uncovered boss or spec means the catalog lacks a qualifying sample. The live [Onyxia source](https://forever.warcraftlogs.com/reports/ZR6JfP7VnLcvkXYy#fight=11&source=34) confirmed the encounter ID, kill, duration and damage from the bundled example.
