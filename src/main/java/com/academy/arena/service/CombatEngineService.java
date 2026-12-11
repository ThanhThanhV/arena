package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.RewardBundleDto;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Random;
import java.util.stream.Collectors;

@Service
public class CombatEngineService {

    public static final int MAX_ROUNDS = 15;

    public record ArtifactCombatSpec(
            String code,
            String name,
            String colorHex,
            int level,
            ArtifactDefinition definition
    ) {
    }

    public BattleReportDto simulate(
            int stageNumber,
            String stageCode,
            String stageTitle,
            String backgroundKey,
            List<CombatUnit> playerUnits,
            List<CombatUnit> enemyUnits,
            FactionAuraDto playerAura,
            FactionAuraDto enemyAura,
            long seed
    ) {
        return simulate(stageNumber, stageCode, stageTitle, backgroundKey,
                playerUnits, enemyUnits, playerAura, enemyAura, seed, null);
    }

    public BattleReportDto simulate(
            int stageNumber,
            String stageCode,
            String stageTitle,
            String backgroundKey,
            List<CombatUnit> playerUnits,
            List<CombatUnit> enemyUnits,
            FactionAuraDto playerAura,
            FactionAuraDto enemyAura,
            long seed,
            ArtifactCombatSpec playerArtifact
    ) {
        Random rng = new Random(seed);
        List<BattleUnitSnapshotDto> initialSnapshots = new ArrayList<>();
        playerUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));
        enemyUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));

        List<BattleEventDto> events = new ArrayList<>();
        int lastRound = 1;

        for (int round = 1; round <= MAX_ROUNDS; round++) {
            lastRound = round;
            events.add(new BattleEventDto(
                    round, BattleEventType.ROUND_START, null, null, null,
                    0, 0, 0, 0, 0, false, false, null, List.of(), List.of(),
                    "Hiệp " + round + " bắt đầu!"
            ));

            // Cooldowns tick down at the start of each round after Round 1 (Học Viện Bá Vương rules)
            if (round > 1) {
                playerUnits.stream().filter(CombatUnit::isAlive).forEach(CombatUnit::tickCooldownsForNewRound);
                enemyUnits.stream().filter(CombatUnit::isAlive).forEach(CombatUnit::tickCooldownsForNewRound);
            }

            // Start-of-round Skill 4 (Combat Passive) triggers
            triggerStartOfRoundPassives(round, playerUnits, events);
            triggerStartOfRoundPassives(round, enemyUnits, events);

            List<CombatUnit> turnOrder = new ArrayList<>();
            playerUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            enemyUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            turnOrder.sort(Comparator
                    .comparingInt(CombatUnit::getEffectiveSpd).reversed()
                    .thenComparing(CombatUnit::isPlayerSide, Comparator.reverseOrder())
                    .thenComparingInt(CombatUnit::getSlotIndex));

            for (CombatUnit actor : turnOrder) {
                if (!actor.isAlive()) {
                    continue;
                }
                if (!hasAlive(playerUnits) || !hasAlive(enemyUnits)) {
                    break;
                }

                // 1. Start-of-turn DoTs (BURN, BLEED, POISON) with stacks
                boolean diedFromDot = false;
                for (StatusEffectType dotType : List.of(StatusEffectType.BURN, StatusEffectType.BLEED, StatusEffectType.POISON)) {
                    if (!actor.isAlive() || !actor.hasStatus(dotType)) {
                        continue;
                    }
                    CombatUnit.ActiveStatus dot = actor.getStatus(dotType);
                    int stacks = Math.max(1, dot.getStacks());
                    long dotDmg = Math.max(10L, Math.round(dot.getValue() * stacks));
                    actor.applyDamage(dotDmg);
                    events.add(new BattleEventDto(
                            round, BattleEventType.DOT_TICK, actor.getUnitId(), actor.getUnitId(),
                            dotType.getDisplayName(), dotDmg, actor.getShield(), actor.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                            dotType, actor.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " chịu " + dotDmg + " sát thương "
                                    + dotType.getDisplayName() + (stacks > 1 ? " (x" + stacks + ")" : "") + "!"
                    ));
                    if (!actor.isAlive()) {
                        events.add(deathEvent(round, actor));
                        diedFromDot = true;
                        break;
                    }
                }
                if (diedFromDot) {
                    continue;
                }

                // 2. Crowd Control skip check (STUN / FREEZE)
                if (actor.hasStatus(StatusEffectType.STUN) || actor.hasStatus(StatusEffectType.FREEZE)) {
                    StatusEffectType cc = actor.hasStatus(StatusEffectType.FREEZE)
                            ? StatusEffectType.FREEZE : StatusEffectType.STUN;
                    actor.tickStatusesEndOfTurn();
                    events.add(new BattleEventDto(
                            round, BattleEventType.STUNNED, actor.getUnitId(), actor.getUnitId(),
                            cc.getDisplayName(), 0, actor.getShield(), actor.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                            cc, actor.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " bị " + cc.getDisplayName() + ", bỏ qua lượt!"
                    ));
                    continue;
                }

                List<CombatUnit> allies = actor.isPlayerSide() ? playerUnits : enemyUnits;
                List<CombatUnit> foes = actor.isPlayerSide() ? enemyUnits : playerUnits;

                int turnStartEventIdx = events.size();
                // 3. Action priority (Học Viện Bá Vương rules: SILENCE forces Basic Attack)
                SkillDefinition skill1 = actor.getTemplate().activeSkill1();
                SkillDefinition skill2 = actor.getTemplate().ultimateSkill();

                if (actor.hasStatus(StatusEffectType.SILENCE)) {
                    executeBasicAttack(round, actor, foes, rng, events);
                } else if (round >= skill2.firstCastRound() && actor.getSkill2Cd() == 0) {
                    executeActiveSkill(round, actor, skill2, true, allies, foes, rng, events);
                } else if (round >= skill1.firstCastRound() && actor.getSkill1Cd() == 0) {
                    executeActiveSkill(round, actor, skill1, false, allies, foes, rng, events);
                } else {
                    executeBasicAttack(round, actor, foes, rng, events);
                }

                actor.tickStatusesEndOfTurn();
                syncActorEndOfTurnStatuses(events, turnStartEventIdx, actor);

                if (!hasAlive(playerUnits) || !hasAlive(enemyUnits)) {
                    break;
                }
            }

            // 4. End-of-round Artifact trigger
            if (playerArtifact != null && hasAlive(playerUnits) && hasAlive(enemyUnits)
                    && round % playerArtifact.definition().triggerEveryRounds() == 0) {
                executeArtifactSkill(round, playerArtifact, playerUnits, enemyUnits, rng, events);
            }

            if (!hasAlive(playerUnits) || !hasAlive(enemyUnits)) {
                break;
            }
        }

        boolean victory = hasAlive(playerUnits) && !hasAlive(enemyUnits);
        String endMsg = victory
                ? "Chiến thắng! Đội hình bạn đã hạ gục toàn bộ kẻ địch."
                : (hasAlive(enemyUnits) && hasAlive(playerUnits)
                    ? "Hết 15 hiệp! Bên phòng thủ trụ vững."
                    : "Thất bại! Toàn bộ đội hình đã gục ngã.");

        events.add(new BattleEventDto(
                lastRound, BattleEventType.BATTLE_END, null, null, null,
                0, 0, 0, 0, 0, false, false, null, List.of(), List.of(), endMsg
        ));

        return new BattleReportDto(
                stageNumber,
                stageCode,
                stageTitle,
                backgroundKey,
                victory,
                lastRound,
                playerAura,
                enemyAura,
                initialSnapshots,
                events,
                new RewardBundleDto(0, 0, 0, 0, 0, false, null)
        );
    }

    private void triggerStartOfRoundPassives(int round, List<CombatUnit> team, List<BattleEventDto> events) {
        for (CombatUnit unit : team) {
            if (!unit.isAlive() || !unit.isPassive2Unlocked() || unit.getTemplate().combatPassiveType() == null) {
                continue;
            }
            CombatPassiveType pType = unit.getTemplate().combatPassiveType();
            if (pType == CombatPassiveType.START_ROUND_SELF_SHIELD) {
                long shieldVal = Math.max(1L, Math.round(unit.getMaxHp() * unit.getTemplate().passive2Value()));
                unit.applyShield(shieldVal, 2);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, unit.getUnitId(), unit.getUnitId(),
                        unit.getTemplate().passive2Name(), shieldVal, unit.getShield(), unit.getCurrentHp(),
                        unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, StatusEffectType.SHIELD,
                        unit.activeStatusList(), unit.activeStatusList(),
                        "✨ " + unit.getTemplate().name() + " kích hoạt [" + unit.getTemplate().passive2Name()
                                + "], tạo Khiên " + shieldVal
                ));
            } else if (pType == CombatPassiveType.START_ROUND_TEAM_SHIELD) {
                long shieldVal = Math.max(1L, Math.round(unit.getMaxHp() * unit.getTemplate().passive2Value()));
                unit.applyShield(shieldVal, 2);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, unit.getUnitId(), unit.getUnitId(),
                        unit.getTemplate().passive2Name(), shieldVal, unit.getShield(), unit.getCurrentHp(),
                        unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, StatusEffectType.SHIELD,
                        unit.activeStatusList(), unit.activeStatusList(),
                        "✨ " + unit.getTemplate().name() + " kích hoạt [" + unit.getTemplate().passive2Name()
                                + "], tạo Khiên " + shieldVal + " cho bản thân"
                ));
                CombatUnit lowestMate = team.stream()
                        .filter(a -> a.isAlive() && !a.getUnitId().equals(unit.getUnitId()))
                        .min(Comparator.comparingDouble(a -> (double) a.getCurrentHp() / a.getMaxHp()))
                        .orElse(null);
                if (lowestMate != null) {
                    lowestMate.applyShield(shieldVal, 2);
                    events.add(new BattleEventDto(
                            round, BattleEventType.PASSIVE_TRIGGER, unit.getUnitId(), lowestMate.getUnitId(),
                            unit.getTemplate().passive2Name(), shieldVal, lowestMate.getShield(), lowestMate.getCurrentHp(),
                            unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, StatusEffectType.SHIELD,
                            lowestMate.activeStatusList(), unit.activeStatusList(),
                            "✨ [" + unit.getTemplate().passive2Name() + "] tạo Khiên " + shieldVal
                                    + " cho " + lowestMate.getTemplate().name()
                    ));
                }
            }
        }
    }

    private void executeArtifactSkill(int round, ArtifactCombatSpec spec,
                                      List<CombatUnit> allies, List<CombatUnit> foes,
                                      Random rng, List<BattleEventDto> events) {
        ArtifactDefinition def = spec.definition();
        double lvScale = 1.0 + (Math.max(1, spec.level()) - 1) * 0.08;
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty()) return;

        double avgTeamAtk = aliveAllies.stream().mapToLong(CombatUnit::getEffectiveAtk).average().orElse(300.0);
        List<CombatUnit> targets = resolveTargets(null, def.skillTargetType(), allies, foes, rng);

        for (CombatUnit target : targets) {
            if (!target.isAlive()) continue;
            if (def.damageMult() > 0.0) {
                double raw = avgTeamAtk * def.damageMult() * lvScale;
                double mitigation = 1000.0 / (1000.0 + Math.max(0L, target.getEffectiveDef()));
                long dmg = Math.max(1L, Math.round(raw * mitigation * target.getDamageTakenMultiplier()));
                target.applyDamage(dmg);

                StatusEffectType applied = null;
                boolean blockedByImmunity = false;
                if (def.statusEffect() != null && target.isAlive() && rng.nextDouble() <= def.effectChance()) {
                    double val = def.statusEffect().isDamageOverTime() ? avgTeamAtk * 0.35 * lvScale : 0.0;
                    if (target.applyStatus(def.statusEffect(), def.effectDuration(), val)) {
                        applied = def.statusEffect();
                    } else {
                        blockedByImmunity = true;
                    }
                }

                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, target.getUnitId(),
                        spec.name(), dmg, target.getShield(), target.getCurrentHp(),
                        target.getSkill1Cd(), target.getSkill2Cd(), false, false, applied,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] đánh " + target.getTemplate().name() + " gây " + dmg + " ST"
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                                + (blockedByImmunity ? " [Miễn Nhiễm!]" : "")
                ));
                if (!target.isAlive()) {
                    events.add(deathEvent(round, target));
                }
            } else if (def.healHpPct() > 0.0) {
                long healAmt = Math.round(target.getMaxHp() * def.healHpPct() * lvScale);
                long actualHeal = target.heal(healAmt);
                if (def.shieldHpPct() > 0.0) {
                    long shieldAmt = Math.round(target.getMaxHp() * def.shieldHpPct() * lvScale);
                    target.applyShield(shieldAmt, def.effectDuration());
                }
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, target.getUnitId(),
                        spec.name(), actualHeal, target.getShield(), target.getCurrentHp(),
                        target.getSkill1Cd(), target.getSkill2Cd(), false, false, StatusEffectType.SHIELD,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] hồi " + actualHeal + " HP & tạo Khiên cho " + target.getTemplate().name()
                ));
            }
        }

        if (def.cooldownReduction() > 0) {
            for (CombatUnit ally : aliveAllies) {
                ally.reduceCooldowns(def.cooldownReduction());
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, ally.getUnitId(),
                        spec.name(), def.cooldownReduction(), ally.getShield(), ally.getCurrentHp(),
                        ally.getSkill1Cd(), ally.getSkill2Cd(), false, false, null,
                        ally.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] giảm -" + def.cooldownReduction()
                                + " lượt hồi chiêu cho " + ally.getTemplate().name()
                ));
            }
        }
    }

    private void executeBasicAttack(int round, CombatUnit actor, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events) {
        CombatUnit target = selectSingleFront(actor, foes);
        if (target == null) {
            return;
        }
        DamageResult dmg = computeDamage(actor, target, 1.0, false, rng);
        target.applyDamage(dmg.damage());

        events.add(new BattleEventDto(
                round, BattleEventType.BASIC_ATTACK, actor.getUnitId(), target.getUnitId(),
                actor.getTemplate().normalSkillName(), dmg.damage(), target.getShield(), target.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), dmg.crit(), dmg.counter(),
                null, target.activeStatusList(), actor.activeStatusList(),
                actor.getTemplate().name() + " dùng " + actor.getTemplate().normalSkillName()
                        + " đánh " + target.getTemplate().name() + " gây " + dmg.damage() + " ST"
                        + (dmg.crit() ? " [BẠO KÍCH!]" : "") + (dmg.counter() ? " [KHẮC CHẾ]" : "")
        ));

        if (!target.isAlive()) {
            events.add(deathEvent(round, target));
            maybeTriggerExecuteHeal(round, actor, events);
        } else {
            maybeTriggerCounterAttack(round, target, actor, rng, events);
        }
    }

    private void executeActiveSkill(int round, CombatUnit actor, SkillDefinition skill, boolean isUltimate,
                                    List<CombatUnit> allies, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events) {
        if (isUltimate) {
            actor.setSkill2Cd(skill.cooldown());
        } else {
            actor.setSkill1Cd(skill.cooldown());
        }

        List<CombatUnit> targets = resolveTargets(actor, skill.targetType(), allies, foes, rng);
        if (targets.isEmpty()) {
            return;
        }

        boolean isSupportSkill = skill.multiplier() <= 0.0;
        BattleEventType hitEventType = isUltimate ? BattleEventType.ULTIMATE : BattleEventType.ACTIVE_SKILL;
        String castPrefix = isUltimate ? " tung Tuyệt Kỹ [" : " thi triển [" ;
        int killedCount = 0;
        List<CombatUnit> counterDefenders = new ArrayList<>();

        for (CombatUnit target : targets) {
            if (!target.isAlive()) {
                continue;
            }
            if (isSupportSkill) {
                List<StatusEffectType> cleansed = skill.cleansesAllies()
                        ? target.cleanseDebuffs(isUltimate ? 2 : 1)
                        : List.of();
                long healAmt = skill.healMultiplier() > 0.0
                        ? Math.round(actor.getEffectiveAtk() * skill.healMultiplier())
                        : 0L;
                boolean healBlocked = healAmt > 0 && target.hasStatus(StatusEffectType.HEAL_BLOCK);
                long actualHeal = healAmt > 0 ? target.heal(healAmt) : 0L;
                StatusEffectType applied = null;
                if (skill.effectType() != null && skill.effectType().isBuff()
                        && rng.nextDouble() <= skill.effectChance()) {
                    double val = skill.effectType() == StatusEffectType.SHIELD
                            ? actor.getEffectiveAtk() * skill.effectPower()
                            : skill.effectPower();
                    target.applyStatus(skill.effectType(), skill.effectDuration(), val);
                    applied = skill.effectType();
                }
                BattleEventType supportEvtType = actualHeal > 0 || healAmt > 0
                        ? BattleEventType.HEAL : BattleEventType.BUFF;
                String supportDesc = actor.getTemplate().name() + castPrefix + skill.name() + "] cho "
                        + target.getTemplate().name()
                        + (actualHeal > 0 ? " hồi " + actualHeal + " HP" : (healBlocked ? " [Cấm Hồi!]" : ""))
                        + (!cleansed.isEmpty() ? " (Thanh Tẩy " + cleansed.size() + " hiệu ứng xấu)" : "")
                        + (applied != null ? " (+" + applied.getDisplayName() + ")" : "");
                events.add(new BattleEventDto(
                        round, supportEvtType, actor.getUnitId(), target.getUnitId(),
                        skill.name(), actualHeal, target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        supportDesc
                ));
            } else {
                boolean bonusCrit = skill.targetType() == SkillTargetType.LOWEST_HP_ENEMY;
                DamageResult dmg = computeDamage(actor, target, skill.multiplier(), bonusCrit, rng);
                target.applyDamage(dmg.damage());

                List<StatusEffectType> dispelled = (skill.dispelsEnemies() && target.isAlive())
                        ? target.dispelBuffs(1)
                        : List.of();

                StatusEffectType applied = null;
                boolean blockedByImmunity = false;
                if (skill.effectType() != null && !skill.effectType().isBuff()
                        && target.isAlive() && rng.nextDouble() <= skill.effectChance()) {
                    double val = skill.effectType().isDamageOverTime()
                            ? actor.getEffectiveAtk() * skill.effectPower()
                            : skill.effectPower();
                    if (target.applyStatus(skill.effectType(), skill.effectDuration(), val)) {
                        applied = skill.effectType();
                    } else {
                        blockedByImmunity = true;
                    }
                }

                List<Long> hitDamages = splitDamageIntoHits(dmg.damage(), skill.hitCount(), round, target.getUnitId());
                events.add(new BattleEventDto(
                        round, hitEventType, actor.getUnitId(), target.getUnitId(),
                        skill.name(), dmg.damage(), target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), dmg.crit(), dmg.counter(),
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        actor.getTemplate().name() + castPrefix + skill.name() + "] vào "
                                + target.getTemplate().name() + " gây " + dmg.damage() + " ST"
                                + (hitDamages.size() > 1 ? " (" + hitDamages.size() + " hit)" : "")
                                + (dmg.crit() ? " [BẠO KÍCH!]" : "")
                                + (!dispelled.isEmpty() ? " [Giải Buff]" : "")
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                                + (blockedByImmunity ? " [Miễn Nhiễm!]" : ""),
                        hitDamages
                ));

                if (!target.isAlive()) {
                    events.add(deathEvent(round, target));
                    killedCount++;
                } else {
                    counterDefenders.add(target);
                }
            }
        }

        // Self or Team Buff on Attack Skills (excluding SHIELD / TAUNT which have dedicated blocks below)
        if (actor.isAlive() && !isSupportSkill && skill.effectType() != null
                && skill.effectType().isBuff()
                && skill.effectType() != StatusEffectType.SHIELD
                && skill.effectType() != StatusEffectType.TAUNT
                && rng.nextDouble() <= skill.effectChance()) {
            int buffDur = Math.max(1, skill.effectDuration());
            if (skill.grantsTeamBuff()) {
                for (CombatUnit ally : allies) {
                    if (ally.isAlive()) {
                        ally.applyStatus(skill.effectType(), buffDur, skill.effectPower());
                        events.add(new BattleEventDto(
                                round, BattleEventType.BUFF, actor.getUnitId(), ally.getUnitId(),
                                skill.name(), 0, ally.getShield(), ally.getCurrentHp(),
                                actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                                skill.effectType(), ally.activeStatusList(), actor.activeStatusList(),
                                actor.getTemplate().name() + " ban hiệu ứng " + skill.effectType().getDisplayName()
                                        + " (" + buffDur + " lượt) cho " + ally.getTemplate().name()
                        ));
                    }
                }
            } else {
                actor.applyStatus(skill.effectType(), buffDur, skill.effectPower());
                events.add(new BattleEventDto(
                        round, BattleEventType.BUFF, actor.getUnitId(), actor.getUnitId(),
                        skill.name(), 0, actor.getShield(), actor.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                        skill.effectType(), actor.activeStatusList(), actor.activeStatusList(),
                        actor.getTemplate().name() + " nhận hiệu ứng " + skill.effectType().getDisplayName()
                                + " (" + buffDur + " lượt)"
                ));
            }
        }

        // Self Shield (Skill 1 on Tanks / Aurora)
        if (actor.isAlive() && skill.selfShieldMult() > 0.0) {
            long selfShieldVal = Math.max(1L, Math.round(actor.getMaxHp() * skill.selfShieldMult()));
            actor.applyShield(selfShieldVal, Math.max(2, skill.effectDuration()));
            events.add(new BattleEventDto(
                    round, BattleEventType.BUFF, actor.getUnitId(), actor.getUnitId(),
                    skill.name(), selfShieldVal, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                    StatusEffectType.SHIELD, actor.activeStatusList(), actor.activeStatusList(),
                    actor.getTemplate().name() + " tự tạo Khiên (" + selfShieldVal + ")"
            ));
        }

        // Self Taunt (Tanks attract single-target & lane-pierce attacks)
        if (actor.isAlive() && !isSupportSkill && skill.effectType() == StatusEffectType.TAUNT
                && rng.nextDouble() <= skill.effectChance()) {
            int tauntDur = Math.max(1, skill.effectDuration());
            actor.applyStatus(StatusEffectType.TAUNT, tauntDur, 0.0);
            events.add(new BattleEventDto(
                    round, BattleEventType.BUFF, actor.getUnitId(), actor.getUnitId(),
                    skill.name(), 0, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                    StatusEffectType.TAUNT, actor.activeStatusList(), actor.activeStatusList(),
                    actor.getTemplate().name() + " kích hoạt Khiêu Khích (" + tauntDur + " lượt)"
            ));
        }

        // Team Shield secondary or tank ultimate
        if (actor.isAlive() && (skill.grantsTeamShield() || (!isSupportSkill && skill.effectType() == StatusEffectType.SHIELD))) {
            double shieldMult = skill.grantsTeamShield() ? skill.teamShieldMult() : skill.effectPower();
            int shieldDur = Math.max(2, skill.effectDuration());
            long shieldVal = Math.round(actor.getEffectiveAtk() * shieldMult);
            for (CombatUnit ally : allies) {
                if (ally.isAlive()) {
                    ally.applyShield(shieldVal, shieldDur);
                    events.add(new BattleEventDto(
                            round, BattleEventType.BUFF, actor.getUnitId(), ally.getUnitId(),
                            skill.name(), shieldVal, ally.getShield(), ally.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                            StatusEffectType.SHIELD, ally.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " tạo Khiên (" + shieldVal + ") cho " + ally.getTemplate().name()
                    ));
                }
            }
        }

        // Post-skill Passive 2 triggers (Execute heal, RAMPING_ATK, POST_SKILL_HEAL_LOWEST, Counter-attacks)
        for (int k = 0; k < killedCount; k++) {
            maybeTriggerExecuteHeal(round, actor, events);
        }
        triggerPostSkillPassives(round, actor, allies, events);
        for (CombatUnit defender : counterDefenders) {
            if (!actor.isAlive()) {
                break;
            }
            maybeTriggerCounterAttack(round, defender, actor, rng, events);
        }
    }

    private void maybeTriggerExecuteHeal(int round, CombatUnit actor, List<BattleEventDto> events) {
        if (!actor.isAlive() || !actor.isPassive2Unlocked()
                || actor.getTemplate().combatPassiveType() != CombatPassiveType.EXECUTE_FINISHER) {
            return;
        }
        long healAmt = Math.max(1L, Math.round(actor.getMaxHp() * 0.15));
        long actualHeal = actor.heal(healAmt);
        if (actualHeal > 0) {
            events.add(new BattleEventDto(
                    round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), actor.getUnitId(),
                    actor.getTemplate().passive2Name(), actualHeal, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                    actor.activeStatusList(), actor.activeStatusList(),
                    "✨ [" + actor.getTemplate().passive2Name() + "] hạ gục địch, "
                            + actor.getTemplate().name() + " hồi " + actualHeal + " HP"
            ));
        }
    }

    private void maybeTriggerCounterAttack(int round, CombatUnit defender, CombatUnit attacker,
                                           Random rng, List<BattleEventDto> events) {
        if (!defender.isAlive() || !attacker.isAlive() || !defender.isPassive2Unlocked()
                || defender.getTemplate().combatPassiveType() != CombatPassiveType.COUNTER_ATTACK
                || defender.hasStatus(StatusEffectType.STUN)
                || defender.hasStatus(StatusEffectType.FREEZE)) {
            return;
        }
        if (rng.nextDouble() >= 0.50) {
            return;
        }
        DamageResult counterDmg = computeDamage(defender, attacker, defender.getTemplate().passive2Value(), false, rng);
        attacker.applyDamage(counterDmg.damage());
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, defender.getUnitId(), attacker.getUnitId(),
                defender.getTemplate().passive2Name(), counterDmg.damage(), attacker.getShield(), attacker.getCurrentHp(),
                defender.getSkill1Cd(), defender.getSkill2Cd(), counterDmg.crit(), counterDmg.counter(),
                null, attacker.activeStatusList(), defender.activeStatusList(),
                "✨ " + defender.getTemplate().name() + " phản công [" + defender.getTemplate().passive2Name()
                        + "] đánh " + attacker.getTemplate().name() + " gây " + counterDmg.damage() + " ST"
        ));
        if (!attacker.isAlive()) {
            events.add(deathEvent(round, attacker));
        }
    }

    private void triggerPostSkillPassives(int round, CombatUnit actor, List<CombatUnit> allies,
                                          List<BattleEventDto> events) {
        if (!actor.isAlive() || !actor.isPassive2Unlocked() || actor.getTemplate().combatPassiveType() == null) {
            return;
        }
        CombatPassiveType pType = actor.getTemplate().combatPassiveType();
        if (pType == CombatPassiveType.RAMPING_ATK_ON_CAST) {
            if (actor.addRampingAtkBonus(actor.getTemplate().passive2Value())) {
                long pct = Math.round(actor.getTemplate().passive2Value() * 100);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), actor.getUnitId(),
                        actor.getTemplate().passive2Name(), pct, actor.getShield(), actor.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, StatusEffectType.ATK_UP,
                        actor.activeStatusList(), actor.activeStatusList(),
                        "✨ " + actor.getTemplate().name() + " kích hoạt [" + actor.getTemplate().passive2Name()
                                + "]: +" + pct + "% Công (Tầng " + actor.getRampingAtkStacks() + "/5)"
                ));
            }
        } else if (pType == CombatPassiveType.POST_SKILL_HEAL_LOWEST) {
            CombatUnit lowestAlly = allies.stream()
                    .filter(CombatUnit::isAlive)
                    .min(Comparator.comparingDouble(a -> (double) a.getCurrentHp() / a.getMaxHp()))
                    .orElse(null);
            if (lowestAlly != null) {
                long healAmt = Math.max(1L, Math.round(actor.getEffectiveAtk() * actor.getTemplate().passive2Value()));
                long actualHeal = lowestAlly.heal(healAmt);
                if (actualHeal > 0) {
                    events.add(new BattleEventDto(
                            round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), lowestAlly.getUnitId(),
                            actor.getTemplate().passive2Name(), actualHeal, lowestAlly.getShield(), lowestAlly.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                            lowestAlly.activeStatusList(), actor.activeStatusList(),
                            "✨ [" + actor.getTemplate().passive2Name() + "] hồi thêm " + actualHeal
                                    + " HP cho " + lowestAlly.getTemplate().name()
                    ));
                }
            }
        }
    }

    private List<Long> splitDamageIntoHits(long totalDamage, int hitCount, int round, String targetUnitId) {
        if (hitCount <= 1 || totalDamage <= 1L) {
            return List.of(totalDamage);
        }
        int n = (int) Math.min(hitCount, totalDamage);
        if (n <= 1) {
            return List.of(totalDamage);
        }
        long hitSeed = totalDamage * 31L + round * 131L + (targetUnitId != null ? targetUnitId.hashCode() : 0L);
        Random hitRng = new Random(hitSeed);
        double[] weights = new double[n];
        double weightSum = 0.0;
        for (int i = 0; i < n - 1; i++) {
            weights[i] = 0.90 + hitRng.nextDouble() * 0.20;
            weightSum += weights[i];
        }
        weights[n - 1] = 1.38;
        weightSum += weights[n - 1];

        long[] parts = new long[n];
        long assigned = 0L;
        for (int i = 0; i < n - 1; i++) {
            long part = Math.max(1L, Math.round(totalDamage * (weights[i] / weightSum)));
            parts[i] = part;
            assigned += part;
        }
        parts[n - 1] = totalDamage - assigned;
        while (parts[n - 1] < 1L) {
            int maxIdx = 0;
            for (int i = 1; i < n - 1; i++) {
                if (parts[i] > parts[maxIdx]) {
                    maxIdx = i;
                }
            }
            if (parts[maxIdx] <= 1L) {
                break;
            }
            parts[maxIdx]--;
            parts[n - 1]++;
        }
        List<Long> res = new ArrayList<>(n);
        for (long p : parts) {
            res.add(p);
        }
        return res;
    }

    private record DamageResult(long damage, boolean crit, boolean counter) {
    }

    private DamageResult computeDamage(CombatUnit actor, CombatUnit target, double multiplier,
                                       boolean extraCrit, Random rng) {
        double atk = actor.getEffectiveAtk() * multiplier;
        double passiveBonusMult = 1.0;
        if (actor.isPassive2Unlocked() && actor.getTemplate().combatPassiveType() != null) {
            CombatPassiveType pType = actor.getTemplate().combatPassiveType();
            if (pType == CombatPassiveType.BONUS_VS_DEBUFFED && target.hasAnyDebuff()) {
                passiveBonusMult += actor.getTemplate().passive2Value();
            } else if (pType == CombatPassiveType.EXECUTE_FINISHER
                    && target.getCurrentHp() * 2L < target.getMaxHp()) {
                passiveBonusMult += actor.getTemplate().passive2Value();
            }
        }

        double def = Math.max(0L, target.getEffectiveDef());
        double mitigation = 1000.0 / (1000.0 + def);

        boolean counter = actor.getTemplate().faction().counters(target.getTemplate().faction());
        double counterMult = counter ? 1.25 : 1.0;
        double critChance = actor.getEffectiveCritRate() + (counter ? 0.10 : 0.0) + (extraCrit ? 0.15 : 0.0);
        boolean crit = rng.nextDouble() < Math.min(0.85, critChance);
        double critMult = crit ? 1.50 : 1.0;

        double variance = 0.95 + rng.nextDouble() * 0.10;
        long finalDmg = Math.max(1L, Math.round(atk * passiveBonusMult * mitigation * counterMult * critMult * target.getDamageTakenMultiplier() * variance));
        return new DamageResult(finalDmg, crit, counter);
    }

    private List<CombatUnit> resolveTargets(CombatUnit actor, SkillTargetType type, List<CombatUnit> allies,
                                            List<CombatUnit> foes, Random rng) {
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        boolean isAllyTarget = (type == SkillTargetType.ALL_ALLIES
                || type == SkillTargetType.LOWEST_HP_ALLY
                || type == SkillTargetType.LOWEST_HP_ALLIES_2
                || type == SkillTargetType.HIGHEST_ATK_ALLY);
        if (aliveFoes.isEmpty() && !isAllyTarget) {
            return List.of();
        }
        int actorLane = actor != null ? actor.getLane() : 1;
        return switch (type) {
            case FRONT_SINGLE -> {
                CombatUnit u = selectSingleFront(actor, aliveFoes);
                yield u != null ? List.of(u) : List.of();
            }
            case BACK_SINGLE -> {
                int maxCol = aliveFoes.stream().mapToInt(CombatUnit::getColumn).max().orElse(2);
                yield aliveFoes.stream()
                        .filter(u -> u.getColumn() == maxCol)
                        .sorted(Comparator
                                .comparingInt((CombatUnit u) -> Math.abs(u.getLane() - actorLane))
                                .thenComparingInt(CombatUnit::getLane))
                        .findFirst()
                        .map(List::of)
                        .orElseGet(() -> List.of(aliveFoes.get(0)));
            }
            case FRONT_ROW -> {
                int minCol = aliveFoes.stream().mapToInt(CombatUnit::getColumn).min().orElse(0);
                yield aliveFoes.stream().filter(u -> u.getColumn() == minCol).toList();
            }
            case BACK_ROW -> {
                int maxCol = aliveFoes.stream().mapToInt(CombatUnit::getColumn).max().orElse(2);
                yield aliveFoes.stream().filter(u -> u.getColumn() == maxCol).toList();
            }
            case FRONT_AND_MID -> {
                List<CombatUnit> frontMid = aliveFoes.stream().filter(u -> u.getColumn() <= 1).toList();
                yield frontMid.isEmpty() ? aliveFoes : frontMid;
            }
            case MID_AND_BACK -> {
                List<CombatUnit> midBack = aliveFoes.stream().filter(u -> u.getColumn() >= 1).toList();
                yield midBack.isEmpty() ? aliveFoes : midBack;
            }
            case LANE_PIERCE -> {
                int targetLane = aliveFoes.stream()
                        .filter(u -> u.hasStatus(StatusEffectType.TAUNT))
                        .min(Comparator.comparingInt(CombatUnit::getColumn)
                                .thenComparingInt(u -> Math.abs(u.getLane() - actorLane))
                                .thenComparingInt(CombatUnit::getSlotIndex))
                        .map(CombatUnit::getLane)
                        .orElseGet(() -> {
                            Map<Integer, Long> laneCounts = aliveFoes.stream()
                                    .collect(Collectors.groupingBy(CombatUnit::getLane, Collectors.counting()));
                            return laneCounts.entrySet().stream()
                                    .min(Comparator.<Map.Entry<Integer, Long>>comparingInt(e -> Math.abs(e.getKey() - actorLane))
                                            .thenComparing(Map.Entry.<Integer, Long>comparingByValue().reversed())
                                            .thenComparingInt(Map.Entry::getKey))
                                    .map(Map.Entry::getKey)
                                    .orElse(0);
                        });
                yield aliveFoes.stream()
                        .filter(u -> u.getLane() == targetLane)
                        .sorted(Comparator.comparingInt(CombatUnit::getColumn))
                        .toList();
            }
            case HIGHEST_ATK_ENEMY -> aliveFoes.stream()
                    .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk)
                            .thenComparingLong(CombatUnit::getMaxHp)
                            .thenComparing(Comparator.comparingInt(CombatUnit::getSlotIndex).reversed()))
                    .map(List::of).orElse(List.of());
            case RANDOM_2 -> {
                List<CombatUnit> copy = new ArrayList<>(aliveFoes);
                Collections.shuffle(copy, rng);
                yield copy.subList(0, Math.min(2, copy.size()));
            }
            case RANDOM_3 -> {
                List<CombatUnit> copy = new ArrayList<>(aliveFoes);
                Collections.shuffle(copy, rng);
                yield copy.subList(0, Math.min(3, copy.size()));
            }
            case ALL_ENEMIES -> aliveFoes;
            case LOWEST_HP_ENEMY -> aliveFoes.stream()
                    .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .map(List::of).orElse(List.of());
            case LOWEST_HP_ALLY -> aliveAllies.stream()
                    .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .map(List::of).orElse(List.of());
            case LOWEST_HP_ALLIES_2 -> aliveAllies.stream()
                    .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .limit(2)
                    .toList();
            case HIGHEST_ATK_ALLY -> aliveAllies.stream()
                    .filter(u -> actor == null || !u.getUnitId().equals(actor.getUnitId()))
                    .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk)
                            .thenComparingLong(CombatUnit::getMaxHp))
                    .or(() -> aliveAllies.stream().findFirst())
                    .map(List::of).orElse(List.of());
            case ALL_ALLIES -> aliveAllies;
        };
    }

    private CombatUnit selectSingleFront(CombatUnit actor, List<CombatUnit> foes) {
        List<CombatUnit> alive = foes.stream().filter(CombatUnit::isAlive).toList();
        if (alive.isEmpty()) {
            return null;
        }
        int actorLane = actor != null ? actor.getLane() : 1;
        Optional<CombatUnit> taunter = alive.stream()
                .filter(u -> u.hasStatus(StatusEffectType.TAUNT))
                .min(Comparator.comparingInt(CombatUnit::getColumn)
                        .thenComparingInt(u -> Math.abs(u.getLane() - actorLane))
                        .thenComparingInt(CombatUnit::getSlotIndex));
        if (taunter.isPresent()) {
            return taunter.get();
        }
        int minCol = alive.stream().mapToInt(CombatUnit::getColumn).min().orElse(0);
        return alive.stream()
                .filter(u -> u.getColumn() == minCol)
                .min(Comparator.comparingInt((CombatUnit u) -> Math.abs(u.getLane() - actorLane))
                        .thenComparingInt(CombatUnit::getLane))
                .orElse(null);
    }

    private boolean hasAlive(List<CombatUnit> units) {
        return units.stream().anyMatch(CombatUnit::isAlive);
    }

    private BattleEventDto deathEvent(int round, CombatUnit unit) {
        return new BattleEventDto(
                round, BattleEventType.DEATH, unit.getUnitId(), unit.getUnitId(),
                null, 0, 0, 0, unit.getSkill1Cd(), unit.getSkill2Cd(),
                false, false, null, List.of(), List.of(),
                unit.getTemplate().name() + " đã bị hạ gục!"
        );
    }

    private void syncActorEndOfTurnStatuses(List<BattleEventDto> events, int fromIdx, CombatUnit actor) {
        List<StatusEffectType> latestStatuses = actor.activeStatusList();
        for (int i = fromIdx; i < events.size(); i++) {
            BattleEventDto ev = events.get(i);
            boolean actorIsActor = actor.getUnitId().equals(ev.actorUnitId());
            boolean actorIsTarget = actor.getUnitId().equals(ev.targetUnitId());
            if (!actorIsActor && !actorIsTarget) {
                continue;
            }
            events.set(i, new BattleEventDto(
                    ev.round(),
                    ev.type(),
                    ev.actorUnitId(),
                    ev.targetUnitId(),
                    ev.skillName(),
                    ev.amount(),
                    actorIsTarget ? actor.getShield() : ev.shieldAfter(),
                    ev.targetHpAfter(),
                    ev.actorSkill1Cd(),
                    ev.actorSkill2Cd(),
                    ev.crit(),
                    ev.factionCounter(),
                    ev.appliedStatus(),
                    actorIsTarget ? latestStatuses : ev.targetStatuses(),
                    actorIsActor ? latestStatuses : ev.actorStatuses(),
                    ev.message(),
                    ev.hitDamages()
            ));
        }
    }
}
