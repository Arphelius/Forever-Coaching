# Forever-Coaching

The first-login tour covers your build and automatic in-game reviews.
To replay it, open **Tutorial** or type `/fctutorial` and select **Start guided tutorial**.

Forever Coaching combines talent builds, class guides, combat recording and fight
reviews for World of Warcraft: Forever. The live rotation engine, icon strip,
swing prompts and `/fcrotation` settings have been removed.

Optimization shows **overall dungeon damage, combined trash and individual bosses**.
Select **Spec → Dungeon → Encounter**. The addon ranks the collected player-runs
and displays only the highest matching HPS or DPS run automatically.
The collector scores available runs by dungeon DPS, healer HPS, or tank DPS;
it follows discovery pages and keeps each winning run coherent across encounters.
Player names and non-combat actions are hidden. Search limits and unavailable
reports are disclosed; this is not a verified ranking across every log on the service.
Optimization uses the same scrollable reading panel and highlighted cards as Learn
and Scenarios. The encounter picker separates **Trash mobs** and each named boss;
only the chosen section is displayed. Timestamped cast cards are removed.
Runs without downloaded combat details still show their recorded overall output.
Fights are still being logged and combat is still being tested: these examples
are not guaranteed to be the best possible outcome. Use them at your discretion.
The catalog starts with a real cached Shadowfang Keep excerpt and expands as
supplied public reports are retrieved. Refresh the source reports for new data.

Optimization supports the **35 pre-raid dungeons/wings** in
[the dungeon roster](data/forever-dungeons.json). Missing report data is labeled
**awaiting reports for this spec**; supported scope is not presented as populated
coverage. Raids are excluded from the current public-report collector.
See [public report data and limitations](docs/warcraftlogs.md).

**My Logs** automatically records supported dungeon and raid visits using data
the game shares with ForeverCoaching. Play with the addon enabled, then choose
**My Logs → Check latest review**. Select a visit, then Overall, Trash or a boss.
The addon works on its own for native reviews. Some boss portraits depend on
matching Dungeon Journal artwork. Partial coverage means some details are missing.
Unattributed damage and unreliable rates may be unavailable.

### Boss reviews and sharing

Pick a boss and, when applicable, an attempt. A single settled meter session with
verified updates in one linked combat period can supply the ability breakdown.
This may include adds and time outside the fight. Overlapping or evolving totals
are shown separately as context and never scored as boss output. A single
updating session can show provisional whole-pull ability rows. These stay
out of exported boss totals, shared summaries and comparisons.
Each retained visit can keep up to 16 boss-linked sessions displaced from
the recent meter buffer. Earlier missing sessions cannot be recovered.

**Export logs** selects a boss summary code. Copy it and send it as a standalone
message in party, raid, instance, guild or whisper chat. Another player running
this version can click the fight link where chat filters are supported, or type
`/fcfight ` followed by the code. No website or network service is required.
The summary includes your character name, available spec, encounter, attempt,
timing, available totals and any linked report ID, fight number and percentiles.
Treat it as editable player-supplied data. Full timelines stay local.

Local percentiles use at least three other retained kills of the same boss,
difficulty, class and automatically detected spec on this installation. A tie counts half and shorter
kills score higher. DPS and HPS require aligned clocks. The sample size is in
parentheses. Missing spec data, wipes and pasted summaries never seed the pool.
Native damage includes adds, so boss-target DPS requires a separate WCL result.

The JSON field is available below the summary or directly for other selections.
Save the text as JSON. It includes the instance, visit start in milliseconds,
selection, attempt number for repeated bosses, available totals, coverage, ability rows (spell ID, name, amount),
event rows (seconds, kind, spell ID, name, count) and grouped cast counts.
Missing numbers are null. Check the contents before sharing. The review cannot
replace WoW's raw combat log for Warcraft Logs uploads.

### Optional Warcraft Logs parse lookup (experimental)

1. Find an eligible public kill already uploaded to [Warcraft Logs Forever](https://forever.warcraftlogs.com/).
   A teammate's public report is fine. Use the report code and numeric fight ID.
2. On your computer, use Node.js 18+ and set `WCL_CLIENT_ID` and `WCL_CLIENT_SECRET`
   in the helper's environment using your [API client](https://www.warcraftlogs.com/api/docs).
   Keep credentials out of the addon, chat and shared files.
3. From the repository run `node tools/wcl-parse.cjs REPORT_CODE FIGHT_ID NAME "REALM" dps`.
   Use `hps` for healing, `bossdps` for damage to bosses or `playerspeed` for speed where supported. The helper sends the report code, fight ID and metric to WCL.
   It matches the player locally and never uploads your review.
4. In My Logs select the matching native boss kill, click **Link parse**, paste
   the FCWCL1 line and press Enter. The line contains the report, character,
   realm, timing and percentile. The addon checks the current character, realm,
   encounter ID, difficulty, start and duration (five seconds of tolerance).
   If a match fails, check the selection. Some reports use different identifiers
   or have no ranking. The helper requires a unique player and realm in both the
   report and rankings. Known Normal raid IDs are matched using the raid catalog.

The pasted result is editable and cannot serve as proof of rank. Repeat the lookup
for each metric. The addon keeps all four for the same report and fight.
Linking a different report or fight resets the previous set. A dash indicates
an unavailable or unlinked metric. Local comparisons and WCL scores are separate.

### Optional detailed imports

On Windows run `Helpers/Create-Import-Shortcut.cmd` once from the installed addon
folder. Start logging before a run, use **Import Forever Logs** on the desktop
and type `/reload`. This separate local helper requires Node.js and no API credentials.
Choose the spec you played. Private imports are excluded from release ZIPs.

The release has two addon folders: `ForeverCoaching` and
`ForeverCoaching_Reports`. The second holds the example runs for Optimization
and My Logs. It loads only when you open them.

**Next Run Review** gives one practice goal and a copyable reference link.
When the game confirms a Dungeon Finder completion, leaving the instance opens
a reminder that leads to that visit in My Logs. Import the recorded file and
reload to see the comparison. Overall dungeon reviews use the highest observed
DPS or HPS for the matching spec, role, and dungeon in the bundled catalog.

**Learn** shows combat abilities observed for the selected spec in the available
dungeon report streams. It lists sampled dungeons, recorded effects, and player
levels when the report exposes them. Listed spell unlock levels come from the
ability catalog. When comparable samples support a change in usage, Learn shows
the dungeon and both level groups.

Class-guide references use **Wowhead Forever**, matched to the selected class,
specialization and role. Practical summaries are checked against current tuning;
see [the guide source review](docs/research/wowhead-guides.md).

**Gear → Professions** explains profession choices by class/spec and goal. Profession item references remain available; live consumable prompts have been removed. See [profession guidance](docs/professions.md).
**Talent Builds → Custom Builds** also supports importing and sharing current
Wowhead Forever talent links.

Class data is reviewed against the November 3 launch tuning. Run **Check-ForeverTuning.cmd** to check for newer spells, talents or official notes. A daily GitHub Actions check is included; current build adaptations are planning starting points, with old simulation rankings withheld. See [tuning maintenance](docs/forever-spell-audit.md).

Scenarios is restored to the original class/spec combat guides, with a situation picker and previous/next controls. Learn and Gear also retain their class/spec guides. These pages are independent of Optimization's public-report selections. Browsing does not activate a talent build. See [guide browsing](docs/guide-browsing.md).

Choose **Language** at the right of the dashboard's tab row for English (default), Romana (shown without diacritics, which the game font lacks), Español, Français, Deutsch or Português. `/fclanguage` opens the selector. Class, spell and talent names stay unchanged. The browser preview has a separate saved language selector.

**Talent Builds → Custom Builds** opens the built-in calculator. Left-click to add points, right-click to remove them, then save and choose **Use this build**. Your saved point order drives the existing talent-window highlight and specialization artwork when an in-game point is available. See [custom build instructions](docs/custom-builds.md).

In-game animation research preview: type `/fcpreview` to browse all current talent designs without leveling or spending points. Use `/fcpreview assassination` to open a specific design and `/fcpreview off` to close it. The preview supports 32, 48, and 64 pixel icons and uses the addon's actual animation renderer.

After each recorded fight, a reminder offers **Review fight** to see what went well and what needs improving. Dismiss it for that fight, or choose **Silence reminders** to save your preference. Recording continues while reminders are silenced. Toggle **Analysis reminders** in Combat Review, or use `/fcreminders on` and `/fcreminders off`. Reminders disappear after 20 seconds or when another fight starts.
