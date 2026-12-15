# SimGearForever equipment API proposal

## Installed source audit

Audited SimGearForever **0.22.0**, Forever interface **16001**. The addon uses the private addon namespace (`local addonName, ns = ...` in `Core.lua`). Its installed Lua files contain no `SimGearForeverAPI`, `GetDungeonEvaluation`, or dungeon evaluation callback export. `/sgf` is a UI entry point. ForeverCoaching already feature-detects a version-1 dungeon contract with `GetDungeonEvaluation({key,name,journalName,aliases})` and an optional `RegisterDungeonEvaluationCallback(fn)`. This installed SimGearForever build does not publish that contract.

| Area | Available internally in 0.22.0 | Work needed for the public contract |
|---|---|---|
| Current profile and scoring | `Spec.infer`, `Spec.scoring`, `Context.list`, equipped items, own copies, faction, profession and weapon eligibility, actual or assumed cap inputs. `Advisor.top`, `rankList`, `scoreItem` and `wornTotal` support comparisons. | Publish a detached, revisioned character snapshot with effective model, build identity, restrictions, per-slot coverage and comparison evidence. Establish explicit precedence for consumer filters versus panel settings. |
| Outfits | `BestPanel` uses resumable `bestRowsJob/Step`. It supports a pre-raid filter. `Advisor.outfitOf` takes ranked slot picks and scores the resulting outfit with modeled cap and set effects. It handles paired slots, known unique conflicts and two-hand/off-hand exclusion. | Run jobs independently of the visible panel. Export explicit phase scopes and valid outfit alternatives. The existing row-pick routine is a heuristic. Multiple configuration search and proof of optimum require additional work. |
| Ownership | `Owned.of` distinguishes equipped, bags, bank snapshot and eligible alt evidence. Bank reads are persisted as item IDs/counts with a date. `Context.list` supplies owned random-suffix copies for scoring. | Publish variant-aware availability and freshness by location. A bank snapshot alone cannot confirm enchants, suffixes or current possession. Avoid exposing alt names and bag coordinates. |
| Sources and opportunities | `Advisor.usableSources`, `sourcesAt`, `standingFor`, `repMissing`, `Data.lua` item datasets and `Dungeons.index/drops/rankJob/rankStep` supply internal source and opportunity data. `Dungeons.tally` aggregates the best gain per slot family, including a combined weapon family. | Return normalized acquisition IDs and requirements where verified. A dungeon tally is a ranking hint and cannot be summed as an outfit gain. Validate source coverage separately for dungeon wings, raids, quest rewards, reputation, PvP, currency and crafting. |
| Enchants and gear legality | `Enchants.forSlot`, `enchantOfLink`, `yours`, `Score.uniqueClash`, set metadata in `Data.lua`, and outfit comparison in `Advisor.lua`. | Return actual enchant, compatibility, ranked options and source evidence. Report unknown legality, missing set/proc modeling and unconfirmed effects explicitly. |

## Proposed public surface

Use plain Lua functions on `_G.SimGearForeverAPI`. Keep any existing version-1 dungeon exports independent. API methods return plain detached data, with no private namespace objects, client secrets or UI frame dependencies.

```lua
local api = _G.SimGearForeverAPI

api.GetEquipmentCapabilities() --> capabilities
api.GetCachedEquipmentPlan(request) --> result
api.RequestEquipmentPlan(request, function(requestID, result) end) --> requestID | nil, errorCode | nil
api.CancelEquipmentRequest(requestID) --> boolean
api.RegisterEquipmentInvalidation(function(event) end) --> subscriptionID
api.UnregisterEquipmentInvalidation(subscriptionID) --> boolean
```

`capabilities` contains `equipmentPlanVersion=1`, `providerVersion`, `gameBuild`, `catalogRevision`, supported `profiles`, `phaseIDs`, `sourceKinds`, and `limits={alternativesPerSlot, outfitsPerProfile, candidateIDs}`. ForeverCoaching feature-detects all requested capabilities and accepts additive fields. An unsupported request version returns `nil,"unsupported_version"` without queuing.

```lua
request = {
    apiVersion = 1,
    subject = "player",
    profiles = {"current", "preRaid", "phase"}, -- any subset
    phaseID = nil,                             -- nil = provider's current Forever phase
    specID = nil,                              -- nil = effective active profile
    buildKey = nil,                            -- optional provider-issued build identifier
    weaponStyle = "any",                       -- any | twoHand | dualWield | oneHandShield
    allowedSources = nil,                      -- nil = provider defaults; empty = no acquisition sources
    alternativesPerSlot = 3,
    outfitsPerProfile = 2,
    candidateItemIDs = {},                     -- optional bounded comparison requests
    include = {owned = true, sources = true, enchants = true, activities = true},
}
```

In version 1 the subject is the logged-in character at their actual level. `preRaid` and `phase` describe source eligibility rather than changing the character's level. Version 1 accepts any class and specialization the provider supports at levels 1–60. Missing weights or phase coverage produce explicit partial or unavailable results. A different spec/build request must resolve to a provider context or fail with `unknown_profile`, without silently borrowing active-spec values. UI view changes alone should not affect a request with explicit filters.

All keys and tokens are case-sensitive. Request and subscription IDs are opaque and valid only for the current client session. Invalid inputs return `invalid_request`. Requests above configured limits return `limit_exceeded` and can be retried with smaller inputs. A successful registration returns a single subscription ID. Repeated cancellation or unregistration returns false. Use string source and model IDs, numeric WoW item and inventory slot IDs, and server-epoch seconds for timestamps when available.

## Result envelope and records

`?` denotes an optional field. Empty arrays with complete coverage mean the provider checked and found none. Omitted arrays or explicit unknown coverage indicate insufficient evidence.

```text
Result = {
  apiVersion, providerVersion, gameBuild, catalogRevision, requestKey,
  state: ready | partial | pending | unavailable,
  reason?: cache_miss | combat | item_data | class_data | unknown_profile |
           unsupported_phase | restricted | stale | provider_error,
  revision, contextKey?, generatedAt?, missingEvidence?: EvidenceIssue[],
  context?: { classToken, specID, buildKey, role, level, faction, raceToken?,
              identityBasis, talentRanksBySpellID?, weaponStyle, phaseID?,
              model: { id, revision, kind, metric, weightSource?, assumptions[] } },
  equipped?: ItemInstance[], owned?: Ownership[],
  profiles?: map<ProfileName, {
    coverageBySlot: map<InventorySlotID, complete | partial | unknown | not_applicable>,
    wornScore?: number, outfits: Outfit[], alternativesBySlot: map<InventorySlotID, Candidate[]>
  }>,
  items?: map<ItemID, { name?, quality?, icon?, requiredLevel?, uniqueGroupID?, uniqueLimit?, setID? }>,
  sources?: map<ItemID, AcquisitionPath[]>, activities?: Activity[], enchants?: EnchantResult[]
}

ItemInstance = { instanceKey, itemID, slotID?, suffixID?, permanentEnchantID?, link? }
Ownership = { itemID, instanceKey?, count?, location: equipped | bags | bank | alt,
              confidence: live | snapshot | unknown, observedAt?, accessibleNow? }
Outfit = { outfitID, exclusiveGroupID?, selection: best_known | optimized,
           slots: map<InventorySlotID, ItemInstance>, comparison: Comparison,
           legality: valid | invalid | unknown, restrictions: Requirement[],
           sets: { setID, pieces, thresholds: { pieces, active, modeled }[] }[],
           missing: { slotID, itemID, quantity, ownership: owned | missing | unknown }[] }
Candidate = { itemID, instanceKey?, slotID, referenceOutfitID?, resultingOutfitID?,
              pairedChanges: { slotID, itemID?, remove? }[],
              comparison: Comparison, eligibility: eligible | blocked | unknown,
              evidence: EvidenceIssue[], sourceIDs: string[] }
Comparison = { modelID, metric, baselineScore?, candidateScore?, delta?, relativeRatio?,
               confidence: confirmed | estimated | unknown, unmodeledEffects: string[] }
AcquisitionPath = { sourceID, kind, itemID, itemQuantity, phaseID?, location?,
                    instanceKey?, instanceID?, wingID?, encounterID?, npcID?, questID?, recipeID?,
                    requirements: Requirement[], costs: ResourceAmount[], provenance,
                    verification: verified | inferred | unknown }
Requirement = { kind, id?, threshold?, current?, unit?,
                state: satisfied | unsatisfied | unknown }
ResourceAmount = { kind: money | currency | item, id?, amount, discountBasis? }
Activity = { activityID, kind, instanceKey?, encounterID?, difficultyID?, sourceIDs: string[],
             candidateItemIDs: number[], eligibility, evidence: EvidenceIssue[] }
EnchantResult = { slotID, currentEnchantID?, state: missing | applied | unknown | not_applicable,
                  options: { enchantID, spellID?, itemID?, sourceIDs: string[],
                             eligibility, comparison: Comparison }[] }
EvidenceIssue = { code, slotID?, itemID?, sourceID? }
```

Use inventory position IDs so rings, trinkets, and weapon hands remain distinct. An `instanceKey` is an opaque key scoped to the snapshot. Candidate comparisons refer to a complete, legal resulting configuration whenever the calculation relies on a paired slot or set. An owned item that is outside the chosen configuration can be offered for an equip comparison. Do not treat it as an acquisition goal. `relativeRatio` is a fraction relative to the stated baseline and exists only when that baseline is positive and comparable. Publish weight points or the actual modeled metric. Reserve DPS/HPS labels for models producing that metric. Source kinds are `dungeon`, `raid`, `quest`, `reputation`, `pvp`, `currency`, `crafted`, `world_drop`, `auction_house`, and `vendor`. Resource costs are copper or integer item/currency quantities. Market prices stay unknown unless time-stamped evidence is available.

## Async, cache and invalidation

- **Cache lookup** is immediate and does no scanning, addon loading or scoring. A miss returns `pending/cache_miss`. A stale result cannot return `ready` for current decisions. Return a detached snapshot so a caller cannot mutate shared state.
- **Requests** queue only. Deliver one terminal `ready`, `partial` or `unavailable` callback asynchronously, including on cache hits. Cancellation detaches that callback. Coalesce identical requests, bound the queue and cache, and limit work to a small configurable per-frame budget. Pause scanning, lazy class loads, scoring and publication during combat, then resume on `PLAYER_REGEN_ENABLED`. Owners of callbacks should protect consumers from reentrancy and isolate callback errors.
- **Cache key** includes normalized options, player/session scope, equipment and ownership revisions, build/level/faction/profession and weapon-skill revisions, scoring model, game build, catalog revision and phase. Source eligibility dependencies include quests, reputation, and lockouts when evaluated. Currency and gold can remain ForeverCoaching inputs to avoid rescoring when a balance alone changes.
- **Invalidation** calls each subscriber with `{apiVersion=1, revision, contextKey?, changed={reasons...}}`. Reason tokens are `equipment`, `ownership`, `bank`, `talents`, `specialization`, `level`, `skills`, `profession`, `itemData`, `quest`, `reputation`, `lockout`, `model`, `catalog`, `phase`, and `settings`. Coalesce bursts. Revalidate the input revision before publishing queued results. On mismatch, restart within the queue budget or return `unavailable/stale` so the consumer can re-request.

## Suggested acceptance cases

The Covrig live report exposed two additional consumer requirements. Add `currencyCoverage?: map<CurrencyID, complete | partial | unknown>` to the result, scoped to the requested profile and eligible acquisition sources. ForeverCoaching must not treat a zero known reserve as verified surplus when this field is partial or absent. For enchant options, include a complete comparison baseline for the currently applied permanent enchant, and return source-specific requirements (quest, reputation, recipe and material IDs where known) rather than assuming every option is a trade enchant.

Check a low-level character before weapon proficiency, a level-60 character with two equipped rings and trinkets, a two-handed versus dual-wield comparison, a unique-equipped clash, and a swap that loses a set threshold. Compare the public scores with the installed addon panels using the same model and filters. Check an owned suffix variant, closed-bank evidence, missing phase coverage, a source catalog miss, and deferred/cancelled requests during combat. Confirm that a simulated score cannot accidentally become an advertised DPS change and that zero verified opportunities never stands in for missing coverage.
