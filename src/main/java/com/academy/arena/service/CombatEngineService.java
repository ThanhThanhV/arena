package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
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

    public record DuelMonsterCombatSlot(
            DuelMonsterCode code,
            String name,
            String skillName,
            String colorHex,
            int skillLevel
    ) {
    }

    public record DuelDiskCombatSpec(
            int level,
            int tier,
            long duelHp,
            long duelAtk,
            List<DuelMonsterCombatSlot> slots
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
                playerUnits, enemyUnits, playerAura, enemyAura, seed, null, null);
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
        return simulate(stageNumber, stageCode, stageTitle, backgroundKey,
                playerUnits, enemyUnits, playerAura, enemyAura, seed, playerArtifact, null);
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
            ArtifactCombatSpec playerArtifact,
            DuelDiskCombatSpec playerDuelDisk
    ) {
        Random rng = new Random(seed);
        List<BattleUnitSnapshotDto> initialSnapshots = new ArrayList<>();
        playerUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));
        enemyUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));

        List<BattleEventDto> events = new ArrayList<>();
        int lastRound = 1;
        playerUnits.forEach(u -> { u.setTeam(playerUnits); u.setOpponents(enemyUnits); });
        enemyUnits.forEach(u -> { u.setTeam(enemyUnits); u.setOpponents(playerUnits); });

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

            // Thiên phú đầu trận / Thánh Linh hồi sinh đầu hiệp
            triggerRoundStartTalents(round, playerUnits, rng, events);
            triggerRoundStartTalents(round, enemyUnits, rng, events);

            // Start-of-round Skill 4 (Combat Passive) triggers
            triggerStartOfRoundPassives(round, playerUnits, events);
            triggerStartOfRoundPassives(round, enemyUnits, events);
            if (round == 1) {
                triggerGojoBattleStart(round, playerUnits, enemyUnits, events);
                triggerGojoBattleStart(round, enemyUnits, playerUnits, events);
            }

            // Start-of-round Duel Disk Monster rotation trigger (Học Viện Bá Vương: phát đầu mỗi hiệp, Slot 0 -> 1 -> 2 -> 3)
            if (playerDuelDisk != null && playerDuelDisk.slots() != null && !playerDuelDisk.slots().isEmpty()
                    && hasAlive(playerUnits) && hasAlive(enemyUnits)) {
                DuelMonsterCombatSlot activeMon = playerDuelDisk.slots().get((round - 1) % playerDuelDisk.slots().size());
                executeDuelDiskSkill(round, playerDuelDisk, activeMon, playerUnits, enemyUnits, rng, events);
            }
            if (!hasAlive(playerUnits) || !hasAlive(enemyUnits)) {
                break;
            }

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

                // 0. Đầu lượt: Tịnh Hóa / Tái Sinh
                actor.resetTurnCounters();
                maybeTriggerPurifyTalent(round, actor, rng, events);
                maybeTriggerRegeneration(round, actor, events);

                // 1. Start-of-turn DoTs (BURN, BLEED, POISON) with stacks
                boolean diedFromDot = false;
                for (StatusEffectType dotType : List.of(StatusEffectType.BURN, StatusEffectType.BLEED, StatusEffectType.POISON)) {
                    if (!actor.isAlive() || !actor.hasStatus(dotType)) {
                        continue;
                    }
                    CombatUnit.ActiveStatus dot = actor.getStatus(dotType);
                    int stacks = Math.max(1, dot.getStacks());
                    long dotDmg = Math.max(10L, Math.round(dot.getValue() * stacks
                            * (1.0 - actor.talentSecondary(TalentCode.TENACITY))
                            - actor.talentPrimary(TalentCode.ODD_GUARD)));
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
                        if (handleUnitDefeated(round, actor, rng, events)) {
                            diedFromDot = true;
                            break;
                        }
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
                boolean actedThisTurn = true;

                if (actor.getGojoKit() != null) {
                    // Gojo Satoru (TAB_Skill 525171): 10 lượt đầu không hành động; từ lượt 11 đánh thường hệ số 50% ma pháp
                    if (round <= 10) {
                        actedThisTurn = false;
                    } else {
                        executeBasicAttack(round, actor, foes, rng, events, actor.getGojoKit().basicAfter10Mult());
                    }
                } else if (actor.hasStatus(StatusEffectType.SILENCE)) {
                    executeBasicAttack(round, actor, foes, rng, events);
                } else if (round >= skill2.firstCastRound() && actor.getSkill2Cd() == 0) {
                    executeActiveSkill(round, actor, skill2, true, allies, foes, rng, events);
                    maybeTriggerUltRecast(round, actor, skill2, allies, foes, rng, events);
                } else if (round >= skill1.firstCastRound() && actor.getSkill1Cd() == 0) {
                    executeActiveSkill(round, actor, skill1, false, allies, foes, rng, events);
                } else {
                    executeBasicAttack(round, actor, foes, rng, events);
                }

                actor.tickStatusesEndOfTurn();
                syncActorEndOfTurnStatuses(events, turnStartEventIdx, actor);

                // Gojo Satoru (525171): khi địch hành động, Gojo phe đối diện lập tức phản kích bằng Thuật thức Phản Chuyển-Hách
                if (actedThisTurn && actor.isAlive() && hasAlive(playerUnits) && hasAlive(enemyUnits)) {
                    triggerGojoRedCounters(round, actor, foes, rng, events);
                }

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
            if (!unit.isAlive()) {
                continue;
            }
            if (!unit.isPassive2Unlocked() || unit.getTemplate().combatPassiveType() == null) {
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
                    handleUnitDefeated(round, target, rng, events);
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

    private void executeDuelDiskSkill(int round, DuelDiskCombatSpec disk, DuelMonsterCombatSlot mon,
                                      List<CombatUnit> allies, List<CombatUnit> foes,
                                      Random rng, List<BattleEventDto> events) {
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty() || aliveFoes.isEmpty()) return;

        int lv = Math.max(1, Math.min(5, mon.skillLevel()));
        double lvScale = 1.0 + (lv - 1) * 0.12;
        double teamAvgAtk = aliveAllies.stream().mapToLong(CombatUnit::getEffectiveAtk).average().orElse(300.0);
        double effectiveDuelAtk = Math.max(disk.duelAtk() * 0.55, teamAvgAtk * 0.65) * lvScale;
        String actorTag = "DUEL:" + mon.code().name();
        String label = mon.name() + " • " + mon.skillName();

        switch (mon.code()) {
            case RA_PHOENIX -> {
                for (CombatUnit target : aliveFoes) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.15, target);
                    target.applyDamage(dmg);
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.BURN, 2, effectiveDuelAtk * 0.25)
                            ? StatusEffectType.BURN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] thiêu đốt " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
            }
            case DARK_MAGICIAN -> {
                List<CombatUnit> picked = pickRandomAlive(aliveFoes, 3, rng);
                for (CombatUnit target : picked) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.35, target);
                    target.applyDamage(dmg);
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.DEF_DOWN, 2, 0.20)
                            ? StatusEffectType.DEF_DOWN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] đánh " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
            }
            case WINGED_KURIBOH -> {
                double healPct = 0.12 + (lv - 1) * 0.02;
                double shieldPct = 0.10 + (lv - 1) * 0.02;
                for (CombatUnit ally : aliveAllies) {
                    long healAmt = Math.max(1L, Math.round(ally.getMaxHp() * healPct));
                    long actualHeal = ally.heal(healAmt);
                    long shieldAmt = Math.max(1L, Math.round(ally.getMaxHp() * shieldPct));
                    ally.applyShield(shieldAmt, 2);
                    emitDuelEvent(round, actorTag, ally, label, actualHeal, StatusEffectType.SHIELD,
                            "🎴 Duel Disk [" + label + "] hồi " + actualHeal + " HP & tạo Giáp Ảo cho " + ally.getTemplate().name(), events);
                }
            }
            case BLUE_EYES_DRAGON -> {
                for (CombatUnit target : aliveFoes) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.22, target);
                    target.applyDamage(dmg);
                    emitDuelEvent(round, actorTag, target, label, dmg, null,
                            "🎴 Duel Disk [" + label + "] xung kích " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.ATK_UP, 2, 0.15);
                    emitDuelEvent(round, actorTag, ally, label, 0L, StatusEffectType.ATK_UP,
                            "🎴 Duel Disk [" + label + "] tăng Công cho " + ally.getTemplate().name(), events);
                }
            }
            case OBELISK_TITAN -> {
                List<CombatUnit> front = resolveTargets(null, SkillTargetType.FRONT_ROW, allies, foes, rng);
                for (CombatUnit target : front) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.60, target);
                    target.applyDamage(dmg);
                    emitDuelEvent(round, actorTag, target, label, dmg, null,
                            "🎴 Duel Disk [" + label + "] nghiền nát " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.ATK_UP, 2, 0.18);
                    emitDuelEvent(round, actorTag, ally, label, 0L, StatusEffectType.ATK_UP,
                            "🎴 Duel Disk [" + label + "] tăng +18% Công cho " + ally.getTemplate().name(), events);
                }
            }
            case SLIFER_SKY -> {
                List<CombatUnit> picked = pickRandomAlive(aliveFoes, 3, rng);
                for (CombatUnit target : picked) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.32, target);
                    target.applyDamage(dmg);
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.ATK_DOWN, 2, 0.15)
                            ? StatusEffectType.ATK_DOWN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] giật sét " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
            }
            case RED_EYES_DRAGON -> {
                List<CombatUnit> back = resolveTargets(null, SkillTargetType.BACK_ROW, allies, foes, rng);
                for (CombatUnit target : back) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.42, target);
                    target.applyDamage(dmg);
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.BURN, 2, effectiveDuelAtk * 0.28)
                            ? StatusEffectType.BURN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] thiêu đốt " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) handleUnitDefeated(round, target, rng, events);
                }
            }
            case STARDUST_DRAGON -> {
                double shieldPct = 0.13 + (lv - 1) * 0.02;
                for (CombatUnit ally : aliveAllies) {
                    ally.cleanseDebuffs(5);
                    long shieldAmt = Math.max(1L, Math.round(ally.getMaxHp() * shieldPct));
                    ally.applyShield(shieldAmt, 2);
                    ally.applyStatus(StatusEffectType.DEF_UP, 2, 0.18);
                    emitDuelEvent(round, actorTag, ally, label, shieldAmt, StatusEffectType.SHIELD,
                            "🎴 Duel Disk [" + label + "] thanh tẩy & tạo Khiên Tinh Quang cho " + ally.getTemplate().name(), events);
                }
            }
        }
    }

    private long computeDuelDamage(double raw, CombatUnit target) {
        double mitigation = 1000.0 / (1000.0 + Math.max(0L, target.getEffectiveDef()));
        return Math.max(1L, Math.round(raw * mitigation * target.getDamageTakenMultiplier()));
    }

    private List<CombatUnit> pickRandomAlive(List<CombatUnit> pool, int maxCount, Random rng) {
        List<CombatUnit> copy = new ArrayList<>(pool);
        Collections.shuffle(copy, rng);
        return copy.subList(0, Math.min(maxCount, copy.size()));
    }

    private void emitDuelEvent(int round, String actorTag, CombatUnit target, String skillLabel,
                               long amount, StatusEffectType appliedStatus, String msg, List<BattleEventDto> events) {
        events.add(new BattleEventDto(
                round, BattleEventType.DUEL_DISK_SKILL, actorTag, target.getUnitId(),
                skillLabel, amount, target.getShield(), target.getCurrentHp(),
                target.getSkill1Cd(), target.getSkill2Cd(), false, false, appliedStatus,
                target.activeStatusList(), List.of(), msg
        ));
    }

    private void executeBasicAttack(int round, CombatUnit actor, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events) {
        executeBasicAttack(round, actor, foes, rng, events, 1.0);
    }

    private void executeBasicAttack(int round, CombatUnit actor, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events, double damageMultiplier) {
        CombatUnit target = selectSingleFront(actor, foes);
        if (target == null) {
            return;
        }
        if (target.getEffectiveDodge() > 0.0) {
            double counterAcc = actor.getTemplate().faction().counters(target.getTemplate().faction()) ? COUNTER_ACCURACY_BONUS : 0.0;
            double dodgeChance = Math.max(0.0, Math.min(0.35, target.getEffectiveDodge() - (actor.getEffectiveAccuracy() - 1.0 + counterAcc)));
            if (dodgeChance > 0.0 && rng.nextDouble() < dodgeChance) {
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, target.getUnitId(), target.getUnitId(),
                        "Né tránh", 0L, target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                        null, target.activeStatusList(), actor.activeStatusList(),
                        "💨 " + target.getTemplate().name() + " né tránh đòn đánh của " + actor.getTemplate().name() + "!"
                ));
                return;
            }
        }
        DamageResult dmg = computeDamage(actor, target, damageMultiplier, false, rng);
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

        boolean targetDied = false;
        if (!target.isAlive()) {
            targetDied = handleUnitDefeated(round, target, rng, events);
            if (targetDied) {
                maybeTriggerExecuteHeal(round, actor, events);
            }
        } else {
            applyOnHitTalents(round, actor, target, dmg.damage(), rng, events);
        }
        maybeTriggerLifeSteal(round, actor, dmg.damage(), events);
        if (actor.isAlive()) {
            maybeTriggerThornsReflect(round, target, actor, dmg.damage(), rng, events);
        }
        if (actor.isAlive() && !targetDied && target.isAlive()) {
            maybeTriggerCounterAttack(round, target, actor, rng, events);
        }
        if (actor.isAlive()) {
            maybeTriggerPursuits(round, actor, targetDied, dmg.crit(), foes, rng, events);
        }
    }

    private void executeActiveSkill(int round, CombatUnit actor, SkillDefinition skill, boolean isUltimate,
                                    List<CombatUnit> allies, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events) {
        executeActiveSkill(round, actor, skill, isUltimate, allies, foes, rng, events, 1.0);
    }

    /**
     * @param effectScale hệ số hiệu quả (sát thương, khống chế, hồi phục, khiên) — 0.5 cho lần Liên Phát.
     */
    private void executeActiveSkill(int round, CombatUnit actor, SkillDefinition skill, boolean isUltimate,
                                    List<CombatUnit> allies, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events, double effectScale) {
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
        long totalDirectDamage = 0L;
        CombatUnit lastDamagedTarget = null;
        record DamagedTarget(CombatUnit unit, long damage) {}
        List<DamagedTarget> damagedTargets = new ArrayList<>();
        List<CombatUnit> counterDefenders = new ArrayList<>();
        boolean anyCrit = false;
        boolean healedAny = false;

        for (CombatUnit target : targets) {
            if (!target.isAlive()) {
                continue;
            }
            if (isSupportSkill) {
                List<StatusEffectType> cleansed = skill.cleansesAllies()
                        ? target.cleanseDebuffs(isUltimate ? 2 : 1)
                        : List.of();
                long healAmt = 0L;
                if (skill.healMaxHpPct() > 0.0) {
                    healAmt = Math.round(target.getMaxHp() * skill.healMaxHpPct()
                            * (1.0 + actor.getEffectiveHealBonus()));
                } else if (skill.healMultiplier() > 0.0) {
                    healAmt = Math.round(actor.getEffectiveAtk() * skill.healMultiplier()
                            * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                            * (1.0 + actor.getEffectiveHealBonus()));
                }
                healAmt = Math.round(healAmt * effectScale);
                healedAny |= healAmt > 0;
                boolean healBlocked = healAmt > 0 && target.hasStatus(StatusEffectType.HEAL_BLOCK);
                long actualHeal = healAmt > 0 ? target.heal(healAmt) : 0L;
                StatusEffectType applied = null;
                if (skill.effectType() != null && skill.effectType().isBuff()
                        && rng.nextDouble() <= skill.effectChance()) {
                    double val = skill.effectType() == StatusEffectType.SHIELD
                            ? actor.getEffectiveAtk() * skill.effectPower()
                                    * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                            : skill.effectPower();
                    boolean selfApplied = target.getUnitId().equals(actor.getUnitId());
                    target.applyStatus(skill.effectType(), skill.effectDuration(), val, selfApplied);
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
                double skillMult = skill.multiplier() * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                        * effectScale;
                DamageResult dmg = computeDamage(actor, target, skillMult, bonusCrit, rng);
                target.applyDamage(dmg.damage());

                List<StatusEffectType> dispelled = (skill.dispelsEnemies() && target.isAlive())
                        ? target.dispelBuffs(1)
                        : List.of();

                StatusEffectType applied = null;
                boolean blockedByImmunity = false;
                double effectiveDebuffChance = Math.max(0.15, Math.min(1.0,
                        skill.effectChance() + actor.getEffectiveEffectHit() - target.getEffectiveEffectResist()))
                        * effectScale;
                if (skill.effectType() != null && !skill.effectType().isBuff()
                        && target.isAlive() && rng.nextDouble() <= effectiveDebuffChance) {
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

                totalDirectDamage += dmg.damage();
                anyCrit |= dmg.crit();
                lastDamagedTarget = target;
                damagedTargets.add(new DamagedTarget(target, dmg.damage()));
                if (!target.isAlive()) {
                    if (handleUnitDefeated(round, target, rng, events)) {
                        killedCount++;
                    }
                } else {
                    counterDefenders.add(target);
                    applyOnHitTalents(round, actor, target, dmg.damage(), rng, events);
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
                        boolean selfApplied = ally.getUnitId().equals(actor.getUnitId());
                        ally.applyStatus(skill.effectType(), buffDur, skill.effectPower(), selfApplied);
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
                actor.applyStatus(skill.effectType(), buffDur, skill.effectPower(), true);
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
            long selfShieldVal = Math.max(1L, Math.round(actor.getMaxHp() * skill.selfShieldMult() * effectScale));
            actor.applyShield(selfShieldVal, Math.max(2, skill.effectDuration()), true);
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
            actor.applyStatus(StatusEffectType.TAUNT, tauntDur, 0.0, true);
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
            long shieldVal = Math.round(actor.getEffectiveAtk() * shieldMult * effectScale);
            for (CombatUnit ally : allies) {
                if (ally.isAlive()) {
                    boolean selfApplied = ally.getUnitId().equals(actor.getUnitId());
                    ally.applyShield(shieldVal, shieldDur, selfApplied);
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

        // Post-skill Passive 2 & Talent triggers (LifeSteal, Thorns, Execute heal, RAMPING_ATK, Counter, Combo)
        if (!isSupportSkill && totalDirectDamage > 0L) {
            maybeTriggerLifeSteal(round, actor, totalDirectDamage, events);
            for (DamagedTarget dt : damagedTargets) {
                if (!actor.isAlive()) {
                    break;
                }
                maybeTriggerThornsReflect(round, dt.unit(), actor, dt.damage(), rng, events);
            }
        }
        for (int k = 0; k < killedCount; k++) {
            maybeTriggerExecuteHeal(round, actor, events);
        }
        if (isSupportSkill && healedAny) {
            maybeTriggerClearHeart(round, actor, allies, rng, events);
        }
        triggerPostSkillPassives(round, actor, allies, events);
        for (CombatUnit defender : counterDefenders) {
            if (!actor.isAlive()) {
                break;
            }
            maybeTriggerCounterAttack(round, defender, actor, rng, events);
        }
        if (!isSupportSkill && actor.isAlive() && totalDirectDamage > 0L) {
            maybeTriggerPursuits(round, actor, killedCount > 0, anyCrit, foes, rng, events);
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
            handleUnitDefeated(round, attacker, rng, events);
        }
    }

    /** Tịnh Hóa: đầu lượt có tỉ lệ tịnh hóa MỌI trạng thái xấu của bản thân. */
    private void maybeTriggerPurifyTalent(int round, CombatUnit actor, Random rng, List<BattleEventDto> events) {
        int grade = actor.getTalentGrade(TalentCode.PURIFY_MIND);
        if (grade <= 0 || !actor.isAlive() || !actor.hasAnyDebuff()) {
            return;
        }
        if (rng.nextDouble() >= TalentCode.PURIFY_MIND.getPrimaryValue(grade)) {
            return;
        }
        List<StatusEffectType> removed = actor.cleanseDebuffs(99);
        if (!removed.isEmpty()) {
            talentEvent(round, actor, actor, TalentCode.PURIFY_MIND, 0L, null, events,
                    "💧 Thiên Phú [" + TalentCode.PURIFY_MIND.getDisplayName() + "] giúp " + actor.getTemplate().name()
                            + " tịnh hóa " + removed.size() + " trạng thái xấu!");
        }
    }

    /** Tái Sinh: đầu lượt hồi % HP tối đa. */
    private void maybeTriggerRegeneration(int round, CombatUnit actor, List<BattleEventDto> events) {
        double pct = actor.talentPrimary(TalentCode.REGENERATION);
        if (pct <= 0.0 || !actor.isAlive()) {
            return;
        }
        long healed = actor.heal(Math.max(1L, Math.round(actor.getMaxHp() * pct)));
        if (healed > 0L) {
            events.add(new BattleEventDto(
                    round, BattleEventType.HEAL, actor.getUnitId(), actor.getUnitId(),
                    TalentCode.REGENERATION.getDisplayName(), healed, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                    actor.activeStatusList(), actor.activeStatusList(),
                    "💚 Thiên Phú [" + TalentCode.REGENERATION.getDisplayName() + "] giúp " + actor.getTemplate().name()
                            + " hồi " + healed + " HP"
            ));
        }
    }

    /** Hiệu ứng thiên phú đầu trận (Khiên, Miễn S.Thương, Anh Dũng, Chuyên Chú) và Thánh Linh hồi sinh đầu hiệp. */
    private void triggerRoundStartTalents(int round, List<CombatUnit> team, Random rng, List<BattleEventDto> events) {
        if (round == 1) {
            // Khiên (độc quyền): dùng % HP bản thân tạo khiên toàn đội 2 lượt, không cộng dồn → lấy người cao nhất
            CombatUnit giver = null;
            long best = 0L;
            for (CombatUnit u : team) {
                if (!u.isAlive() || !u.hasTalent(TalentCode.AEGIS_WARD)) {
                    continue;
                }
                long val = Math.max(1L, Math.round(u.getMaxHp() * u.talentPrimary(TalentCode.AEGIS_WARD)));
                if (val > best) {
                    best = val;
                    giver = u;
                }
            }
            if (giver != null) {
                int dur = (int) Math.round(giver.talentSecondary(TalentCode.AEGIS_WARD));
                for (CombatUnit ally : team) {
                    if (!ally.isAlive()) {
                        continue;
                    }
                    ally.applyShield(best, Math.max(1, dur));
                    talentEvent(round, giver, ally, TalentCode.AEGIS_WARD, best, StatusEffectType.SHIELD, events,
                            "🔷 Thiên Phú [" + TalentCode.AEGIS_WARD.getDisplayName() + "] của " + giver.getTemplate().name()
                                    + " tạo Khiên " + best + " cho " + ally.getTemplate().name());
                }
            }
            for (CombatUnit u : team) {
                if (!u.isAlive()) {
                    continue;
                }
                startAura(round, u, TalentCode.START_GUARD, "🛡️", "tăng " + pct(u.talentPrimary(TalentCode.START_GUARD)) + " Miễn sát thương", events);
                if (u.isMagicDamage()) {
                    startAura(round, u, TalentCode.SOUL_FOCUS, "🎯", "tăng " + pct(u.talentPrimary(TalentCode.SOUL_FOCUS)) + " ST ma pháp", events);
                } else {
                    startAura(round, u, TalentCode.VALOR, "🦁", "tăng " + pct(u.talentPrimary(TalentCode.VALOR)) + " ST vật lý", events);
                }
            }
        }
        // Thánh Linh: linh hồn có tỉ lệ hồi sinh mỗi hiệp (+5%/hiệp, hiệp thứ 5 chắc chắn)
        for (CombatUnit u : team) {
            if (u.isAlive() || !u.isSoulPending()) {
                continue;
            }
            int n = u.advanceSoulRound();
            if (u.isReviveBlocked(round)) {
                continue;
            }
            double chance = n >= 5 ? 1.0 : u.talentPrimary(TalentCode.HOLY_SPIRIT) + 0.05 * (n - 1);
            if (rng.nextDouble() < chance) {
                u.endSoul(true);
                reviveUnit(round, u, TalentCode.HOLY_SPIRIT, u.talentSecondary(TalentCode.HOLY_SPIRIT), "👼", events);
            }
        }
    }

    private void startAura(int round, CombatUnit u, TalentCode code, String emoji, String what, List<BattleEventDto> events) {
        if (!u.hasTalent(code)) {
            return;
        }
        int turns = (int) Math.round(u.talentSecondary(code));
        u.startTalentAura(code, Math.max(1, turns));
        talentEvent(round, u, u, code, 0L, null, events,
                emoji + " Thiên Phú [" + code.getDisplayName() + "]: " + u.getTemplate().name() + " " + what
                        + " trong " + Math.max(1, turns) + " lượt");
    }

    private static String pct(double v) {
        double p = Math.round(v * 1000.0) / 10.0;
        return (p == Math.floor(p) ? String.valueOf((long) p) : String.valueOf(p)) + "%";
    }

    private void talentEvent(int round, CombatUnit actor, CombatUnit target, TalentCode code, long amount,
                             StatusEffectType applied, List<BattleEventDto> events, String msg) {
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), target.getUnitId(),
                code.getDisplayName(), amount, target.getShield(), target.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, applied,
                target.activeStatusList(), actor.activeStatusList(), msg
        ));
    }

    /** Hệ số chống khống chế: Khống Chế của người đánh − Kháng Khống Chế của mục tiêu. */
    private static double controlFactor(CombatUnit actor, CombatUnit target) {
        return Math.max(0.2, Math.min(1.5, 1.0 + actor.getEffectiveEffectHit() - target.getEffectiveEffectResist()));
    }

    /** Thiên phú kích hoạt "khi tấn công" lên mục tiêu còn sống sau đòn đánh. */
    private void applyOnHitTalents(int round, CombatUnit actor, CombatUnit target, long damage,
                                   Random rng, List<BattleEventDto> events) {
        if (!actor.isAlive() || !target.isAlive() || !actor.hasAnyTalent()) {
            return;
        }
        String an = actor.getTemplate().name();
        String tn = target.getTemplate().name();
        int g = actor.getTalentGrade(TalentCode.SHOCK_STUN);
        if (g > 0 && damage > target.getMaxHp() * TalentCode.SHOCK_STUN.getPrimaryValue(g)
                && rng.nextDouble() < TalentCode.SHOCK_STUN.getSecondaryValue(g) * controlFactor(actor, target)
                && target.applyStatus(StatusEffectType.STUN, 2, 0.0)) {
            talentEvent(round, actor, target, TalentCode.SHOCK_STUN, 0L, StatusEffectType.STUN, events,
                    "💫 Thiên Phú [" + TalentCode.SHOCK_STUN.getDisplayName() + "]: " + an + " làm " + tn + " Choáng 2 lượt!");
        }
        g = actor.getTalentGrade(TalentCode.PROVOKE);
        if (g > 0 && target.isAlive()
                && rng.nextDouble() < TalentCode.PROVOKE.getPrimaryValue(g) * controlFactor(actor, target)
                && target.applyProvoke(actor, (int) Math.round(TalentCode.PROVOKE.getSecondaryValue(g)))) {
            talentEvent(round, actor, target, TalentCode.PROVOKE, 0L, StatusEffectType.PROVOKED, events,
                    "📢 Thiên Phú [" + TalentCode.PROVOKE.getDisplayName() + "]: " + an + " khiêu khích " + tn + "!");
        }
        g = actor.getTalentGrade(TalentCode.SLOW_STRIKE);
        if (g > 0 && rng.nextDouble() < TalentCode.SLOW_STRIKE.getPrimaryValue(g)
                && target.applyStatus(StatusEffectType.SPD_DOWN, 2, TalentCode.SLOW_STRIKE.getSecondaryValue(g))) {
            talentEvent(round, actor, target, TalentCode.SLOW_STRIKE, 0L, StatusEffectType.SPD_DOWN, events,
                    "🐌 Thiên Phú [" + TalentCode.SLOW_STRIKE.getDisplayName() + "]: " + tn + " bị giảm 10% Tốc độ 2 lượt");
        }
        g = actor.getTalentGrade(TalentCode.HEAL_CURSE);
        if (g > 0 && rng.nextDouble() < TalentCode.HEAL_CURSE.getPrimaryValue(g)) {
            double v = TalentCode.HEAL_CURSE.getSecondaryValue(g);
            CombatUnit.ActiveStatus cur = target.getStatus(StatusEffectType.HEAL_REDUCE);
            if (cur == null || cur.getValue() <= v) {
                if (target.applyStatus(StatusEffectType.HEAL_REDUCE, 3, v)) {
                    talentEvent(round, actor, target, TalentCode.HEAL_CURSE, 0L, StatusEffectType.HEAL_REDUCE, events,
                            "🥀 Thiên Phú [" + TalentCode.HEAL_CURSE.getDisplayName() + "]: trị liệu của " + tn
                                    + " giảm " + pct(v) + " trong 3 lượt");
                }
            }
        }
        g = actor.getTalentGrade(TalentCode.DISPEL_STRIKE);
        if (g > 0 && rng.nextDouble() < TalentCode.DISPEL_STRIKE.getPrimaryValue(g)) {
            List<StatusEffectType> removed = target.dispelBuffs((int) Math.round(TalentCode.DISPEL_STRIKE.getSecondaryValue(g)));
            if (!removed.isEmpty()) {
                talentEvent(round, actor, target, TalentCode.DISPEL_STRIKE, 0L, null, events,
                        "🧹 Thiên Phú [" + TalentCode.DISPEL_STRIKE.getDisplayName() + "]: xóa " + removed.size()
                                + " hiệu ứng tốt của " + tn);
            }
        }
        g = actor.getTalentGrade(TalentCode.SOUL_SEVER);
        if (g > 0 && rng.nextDouble() < TalentCode.SOUL_SEVER.getPrimaryValue(g)) {
            target.blockRevive(round + 1);
            talentEvent(round, actor, target, TalentCode.SOUL_SEVER, 0L, null, events,
                    "💀 Thiên Phú [" + TalentCode.SOUL_SEVER.getDisplayName() + "]: " + tn + " không thể hồi sinh trong 2 lượt");
        }
    }

    /** Thanh Tâm: kỹ năng trị liệu có tỉ lệ xóa toàn bộ trạng thái xấu của 1 đồng đội. */
    private void maybeTriggerClearHeart(int round, CombatUnit actor, List<CombatUnit> allies,
                                        Random rng, List<BattleEventDto> events) {
        int g = actor.getTalentGrade(TalentCode.CLEAR_HEART);
        if (g <= 0 || !actor.isAlive() || rng.nextDouble() >= TalentCode.CLEAR_HEART.getPrimaryValue(g)) {
            return;
        }
        List<CombatUnit> debuffed = allies.stream().filter(a -> a.isAlive() && a.hasAnyDebuff()).toList();
        if (debuffed.isEmpty()) {
            return;
        }
        CombatUnit ally = debuffed.get(rng.nextInt(debuffed.size()));
        List<StatusEffectType> removed = ally.cleanseDebuffs(99);
        talentEvent(round, actor, ally, TalentCode.CLEAR_HEART, 0L, null, events,
                "🕊️ Thiên Phú [" + TalentCode.CLEAR_HEART.getDisplayName() + "]: xóa " + removed.size()
                        + " trạng thái xấu của " + ally.getTemplate().name());
    }

    private void maybeTriggerLifeSteal(int round, CombatUnit actor, long directDamage, List<BattleEventDto> events) {
        double lsPct = actor.getEffectiveLifeSteal();
        if (lsPct <= 0.0 || !actor.isAlive() || directDamage <= 0L) {
            return;
        }
        long healAmt = Math.max(1L, Math.round(directDamage * lsPct * (1.0 + actor.getEffectiveHealBonus())));
        long actualHeal = actor.heal(healAmt);
        if (actualHeal > 0L) {
            TalentCode src = actor.isMagicDamage() ? TalentCode.GREED : TalentCode.LIFE_STEAL;
            String label = actor.hasTalent(src) ? src.getDisplayName() : "Hút Máu";
            events.add(new BattleEventDto(
                    round, BattleEventType.HEAL, actor.getUnitId(), actor.getUnitId(),
                    label, actualHeal, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                    actor.activeStatusList(), actor.activeStatusList(),
                    "🩸 [" + label + "] giúp " + actor.getTemplate().name() + " hồi " + actualHeal + " HP"
            ));
        }
    }

    /** Phản Thương: khi chịu sát thương có tỉ lệ bắn lại một phần. */
    private void maybeTriggerThornsReflect(int round, CombatUnit defender, CombatUnit attacker,
                                           long directDamageTaken, Random rng, List<BattleEventDto> events) {
        int grade = defender.getTalentGrade(TalentCode.THORNS_REFLECT);
        if (grade <= 0 || !attacker.isAlive() || directDamageTaken <= 0L) {
            return;
        }
        if (rng.nextDouble() >= TalentCode.THORNS_REFLECT.getPrimaryValue(grade)) {
            return;
        }
        long reflectDmg = Math.max(1L, Math.round(directDamageTaken * TalentCode.THORNS_REFLECT.getSecondaryValue(grade)));
        attacker.applyDamage(reflectDmg);
        attacker.setLastAttacker(defender);
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, defender.getUnitId(), attacker.getUnitId(),
                TalentCode.THORNS_REFLECT.getDisplayName(), reflectDmg, attacker.getShield(), attacker.getCurrentHp(),
                defender.getSkill1Cd(), defender.getSkill2Cd(), false, false, null,
                attacker.activeStatusList(), defender.activeStatusList(),
                "✴️ Thiên Phú [" + TalentCode.THORNS_REFLECT.getDisplayName() + "] của " + defender.getTemplate().name()
                        + " phản " + reflectDmg + " ST cho " + attacker.getTemplate().name()
        ));
        if (!attacker.isAlive()) {
            handleUnitDefeated(round, attacker, rng, events);
        }
    }

    /**
     * Thiên phú Liên Phát (bản gốc: Vật Liên / Pháp Liên, gộp làm một): tỉ lệ 20/30/40/50% thi triển lại Tuyệt Kỹ
     * ngay sau khi tung, hiệu quả (sát thương, khống chế, hồi phục, khiên) của lần liên phát giảm 50%.
     * Mỗi lần chỉ liên phát 1 lần (không nối chuỗi).
     */
    private void maybeTriggerUltRecast(int round, CombatUnit actor, SkillDefinition ult,
                                       List<CombatUnit> allies, List<CombatUnit> foes,
                                       Random rng, List<BattleEventDto> events) {
        int grade = actor.getTalentGrade(TalentCode.ULT_RECAST);
        if (grade <= 0 || !actor.isAlive()) {
            return;
        }
        if (foes.stream().noneMatch(CombatUnit::isAlive)) {
            return;
        }
        if (rng.nextDouble() >= TalentCode.ULT_RECAST.getPrimaryValue(grade)) {
            return;
        }
        double scale = TalentCode.ULT_RECAST.getSecondaryValue(grade);
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), actor.getUnitId(),
                TalentCode.ULT_RECAST.getDisplayName(), 0L, actor.getShield(), actor.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                null, actor.activeStatusList(), actor.activeStatusList(),
                "🔁 Thiên Phú [Liên Phát]! " + actor.getTemplate().name() + " liên phát Tuyệt Kỹ [" + ult.name()
                        + "] (hiệu quả " + pct(scale) + ")"
        ));
        executeActiveSkill(round, actor, ult, true, allies, foes, rng, events, scale);
    }

    /**
     * Truy Kích (vật công hạ gục mục tiêu) / Bạo Truy (vật công bạo kích): đánh thêm kẻ địch HP thấp nhất.
     * Tối đa 2 lần mỗi lượt (bản gốc giới hạn liên kích / truy kích / bạo truy 2 lần/lượt).
     */
    private void maybeTriggerPursuits(int round, CombatUnit actor, boolean killed, boolean crit,
                                      List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        if (!actor.isAlive() || actor.isMagicDamage()) {
            return;
        }
        if (killed) {
            tryPursuit(round, actor, TalentCode.COMBO_STRIKE, foes, rng, events);
        }
        if (crit) {
            tryPursuit(round, actor, TalentCode.CRIT_PURSUIT, foes, rng, events);
        }
    }

    private void tryPursuit(int round, CombatUnit actor, TalentCode code, List<CombatUnit> foes,
                            Random rng, List<BattleEventDto> events) {
        int grade = actor.getTalentGrade(code);
        if (grade <= 0 || !actor.isAlive() || actor.getPursuitsThisTurn() >= 2) {
            return;
        }
        if (rng.nextDouble() >= code.getPrimaryValue(grade)) {
            return;
        }
        CombatUnit target = foes.stream()
                .filter(CombatUnit::isAlive)
                .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                .orElse(null);
        if (target == null) {
            return;
        }
        actor.addPursuit();
        DamageResult hit = computeDamage(actor, target, code.getSecondaryValue(grade), false, rng);
        target.applyDamage(hit.damage());
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), target.getUnitId(),
                code.getDisplayName(), hit.damage(), target.getShield(), target.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), hit.crit(), hit.counter(),
                null, target.activeStatusList(), actor.activeStatusList(),
                "⚔️ Thiên Phú [" + code.getDisplayName() + "]! " + actor.getTemplate().name() + " đánh thêm "
                        + target.getTemplate().name() + " gây " + hit.damage() + " ST"
                        + (hit.crit() ? " [BẠO KÍCH!]" : "")
        ));
        maybeTriggerLifeSteal(round, actor, hit.damage(), events);
        boolean died = false;
        if (!target.isAlive()) {
            died = handleUnitDefeated(round, target, rng, events);
            if (died) {
                maybeTriggerExecuteHeal(round, actor, events);
            }
        }
        maybeTriggerPursuits(round, actor, died, hit.crit(), foes, rng, events);
    }

    /**
     * Xử lý tử vong: Thần Hộ / Hộ Mệnh (hồi sinh ngay, mỗi trận 1 lần) → nếu chết hẳn: Thánh Linh hóa linh hồn,
     * Vinh Quang buff đồng đội. Diệt Hồn chặn mọi hồi sinh; Xua Hồn hạ gục thì cấm Thánh Linh.
     */
    private boolean handleUnitDefeated(int round, CombatUnit unit, Random rng, List<BattleEventDto> events) {
        if (unit.isAlive()) {
            return false;
        }
        boolean blocked = unit.isReviveBlocked(round);
        if (!blocked) {
            int g = unit.getTalentGrade(TalentCode.RESURRECTION);
            if (g > 0 && !unit.isResurrectionUsed() && rng.nextDouble() < TalentCode.RESURRECTION.getPrimaryValue(g)) {
                unit.markResurrectionUsed();
                reviveUnit(round, unit, TalentCode.RESURRECTION, TalentCode.RESURRECTION.getSecondaryValue(g), "🔥", events);
                return false;
            }
            g = unit.getTalentGrade(TalentCode.GUARDIAN_LIFE);
            if (g > 0 && !unit.isGuardianLifeUsed() && rng.nextDouble() < TalentCode.GUARDIAN_LIFE.getPrimaryValue(g)) {
                unit.markGuardianLifeUsed();
                reviveUnit(round, unit, TalentCode.GUARDIAN_LIFE, TalentCode.GUARDIAN_LIFE.getSecondaryValue(g), "🕯️", events);
                return false;
            }
        }
        events.add(deathEvent(round, unit));
        triggerGojoSixEyesOnEnemyDeath(round, unit, events);
        if (unit.hasTalent(TalentCode.HOLY_SPIRIT) && !unit.isHolySpiritUsed() && !unit.isSoulBanned()) {
            CombatUnit killer = unit.getLastAttacker();
            if (killer != null && killer.hasTalent(TalentCode.SOUL_BANISH)) {
                unit.banSoul();
                talentEvent(round, killer, unit, TalentCode.SOUL_BANISH, 0L, null, events,
                        "☠️ Thiên Phú [" + TalentCode.SOUL_BANISH.getDisplayName() + "]: " + killer.getTemplate().name()
                                + " cấm Thánh Linh của " + unit.getTemplate().name());
            } else {
                unit.becomeSoul();
                talentEvent(round, unit, unit, TalentCode.HOLY_SPIRIT, 0L, null, events,
                        "👼 " + unit.getTemplate().name() + " hóa thành linh hồn [" + TalentCode.HOLY_SPIRIT.getDisplayName() + "]");
            }
        }
        int glory = unit.getTalentGrade(TalentCode.GLORY);
        if (glory > 0 && rng.nextDouble() < TalentCode.GLORY.getPrimaryValue(glory)) {
            double v = TalentCode.GLORY.getSecondaryValue(glory);
            for (CombatUnit ally : unit.getTeam()) {
                if (!ally.isAlive()) {
                    continue;
                }
                ally.applyStatus(StatusEffectType.ATK_UP, 3, v);
                talentEvent(round, unit, ally, TalentCode.GLORY, Math.round(v * 100), StatusEffectType.ATK_UP, events,
                        "👑 Thiên Phú [" + TalentCode.GLORY.getDisplayName() + "] của " + unit.getTemplate().name()
                                + ": " + ally.getTemplate().name() + " +" + pct(v) + " Tấn công 3 lượt");
            }
        }
        return true;
    }

    private void reviveUnit(int round, CombatUnit unit, TalentCode source, double hpPct, String emoji,
                            List<BattleEventDto> events) {
        long revivedHp = unit.revive(Math.max(1L, Math.round(unit.getMaxHp() * hpPct)));
        events.add(new BattleEventDto(
                round, BattleEventType.HEAL, unit.getUnitId(), unit.getUnitId(),
                source.getDisplayName(), revivedHp, unit.getShield(), unit.getCurrentHp(),
                unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, null,
                unit.activeStatusList(), unit.activeStatusList(),
                emoji + " Thiên Phú [" + source.getDisplayName() + "]! " + unit.getTemplate().name()
                        + " hồi sinh với " + revivedHp + " HP!"
        ));
        startAura(round, unit, TalentCode.ECHO_DODGE, "🔔", "tăng " + pct(unit.talentPrimary(TalentCode.ECHO_DODGE)) + " Né tránh", events);
        startAura(round, unit, TalentCode.DESCEND, "🌟", "tăng " + pct(unit.talentPrimary(TalentCode.DESCEND)) + " Tấn công", events);
        triggerGojoSixEyesChaseOnRevive(round, unit, events);
    }

    /** Gojo Satoru — đầu trận: Triển khai {Khoảng Trống Vô Tận} (525174) + 5 tầng Miễn S.Thương {Lục Nhãn} (525173). */
    private void triggerGojoBattleStart(int round, List<CombatUnit> team, List<CombatUnit> foes, List<BattleEventDto> events) {
        for (CombatUnit gojo : team) {
            CombatUnit.GojoKitSpec kit = gojo.getGojoKit();
            if (kit == null || !gojo.isAlive()) continue;
            if (kit.domainUnlocked()) {
                long bonusPct = Math.round(kit.domainDmgTakenBonus() * 100);
                for (CombatUnit foe : foes) {
                    if (!foe.isAlive()) continue;
                    foe.applyDomainVulnerability(kit.domainDmgTakenBonus());
                    events.add(new BattleEventDto(
                            round, BattleEventType.BUFF, gojo.getUnitId(), foe.getUnitId(),
                            "Triển khai {Khoảng Trống Vô Tận}", bonusPct, foe.getShield(), foe.getCurrentHp(),
                            gojo.getSkill1Cd(), gojo.getSkill2Cd(), false, false, null,
                            foe.activeStatusList(), gojo.activeStatusList(),
                            gojo.getTemplate().name() + " tung Tuyệt Kỹ [Triển khai {Khoảng Trống Vô Tận}]! "
                                    + foe.getTemplate().name() + " rơi vào Lĩnh Vực (+ " + bonusPct + "% ST nhận vào)"
                    ));
                }
            }
            if (kit.sixEyesUnlocked()) {
                double totalDr = kit.sixEyesDrPerStack() * 5.0;
                gojo.activateSixEyesDr(totalDr, 4);
                long totalPct = Math.round(totalDr * 100);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, gojo.getUnitId(), gojo.getUnitId(),
                        "Lục Nhãn", totalPct, gojo.getShield(), gojo.getCurrentHp(),
                        gojo.getSkill1Cd(), gojo.getSkill2Cd(), false, false, null,
                        gojo.activeStatusList(), gojo.activeStatusList(),
                        "👁️ " + gojo.getTemplate().name() + " kích hoạt [Lục Nhãn]: +5 tầng Miễn S.Thương (" + totalPct + "%, 4 lượt, không thể thanh tẩy)"
                ));
            }
        }
    }

    /** Gojo Satoru (525171): khi địch hành động, phản kích Thuật thức Phản Chuyển-Hách gây 97%–168% ST ma pháp lên địch đó. */
    private void triggerGojoRedCounters(int round, CombatUnit actingEnemy, List<CombatUnit> gojoTeam,
                                        Random rng, List<BattleEventDto> events) {
        if (!actingEnemy.isAlive()) return;
        for (CombatUnit gojo : gojoTeam) {
            CombatUnit.GojoKitSpec kit = gojo.getGojoKit();
            if (kit == null || !gojo.isAlive() || !actingEnemy.isAlive()) continue;
            if (gojo.hasStatus(StatusEffectType.STUN) || gojo.hasStatus(StatusEffectType.FREEZE)) continue;
            DamageResult dmg = computeDamage(gojo, actingEnemy, kit.redCounterMult(), false, rng);
            actingEnemy.applyDamage(dmg.damage());
            actingEnemy.setLastAttacker(gojo);
            events.add(new BattleEventDto(
                    round, BattleEventType.ACTIVE_SKILL, gojo.getUnitId(), actingEnemy.getUnitId(),
                    "Thuật thức Phản Chuyển-Hách", dmg.damage(), actingEnemy.getShield(), actingEnemy.getCurrentHp(),
                    gojo.getSkill1Cd(), gojo.getSkill2Cd(), dmg.crit(), dmg.counter(), null,
                    actingEnemy.activeStatusList(), gojo.activeStatusList(),
                    "🔴 " + gojo.getTemplate().name() + " phản kích [Thuật thức Phản Chuyển-Hách] lên "
                            + actingEnemy.getTemplate().name() + " gây " + dmg.damage() + " ST ma pháp"
                            + (dmg.crit() ? " [BẠO KÍCH!]" : "")
            ));
            maybeTriggerLifeSteal(round, gojo, dmg.damage(), events);
            if (!actingEnemy.isAlive()) {
                handleUnitDefeated(round, actingEnemy, rng, events);
                break;
            }
        }
    }

    /** Gojo Satoru (525173 — Lục Nhãn): khi địch tử vong, tăng +6%–12% Công (tối đa 3 tầng, không thể thanh tẩy). */
    private void triggerGojoSixEyesOnEnemyDeath(int round, CombatUnit deadUnit, List<BattleEventDto> events) {
        for (CombatUnit gojo : deadUnit.getOpponents()) {
            CombatUnit.GojoKitSpec kit = gojo.getGojoKit();
            if (kit == null || !kit.sixEyesUnlocked() || !gojo.isAlive()) continue;
            if (gojo.addSixEyesAtkStack(kit.sixEyesAtkOnKill())) {
                long pct = Math.round(kit.sixEyesAtkOnKill() * 100);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, gojo.getUnitId(), gojo.getUnitId(),
                        "Lục Nhãn", pct, gojo.getShield(), gojo.getCurrentHp(),
                        gojo.getSkill1Cd(), gojo.getSkill2Cd(), false, false, null,
                        gojo.activeStatusList(), gojo.activeStatusList(),
                        "👁️ " + gojo.getTemplate().name() + " kích hoạt [Lục Nhãn]: +" + pct + "% Công (Tầng "
                                + gojo.getSixEyesAtkStacks() + "/3, không thể thanh tẩy)"
                ));
            }
        }
    }

    /** Gojo Satoru (525173 — Lục Nhãn): khi đơn thể địch hồi sinh, truy sát mục tiêu gây 10%–20% ST ma pháp. */
    private void triggerGojoSixEyesChaseOnRevive(int round, CombatUnit revivedUnit, List<BattleEventDto> events) {
        for (CombatUnit gojo : revivedUnit.getOpponents()) {
            CombatUnit.GojoKitSpec kit = gojo.getGojoKit();
            if (kit == null || !kit.sixEyesUnlocked() || !gojo.isAlive() || !revivedUnit.isAlive()) continue;
            DamageResult dmg = computeDamage(gojo, revivedUnit, kit.sixEyesChaseMult(), false, new Random(round * 997L + revivedUnit.getSlotIndex()));
            revivedUnit.applyDamage(dmg.damage());
            revivedUnit.setLastAttacker(gojo);
            events.add(new BattleEventDto(
                    round, BattleEventType.ACTIVE_SKILL, gojo.getUnitId(), revivedUnit.getUnitId(),
                    "Lục Nhãn", dmg.damage(), revivedUnit.getShield(), revivedUnit.getCurrentHp(),
                    gojo.getSkill1Cd(), gojo.getSkill2Cd(), dmg.crit(), dmg.counter(), null,
                    revivedUnit.activeStatusList(), gojo.activeStatusList(),
                    "👁️ " + gojo.getTemplate().name() + " truy kích [Lục Nhãn] lên " + revivedUnit.getTemplate().name()
                            + " vừa hồi sinh, gây " + dmg.damage() + " ST ma pháp"
            ));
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

    /** Khắc hệ theo bản gốc: +25% sát thương và +20% chính xác (giảm tỉ lệ bị né). */
    static final double COUNTER_DAMAGE_MULT = 1.25;
    static final double COUNTER_ACCURACY_BONUS = 0.20;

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
        double pierce = actor.getEffectiveArmorPierce();
        if (pierce > 0.0) {
            def *= Math.max(0.0, 1.0 - pierce);
        }
        double mitigation = 1000.0 / (1000.0 + def);

        boolean counter = actor.getTemplate().faction().counters(target.getTemplate().faction());
        double counterMult = counter ? COUNTER_DAMAGE_MULT : 1.0;
        double critChance = Math.max(0.0, actor.getEffectiveCritRate() - target.getEffectiveCritResist())
                + (extraCrit ? 0.15 : 0.0);
        boolean crit = rng.nextDouble() < Math.min(0.85, critChance);
        double critMult = crit ? actor.getEffectiveCritDamage() : 1.0;
        double dmgBonusMult = 1.0 + actor.getEffectiveDamageBonus();

        double variance = 0.95 + rng.nextDouble() * 0.10;
        double talentMult = talentDamageMultiplier(actor, target);
        // Chấn Động: ST ma pháp cuối dao động ngẫu nhiên [P, 110%]
        int shockGrade = actor.isMagicDamage() ? actor.getTalentGrade(TalentCode.SHOCKWAVE) : 0;
        if (shockGrade > 0) {
            double lo = TalentCode.SHOCKWAVE.getPrimaryValue(shockGrade);
            double hi = Math.max(lo, TalentCode.SHOCKWAVE.getSecondaryValue(shockGrade));
            talentMult *= lo + rng.nextDouble() * (hi - lo);
        }
        long finalDmg = Math.max(1L, Math.round(atk * passiveBonusMult * dmgBonusMult * mitigation * counterMult * critMult
                * target.getDamageTakenMultiplier() * target.getDirectDamageReductionMultiplier() * variance * talentMult));
        // Thần Xá: một đòn vượt 40% HP tối đa có tỉ lệ bị giảm sát thương
        int pardon = target.getTalentGrade(TalentCode.DIVINE_PARDON);
        if (pardon > 0 && finalDmg > target.getMaxHp() * 0.40
                && rng.nextDouble() < TalentCode.DIVINE_PARDON.getSecondaryValue(pardon)) {
            finalDmg = Math.max(1L, Math.round(finalDmg * (1.0 - TalentCode.DIVINE_PARDON.getTertiaryValue(pardon))));
        }
        target.setLastAttacker(actor);
        return new DamageResult(finalDmg, crit, counter);
    }

    /** Thiên phú tăng / giảm sát thương theo điều kiện giữa người đánh và mục tiêu. */
    static double talentDamageMultiplier(CombatUnit actor, CombatUnit target) {
        double up = 1.0;
        if (target.hasTalent(TalentCode.SACRED_MEND) || target.hasTalent(TalentCode.REGENERATION)) {
            up += actor.talentPrimary(TalentCode.SUPPRESS);
        }
        if (target.hasTalent(TalentCode.PHANTOM_STEP) || target.hasTalent(TalentCode.SWIFT_WIND)) {
            up += actor.talentSecondary(TalentCode.EAGLE_EYE);
        }
        if (target.hasTalent(TalentCode.HOLY_SPIRIT)) {
            up += actor.talentPrimary(TalentCode.SOUL_BANISH);
        }
        if (target.hasTalent(TalentCode.RESURRECTION) || target.hasTalent(TalentCode.GUARDIAN_LIFE)) {
            up += actor.talentSecondary(TalentCode.SOUL_SEVER);
        }
        double down = 1.0;
        down -= actor.isMagicDamage() ? target.talentPrimary(TalentCode.MAGIC_WARD) : target.talentPrimary(TalentCode.IRON_WALL);
        if (actor.hasTalent(TalentCode.FURY_CRIT) || actor.hasTalent(TalentCode.ULT_RECAST)) {
            down -= target.talentPrimary(TalentCode.DIVINE_BODY);
        }
        if (actor.hasTalent(TalentCode.DAMAGE_AMP) || actor.hasTalent(TalentCode.ARCANE_POWER)) {
            down -= target.talentSecondary(TalentCode.PHANTOM_STEP);
        }
        return up * Math.max(0.30, down);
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
        if (type == SkillTargetType.FRONT_SINGLE || type == SkillTargetType.BACK_SINGLE
                || type == SkillTargetType.HIGHEST_ATK_ENEMY || type == SkillTargetType.LOWEST_HP_ENEMY) {
            CombatUnit provoker = provokerOf(actor, aliveFoes);
            if (provoker != null) {
                return List.of(provoker);
            }
        }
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
            case HIGHEST_ATK_ENEMIES_2 -> aliveFoes.stream()
                    .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed()
                            .thenComparing(Comparator.comparingLong(CombatUnit::getMaxHp).reversed())
                            .thenComparingInt(CombatUnit::getSlotIndex))
                    .limit(2)
                    .toList();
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
        CombatUnit provoker = provokerOf(actor, alive);
        if (provoker != null) {
            return provoker;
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

    private static CombatUnit provokerOf(CombatUnit actor, List<CombatUnit> aliveFoes) {
        String id = actor != null ? actor.getProvokerId() : null;
        if (id == null) {
            return null;
        }
        return aliveFoes.stream().filter(u -> u.isAlive() && id.equals(u.getUnitId())).findFirst().orElse(null);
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

    public static boolean isPlayerDamageAgainstEnemy(BattleEventDto ev) {
        if (ev == null || ev.targetUnitId() == null || !ev.targetUnitId().startsWith("E_")) {
            return false;
        }
        return switch (ev.type()) {
            case BASIC_ATTACK, ACTIVE_SKILL, ULTIMATE, PASSIVE_TRIGGER ->
                    ev.actorUnitId() != null && ev.actorUnitId().startsWith("P_");
            case DOT_TICK, ARTIFACT_SKILL -> true;
            // Duel Disk is a player-side combat source (actor tag is not a hero unit ID).
            case DUEL_DISK_SKILL -> ev.actorUnitId() != null && ev.actorUnitId().startsWith("DUEL:");
            default -> false;
        };
    }

    private void syncActorEndOfTurnStatuses(List<BattleEventDto> events, int fromIdx, CombatUnit actor) {
        int lastActorIdx = -1;
        int lastTargetIdx = -1;
        for (int i = fromIdx; i < events.size(); i++) {
            BattleEventDto ev = events.get(i);
            if (actor.getUnitId().equals(ev.actorUnitId())) {
                lastActorIdx = i;
            }
            if (actor.getUnitId().equals(ev.targetUnitId())) {
                lastTargetIdx = i;
            }
        }
        if (lastActorIdx < 0 && lastTargetIdx < 0) {
            return;
        }
        List<StatusEffectType> latestStatuses = actor.activeStatusList();
        for (int i = fromIdx; i < events.size(); i++) {
            boolean patchActor = (i == lastActorIdx);
            boolean patchTarget = (i == lastTargetIdx);
            if (!patchActor && !patchTarget) {
                continue;
            }
            BattleEventDto ev = events.get(i);
            events.set(i, new BattleEventDto(
                    ev.round(),
                    ev.type(),
                    ev.actorUnitId(),
                    ev.targetUnitId(),
                    ev.skillName(),
                    ev.amount(),
                    patchTarget ? actor.getShield() : ev.shieldAfter(),
                    ev.targetHpAfter(),
                    ev.actorSkill1Cd(),
                    ev.actorSkill2Cd(),
                    ev.crit(),
                    ev.factionCounter(),
                    ev.appliedStatus(),
                    patchTarget ? latestStatuses : ev.targetStatuses(),
                    patchActor ? latestStatuses : ev.actorStatuses(),
                    ev.message(),
                    ev.hitDamages()
            ));
        }
    }
}
