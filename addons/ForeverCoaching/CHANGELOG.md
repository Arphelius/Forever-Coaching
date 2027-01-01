# Changelog

## 1.3.3 — Barrow Deeps Encounter Corrections

### Barrow Deeps

- Fixed Sonya Darkhallow's boss portrait in encounter selectors.
- Improved recognition of Sonya Darkhallow across older encounter records.
- Added Umbrinoth as the secret ninth boss of Barrow Deeps.
- Updated Barrow Deeps to display nine encounters, including one optional boss.
- Added encounter-specific guidance for Umbrinoth.
- Improved encounter portrait handling when external journal information is unavailable.
- Improved compatibility with older raid report catalogs that contain only eight encounters.
- Improved recognition of recorded Umbrinoth attempts.
- Prevented duplicate Umbrinoth entries when updated encounter catalogs are available.
- Preserved the distinction between available encounter information and recorded combat examples.

### Localization

- Added localized Barrow Deeps raid information across all supported languages.
- Added localized Umbrinoth encounter guidance.

## 1.3.2

### My Logs — Recording preservation

- Imported combat recordings are now stored persistently for each character.
- Existing compatible imports are automatically migrated into SavedVariables.
- Saved recordings survive addon updates once successfully saved through a normal logout or reload.
- Improved duplicate detection when importing recordings repeatedly.
- Preserved historical encounter timestamps, ability breakdowns, cast sequences and attempt information.
- Improved separation between recordings belonging to different characters.
- Improved handling of previously imported recordings after restarting the game.
- Manually deleted imports are protected against unintended automatic re-importing.

### My Logs — Recording management

- Added the ability to favorite individual recordings.
- Favorited recordings are protected from automatic recording cleanup.
- Added the ability to remove a recording from favorites.
- Added manual recording deletion with confirmation.
- Added safeguards against deleting active recordings.
- Improved recording list refresh behavior after management actions.
- Improved identification of native and imported recordings.

### Dungeon and raid recording fixes

- Fixed an issue that could leave dungeon combat reports empty despite recorded combat activity.
- Fixed combat sessions being incorrectly excluded after meter identifiers were reused.
- Improved recording continuity across reloads and combat meter resets.
- Improved dungeon-wide Overall statistics.
- Added better support for dungeon recordings containing only trash combat.
- Improved reports for unfinished dungeon runs and runs without boss kills.
- Improved boss encounter detection and attempt selection.
- Improved handling of overlapping boss encounters.
- Fixed duplicated combat totals when encounter windows overlap.
- Improved handling of recovered encounters that overlap separate native visits.
- Improved tracking of temporary instance-entry fragments.
- Improved handling of instance subzones and combat following boss encounters.
- Improved recovery of historical combat information when verified source data is available.
- Improved partial recording and unavailable-data messages.
- Improved the distinction between zero recorded events and missing combat information.
- Improved consistency across Damage, Healing, Cast Sequence, Damage Taken, Deaths, Dispels and Interrupts.

### Combat Knowledge Quiz

- Redesigned combat questions to provide four distinct ability choices.
- Improved answer relevance using the player's class, specialization, learned spells and available abilities.
- Added 165 ability-based question entries with 330 situational prompts.
- Improved the quality of alternative answers.
- Removed obvious answer-formatting clues.
- Improved healing, interrupt, cooldown, movement, crowd-control and damage-priority questions.
- Improved emergency-healing questions and competing healing choices.
- Added explanations describing why the correct ability fits the situation.
- Preserved randomized answer positions.
- Improved twenty-question quiz generation and retry behavior.
- Improved question variety between attempts.
- Improved handling of characters with limited available abilities.
- Fixed repeated clicks potentially affecting quiz results.
- Preserved existing combat quiz milestone progress.

### Localization

- Added translations for the new combat quiz questions and explanations across all 14 supported languages, including English.
- Improved localized quiz score and progress displays.
- Preserved localized spell-name handling.
- Improved language switching during active quizzes.
- Changing language preserves the current question, selected answer, feedback and score.

### General improvements

- Improved recording retention and historical data handling.
- Improved combat-log import reliability.
- Improved safeguards against including private recording data in distributed addon packages.

## 1.3.1

### My Logs
- Open the recording menu to find runs marked **Native**. Select a boss to see **Next pull** advice or why no tip is available.
- Imported raid reviews now use the same layout as native runs. Choose a boss and switch between attempts without scrolling through a long list.

### My Journey
- You can now mark all three Dungeon reviews milestones complete per character. Undo a manual check at any time. Automatically earned milestones stay checked, and points count only once.

## 1.3.0

### My Logs
- Open an imported Hyjal Summit run and select Overall, Trash or a boss. Switch between wipes and kills to review each attempt separately. Overall rates include downtime.
- Compare your DPS and ability use with a similar earlier boss kill on the same character, difficulty and specialization. New recordings can also match talent ranks when available.
- Review interrupt opportunities and crowd control suggestions based on learned abilities and recorded enemy casts.
- Shared fight links now show the boss and attempt number when available.

### Recording and class guides
- Improved recovery when the game misses a combat start or end event. Use `/fcnative health` to check recording status.
- Scenarios now shows numbered rotation steps. Learn opens on your specialization.
- Example reports load when needed to reduce memory use at login.

**Installation**  Keep both ForeverCoaching and ForeverCoaching_Reports enabled. Restart WoW after updating so it discovers both folders.

## 1.2.0

- Scenarios opens each combat situation as one numbered list. Click a row for the details.
- Rewrote the rotation guides for every class and added opener, low health, cooldown and always on chapters.
- Learn opens on your own specialization, follows the order of the rotation, and has an Instant pages button.
- Removed spells that are not in WoW Forever, such as Hammer of the Righteous, and corrected old spell texts.
- Updated the Balance Druid build to the current talents.
- Example runs moved to a second addon, Forever Coaching Reports. It loads when you open Optimization or My Logs, so the game uses about 200 MB less memory. Restart the game after this update.
- The quiz no longer starts over in the middle. Closing the window ends the guided tour.
- Tabs no longer use more memory with each click.

## 1.1.1

- Updated localization startup so the saved language is restored when the addon loads and bundled fonts are applied after login. If the client rejects an early font assignment, the addon retries automatically.
- Improved Learn's rank-aware spell descriptions and added translations across the interface, Gear, Scenarios, My Journey, Professions, Resources, and the tutorial. Some detailed guidance and spell descriptions still use English.
- Expanded Companion Addons in Resources with integration status and links, and shortened the guided tutorial.
- Fixed My Journey's rare recipe milestone and updated core scenario practice to track Single Target, AoE, and Burst across fights.
- Improved dungeon recommendations in Next Steps, added native raid boss reviews in My Logs, and refined raid presentation in Optimization.

## 1.0.0

The full release brings the work since the public beta into one update. It adds a character progression journal, replaces the old class-guide pages with spellbooks, and gives personal dungeon reviews the same encounter and report navigation as public Optimization examples.

### My Journey

- Added **My Journey**, a dedicated progression journal for leveling, talents, spell practice, professions, gear, and dungeon reviews.
- Milestones earn **Journey Points** and range from Common to Legendary. Checkpoints light up as you reach Intermediate, Veteran, Champion, and Conqueror. The finish-line title is **Hero of the Horde** or **Hero of the Alliance**, depending on your character. Completed milestones dim and show a check mark.
- Added faction-styled progress bars and header art, with copper for Horde and blue for Alliance. Earned milestones appear in an achievement-style toast.
- The leveling track now has milestones at **10, 25, 40, 50, and 60**. Level 60 is Legendary. Leveling milestones are display-only.
- Talent milestones can open the appropriate build and highlight the relevant talent. The signature talent comes from the current specialization.
- The two rotation milestones complete from successful casts in combat. The Common milestone checks the learned single-target sequence. The Uncommon milestone checks single-target, cleave, AoE, and burst for the same spec, using recorded cast order and the context the client exposes.
- Added a standalone, draggable **Spell knowledge** quiz. Each attempt has 20 questions with four choices. Questions cover spell effects, timing, and combat decisions. Retakes cycle through seven versions per specialization during the session.
- Learned professions have separate sections and icons. Skill milestones are at 75, 150, 225, and 300. The Legendary recipe milestone uses a learned recipe and a matching SimGearForever recommendation where available.
- Gear milestones use SimGearForever results for best-in-slot stats during leveling and an equipped best-in-slot set at 60. Opening the companion addon alone does not award these milestones.
- Dungeon milestones cover reviewing your first run, improving on a comparable previous import, and beating the matching audited reference. Improvement requires gains across every applicable recorded metric. The reference milestone uses DPS for damage or tank roles and HPS for healers.

### Talent Builds

- The three talent trees fit in the primary panel, including the bottom tier. The larger, scrollable level-by-level route is below the trees.
- Updated specialization icons and build selectors. Fury Warrior has its own icon, distinct from Enhancement Shaman.
- Published and custom builds remain available through separate controls. Players can use a published route, plan a custom build, and import Wowhead Forever calculator links.
- Activity choices cover leveling, dungeons, raids, and PvP. Published simulations retain their source and assumptions where available.

### Learn and Scenarios

- Rebuilt both tabs as matching bound spellbooks with readable parchment pages, visible edge arrows, page counts, and page-turn animations.
- **Learn** separates harmful spells from helpful and utility abilities. Lessons focus on what a spell does and when it is useful for the selected spec.
- **Scenarios** opens directly on numbered spell-priority pages. Each page explains the condition, what to press, and why that action fits the situation.
- Expanded single-target, cleave, AoE, burst, and healer or tank guidance across the supported specs. The source pages link to WoW Forever guides and simulation resources.
- Added side-by-side choices and icons for mutually exclusive abilities, such as Enhancement’s Searing Totem or Magma Totem and Mana Spring Totem or Healing Stream Totem. Totem guidance varies by Shaman spec.
- Reviewed area-damage guidance, including Volley for Hunter and Hellfire or Rain of Fire for Warlock. The books distinguish situational abilities from routine rotation choices.
- Added class, spec, and scenario icons to selectors. Spell and talent names remain in English when you change the interface language.
- Restored spell artwork in both books, including when you turn the page or compare two spell choices.

### Optimization and public reports

- Added an instance catalog with dungeon and raid filters, search, instance icons, and encounter selection. Where available, the optional Forever Dungeon Journal can supply matching icons.
- Browse a matching spec through **Overall**, combined **Trash**, or individual bosses. The addon can use a different reference for each encounter.
- Added audited references for checked dungeon and encounter groups. Where the audit is complete, the report identifies the highest matching DPS or HPS among the comparable public entries checked and shows the comparison scope.
- Replaced the long report stack with direct sections for **Damage, Healing, Cast sequence, Damage taken, Deaths, Dispels, and Interrupts**. Each section uses the selected encounter’s data.
- Cast sequences use class abilities, with one icon per spell and an `x` count. The opening phase uses the first three seconds of the fight. Items can still contribute to the output breakdown.
- Improved recovery of timestamped casts and extended encounter data where reports provide it. Missing fight or event data is marked unavailable.
- Split generated catalog data into Lua-safe chunks and loaded detailed report data on demand to keep the catalog usable as it grows.

### My Logs and dungeon coaching

- A completed dungeon can open an in-game review when you leave the instance, using the combat information WoW exposes. This basic review works without Archon, a desktop helper, or a UI reload.
- Added **Check latest review** for reopening the latest saved run. Closing the dashboard clears the open review view. The saved run can be opened again when you want it.
- The optional **Watch My Logs** helper prepares a fuller review from your local combat log. **Import logs** reads the prepared file after reloading the interface. Repeated imports and completed City of Dalaran runs are handled.
- Personal reviews use the same report sections as Optimization. Choose **Overall**, combined **Trash**, or an individual boss, and switch between your own details and the matching reference.
- Compare recorded output and rates with the matching example. The coaching prioritizes class-guide evidence for spells and openers, using the example for context.
- Feedback is scoped to the encounter and metric you selected. A spec without an applicable interrupt or dispel is not marked down for that section.
- Progress comparisons distinguish total output from DPS or HPS, account for recorded deaths and damage taken, and can credit more successful interrupts or dispels where the runs record those actions.
- Reworked the cast strip and report headings so phase labels and encounter sections have more room.

### Gear and Professions

- Redesigned **Gear** with faction styling and level-aware stat guidance for the selected spec.
- Added a single **SimGearForever** guide explaining item comparisons, current-level recommendations, stat-weight sources, and the Best at 60 view.
- Added a dedicated **Professions** tab with separate **Rankings**, **Profession guide**, and **Preparation** views.
- Compare profession pairs across leveling, dungeons, raids, PvP, and gold-making. Your selected profession stays selected when you change goals, while the top recommendation is identified separately.
- Profession guides include training milestones, skill ranges, trainers, useful recipes and crafts, and relevant specialization choices where available. Links point to WoW Forever profession references.
- Preparation advice follows both the selected profession and the chosen goal, with spec-relevant consumable suggestions.
- Redesigned professions as a weathered papyrus scroll that opens on view changes and responds to vertical scrolling. Increased reading text and navigation sizes.

### Tutorial, Resources, and the dashboard

- Expanded **Tutorial** into a separate guided tour covering every main tab, including My Journey. It opens after updating for players who have yet to complete the current tour and can be reopened any time.
- Tour steps open their corresponding tab and point to it with a red arrow. Only the addon is dimmed. A close button and skip control remain available.
- The final tutorial step gives players a send-off and reminds them where to replay the tour.
- The My Logs step explains automatic reviews first, then walks through optional logging, helper setup, and full imports.
- Reworked **Resources** as a compact quest-style journal with guide, log, simulation, and companion links. Removed unrelated class and spec selectors.
- Added the jade-eye logo and resized its minimap button to match nearby addon icons.
- Reworked navigation, selector sizing, faction-specific accents, scrollbars, and report headings. My Logs and Optimization now use jade mist journals with faction-colored borders.
- The dashboard reads and displays both the given name and surname from WoW Forever.

### Languages

- Expanded Romanian, Spanish, French, German, and Portuguese coverage in newer sections.
- Added Simplified Chinese, Russian, Danish, Norwegian Bokmål, Swedish, Japanese, and Arabic. The new languages cover navigation, common controls, and selected tutorial and review text.
- Bundled font support for Chinese, Japanese, Cyrillic, and Arabic. Class, specialization, talent, and ability names remain in English. Detailed strings without a translation use the English text.

### Before your first run

If WoW is open when you update, type `/reload`. Open **Tutorial** for the tour or **My Journey** to see your progress. If you already recorded a dungeon, open **My Logs → Check latest review** or use **Import logs** when the optional helper has prepared a newer full review.

Thanks to everyone who tested the beta, reported bugs, and suggested ways to make Forever Coaching easier to use.

## 0.1.6 — December 1, 2026

- The setup tutorial opens in a separate window on the first login after updating, including for players who completed it in an earlier version.

## 0.1.5 — November 20, 2026

- Updated 22 level 60 DPS talent builds from MythicSim's November 20 WoW Forever snapshot.
- Talent Builds now recommends single-target DPS builds under **Raids** and five-target DPS builds under **Dungeons** for the selected class.
- Ranked builds show their simulated DPS, board position, and a copyable MythicSim source link. Both comparisons use fixed reference gear with empty trinket slots. The five-target fight runs for 60 seconds.
- Frostfire and Shockadin display their simulated results as experimental hybrids.
- Verified the imported talent allocations and planning orders against the bundled trees. Automated class coverage and Talent Builds UI tests passed.

Type `/reload` after updating if WoW is already open.

## 0.1.4 — November 14, 2026

- Stopped reassigning Blizzard's shared command and Escape-frame tables during
  addon setup to reduce protected-action taint affecting actions such as raid
  target marking. Restart the game after installing to clear existing taint.

- Restored recommended starting points after removing partial builds, including
  Frost Mage, Shadow Priest and Affliction Warlock. When activity comparisons
  are unavailable, these are explicitly provisional level 60 plans.

- Removed all 49 builds that ended below level 60, including beta leveling and
  level 30 tournament entries. The bundled catalog now contains only complete
  level 60 builds.

- Fixed full level 60 builds being hidden by level 30 recommendations with the
  same specialization name, including Frost Mage, Affliction Warlock,
  Discipline Priest and Protection Warrior.
- Full level 60 destinations now remain visible across activities. Build cards
  show their level and point count so beta and endgame options are distinct.

- Added ten complete level 60 healer builds from Wowhead for Restoration Druid,
  Discipline Priest, Holy Priest, Restoration Shaman and Holy Paladin.
- All 27 talent trees now have a full 51-point level 60 build.
- Checked the new allocations against current talent ranks, tier requirements
  and prerequisites. Added regression coverage for every class and talent tree.
- Checked MythicSim's current spec index; it has no dedicated healing presets
  for the missing healer builds. No new healer simulation rankings are claimed.

Recommendation and class coverage checks pass. In-game validation is pending.
