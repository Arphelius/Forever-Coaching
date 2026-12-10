# Forever raid reports

The public Warcraft Logs Forever rankings verify [Onyxia (3001)](https://forever.warcraftlogs.com/zone/rankings/3001?metric=progress), [Hyjal Summit (3002)](https://forever.warcraftlogs.com/zone/rankings/3002?metric=progress) and [Barrow Deeps (3003)](https://forever.warcraftlogs.com/zone/rankings/3003?metric=progress). These are Warcraft Logs ranking zone IDs. The in-game catalog can show the installed ForeverDungeonJournal artwork and a fallback boss roster of 1, 13 and 8 bosses respectively. The collector takes encounter IDs and difficulty labels from [Warcraft Logs world data](https://www.warcraftlogs.com/v2-api-docs/warcraft/zone.doc.html).

Run the bounded collector manually from the repository root with Warcraft Logs public API credentials in the terminal environment.

```powershell
node tools/Build-RaidReportCatalog.cjs --request-budget 100 --max-reports 9 --max-pages 1
```

The report and page limits apply per raid zone. Supply `--reports CODE,CODE` for known public reports. The collector discovers the expansion from the existing Forever dungeon zone and checks its zone metadata. It adds zones with explicit raid difficulty categories, plus any verified Forever raid zones supplied with `--raid-zones ID,ID` when the service uses different categories. The collector shares the existing private disk cache and request budget. A budget interruption preserves the catalog. Retry the same command after the budget or service limit resets.

The catalog requires successful, completed boss fights and keeps class, spec, role, difficulty, hard mode, participant count and log game version separate. DPS and HPS use full encounter duration. Tank samples favor longer successful attempts for reviewing incoming damage, deaths and casts. Phase timing and enemy counts appear when exposed by [ReportFight](https://tw.warcraftlogs.com/v2-api-docs/warcraft/reportfight.doc.html). Phase-specific output, tank assignments, actual mitigation rankings and patch equivalence cannot be inferred. Optimized examples are observations from the collected reports.

The report importer emits raid summary codes for My Logs. It compares with the matching raid bracket within 20% of the player's fight duration. Your imported summary currently includes throughput, deaths and cast counts. Detailed local combat log raid capture and per-phase personal comparisons are outside this update.

The live collection attempt in this workspace stopped before authenticated requests because no Warcraft Logs client credentials or token were configured. The bundled raid data therefore has zero measured examples, and the encounter ID discovery path is verified with fixtures.
