# Original APK Skill Script Audit

Branch: `v2-classic`

## Scope and verified counts

The three source tables `TAB_Skill_1.lua`, `TAB_Skill_2.lua`, and `TAB_Skill_3.lua` contain 4,545 rows in total. The extracted source catalog links 2,252 of those rows to the canonical 97-hero roster (normal attacks plus each hero's listed skill groups).

Across those 2,252 linked rows:

- 1,716 rows contain a non-null script expression.
- 1,543 distinct script expressions are present.
- 44 distinct numeric operator IDs appear after the `$` marker.
- The operator ID is a lexical token only. It is not yet a decoded action or effect.

The typed `OriginalHeroSkillLevel` now exposes `scriptOperatorIds`, extracted from the raw expression while preserving the original `script` string unchanged. This is an index for subsequent reverse engineering, not an interpreter.

## Operator frequency

Counts below are the number of linked skill-level rows in which each operator appears at least once.

| Operator ID | Rows | Operator ID | Rows |
|---:|---:|---:|---:|
| 1 | 135 | 2 | 131 |
| 3 | 8 | 4 | 34 |
| 5 | 3 | 6 | 8 |
| 7 | 8 | 10 | 76 |
| 12 | 24 | 16 | 16 |
| 17 | 79 | 18 | 31 |
| 19 | 250 | 20 | 27 |
| 21 | 11 | 22 | 8 |
| 24 | 80 | 26 | 14 |
| 30 | 3 | 32 | 583 |
| 35 | 5 | 37 | 114 |
| 38 | 19 | 39 | 2 |
| 40 | 7 | 41 | 9 |
| 42 | 54 | 43 | 8 |
| 44 | 19 | 49 | 7 |
| 51 | 8 | 58 | 3 |
| 59 | 40 | 60 | 8 |
| 67 | 8 | 76 | 16 |
| 87 | 8 | 99 | 6 |
| 102 | 1 | 103 | 8 |
| 111 | 8 | 112 | 6 |
| 115 | 8 | 116 | 8 |

## Tohka examples (original hero ID 41514)

| Group | Level | Raw script | Extracted operator IDs |
|---:|---:|---|---|
| 415140 (normal attack) | 1 | `$2#41514010` | 2 |
| 415141 | 1 | `($37|?41514110)($19#41514110)` | 37, 19 |
| 415142 | 1 | `($32?41514210)($37|?41514211)` | 32, 37 |
| 415143 | 1 | `$76#41514310&41514310` | 76 |
| 415144 | 1 | `$32?41514410` | 32 |

## Runtime boundary

The checked client Lua code is presentation-oriented:

- `app/fight/Hero.lua` receives `heroData.max_hp` and `heroData.curr_hp`; it does not calculate the battle stats from `TAB_Hero`.
- `app/util/Skill.lua` selects `TAB_Skill` rows for skill display and tooltips.
- `app/fight/UIBuff.lua` renders buff state already present in the battle response.

The actual battle result, HP changes and buff state are supplied as data to the client. No authoritative implementation mapping the 44 script operators to target selection, damage, buffs, durations, triggers and stacking rules has been verified in the repository.

## Implementation rule

Do not map operator IDs to the old prototype `SkillDefinition` effects and do not infer behavior from Vietnamese descriptions alone. Next reverse-engineering work must correlate each operator with its referenced IDs, `TAB_Buffer`/effect rows, skill attributes and observed battle events. Only after that should an executable original-skill adapter be added to `CombatEngineService`.


## Verified source-to-buffer chain: Yatogami Tohka (41514)

The raw Lua tables provide more evidence than the script-token index alone. The following links were checked directly against `TAB_Skill_2.lua` and `TAB_Buffer_2.lua`:

| Skill group | Source script (level 1) | Referenced buffer rows | Source-backed meaning |
|---:|---|---|---|
| 415141 (Sandalphon) | `($37|?41514110)($19#41514110)` | 41514110, 41514111 | The skill applies the throne blessing; the paired row is named `Tohka-Giảm bạo`. The skill description states the blessing grants allied Tank/Support units bonus critical rate when attacking, for 2 turns, and cannot be cleansed. |
| 415142 (Adonai Melekh) | `($32?41514210)($37|?41514211)` | 41514210, 41514211 | The skill's raw attribute array is `{{11,2000},{10,1000},{102,500}}`: source values for attack, HP and critical rate. The description also specifies control resistance and reduced control duration. |
| 415143 (Halvanhelev) | `$76#41514310&41514310` | 41514310, 41514311 | Buffer row 41514310 is named `Tăng sát thương cho Tank và Hỗ Trợ`; the skill description specifies the highest-population enemy row as its target and increased damage against Tank/Support. |
| 415144 (Kabala-Malkuth) | `$32?41514410` | 41514410, 41514411, 41514412... | Buffer 41514411 is `Giải phóng Thần Lực`; its linked rows define the persistent passive package. The skill description lists physical/magic damage reduction, control resistance, healing received, accuracy, critical damage, physical damage and lifesteal. |

### What this proves—and what it does not

- Tohka's source skill rows contain concrete level-based values and attribute arrays; these must be read from the APK tables rather than reconstructed from prototype stats.
- `TAB_Buffer` contains a linked graph of trigger rows and effect rows. A buffer row's Vietnamese display text is useful evidence, but is not a complete trigger/stacking/timing specification.
- The numbers `37`, `19`, `32` and `76` remain operator identifiers. This audit does **not** claim their runtime semantics are decoded.
- The next safe implementation slice is to model source attributes and the verified buffer graph as typed original-source data, then add engine behavior only where trigger, target, duration, coexistence and removal rules are confirmed. Do not route these rows through `SkillDefinition`.


## Current combat bridge gap found during follow-up review

The current `CombatTeamBuilderService.buildOriginalHeroFormationTeam` still constructs a placeholder `HeroTemplate` with two unavailable skills and derives HP/ATK/DEF/SPD from `TAB_Hero.u_InitialAttribute` only. It does not yet apply the selected instance's level, star-model attributes, breakthrough multipliers, or executable original skills to the `CombatUnit`.

This is an important gameplay limitation: a levelled-up original hero can currently enter combat with effectively the same source base attributes as a level-1 instance. Do not mark original-hero combat as complete on the strength of the ownership/team-builder fix alone.

The APK client confirms the level cap is `min(TAB_StarModel.Level, TAB_BreakThrough.MaxLevel)`, but the inspected client `app/fight/Hero.lua` consumes `max_hp` and `curr_hp` from the battle payload; it does not establish the authoritative server-side formula for calculating combat stats. The next implementation must first recover the exact stat calculation from source tables/server behavior, then replace the placeholder stat assembly. Until that formula is verified, retaining a clearly identified migration bridge is safer than fabricating growth multipliers.

### Follow-up: authoritative attribute ownership is server-side

A wider client-path inspection confirms why the exact formula is not recoverable from the presentation Lua alone:

- `hero_pb.lua` defines `Hero.attribute` as repeated `ATTRIBUTE` entries, each containing an attribute ID and value. `HeroCache.newReaderData` copies those values directly from the server response into `heroData.attribute`; it does not derive them from level/star/breakthrough locally.
- The hero detail UI reads the resulting attribute IDs 18/19/20/21 as HP/ATK/DEF/SPD. These are already-calculated values delivered by the server.
- `battle_pb.lua` defines `WarriorInfo.curr_hp` and `WarriorInfo.max_hp`; `app/fight/Hero.lua:initFightData` consumes those fields directly. The client does not recalculate combat HP from hero progression.
- `TAB_ElevateStar` exposes `RacialLifeMultiple`, `RacialAttMultiple` and extra attributes; `TAB_BreakThrough` exposes `LifeMultiple`, `AtkMultiple` and added attributes. These are inputs to the missing server calculation, not sufficient proof of its complete order, rounding, base-value conversion, or interaction with other bonuses.

**Implementation consequence:** the current APK bundle provides the exact progression inputs and the wire contract for calculated attributes, but not the server formula itself. Do not turn the multipliers into an assumed formula. The correct next source is an authoritative server implementation or captured server responses for controlled hero states (same hero across level, star and breakthrough changes). Until one is available, keep the combat bridge explicitly marked as provisional and avoid presenting its power/stat values as APK-accurate.
