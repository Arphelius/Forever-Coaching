# Live Coach knowledge coverage

Catalog schema 1. Reviewed for WoW Forever 1.60.1 on 2026-12-14. The addon ships curated rules and can evaluate them offline. Source links are for reference.

| System | Live Coach coverage | Evidence and remaining work |
| --- | --- | --- |
| PvP rank and Honor | Reads rank and progress toward the next rank when the client exposes the PvP renown record. Uses the readable Honor balance and storage cap for a spend reminder. | The seasonal Rank Points ceiling and catch-up balance still need a verified live API. Honor storage and renown step thresholds are separate values. |
| Battlegrounds and seasonal quests | Four level-gated maps. Checks the active log for six verified Field of Honor quest IDs and distinguishes turn-in from unfinished objectives. | Map brackets are curated. Real-time queue eligibility, released quests outside the log, holidays and bonus schedules still need verified inputs. |
| PvP gear and vendors | Rank 2 Greater Insignia recommendation when the player can afford it, has an empty trinket slot, and does not already carry or bank it. Honor vendor guidance for both factions. | Full PvP gear, alternative PvE acquisition, specialization BiS, marks and token inventories, PvP talents, enchants, and consumable comparisons need curated data and evaluation support. The guide documents rank-gated upgrades and cosmetics for manual reference. |
| PvP reputations, mounts and cosmetics | Warsong reputation and its Exalted tabard goal for both factions. Other ranks and rewards are available in the linked PvP guide. | More faction rewards, mount ownership checks and actionable reputation thresholds need their own rules. |
| Riding and mounts | Level 40 and 60 training, class mount alternatives, and race-specific trainer locations when spell knowledge is readable. | A collectible ownership and eligibility catalog is still needed for mounts beyond training rewards. |
| Legacy and collectibles | Completionist focus links to account-wide Legacy challenge selection. Active Field of Honor challenges can enter the same roadmap. | The addon does not infer a player's exact Legacy points or unfinished Legacy challenges. Other collectible goals need verified collection IDs. |
| PvE zones, quests, raids and loot | Existing level bands, outdoor hubs, selected class and access quest chains, raid lockouts, and curated gear opportunities. | ForeverDungeonJournal can supply quest and encounter context. A compatible SimGearForever can supply dungeon upgrade results. Full loot, class reward and raid coverage remains open. |
| Professions and reputation | Professions focus surfaces one existing recipe, skill or profession recommendation in General. The detailed Professions tab remains available. Existing reputation and rare recipe checks still apply. | Profession recommendations rely on readable skill, recipe and bag data. Additional reputation-linked recipes and rewards need verification. |
| World bosses, outdoor and seasonal events, economy | Outdoor leveling hubs already use readable active quests. | World-boss timelines, seasonal objectives, live rewards, and gold-making profitability remain unverified. A source listing alone does not establish a current event or profitable craft. |

## Dynamic roadmap

The General page shows one priority objective and expandable groups. Pinning changes the order of eligible objectives and uses the existing per-character SavedVariables. Hide and Restore still control visibility independently.

- Daily Reals uses a curated dungeon list and the game’s daily reset timer. Runs appear for the tracked Enhancement relic when the currency is below its cost. Status is manually recorded for each dungeon and expires at the game reset. The addon cannot distinguish unlooted bosses, earlier loot and loot from a different source using a character currency balance alone. It does not infer a known unclaimed reward or guarantee a per-dungeon coin total.
- The verified Blackrock Legal Records weekly appears only while it is in the quest log. Readable quest completion distinguishes the run objectives from the hand-in. An unfinished weekly boss objective can be shown alongside the coin goal for its dungeon. Active class and attunement quests from the curated catalog supplement dungeon journal information.
- Missing enchantments are detected from equipped item links. Level-60 Enhancement has named suggestions for researched slots. Other specializations use existing guidance. Enchant quality comparisons and full acquisition and alternatives data remain incomplete.
- The Enhancement relic and curated battleground rewards only target empty applicable slots. A full best-in-slot comparison, including procs and set bonuses, still needs a compatible authoritative evaluation source. The coach shows a neutral no-action state when its evidence runs out, since coverage is insufficient to prove that all progression is complete.
- The current reset lists manually checked dungeon loot and previously watched goals with verified completion. Historical tracking of purchases and turns-ins starts after the addon first observes those goals. History keeps the most recent 30 verified accomplishments.
- Level 60 riding savings use the actual money balance and base training cost. Optional goals remain out of the primary recommendation until accepted. Auction House prices, full consumable and profession budgets, and profitable gold-per-hour estimates are outside the verified catalog.

### References

- [Wowhead Forever launch guide compendium](https://www.wowhead.com/forever/news/every-guide-youll-need-for-launch-the-wow-forever-guide-compendium-383727)
- [Wowhead Forever PvP ranks, vendors, battlegrounds and quests](https://www.wowhead.com/forever/guide/pvp-overview-ranking-rewards)
- [Blizzard Forever PvP progression and rank rewards](https://worldofwarcraft.blizzard.com/en-us/news/24303316)
- [Forever client PvP renown identifiers](https://daybreakforever.com/discoveries)
- [Forever client major faction API](https://wowaddons.gg/forever-api/C_MajorFactions)
- [Wowhead Forever riding trainers and mount requirements](https://www.wowhead.com/forever/guide/unlocking-riding-skill-mounts)
- [Blizzard Forever Legacy System](https://worldofwarcraft.blizzard.com/en-us/news/24307383)
- [Wowhead mount and collection catalog](https://www.wowhead.com/forever/guide/collections/mounts-locations-appearances)
- [Wowhead Forever Undermine Reals guide](https://www.wowhead.com/forever/guide/currency/tarnished-undermine-real-overview)
- [Wowhead Forever Blackrock Legal Records](https://www.wowhead.com/forever/quest=96075)
- [Wowhead Forever Enhancement enchant guide](https://www.wowhead.com/forever/guide/classes/shaman/enhancement/enchants-consumables-pve-dps)
