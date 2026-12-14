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

## Sources

- [Wowhead Forever launch guide compendium](https://www.wowhead.com/forever/news/every-guide-youll-need-for-launch-the-wow-forever-guide-compendium-383727)
- [Wowhead Forever PvP ranks, vendors, battlegrounds and quests](https://www.wowhead.com/forever/guide/pvp-overview-ranking-rewards)
- [Blizzard Forever PvP progression and rank rewards](https://worldofwarcraft.blizzard.com/en-us/news/24303316)
- [Forever client PvP renown identifiers](https://daybreakforever.com/discoveries)
- [Forever client major faction API](https://wowaddons.gg/forever-api/C_MajorFactions)
- [Wowhead Forever riding trainers and mount requirements](https://www.wowhead.com/forever/guide/unlocking-riding-skill-mounts)
- [Blizzard Forever Legacy System](https://worldofwarcraft.blizzard.com/en-us/news/24307383)
- [Wowhead mount and collection catalog](https://www.wowhead.com/forever/guide/collections/mounts-locations-appearances)
