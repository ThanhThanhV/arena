# Original Hero Roster → BE Combat Migration

Branch: `v2-classic`  
Status: canonical catalog implemented; gameplay migration in progress  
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

The original catalog is the only source of hero identity:

`originalHeroId → original modelId / selected skin → original skill IDs → verified combat definition → retained CombatEngine`

The 97-entry source file is `src/main/resources/static/classic/data/hero-catalog.json`. Its entries contain original IDs/names, race/type, quality, initial stars, sequence, core-hero flag, model/skin availability and skill IDs/descriptions. The backend `OriginalHeroCatalog` loads and validates all 97 unique IDs. It deliberately does not turn original heroes into legacy `HeroTemplate` objects.

## Verified implementation state

- `OriginalHeroCatalog` and `OriginalHeroCatalogTest` are implemented; test coverage checks the 97 count, Tohka's source ID/model/skills, unknown IDs and defensive copies.
- 95/97 heroes have Spine. Boss Guild (52512) and Gojo Satoru (52517) require explicit non-Spine presentation fallbacks.
- `HeroInstance` still persists only `templateCode`; no `originalHeroId` exists yet.
- `PlayerBootstrapService` still creates four prototype heroes: `SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`.
- `SummonService` and `FactionSummonService` still use `GameCatalog` and legacy `HeroTemplate` records.
- `HeroService` has extensive `templateCode` dependencies in duplicate/fodder/partner checks, codex, shard conversion, dismantle/return and DTO construction.
- `CombatTeamBuilderService` still resolves heroes through `catalog.getHero(templateCode)`; template faction/role/stats feed team aura, stat calculation and `CombatUnit`.
- `CombatUnit` and `BattleUnitSnapshotDto` still snapshot the legacy template identity. `battle.js` still selects Spine from `templateCode` / role via `hero-map.js`.
- The existing combat engine can be retained as a mechanics/runtime layer, but its current production input contract is coupled to legacy template data. The original catalog's descriptions alone do not supply all structured target types, coefficients, cooldowns, status effects and passive triggers.

## Persistence policy — no legacy compatibility roster

Existing development/test saves that contain only legacy `templateCode` values must not be silently converted using the old visual map. They must be discarded/reset as part of the roster cutover, or handled by a separately approved one-time reset procedure. No old hero should remain playable merely to preserve an old save.

Before cutover, inspect the actual database and identify dependent rows referencing `hero_instances.id` (formation, equipment, talents, sigils, relics, etc.). The reset must remove dependent test data in a safe order and preserve unrelated account/profile data only where it does not retain old hero identities. Do not execute a destructive production reset automatically.

The project currently uses `spring.jpa.hibernate.ddl-auto=update` and has no Flyway/Liquibase SQL migration directory. Schema changes therefore need explicit review and tests; do not assume that adding a nullable field completes the data migration.

## Implementation plan

### 1. Canonical source and combat-data audit
1. Keep the original catalog keyed by `originalHeroId`; validate all 97 IDs and model/skill references.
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

The catalog source and its integrity tests are complete. The next safe slice is to map every `HeroService` and repository dependency on `templateCode`, define the hero-owned dependent-row reset boundary, and establish original-ID DTO/contracts before replacing acquisition or combat. This avoids a partial cutover where old identities remain playable through a hidden service path.

## Guardrails

- Work only on `v2-classic`; never commit this work to `master`.
- The 97 original APK heroes are the only final roster.
- The 19 prototype BE heroes are retired, not retained as a compatibility roster.
- Never infer original identity from the old visual mapping.
- Never copy prototype stats/skills/progression to original heroes.
- Never fabricate missing original combat data.
- Retain only combat-engine mechanics that can be fed by verified original definitions.
