# AI Work Log — Academy Arena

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
