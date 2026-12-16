# Original Hero Roster → BE Combat Migration

Branch: `v2-classic`  
Status: discovery complete; implementation boundary identified  
Scope: make the 97 original Học Viện Bá Vương heroes the canonical gameplay roster while retaining the existing BE combat engine.

## Non-negotiable identity rule

The 19 `HeroTemplate` entries in `GameCatalog` (Kael, Aegis, Nova, etc.) are legacy BE prototype characters. They are not aliases, skins, or gameplay identities for the 97 original APK heroes. The old `hero-map.js` links must not be used to establish canonical identity. In particular, do not copy a legacy template's stats, skills, faction, role, or progression rules onto an original hero merely because their visuals appear compatible.

Canonical identity must originate from the original catalog:

`originalHeroId → original modelId / selected skin → original skill IDs → combat configuration → CombatEngine`

## Verified current implementation

- `static/classic/data/hero-catalog.json` contains 97 original heroes, their original IDs, model IDs, race/type/quality/star metadata, skill IDs, skill descriptions, and skin/model availability.
- 95/97 heroes have Spine. Boss Guild (52512) and Gojo Satoru (52517) require non-Spine presentation fallbacks.
- `HeroInstance` persists only `templateCode` (string, non-null); it has no original hero ID.
- `PlayerBootstrapService.createStarterPlayer` creates four legacy heroes: `SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`.
- `SummonService.grantHero` chooses from `GameCatalog.getHeroesByRarity` and persists `chosen.code()`. `FactionSummonService` also reads and mutates legacy templates.
- `HeroService` uses template codes for identity-sensitive operations: duplicate/self-copy matching, faction fodder, partner requirements, codex unlocks, shard conversion, dismantle/return, and DTO construction.
- `CombatTeamBuilderService` resolves each deployed instance through `catalog.getHero(templateCode)`; template faction/role and stats drive team aura, stat calculation, and CombatUnit construction.
- `CombatUnit` snapshots `template.code()`, `template.name()`, role, rarity, asset key and combat skills into the battle report.
- `static/classic/screens/battle.js` chooses Spine through `modelFor(u.templateCode, u.role)`. Thus the current battle renderer is still keyed to the legacy BE identity.
- The existing combat engine is substantially data-driven through `HeroTemplate` and `SkillDefinition`; it can be retained, but it currently receives only legacy template data.

## Why a direct 19 → 97 remap is unsafe

The legacy template code is currently the primary key for player-owned hero identity across persistence, summoning, duplicate/fodder rules, codex, progression, team building, and battle snapshots. Replacing only the frontend mapping would change only the appearance, not the gameplay identity. Assigning the 19 old templates to selected APK heroes would repeat the exact identity conflation the product direction rejects.

The original catalog has authoritative descriptive skill data and IDs, but the current BE combat schema requires structured target types, coefficients, status effects, cooldowns, and passive behavior. Those mechanics cannot be inferred safely from display descriptions alone. Missing mechanics must be recovered from original source tables/Lua/protobuf where possible; otherwise they must be explicitly authored and reviewed.

## Migration design

### Phase A — Canonical original catalog
1. Add a backend catalog model for original heroes, keyed by `originalHeroId`, loaded from the generated original catalog data.
2. Preserve original fields: name, race, type, quality, initial stars, sequence, core-hero flag, model/skin IDs, skill IDs and source descriptions.
3. Validate catalog integrity at startup: exactly 97 unique hero IDs; each default model/skin reference is present or explicitly marked unavailable; skill references are accounted for.
4. Keep legacy `GameCatalog` isolated as a compatibility source during migration; do not present its 19 records as the original roster.

### Phase B — Persistent player identity
1. Add `originalHeroId` to `HeroInstance` and migrate existing records deliberately; do not infer IDs from the old visual mapping.
2. Make duplicate ownership, fodder, codex, summon, shop and faction operations compare canonical original IDs.
3. Replace starter squad and summon pools with data-backed original heroes.
4. Keep a temporary legacy read path only for existing saves; record/report any unmigratable legacy instances rather than silently assigning an APK identity.

### Phase C — Combat adapter (retain engine)
1. Introduce an adapter that resolves an owned original hero into a combat definition.
2. Feed the existing `CombatUnit` / `CombatEngineService` contracts from that definition; avoid rewriting turn order, targeting engine, damage pipeline, status handling, replay events, or battle lifecycle unless an original mechanic requires an extension.
3. Separate original hero identity/model/skin from combat configuration. Battle snapshots should carry `originalHeroId` and `modelId`; rendering must not infer model identity from a legacy template code.
4. Add structured skill configurations only from verified source data or explicit authored specifications. Track provenance and confidence per skill.

### Phase D — Frontend and regression
1. Remove the legacy template-to-APK mapping from the player-facing battle path.
2. Render by the battle snapshot's original `modelId`, with explicit fallback for the two heroes without Spine.
3. Test summon → owned hero → hero detail → formation → battle → replay, plus awakening/fodder/codex and legacy-save compatibility.
4. Keep a migration report of all original heroes whose combat configuration is incomplete; do not claim the roster is gameplay-complete until all are resolved.

## Immediate implementation order

1. Build and validate the backend original-hero catalog without changing existing combat behavior.
2. Add canonical identity to persistence and DTOs with compatibility tests.
3. Migrate player bootstrap and summoning to original IDs.
4. Implement the combat adapter in small slices, beginning with a single verified original hero and an integration test, then expand by source-backed skill archetypes.
5. Switch battle rendering to explicit model IDs only after the backend snapshot supplies them.

## Guardrails

- Work only on `v2-classic`; do not push this work to `master`.
- Do not rename or reuse legacy BE heroes as original heroes.
- Do not fabricate missing original stats or skill mechanics.
- Preserve the existing combat engine where possible; isolate required changes behind the adapter.
- Test each migration slice and keep legacy-save behavior explicit.
