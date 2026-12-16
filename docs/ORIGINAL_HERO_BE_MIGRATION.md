# Original Hero Roster → BE Combat Migration

Branch: `v2-classic`  
Status: original APK source catalogs implemented; canonical roster read access exposed; persistence/acquisition/combat cutover in progress  
Scope: replace the prototype BE roster with the 97 original Học Viện Bá Vương heroes while retaining reusable combat-engine mechanics.

## Product rule — no legacy roster

The 19 `HeroTemplate` entries in `GameCatalog` (Kael, Aegis, Nova, etc.) are discarded BE prototype characters. They are **not** an alternate roster, aliases, skins, fallback heroes, or compatibility characters.

The final player-facing game must contain only the 97 original APK heroes. Remove all 19 prototypes from:
- player-owned hero records and starter teams;
- summon and faction-summon pools, conversion, faction shop and rewards;
- hero inventory, hero detail, codex, formation and battle/replay payloads;
- duplicate/fodder/partner checks, shards and all progression operations.

Do not map an old BE template code to an original hero. Do not reuse any old template's stats, skills, faction, role, rarity, progression rules or identity. The old visual mapping is not canonical data and must disappear from the battle path.

## Canonical identity

The only canonical identity is the original APK `originalHeroId`:
 
`originalHeroId → original modelId / selected skin → original skill IDs → verified combat definition → retained CombatEngine`

Source-backed resources currently available:
- `src/main/resources/static/classic/data/original-hero-source.json`: 97 original hero records, raw `TAB_Hero` fields, normal-attack/skill group IDs and linked `TAB_Skill` level rows.
- `src/main/resources/static/classic/data/original-hero-progression.json`: 97 hero progression records plus shared original attribute definitions, max-level and EXP tables.
- `OriginalHeroSourceCatalog`: validates and indexes all 97 records by original ID, preserves raw rows, exposes typed base profiles and original skill-level lookup.
- `OriginalHeroProgressionCatalog`: validates and exposes original star models, star progression, breakthroughs and shared progression tables.

Do not convert original heroes into legacy `HeroTemplate` objects. The typed base profile exposes source fields; it is not a fully calculated final combat stat block.

## Verified implementation state

- Original source catalog validates exactly 97 unique hero IDs, links normal attack/skill groups to source rows, and checks row shape, level ordering and source group IDs.
- Original progression catalog validates 97 hero progression records and the shared attribute/max-level/EXP tables.
- On 2026-12-16, `OriginalHeroSourceCatalog` gained `getAllBaseProfiles()` and `getOriginalHeroIds()`, returning the full canonical roster in stable source-table order. Commit: `cc9919c00342229678bc361e62963ebd92bfa685`.
- Added `OriginalHeroSourceCatalogTest` covering the 97 unique IDs, stable profile/ID ordering, Tohka's original ID and skill groups, the source skill operator index, defensive copies and unknown-ID rejection. Commit: `fc635c665db7b36e38a91e7aac3522ec9f246ea4`. No GitHub Actions push workflow was configured for this commit, so execution is not yet verified.
- The APK skill-script audit links 2,252 skill-level rows to the canonical roster. 1,716 linked rows contain script expressions, with 44 distinct operator IDs. The operator IDs are indexed only; they are not yet decoded into executable behavior.
- Two skill groups for Boss Guild (52512) and the normal-attack/skill-level gaps recorded in source data are explicit source exceptions. Do not fabricate missing rows.
- On 2026-12-16, `HeroInstance` gained nullable `originalHeroId` mapped to `original_hero_id`. The old `templateCode` column/accessors remain deprecated for staged deployment; no legacy code is mapped to an original ID. Commit: `39a1e2fb7bb83dbe4ca54db96b1eb88001e967ce`.
- `HeroInstanceRepository` gained lookups by `(playerId, originalHeroId)`, existence checks and a canonical-ID ordered query. Legacy `templateCode` query methods remain deprecated until all consumers are migrated. Commit: `5625a65610203c6af8972e1e4b593ffcb3481e5f`.
- This is an additive schema step only. New code has not yet been switched to create original-ID instances; existing bootstrap/acquisition paths still create prototype records.
- Added `OriginalHeroCollectionService` and `GET /api/original-heroes/collection`: returns the full 97-entry source catalog annotated with ownership only when a player instance has a matching `originalHeroId`. Prototype `templateCode` values are explicitly ignored. Commits: `fe2c169b3750abb0075f3467966730d6b88531a7`, `a771173c6f948c1550d1ab5258cc830c38c82d2d`, `f2be1bc76391d9c2230d5929c29b98476577dca3`.
- Classic frontend now loads its 97-hero bag from the collection API, displays original-ID ownership counts and owned-instance badges, and has a dedicated `GameApi.getOriginalHeroCollection()` client method. Commits: `882593fe53e5921866cb9db6fed1205d3fd9171c`, `fef4c1e73c25713bd378b5739a98f3a18a8bfffa`, `787b0c226fa14ddaa8c12f163a98f737ae528166`, `3557ad78af9af07a150d4991e16fdfea23a448fc`.
- Updated the existing catalog API test to account for the controller's collection-service dependency. Commit: `dfac39b4efdb8d75f9caf06b93acc7e15f94bb9e`.
- `PlayerBootstrapService` still creates four prototype heroes: `SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`.
- `SummonService` and `FactionSummonService` still use `GameCatalog` and legacy `HeroTemplate` records.
- `HeroService` has extensive `templateCode` dependencies in duplicate/fodder/partner checks, codex, shard conversion, dismantle/return and DTO construction.
- `CombatTeamBuilderService` still resolves heroes through `catalog.getHero(templateCode)`; template faction/role/stats feed team aura, stat calculation and `CombatUnit`.
- `CombatUnit` and `BattleUnitSnapshotDto` still snapshot the legacy template identity. `battle.js` still selects Spine from `templateCode` / role via `hero-map.js`.
- The existing combat engine can be retained as a mechanics/runtime layer, but its current production input contract is coupled to legacy template data. Original descriptions alone do not supply all structured target types, coefficients, cooldowns, status effects and passive triggers.

## Persistence policy — no legacy compatibility roster

Existing development/test saves that contain only legacy `templateCode` values must not be silently converted using the old visual map. They must be discarded/reset as part of the roster cutover, or handled by a separately approved one-time reset procedure. No old hero should remain playable merely to preserve an old save.

Before cutover, inspect the actual database and identify dependent rows referencing `hero_instances.id` (formation, equipment, talents, sigils, relics, etc.). The reset must remove dependent test data in a safe order and preserve unrelated account/profile data only where it does not retain old hero identities. Do not execute a destructive production reset automatically.

The project currently uses `spring.jpa.hibernate.ddl-auto=update` and has no Flyway/Liquibase SQL migration directory. Schema changes therefore need explicit review and tests; do not assume that adding a nullable field completes the data migration.

## Implementation plan

### 1. Canonical source and combat-data audit
1. Keep the original catalogs keyed by `originalHeroId`; validate all 97 IDs and model/skill/progression references.
2. Recover combat formulas and behavior from original APK data/scripts wherever available.
3. Record missing mechanics and provenance per hero/skill. Never invent original values from legacy BE templates.

### 2. Replace persistence and identity
1. Change `HeroInstance` identity from `templateCode` to `originalHeroId`; add only the minimum source-backed fields required by original progression.
2. Define and test a one-time dev/test save reset for old prototype hero records and dependent hero-owned rows.
3. Replace all identity-sensitive `HeroService` logic with original IDs.
4. Remove legacy codex codes and any player-facing prototype references.

### 3. Replace acquisition and bootstrap
1. Derive summon pools and faction rules from original catalog fields (quality, race, core-hero flag and source-backed rates).
2. Replace the starter squad only after the original APK's starter/progression source is confirmed. Do not guess four starter IDs.
3. Replace faction conversion/shop eligibility with original-ID rules.

### 4. Adapt the retained combat engine
1. Introduce a combat-definition adapter keyed by `originalHeroId`.
2. Keep turn order, target selection framework, damage pipeline, status engine, replay events and battle lifecycle where compatible.
3. Build battle snapshots with `originalHeroId`, `modelId`, original name and verified combat configuration.
4. Extend the engine only where an original mechanic requires it; do not use the 19 prototype definitions as the source for any original hero.

### 5. Remove old roster and verify end-to-end
1. Delete the 19 prototype hero definitions and remove their production references after all consumers are migrated.
2. Remove `hero-map.js` template-code mappings and role fallbacks from battle rendering; render from the snapshot's explicit model ID.
3. Test bootstrap → summon → owned hero → detail → formation → battle → replay, plus upgrade/awakening/fodder/codex/shop.
4. Verify no legacy template codes appear in production catalog, persisted player heroes, API responses or UI.

## Current next implementation slice

The canonical 97-hero collection and original-ID ownership remain separate from the retired prototype roster. The statements in this paragraph describe the migration state at the time it was first recorded; sections 9–11 supersede its formation/combat status. Before altering/removing the legacy non-null `templateCode` column or resetting data, map all hero-owned dependent rows and the current dev database reset boundary.


### 6. Current implementation progress — source-backed progression UI

- Added a classic client API call to `GET /api/original-hero-progression/heroes/{originalHeroId}`.
- The original hero detail overlay now loads the matching APK progression record and displays the original star-model max levels, base attribute values and breakthrough max levels/multipliers. The UI reads only the original progression catalog; it does not call legacy `HeroService` or infer progression from prototype stars/tiers.
- Source check of `TAB_RookieGuide_1.lua`: tutorial highlight IDs `11052`, `22011`, `11014` and `33009` are not members of the canonical 97-hero catalog. They are guide UI references, not evidence of starter grants. `TAB_FirstFightHero_1.lua` contains scripted battle ConfigIds, not player acquisition records. Therefore neither table is used to invent a starter squad.
- Starter acquisition remains blocked on locating a genuine original grant/reward source table or a verified account bootstrap sequence. Do not substitute the four prototype heroes or promote tutorial highlight IDs into the 97-hero roster.


### 7. Canonical identity in legacy hero responses

- `HeroDto` now exposes nullable `originalHeroId`, populated directly from `HeroInstance.originalHeroId`. Consumers can identify canonical ownership without parsing a prototype `templateCode`.
- `templateCode` remains present only as a deprecated transition field for existing prototype endpoints. It is not a mapping from a prototype hero to any of the 97 original heroes.
- This is an identity bridge only: the existing `HeroService` stat, faction, skill, awakening, and return calculations still use `HeroTemplate`. Do not treat this DTO addition as completion of the canonical upgrade/awakening migration. Those mechanics must be replaced with original source progression and skill definitions before canonical instances are routed through those actions.


### 8. Owned-instance progression bridge (read-only)

- `OriginalHeroInstanceProgressionService` resolves a player's `HeroInstance` by instance ID and player ID, then requires a non-null `originalHeroId`.
- `GET /api/original-hero-progression/instances/{heroInstanceId}` returns the exact star model, star progression and breakthrough rows associated with that owned canonical instance.
- Legacy instances without `originalHeroId` return HTTP 409. Unknown or non-owned instance IDs return HTTP 404. There is deliberately no fallback through `templateCode`.
- This endpoint is read-only. It does not spend items, update level/stars/breakthrough, or calculate combat stats. Mutation is still blocked until the original APK's consume requirements and attribute formulas are decoded and connected to canonical inventory/resource ownership.

### 9. Canonical identity in formation persistence (staged)

- Added nullable `formation_slots.original_hero_instance_id` alongside the legacy `hero_instance_id`; the new column stores only an owned `OriginalHeroInstance.id`, never an APK hero ID or prototype template code.
- Added `GET/PUT /api/original-heroes/formation`. The write path validates ownership against `OriginalHeroInstanceRepository`, rejects duplicate instances/slots, requires at least one deployed hero, and clears legacy slot references when a canonical lineup is saved.
- The legacy `PUT /api/formation` path clears the canonical reference when it writes a prototype lineup, preventing both identity systems from occupying the same slot.
- Added classic API client methods for the canonical formation endpoints.
- At the time this section was written, this was only a persistence/API bridge. See section 11 for the later first playable combat bridge, which now consumes these canonical slot references.
- Schema change is additive; no existing player data is deleted or converted.

### 10. Source-backed combat profile layer (staged)

- Added a read-only combat profile model for all 97 original heroes, including exact base/star/breakthrough rows, normal-attack TAB_Skill row, and unlocked skill slots with original group/reference IDs and script/operator data.
- Added `GET /api/original-heroes/combat-profiles`, `GET /api/original-heroes/{id}/combat-profile`, and `GET /api/original-heroes/combat-profiles/instances/{instanceId}`. The instance endpoint enforces ownership.
- Locked skills remain represented as locked slots; the API does not silently grant skills that the original star progression has not unlocked.
- At the time this section was written, combat simulation was not switched over. See section 11 for the later basic-attack-only bridge; full source skill execution still requires verified operator semantics.

## Guardrails

- Work only on `v2-classic`; never commit this work to `master`.
- The 97 original APK heroes are the only final roster.
- The 19 prototype BE heroes are retired, not retained as a compatibility roster.
- Never infer original identity from the old visual mapping.
- Never copy prototype stats/skills/progression to original heroes.
- Never fabricate missing original combat data.
- Retain only combat-engine mechanics that can be fed by verified original definitions.

### 11. First playable canonical campaign combat slice

- `CombatTeamBuilderService.buildActiveFormationTeam` now detects `formation_slots.original_hero_instance_id` and builds the player team from owned `OriginalHeroInstance` records plus the source-backed original combat profile. It rejects mixed canonical/prototype references and excludes the two catalogued NPC/placeholder entries.
- The temporary combat carrier uses the original source name, normal-attack name, source initial attributes (IDs 2/3/4/5, 105/106) and exact `sanim_<modelId>` asset key. It does not resolve a player hero through `GameCatalog` or copy a prototype hero's active/passive skills.
- Until the APK script operators are decoded, canonical units execute basic attacks only. Active/ultimate slots are intentionally unreachable rather than populated with guessed prototype effects. Prototype faction counters/aura and Duel Disk are disabled for this bridge.
- The source `u_InitialAttribute` values are used as the current temporary combat baseline. Original level-growth, star/breakthrough multipliers, equipment, faction rules, passives and script effects are not yet applied. The bridge is playable, not source-accurate progression/combat parity.
- `UILine` now reads owned original instances and persists `originalHeroInstanceId` through the canonical formation API. `UIHook` idle formation and `UIFight` battle replay load the exact Spine model from the battle snapshot asset key.
- The summon screen exposes only the verified fixed tutorial first summon: Angewomon / original hero ID 12516, only when no original hero is owned. Random summon buttons remain disabled until drop pools, rates, pity and bonus rules are implemented from source evidence.
- After claiming that first summon, the intended smoke path is: Summon → Bày Trận → save at least one canonical hero → Ra Trận → challenge campaign stage 1. CI is tracked per commit and must be green before deployment.
- This is deliberately a narrow first step. Do not call the 95 playable heroes fully combat-ready until source progression formulas, skill operators, original faction rules and enemy roster have been migrated and tested.