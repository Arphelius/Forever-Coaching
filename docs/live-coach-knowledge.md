# Live Coach knowledge integration

The Master Index and its 14 modules remain the research sources. Their listed hashes were verified. All 14 modules carry `runtimeApproved: false`. Treat that flag as a gate on wholesale import. The small runtime catalog accepts individually corroborated facts with explicit fields and game provenance.

| Module | Runtime use and outstanding evidence |
|---|---|
| 1 Foundations | Per-evaluation character evidence with explicit unknown handling. Account Legacy is a separate unknown state. A complete inventory of relevant goals is still needed for a verified Journey Complete result. |
| 2 Dungeons | Existing level filters, artwork, journal navigation and gear/quest opportunities. Weekly objectives can keep a dungeon relevant after its currency goal is funded. Conflicting ranges and missing quest prerequisites remain research. |
| 3 Currencies | Reals amount and cap read from the client. The selected empty-slot relic target costs 50 Reals. Purchase replaces earning at 50. Per-boss claims remain manual because the client evidence used here cannot prove looting. |
| 4 Reputation | The existing curated reward paths use readable standing, thresholds and ownership. Broad faction inventories, gains, caps and turn-in timing remain unaudited. |
| 5 Equipment | Existing version-gated SimGearForever dungeon evaluation and conservative curated fallback. No independent gear scoring or complete second- and third-best catalog. |
| 6 Enchantments | Existing individual eligible equipped-slot checks. No new enchant ranking, replacement evaluation or unverified pricing. |
| 7 Questlines | Existing curated quest chains and journal pathways. The snapshot distinguishes active, ready, completed and unknown for tracked objectives. No speculative prerequisites or Questie data imports. |
| 8 PvP | Shared currency, quest, equipment, money and standing facts feed existing PvP objectives. Later season quests, caps and unverified reward costs remain research. |
| 9 Economy | Shared gold and character identity feed existing riding guidance. Price conflicts and mount-discount eligibility still require live checks. No Auction House estimates. |
| 10 Professions | Existing profession progression cards and recipe/material guidance remain available. Full recipe and gathering coverage remains open. |
| 11 Leveling | Existing zone and faction hints remain in use. Full race-specific quest hubs and prerequisite routing remain open. |
| 12 Legacy | Account state is kept separate from Journey Points. No runtime challenge IDs, criteria or perk ranks imported. |
| 13 Class training | Existing trainer/companion workflow. Complete class acquisition paths and off-trainer rank discovery still require verified inputs. |
| 14 Encounter coaching | Research only for this pass. Existing Optimization navigation remains available. No mechanic ingestion or changes to combat recording or My Logs. |

The runtime snapshot is discarded after each roadmap evaluation. Lazy reads are memoized for that evaluation only, including unavailable results. Existing refresh events, character preferences and goal history continue to own persistence. Event-triggered refreshes defer during combat and resume on `PLAYER_REGEN_ENABLED`. The current pass does not backfill an exhaustive history.

Existing companion contracts remain in place. ForeverDungeonJournal supplies journal navigation and existing quest/artwork paths, while SimGearForever's versioned dungeon evaluation remains authoritative where available. The project still needs evidence of supported contracts before importing data from Questie, AtlasLoot, What's Training?, LittleWigs, BigWigs, DBM or Details. Existing navigation to a companion is independent of permission to read its data.

Sources for the promoted Reals price and vendor: [Wowhead Forever currency guide](https://www.wowhead.com/forever/guide/currency/tarnished-undermine-real-overview) and [Pix Xizzix vendor inventory](https://forever-tavern.com/npcs/classic/227853-pix-xizzix/). The [WoW API index](https://warcraft.wiki.gg/wiki/Wow_API) documents the client API family. The presence and readable return values of individual functions still depend on the Forever client and character state.

## Live checks

1. Restart the client to load the new Lua file from the manifest. Open **My Journey → Next Steps** and test `/fcnext`.
2. With a level 60 Enhancement Shaman, an empty relic slot and no owned Totem of the Maelstrom, check the objectives below 50 Reals and at 50 Reals. At 50 the coach should offer purchase and retire the currency-run reason.
3. With the Blackrock weekly active, compare the unfinished boss documents listed in your quest log to the dungeon actions. Turning in the weekly should retire its remaining reason.
4. Repeat with SimGearForever disabled. Check that unavailable gear information neither appears as confirmed zero upgrades nor triggers Journey Complete.
5. Hide one dungeon and one profession card, reload, and confirm the preferences are still recoverable in Hidden Items. Compare Journey Points before and after.

## Equipment-target foundation

The full Next Steps roadmap resolves curated equipment targets before evaluating their acquisition activities. The initial targets are Heart of Wyrmthalak, Totem of the Maelstrom, Don Julio’s Band and The Unstoppable Force. Their existing dungeon, currency and faction-specific vendor routes consume the same ownership and slot evidence. An empty applicable slot can justify a target. A filled slot needs comparison evidence, so the curated evaluator does not recommend replacements or rank complete sets.

The currency budget reserves expected costs in priority order, deduplicates items, and supports exclusive target groups. Only the relic is wired into the live Reals budget so far. Hidden relic goals do not create an earning recommendation. Reputation vendor goals stay active through the standing and funding requirements. Once standing is met, the gold shortfall uses the catalog price before discounts.

SimGearForever 0.22.0 was inspected locally. Its private scoring, ownership, talent-specific weights and Best at 60 panel do not establish a public, versioned outfit-planning contract. The existing versioned dungeon evaluation remains usable on versions that publish it. Full replacement recommendations need a supported result including the character/spec/build identity, equipped and owned IDs, valid outfit alternatives, item comparisons and their provenance. The existing integration does not make these results available for every slot.

Run `/fcnextdebug` out of combat to see the initial equipment target decisions and acquisition sources. Live gear, price and reputation values still need in-game verification. Optional crate spending and the gold-farming catalog are pending confirmed costs, loot, eligibility and suitable verified strategies.

## Master Index v2 expansion

The hashes in Master Index v2 match all 17 research files. Module 15 informs the two-target Reals budget for Enhancement, with the relic before the optional Adaptive Combat Assistant. The latter is eligible for a spare trinket slot only when Heart of Wyrmthalak is already equipped or both trinket slots are empty. This prevents budgeting both targets for the same single opening. Module 17 informs grouping of Reals, the weekly boss objective, and supported dungeon loot on the same eligible dungeon card. The weekly reason survives a manually checked daily reward.

Module 16 informs the opt-in crate path. Use `/fcnextreals gear`, `/fcnextreals crates`, or `/fcnextreals both`. The latter reserves the known gear costs before spending surplus. This is a market-dependent material activity with variable contents. The vendor price is five Reals, and the December 11 changes include raid herbs, Dark Rune and Death Lotus. [Forever vendor inventory](https://wowfwiki.com/wiki/Pix_Xizzix) · [Blizzard hotfix](https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-11-2026/2403040/)

The proposed additional outfit API is a versioned `GetEquipmentPlan(request)` with a readiness state, per-slot coverage, mutually exclusive valid outfit configurations, evaluated item comparisons, and typed source IDs for acquisition paths. The returned comparisons need to account for item-instance identity, talents, set bonuses, slot restrictions and current phase. A companion invalidation event or callback must signal changes to owned items, the active build, equipped items or catalog readiness. Existing versioned dungeon evaluation remains independently supported. No private companion tables are read by this implementation.

Open gaps include phase BiS for every spec, equipped replacement comparisons, crafted-material and market strategies, reputation reward coverage outside the curated examples, and certification of Journey Complete. The research-only parts of Modules 15–17 remain unpromoted.

## Activity planning coverage

Active, unfinished Horde Onyxia dungeon steps use the existing attunement records and join the matching Blackrock Spire wing. A step ready for turn-in becomes its own action. Journal quests with confirmed pickup eligibility can add a preparation line with the journal's pickup location. Starts inside the instance and item-start quests stay in their quest guidance. Daily Reals can share the card without owning the attunement or preparation data. Alterac Valley equipment with a shared faction and standing target uses one earning activity and continues to evaluate ownership for each reward separately.

Module 16 contains 38 research entries. The crate, skinning, and fishing entries have scoped runtime routes. The other entries need the following evidence before they can become personalized actions:

- Quest rewards, low-level humanoids, herbalism, mining, thorium and endgame herbs need confirmed character eligibility, exact targets and safe access for the recommended route.
- Devilsaur, satyr, troll, creator troll test, Maraudon, Burning Steppes, Mount Hyjal, Silithus, Winterfall Firewater, The Beast, Death Lotus, Hyjal herbs, Living Essence and Darkmoon cards need source, route, access or readiness evidence for the intended character.
- Waylaid Crates, craftsman writs and Pristine Scale need verified turn-in or purchase requirements and rewards.
- Alchemy, Blacksmithing, Leatherworking, Tailoring, Enchanting, Engineering, Cooking, First Aid, Arcanite, Legionite, Mooncloth and Salt Shaker need recipe ownership, actual input costs and reliable sale evidence before ranking a profitable craft.

Raid, Legacy, battleground, profession and outdoor goals still use their existing providers and eligibility rules. Full prerequisite graphs, profession and Legacy goals attached to dungeon wings, and public SimGearForever equipment recommendations remain incomplete.
