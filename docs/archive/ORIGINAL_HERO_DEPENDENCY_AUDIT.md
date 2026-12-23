# Original Hero Identity Dependency Audit

Branch: `v2-classic`  
Audit date: 2026-12-16  
Scope: trace the current legacy `templateCode` identity path before replacing it with the 97 APK `originalHeroId` identities.

## Finding

The current BE roster identity is not isolated to the catalog or renderer. `templateCode` is the primary key used by persistence, acquisition, duplicate/fodder rules, Codex, skins, combat team construction and battle snapshots. A frontend-only remap would leave legacy BE gameplay active behind original APK artwork.

## Verified dependency map

| Layer | File / symbol | Current coupling | Required target |
|---|---|---|---|
| Persistence | `domain/entity/HeroInstance.java` | Non-null `templateCode`; no original ID | Persist `originalHeroId` as canonical identity; remove `templateCode` after all consumers migrate |
| Repository | `repository/HeroInstanceRepository.java` | `findByPlayerIdAndTemplateCodeOrderByIdAsc`, `existsByPlayerIdAndTemplateCode` | Queries by `originalHeroId` |
| Bootstrap | `service/PlayerBootstrapService.java:createHero` | Resolves a `HeroTemplate` and stores its code; starter path currently creates four prototype heroes | Starter acquisition must use APK-confirmed starter IDs and original catalog data |
| Normal summon | `service/SummonService.java:grantHero` | Selects `GameCatalog.getHeroesByRarity`; duplicate detection by template code; persists selected code | Pool/rates from verified APK summon tables; persist original ID |
| Faction summon/shop | `service/FactionSummonService.java` | Reads and mutates `HeroTemplate`; shop accepts legacy template code | Original race/faction eligibility and original-ID shop entries from source data |
| Progression / fodder | `service/HeroService.java` | 25+ template-code references for same-copy checks, partner/faction fodder, shard conversion, dismantle/return and Codex unlock | All ownership and consumption checks compare original IDs or source-backed original group/race rules |
| Codex | `service/CodexService.java` | Stores unlocked/claimed template-code strings; validates against `GameCatalog` | Persist and expose original hero IDs; reward eligibility from original catalog |
| Skin | `service/SkinService.java` | Skin ownership/equip checks compare `heroCode` with `HeroInstance.templateCode`; resolves legacy template | Skin/model ownership keyed by original hero ID and APK skin/model IDs |
| Team construction | `service/CombatTeamBuilderService.java` | Resolves each deployed hero through `catalog.getHero(templateCode)`; legacy faction/role feed aura, tech and stats | Resolve original hero plus verified combat definition; original race/type drive only mechanics confirmed by source |
| Battle snapshot | `service/CombatUnit.java:toSnapshot` | Emits `template.code/name/faction/role/rarity/assetKey` | Snapshot carries `originalHeroId`, `modelId`, original name and a separately versioned combat definition |
| API contract | `dto/HeroDto.java` | Exposes `templateCode`, legacy faction/role/rarity and legacy skill definitions | Expose original identity and source skill metadata; combat values only when verified |
| Battle API | `dto/BattleUnitSnapshotDto.java` | Exposes `templateCode`; no original ID/model ID | Replace identity with original ID/model ID; keep explicit combat snapshot values |

## High-risk details

1. `HeroService` has identity rules beyond displaying a hero: same-copy requirements, partner copies, faction fodder, duplicate grouping, split-to-shards and return/dismantle. These must be migrated together; changing only the repository field will break gameplay rules.
2. `CodexService` persists unlocked and claimed codes in player profile data. Existing values are legacy identifiers and must not be guessed into APK IDs.
3. `SkinService` keys skin ownership by legacy hero code. APK skin IDs/model IDs must become canonical; a skin cannot be attached based on visual similarity.
4. `CombatTeamBuilderService` uses legacy faction and role for faction aura, guild-tech bonuses, stats and unit construction. The APK catalog's race/type/quality fields are not automatically equivalent to the BE enums; define explicit, source-backed conversion rules before using them.
5. `CombatUnit.toSnapshot()` serializes legacy template identity and visual asset key. The battle renderer cannot be switched safely until this snapshot contract is changed.
6. `HeroInstance.templateCode` is currently non-null. Adding a nullable `originalHeroId` while continuing to use `templateCode` as gameplay authority would create two competing identities, not complete the migration.

## Safe implementation sequence

1. Define a typed immutable original-hero definition and validate all 97 IDs, model references, original skill IDs and source metadata.
2. Define the canonical persistence/API contract and an explicit development-save reset. Do not infer mappings from the old visual map; do not run a destructive production reset.
3. Migrate repositories, HeroService, Codex and SkinService to original IDs and source-backed rules.
4. Migrate starter/summon/faction-shop pools only after APK source tables confirm starter IDs, pool eligibility, rates, duplicate handling and shop rules.
5. Build a combat-definition adapter that separates original identity/model/skills from verified combat parameters. Preserve the existing engine runtime only where semantics match.
6. Change battle snapshots and frontend rendering to explicit `originalHeroId` / `modelId`; remove all 19 prototype definitions and old visual mappings after no production consumer remains.

## Guardrails

- The final playable roster is exactly the 97 original APK heroes.
- The 19 BE prototype heroes are discarded, not aliases or a fallback roster.
- Never copy their stats, skills, faction, role, rarity or progression rules to APK heroes.
- Do not invent starter IDs, summon rules, skill coefficients or status behavior.
- Work only on `v2-classic`; do not commit this work to `master`.

## Hero-owned data and reset boundary

The inspected entities store equipment/progression ownership as scalar hero-instance IDs rather than ORM relationships:

| Entity | Hero reference | Reset/cutover consideration |
|---|---|---|
| `FormationSlot` | `heroInstanceId` | Clear deployed slots before deleting old hero instances |
| `EquipmentInstance` | `equippedHeroId` | Unequip/clear references; equipment inventory may be retained only if independent of prototype identity |
| `TalentItemInstance` | `equippedHeroId` | Clear equipped references; talent inventory can be evaluated separately |
| `SigilInstance` | `equippedHeroId` | Clear equipped references; preserve/clear inventory only under an explicit reset rule |
| `RelicInstance` | `equippedHeroId` | Clear equipped references; relic inventory can be evaluated separately |
| `ArenaProfile` | `defenseSlotHeroIds` serialized string | Reset/replace defense references; these IDs cannot survive deletion of their hero instances |
| `HeroInstance` | primary owned row | Remove prototype instances only after dependent references are handled |

These columns are not declared as JPA foreign-key relationships in the inspected entity classes. The cutover therefore cannot rely on cascading deletes. In addition, hero-owned inventory records and player profile data are separate concerns: do not wipe an entire player account just to remove the 19 prototype identities.

The exact set of all tables referencing hero instance IDs still requires a repository-wide schema/query audit before any destructive reset. The table above is the confirmed subset, not a claim of exhaustive database coverage.

## APK source-table recovery

The branch contains the original APK Lua tables under `src/main/java/com/academy/arena/game/assets/src/data/`:

- `TAB_Hero_1.lua`: 97 hero rows; the set of row keys exactly matches all 97 IDs in `static/classic/data/hero-catalog.json`.
- `TAB_Skill_1.lua`, `TAB_Skill_2.lua`, `TAB_Skill_3.lua`: 4,545 skill rows combined.
- Tohka (41514) has source base values `RacialLife=1113900`, `RacialAtt=228200`, `RacialDef=63800`, `RacialSpeed=57600`, normal attack group 415140, and skill groups 415141–415144.
- Extracted all 97 hero rows and matching normal-attack/skill-level rows to `src/main/resources/static/classic/data/original-hero-source.json`, preserving raw columns and Lua script expressions.
- Boss Guild (52512) has no matching normal-attack row (120011) or skill rows (120021 and 120031) in the three checked skill tables. All three gaps remain explicit; no substitute records are generated.
- `HeroGroup` is a grouping field and can differ from the table key (e.g. row 12408 has HeroGroup 14406). Use the row key as the original hero ID and preserve HeroGroup separately.
- A source-data API and immutable catalog now expose the extracted source data. The next gameplay step is to decode source attribute IDs and Lua skill-script operators into an explicit engine adapter, with tests against source table records. Do not treat the prose descriptions alone as a complete skill implementation.

### Original APK hero progression data
- Added `static/classic/data/original-hero-progression.json` as a separate compact source file. It contains per-hero `TAB_StarModel`, `TAB_BreakThrough` and `TAB_ElevateStar` rows for all 97 original IDs, plus `TAB_Attribute`, `TAB_HeroMaxLv` and `TAB_HeroExp` shared tables.
- Verified progression references for every hero: all 97 have non-empty star-model, breakthrough and star-progression rows. Grouped hero 12408 correctly follows `StarID=14406` and `BreakID=14406`, while its own original hero ID remains 12408.
- Tohka (41514), star 5 source model has raw attribute pairs `18=12923`, `19=2644`, `20=767`, `21=731`; attribute table identifies these as HP, attack, defense and speed respectively.
- Added `OriginalHeroProgressionCatalog` and endpoints `GET /api/original-hero-progression/heroes/{id}` and `GET /api/original-hero-progression/tables`. The shared-tables endpoint intentionally excludes the duplicated 97 per-hero records.
- These are source tables, not a finished stat formula. Level, breakthrough and star multipliers still need to be applied according to the original calculation path before replacing the current combat builder.
