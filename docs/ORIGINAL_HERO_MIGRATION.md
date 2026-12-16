# Original Hero System Migration — v2-classic

Updated: 2026-12-16

## Non-negotiable product rules

- The canonical roster is the 97 heroes in the original Học Viện Bá Vương APK data.
- The 19 prototype heroes (including Kael, Lyra, Rengo, etc.) are retired. They must not supply identity, stats, skills, progression, gacha pools, starter units, or enemy units for the replacement roster.
- Original hero IDs, model IDs, skin IDs, skill group IDs, and progression rows must come from the checked-in APK-derived source data. Do not infer model IDs from hero IDs.
- Keep source facts separate from game-balance tuning. If custom balance is later needed, store it as an explicit overlay keyed by originalHeroId and skillGroupId; never mutate or alias source identity.
- Work only on `v2-classic`. Do not push this migration to `master`.

## Verified source of truth

The APK resource tree is checked into:

`src/main/java/com/academy/arena/game/assets/`

Key source tables:
- `src/data/TAB_Hero_1.lua`
- `src/data/TAB_Skill_1.lua`
- `src/data/TAB_Skill_2.lua`
- `src/data/TAB_Skill_3.lua`
- `src/data/TAB_RootHero_1.lua`
- `src/data/TAB_NationalHero_1.lua`
- `src/data/TAB_RoleModel_1.lua`
- `src/data/TAB_RoleCsbPath_1.lua`

Derived, source-backed data:
- `src/main/resources/static/classic/data/hero-catalog.json`: exactly 97 heroes, 139 skins, model/head/draw availability, 334 skill definitions.
- `src/main/resources/static/classic/data/original-hero-source.json`: exactly 97 heroes and 4,545 skill-table records, retaining raw source columns.
- `src/main/resources/static/classic/data/original-hero-progression.json`: APK-derived star, breakthrough, and shared progression tables.

Known source-data exceptions are explicit, not to be papered over:
- 95/97 heroes have Spine models; Boss Guild (52512) and Gojo Satoru (52517) are missing Spine.
- 96/97 have head and draw assets.
- 2 skill groups for Boss Guild (52512) have no source skill rows.
- 332/334 skill icons are available.

## Current implementation audit

### Already present

- `OriginalHeroCatalog` loads and validates the canonical 97-entry roster, unique original IDs, and explicit model IDs.
- `OriginalHeroSourceCatalog` loads and validates all 97 raw source hero records and source skill-level rows.
- `OriginalHeroProgressionCatalog` loads APK-backed star/breakthrough progression and shared tables.
- Read-only APIs expose roster, source data, base profiles, skill levels, and progression.
- `OriginalHeroCollectionService` builds the 97-entry codex using `originalHeroId` ownership only.
- The Classic hero screen already requests the original roster/collection and renders original identity/model metadata.

### Still prototype-backed — must be migrated before claiming gameplay is rebuilt

- `HeroInstance.templateCode` remains non-null and is still used by the main game services; `originalHeroId` is nullable.
- `PlayerBootstrapService` still creates starter heroes from `GameCatalog` template codes.
- `HeroService` still resolves hero identity, stats, star-up/fodder compatibility, and other operations through `GameCatalog` / `HeroTemplate`.
- `CombatTeamBuilderService` builds teams only through `GameCatalog` and `HeroTemplate`.
- `CombatUnit` and `CombatEngineService` execute the prototype `SkillDefinition` model, not the original APK skill groups/scripts.
- `battle.js` still resolves Spine through the legacy `hero-map.js` template-code mapping.
- Some Classic hero-screen operations (e.g. duplicate/fodder selection and codex rewards) still contain `templateCode` references.

Therefore the 97-hero catalog and read-only APIs are real, but the player-owned collection/progression and combat loop are not yet fully cut over. Do not mark the roster migration complete based on catalog/API availability alone.

## Execution plan

### Phase A — canonical player identity and collection
1. Make `originalHeroId` the required identity for every newly created hero instance.
2. Add repository lookups and DTOs keyed by original hero ID; remove template-code assumptions from ownership, duplicate detection, shards, collection, and codex.
3. Update bootstrap and summon rewards to issue valid original IDs from the canonical roster and original rarity/quality rules.
4. Define a one-time compatibility migration for existing prototype saves. Do not silently translate Kael/Lyra/etc. into unrelated original heroes. Preserve or reset legacy saves only through an explicit migration policy.
5. Add tests proving no new player instance can be created without a valid originalHeroId and no retired prototype code enters a summon pool.

### Phase B — progression and economy
1. Move level, star, breakthrough, skill-up, rebirth, shard, and fodder rules to the original APK progression tables.
2. Ensure all costs and requirements are read from original source tables; no prototype rarity or role mapping.
3. Update the Classic UI to submit original hero IDs and render source progression requirements.
4. Test every progression operation against representative heroes of each source quality/star range, including source-data edge cases.

### Phase C — combat runtime
1. Build an original-hero combat adapter keyed by originalHeroId, normalAttackGroupId, skillGroupIds, and skill level.
2. Implement only source script operators that are actually used by the 97 roster; preserve unknown operators as explicit unsupported cases rather than approximating them silently.
3. Replace the `HeroTemplate` dependency in team building and combat units with an original-hero combat profile.
4. Drive battle event output and animation selection from original IDs/model IDs/skill IDs.
5. Add deterministic combat tests for each implemented script operator and full battles with mixed factions/roles. No legacy skill data may be consulted.

### Phase D — visual and asset mapping
1. Replace `hero-map.js`'s 19 template-code aliases with original-ID/model-ID mapping from `hero-catalog.json`.
2. Make battle snapshots carry `originalHeroId`, `modelId`, and source skill identity.
3. Resolve Spine/portrait/skill icons from explicit catalog fields and asset availability.
4. Provide deliberate fallbacks for the two missing Spine models and unavailable skill icons; do not borrow a different hero's model.
5. Verify all 97 roster entries and every available model/skin in the browser.

### Phase E — remove retired prototype system
1. Remove prototype `GameCatalog` hero registrations and prototype starter/enemy references after all consumers have migrated.
2. Remove `HeroTemplate`, template-code columns/DTO fields, legacy visual aliases, and obsolete tests only after a repository-wide reference audit.
3. Run `mvn test`, browser smoke tests, and gameplay regression tests before declaring completion.

## Immediate next implementation slice

Start with Phase A, but first inventory every write path for `HeroInstance` and every consumer of `getTemplateCode()`. Convert creation/ownership/collection/summon paths as one coherent unit; do not change combat or delete the legacy catalog until the new combat adapter is ready. This avoids a half-migrated state where heroes can be owned but cannot be upgraded or enter battle.
