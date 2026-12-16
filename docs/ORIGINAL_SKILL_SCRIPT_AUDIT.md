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
