# AI Work Log — Academy Arena

## 2026-12-16 — Source-backed combat profile layer for all 97 heroes

Branch: `v2-classic`

- Added a combat-profile read model sourced directly from `TAB_Hero`, `TAB_StarModel`, `TAB_ElevateStar`, `TAB_BreakThrough`, and `TAB_Skill` extraction.
- Each profile retains original hero ID, raw base profile, exact star/breakthrough rows, normal-attack skill row, skill group/reference IDs, and only the skill levels unlocked by the APK star progression row.
- Added roster and single-hero profile endpoints plus an owned-instance profile endpoint that verifies player ownership before returning current progression-backed data.
- The profile layer deliberately preserves raw skill scripts/operator IDs; it does not invent prototype multipliers or translate unknown APK operators into old `SkillDefinition` behavior.
- This is a data/runtime boundary, not yet a playable combat adapter. `CombatUnit` and `CombatEngineService` still depend on prototype `HeroTemplate`/`SkillDefinition`; the next task is an APK script-operator interpreter and a template-independent combat unit.

## 2026-12-16 — Canonical formation persistence bridge

Branch: `v2-classic`

- Added `original_hero_instance_id` to the existing formation slot row, keeping canonical instance identity separate from legacy prototype identity.
- Added `OriginalHeroFormationService` and `GET/PUT /api/original-heroes/formation`, validating that every selected instance belongs to the current player and preventing duplicate slot/instance assignments.
- Saving a canonical formation clears prototype slot references; saving through the legacy formation endpoint clears canonical references. The two identity systems cannot silently coexist in one formation.
- Added API client methods and service regression tests for successful canonical assignment, duplicate selection and non-owned instance rejection.
- This slice does not connect canonical units to combat. `CombatTeamBuilderService`, `CombatUnit` and replay/render snapshots remain the next major dependency chain. No prototype stats or skill definitions are reused.
- Test execution is pending; CI must be checked after the branch update.

## 2026-12-16 — Original Học Viện Bá Vương roster migration

Branch: `v2-classic`

### Product direction confirmed
- The 97 heroes from the original APK are the only canonical roster.
- All 19 prototype heroes in the old BE `GameCatalog` (Kael, Aegis, Nova, etc.) are discarded; they must be removed from gameplay, not retained as aliases or a parallel roster.
- Do not transfer prototype stats, skills, faction, role, rarity or progression rules to APK heroes.
- Retain reusable BE combat-engine mechanics only after adapting their input contracts to original hero data.

### Verified source and BE dependencies
- `hero-catalog.json` has 97 entries and includes original hero IDs, names, race/type, quality, initial stars, sequence, model/skin metadata and skill IDs/descriptions.
- 95 heroes have Spine. Boss Guild (52512) and Gojo Satoru (52517) need non-Spine fallbacks.
- Tohka is original hero ID `41514`, default model `415141`, with four original skill records.
- `HeroInstance` still stores `templateCode` only.
- Bootstrap, summon, faction summon, HeroService, CombatTeamBuilderService, CombatUnit, battle snapshots and frontend battle rendering still depend on the old template identity.
- Current database config uses Hibernate `ddl-auto=update`; no Flyway/Liquibase migration directory was found. Existing test saves need an explicit reset policy, not inferred ID conversion.

### Commits already present on this branch
- `bebc2a5` — load canonical original hero catalog.
- `ea3bf98` — validate the 97-entry catalog.

### Current work
- Strengthened canonical catalog validation and tests; default model IDs must be present in each hero's model list. Unavailable model flags remain explicit for Boss Guild and Gojo rather than being treated as startup errors.
- Corrected the migration requirements to explicitly retire all 19 prototype heroes and prohibit a permanent legacy save/read path.
- The destructive save cutover is not executed. First identify all hero-owned dependent records and define a safe dev/test reset.
- No gameplay cutover is claimed yet: acquisition, hero progression and battle still use legacy templates.
- No APK combat mechanics have been fabricated. Original skill descriptions are not sufficient to safely infer all structured combat parameters.

### Next
1. Inventory every `templateCode` consumer and repository query.
2. Define original-ID persistence/DTO contract and the safe dev/test reset boundary.
3. Recover original starter, summon and combat rules from APK source data before changing those flows.
4. Replace production acquisition/progression/combat input contracts, then remove old prototype definitions and frontend mappings.

### Dependency audit completed
- Added `docs/ORIGINAL_HERO_DEPENDENCY_AUDIT.md` with the verified identity path across persistence, repository queries, bootstrap, normal/faction summon, HeroService progression, Codex, SkinService, team construction, battle snapshots and DTOs.
- Confirmed `HeroService` contains more than 25 direct legacy identity references; same-copy, partner, faction fodder, duplicate grouping, split/return and Codex unlock paths must migrate as a coherent unit.
- Confirmed `CombatTeamBuilderService` uses legacy faction/role not only for display but for faction aura, guild-tech bonuses, stats and CombatUnit construction. APK race/type fields must not be assumed equivalent without source verification.
- Confirmed `CombatUnit.toSnapshot()` emits legacy template code/name/faction/role/rarity/asset key, while `BattleUnitSnapshotDto` has no original hero ID or model ID.
- Confirmed `HeroInstance.templateCode` is non-null. A parallel nullable `originalHeroId` field alone would create competing identity authorities, so it is not being added as a superficial partial fix.
- The previous CI failure was a test-source compile error: `JsonNode.put(...)` was called on a `JsonNode`. The current branch test source uses an `ObjectNode` cast and defensive-copy test; the failure belongs to the earlier checked commit, not proof that the current branch still fails. A fresh CI result for the current branch head remains to be verified.

### Next implementation slice
- Start the canonical identity cutover design from `HeroInstance`, repository query methods, `HeroDto`, and battle snapshot DTO; first enumerate every dependent row and every constructor/consumer so the change compiles as one controlled slice.
- Do not touch summon pools or combat mechanics until original APK starter/summon/combat source rules have been recovered and recorded.

### First backend integration slice — canonical roster API
- Added `GET /api/original-heroes`, returning a versioned roster envelope with schemaVersion, heroCount and the exact 97 source catalog entries.
- Added `GET /api/original-heroes/{originalHeroId}`; unknown IDs return HTTP 404 rather than leaking an internal exception.
- The API reads directly from `OriginalHeroCatalog`; it does not convert entries into legacy `HeroTemplate` objects or expose prototype stats/skills.
- Added tests for the 97-entry API contract, Tohka's original ID/model/skill records, and exclusion of the old Kael prototype name.
- Commits: `09d6a5d` (API), `8ed17ac` (tests).
- CI run `49704973357` was triggered on `v2-classic`; result pending at the time of this update.
- This is a read-only integration foundation, not the completed owned-hero gameplay migration. Existing `HeroInstance.templateCode` consumers remain and are the next high-risk cutover slice. No starter, summon, progression or combat rules have been fabricated.

### Original roster query/filter API
- Extended `GET /api/original-heroes` with optional source-field filters: `query` (case-insensitive match against original display/name fields), `race`, `type` and `quality`.
- Filtering operates only on the 97 canonical APK records and preserves original order, IDs, model IDs and skill metadata. It does not map APK values into BE `Faction`, `HeroRole` or `Rarity` enums.
- Added tests for combined Tohka filters (ID 41514, race 4, type 1, quality 17), mismatched race, blank query and API envelope counts.
- CI for the previous roster API commits completed successfully: runs `49704960361`, `49704973357`, and `49705028660`.
- Filter implementation commits: `bfcc8f8` (catalog), `510821e` (controller), `0859215` and `28f284c` (tests).
- Current CI for the filter slice must still be checked after the latest test correction.

### APK combat-source extraction
- Found the original APK Lua tables already stored in the repository: `TAB_Hero_1.lua` plus `TAB_Skill_1.lua`, `TAB_Skill_2.lua` and `TAB_Skill_3.lua`.
- Verified `TAB_Hero_1.lua` contains exactly 97 hero rows and its complete set of 97 table keys matches the 97 IDs in `hero-catalog.json` (no missing IDs in either direction).
- Tohka (41514) source row confirms base source values: RacialLife 1,113,900; RacialAtt 228,200; RacialDef 63,800; RacialSpeed 57,600; NormalAttID 415140; four skill groups 415141–415144.
- Extracted the original hero table columns and all matching skill-level rows into `static/classic/data/original-hero-source.json`: 97 heroes and 4,545 skill records, preserving raw skill scripts, attributes, descriptions and level progression rather than translating them into prototype definitions.
- Added `OriginalHeroSourceCatalog` validation and `GET /api/original-heroes/{id}/source-data`. The API serves the exact raw source structure and returns 404 for unknown IDs.
- Boss Guild (52512) has no matching normal-attack row (120011) or skill rows (120021 and 120031) in the three checked skill tables. All three gaps are explicitly retained as missing source groups, not fabricated.
- Source hero table `HeroGroup` is not always the same as the row key (for example 12408 points to HeroGroup 14406); the source catalog preserves this grouping instead of rejecting or rewriting it.
- This establishes source-backed base stats and skill progression data, but it is not yet a combat-engine migration. Lua script semantics, attribute IDs, target rules and effects still need to be decoded and implemented before replacing BE combat.
- Latest source-data test and catalog validation CI runs are in progress; check the latest run after the next commits.

### Original APK hero progression data
- Added `static/classic/data/original-hero-progression.json` as a separate compact source file. It contains per-hero `TAB_StarModel`, `TAB_BreakThrough` and `TAB_ElevateStar` rows for all 97 original IDs, plus `TAB_Attribute`, `TAB_HeroMaxLv` and `TAB_HeroExp` shared tables.
- Verified progression references for every hero: all 97 have non-empty star-model, breakthrough and star-progression rows. Grouped hero 12408 correctly follows `StarID=14406` and `BreakID=14406`, while its own original hero ID remains 12408.
- Tohka (41514), star 5 source model has raw attribute pairs `18=12923`, `19=2644`, `20=767`, `21=731`; attribute table identifies these as HP, attack, defense and speed respectively.
- Added `OriginalHeroProgressionCatalog` and endpoints `GET /api/original-hero-progression/heroes/{id}` and `GET /api/original-hero-progression/tables`. The shared-tables endpoint intentionally excludes the duplicated 97 per-hero records.
- These are source tables, not a finished stat formula. Level, breakthrough and star multipliers still need to be applied according to the original calculation path before replacing the current combat builder.

- Added typed `OriginalHeroStarModel` resolution for exact source star-level attributes and `GET /api/original-hero-progression/heroes/{id}/star-models/{star}`. Tohka star 5 resolves attribute IDs 18/19/20/21 to 12923/2644/767/731; the API does not pretend these are level-adjusted final battle stats.
- The progression JSON now records the `TAB_Hero_1.lua` hash as a provenance dependency alongside all six progression/attribute tables.
- CI for the progression catalog, API and typed star-model tests passed on commit `2143198`.

- Added typed `OriginalHeroSkillLevel` resolution from the exact 23-column `TAB_Skill` row, retaining original script expressions and nested attribute/effect data.
- Added `GET /api/original-heroes/{id}/skills/{groupId}/levels/{level}`; Tohka group 415143 is verified at levels 1 and 8 (161% and 263% physical damage in source descriptions). Unknown group/level returns 404.
- This is still source-data integration: the Lua script operators and referenced buff/effect execution have not yet been ported into `CombatEngineService`.


### Typed original hero base profile
- Added `OriginalHeroBaseProfile`, a typed projection of the exact `TAB_Hero` source row for all 97 canonical heroes.
- Preserves original IDs/group IDs, race/type as source integers, initial star, star/break table IDs, normal/active skill group IDs, raw racial HP/attack/defense/speed, initial attribute pairs, quality, sequence, max-level source value and core-hero flag.
- Added `GET /api/original-heroes/{id}/base-profile` and tests covering Tohka plus all 97 source identities.
- Explicitly labels racial values as raw source fields, not final battle stats; no guessed level/breakthrough formula or mapping to BE faction/role enums is introduced.


### Typed original breakthrough data
- Added `OriginalHeroBreakthrough`, resolving exact `TAB_BreakThrough` rows by original hero ID and breakthrough level.
- Exposes source break ID, max level, raw `LifeMultiple`/`AtkMultiple`, additional attribute pairs, required items and unlock value.
- Added `GET /api/original-hero-progression/heroes/{id}/breakthroughs/{breakLevel}` with 404 handling and Tohka source-row tests.
- The multiplier fields are retained in their original integer scale (for example 4761 and 5523); the service does not apply an assumed formula to battle stats.


### Typed original star progression
- Added `OriginalHeroStarProgression`, a typed projection of exact `TAB_ElevateStar` rows keyed by original hero ID and star level.
- Preserves raw racial HP/attack multipliers, additional attributes, both consume arrays, max breakthrough, max level, unlock requirements, explanation, sacrifice, level/world gates, required-star groups and runes.
- Added `GET /api/original-hero-progression/heroes/{id}/star-progression/{starLevel}` with source-backed Tohka star-6 assertions (15000/14000 multipliers, max break 6, max level 145).
- Values remain source table values; no inferred multiplier application or prototype progression rules are introduced.


### Original skill script operator inventory
- Added a lexical `scriptOperatorIds` index to typed `OriginalHeroSkillLevel`; the exact raw script remains unchanged.
- Audited 2,252 skill-level rows linked to the 97 canonical heroes: 1,716 non-null expressions, 1,543 distinct expressions and 44 distinct numeric operator IDs.
- Tohka examples verify operator extraction for normal attack and all four skill groups.
- Added `docs/ORIGINAL_SKILL_SCRIPT_AUDIT.md` with operator frequency, source examples and the verified client/server boundary.
- This is not an executable skill interpreter. The repository's checked client Lua renders skill descriptions, HP and buffs received in battle responses; authoritative operator semantics for target selection, damage, buffs, durations and triggers remain unverified.


## 2026-12-16 — Remove prototype progression from canonical roster response

Branch: `v2-classic`

- Changed `GET /api/original-hero-collection` collection envelope to schema version 2.
- Owned instance entries now expose only the instance identity needed for ownership counting.
- Removed `level`, `tier`, `stars`, `shards` and `skinCode` from this canonical roster response. Those values are legacy `HeroInstance` fields and are not verified APK progression/skin state.
- Frontend roster currently consumes `instances.length` only for duplicate ownership display, so the response change preserves that behavior without leaking prototype progression.
- This does not yet delete legacy persistence columns or migrate the progression service; those changes require the full consumer/dependency cutover.

### Canonical ownership payload regression test
- Added `OriginalHeroCollectionServiceTest` with both an owned APK identity (Tohka 41514) and legacy-only prototype records.
- Verifies the collection counts only persisted `originalHeroId` ownership, returns schema version 2, and serializes no prototype `level`, `tier`, `stars`, `shards`, `skinCode` or template-code values.
- This test protects the boundary while the remaining persistence and gameplay consumers are migrated; it does not claim the full roster cutover is complete.

### Tutorial first-summon source verification
- Cross-checked `original-hero-acquisition.json` against the raw APK `TAB_GuideTask_1.lua` row, not merely the UI action label.
- Task 5003 advances to 5004, invokes `UICall.Button_call_one`, and its reward payload is exactly `{{12516}}`; this establishes canonical hero 12516 as the fixed first-summon reward.
- Later task references to 12516 are tutorial battle/inspection/upgrade targets, not evidence of extra grants or a four-hero starter squad.
- Added a regression test that asserts the raw source row remains aligned with the acquisition catalog.
- This confirms one tutorial reward only. It does not authorize retaining the four prototype starter heroes or guessing the remaining starting formation.

## 2026-12-16 — 97-hero APK asset integrity gate

Branch: `v2-classic`

- Added an automated test that cross-checks every canonical hero's declared default model, head portrait and draw image against the tracked APK asset files.
- The test also checks every alternate model/skin marked available in `hero-catalog.json` against its complete Spine JSON + atlas + texture triplet.
- Verified against the current branch tree before adding the test: 97 canonical heroes; 95 complete default Spine rigs; 96 head portraits; 96 draw images; 128 listed model variants, of which 126 have complete Spine assets. All variants marked available have all three required files.
- Explicit source exceptions remain visible: Boss Guild (52512) has no Spine/head/draw; Gojo Satoru (52517) has head/draw but no complete Spine texture. Hero 12408 correctly reuses model 114071 rather than an invented 124081 model.
- This closes an asset-path regression gap; it does not claim that character gameplay, combat, or animation production is complete.
- CI execution is pending after this commit. No APK binary assets are copied or generated by this change.


### Full 97-hero source cross-check and mapping corrections
- Added a roster-wide regression test comparing the display catalog to the extracted original `TAB_Hero_1.lua` source rows for every canonical ID.
- The test verifies original name/description, race, type, type description, hero group, initial star, quality, sequence, core-hero flag, normal-attack group and ordered skill-group IDs.
- It also asserts that the default model ID matches the first source skill/model group for each hero; the existing asset test independently verifies the referenced Spine/portrait files exist.
- The comparison exposed eight incorrect `typeInfo` descriptions in the display catalog (IDs 11512, 11513, 22404, 22407, 22513, 23508, 52501 and 52510). Corrected them to the exact `s_HeroTypeInfo` values from the APK extraction instead of preserving hand-edited descriptions.
- The display `name` remains the Vietnamese localized name; `originalName` is the source APK name. They are intentionally different fields, not a mapping error.
- CI for the source cross-check and correction commits is being verified; do not call the roster fully playable yet. Acquisition, progression, formation and combat still need canonical identity cutover.


## 2026-12-16 — First playable original-hero campaign bridge

Branch: `v2-classic`

- `CombatTeamBuilderService.buildActiveFormationTeam` now detects canonical `original_hero_instance_id` slots and builds player combat units from owned `OriginalHeroInstance` records plus the original APK combat profile. It rejects mixed prototype/canonical formation references and rejects the two non-playable NPC/placeholder entries.
- The temporary combat shell carries only the original hero identity/name, source normal-attack name, original Spine model key and source `u_InitialAttribute` core stats. It does not load a prototype `HeroTemplate` from `GameCatalog`, nor copy any prototype active/passive skill.
- Until the 44 APK script operators are decoded, canonical units use basic attacks only. Their active/ultimate skill slots are deliberately unreachable (first cast round = `Integer.MAX_VALUE`), not substituted with prototype skills. Prototype faction aura/counters and Duel Disk are disabled for this canonical bridge.
- The source initial attribute IDs 2/3/4/5 and 105/106 are read as the source-provided base HP/ATK/DEF/SPD/accuracy/critical-damage values. This MVP does **not** yet apply level-growth, star/breakthrough multipliers, original faction counters, equipment or original passive effects; those formulas must be decoded before being called source-accurate.
- The original formation screen now reads owned canonical instances and saves `originalHeroInstanceId` through `/api/original-heroes/formation`; the idle battle preview roster and battle replay now render the exact `sanim_<modelId>` carried in the battle snapshot.
- The summon screen now exposes only the source-verified fixed tutorial first summon (hero 12516 / Angewomon) when the account owns no original hero. Random summon buttons remain disabled until pool/drop/protection behavior is implemented from APK evidence.
- Campaign battle and idle preview share `buildActiveFormationTeam`, so once the first tutorial hero is claimed and assigned in Bày Trận, both use the canonical hero instance. The old prototype roster remains isolated and is not granted to the player as a substitute.
- CI passed for the backend combat bridge commit `368fd618`; frontend/formation/tutorial wiring commits are being checked separately. This is a first playable combat slice, not completion of the original combat system.

### Original-hero combat smoke test — CI green

- Added `OriginalHeroCombatTeamBuilderTest`: canonical formation slot → owned original instance → source-backed combat profile → combat unit. The test asserts source identity/name/Spine key and initial APK attributes, verifies the prototype `GameCatalog` is not queried, and runs the unit through `CombatEngineService` to assert a real `BASIC_ATTACK` event.
- CI passed for the smoke-test commit `411723b` (run `49763356708`).
- The formation screen, tutorial first-summon, idle preview and battle replay frontend wiring also passed CI individually. The docs/migration update passed CI on commit `aa5ad32` (run `49763526007`).