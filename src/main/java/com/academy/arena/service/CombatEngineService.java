package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.RewardBundleDto;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Random;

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

            List<CombatUnit> turnOrder = new ArrayList<>();
            playerUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            enemyUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            turnOrder.sort(Comparator
                    .comparingInt(CombatUnit::getSpd).reversed()
                    .thenComparing(CombatUnit::isPlayerSide, Comparator.reverseOrder())
                    .thenComparingInt(CombatUnit::getSlotIndex));

            for (CombatUnit actor : turnOrder) {
                if (!actor.isAlive()) {
                    continue;
                }
                if (!hasAlive(playerUnits) || !hasAlive(enemyUnits)) {
                    break;
                }

                // 1. Start-of-turn Burn DoT
                if (actor.hasStatus(StatusEffectType.BURN)) {
                    CombatUnit.ActiveStatus burn = actor.getStatus(StatusEffectType.BURN);
                    int burnDmg = Math.max(10, (int) Math.round(burn.getValue()));
                    actor.applyDamage(burnDmg);
                    events.add(new BattleEventDto(
                            round, BattleEventType.DOT_TICK, actor.getUnitId(), actor.getUnitId(),
                            "Thiêu Đốt", burnDmg, actor.getShield(), actor.getCurrentHp(),
                            actor.getRage(), actor.getRage(), false, false,
                            StatusEffectType.BURN, actor.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " chịu " + burnDmg + " sát thương Thiêu Đốt!"
                    ));
                    if (!actor.isAlive()) {
                        events.add(deathEvent(round, actor));
                        continue;
                    }
                }

                // 2. Stun check
                if (actor.hasStatus(StatusEffectType.STUN)) {
                    actor.tickStatusesEndOfTurn();
                    events.add(new BattleEventDto(
                            round, BattleEventType.STUNNED, actor.getUnitId(), actor.getUnitId(),
                            "Choáng", 0, actor.getShield(), actor.getCurrentHp(),
                            actor.getRage(), actor.getRage(), false, false,
                            StatusEffectType.STUN, actor.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " bị Choáng, bỏ qua lượt!"
                    ));
                    continue;
                }

                List<CombatUnit> allies = actor.isPlayerSide() ? playerUnits : enemyUnits;
                List<CombatUnit> foes = actor.isPlayerSide() ? enemyUnits : playerUnits;

                int turnStartEventIdx = events.size();
                // 3. Action: Ultimate if rage >= 100 else Basic Attack
                if (actor.getRage() >= 100) {
                    executeUltimate(round, actor, allies, foes, rng, events);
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

    private void executeArtifactSkill(int round, ArtifactCombatSpec spec,
                                      List<CombatUnit> allies, List<CombatUnit> foes,
                                      Random rng, List<BattleEventDto> events) {
        ArtifactDefinition def = spec.definition();
        double lvScale = 1.0 + (Math.max(1, spec.level()) - 1) * 0.08;
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty()) return;

        double avgTeamAtk = aliveAllies.stream().mapToInt(CombatUnit::getEffectiveAtk).average().orElse(300.0);
        List<CombatUnit> targets = resolveTargets(def.skillTargetType(), allies, foes);

        for (CombatUnit target : targets) {
            if (!target.isAlive()) continue;
            if (def.damageMult() > 0.0) {
                double raw = avgTeamAtk * def.damageMult() * lvScale;
                double mitigation = 1000.0 / (1000.0 + Math.max(0, target.getEffectiveDef()));
                int dmg = Math.max(1, (int) Math.round(raw * mitigation));
                target.applyDamage(dmg);

                StatusEffectType applied = null;
                if (def.statusEffect() != null && target.isAlive() && rng.nextDouble() <= def.effectChance()) {
                    double val = def.statusEffect() == StatusEffectType.BURN ? avgTeamAtk * 0.35 * lvScale : 0.0;
                    target.applyStatus(def.statusEffect(), def.effectDuration(), val);
                    applied = def.statusEffect();
                }

                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, target.getUnitId(),
                        spec.name(), dmg, target.getShield(), target.getCurrentHp(),
                        0, target.getRage(), false, false, applied,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] đánh " + target.getTemplate().name() + " gây " + dmg + " ST"
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                ));
                if (!target.isAlive()) {
                    events.add(deathEvent(round, target));
                }
            } else if (def.healHpPct() > 0.0) {
                int healAmt = (int) Math.round(target.getMaxHp() * def.healHpPct() * lvScale);
                int actualHeal = target.heal(healAmt);
                if (def.shieldHpPct() > 0.0) {
                    int shieldAmt = (int) Math.round(target.getMaxHp() * def.shieldHpPct() * lvScale);
                    target.applyShield(shieldAmt, def.effectDuration());
                }
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, target.getUnitId(),
                        spec.name(), actualHeal, target.getShield(), target.getCurrentHp(),
                        0, target.getRage(), false, false, StatusEffectType.SHIELD,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] hồi " + actualHeal + " HP & tạo Khiên cho " + target.getTemplate().name()
                ));
            }
        }

        if (def.rageBoost() > 0) {
            for (CombatUnit ally : aliveAllies) {
                ally.addRage(def.rageBoost());
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, null, ally.getUnitId(),
                        spec.name(), 0, ally.getShield(), ally.getCurrentHp(),
                        0, ally.getRage(), false, false, null,
                        ally.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] tăng +" + def.rageBoost() + " Nộ cho " + ally.getTemplate().name()
                ));
            }
        }
    }

    private void executeBasicAttack(int round, CombatUnit actor, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events) {
        CombatUnit target = selectSingleFront(foes);
        if (target == null) {
            return;
        }
        actor.addRage(50);
        DamageResult dmg = computeDamage(actor, target, 1.0, false, rng);
        target.applyDamage(dmg.damage());
        if (target.isAlive()) {
            target.addRage(25);
        }

        events.add(new BattleEventDto(
                round, BattleEventType.BASIC_ATTACK, actor.getUnitId(), target.getUnitId(),
                actor.getTemplate().normalSkillName(), dmg.damage(), target.getShield(), target.getCurrentHp(),
                actor.getRage(), target.getRage(), dmg.crit(), dmg.counter(),
                null, target.activeStatusList(), actor.activeStatusList(),
                actor.getTemplate().name() + " dùng " + actor.getTemplate().normalSkillName()
                        + " đánh " + target.getTemplate().name() + " gây " + dmg.damage() + " ST"
                        + (dmg.crit() ? " [BẠO KÍCH!]" : "") + (dmg.counter() ? " [KHẮC CHẾ]" : "")
        ));

        if (!target.isAlive()) {
            events.add(deathEvent(round, target));
        }
    }

    private void executeUltimate(int round, CombatUnit actor, List<CombatUnit> allies, List<CombatUnit> foes,
                                 Random rng, List<BattleEventDto> events) {
        SkillDefinition ult = actor.getTemplate().ultimateSkill();
        actor.resetRage();

        List<CombatUnit> targets = resolveTargets(ult.targetType(), allies, foes);
        if (targets.isEmpty()) {
            return;
        }

        boolean isHealSkill = ult.healMultiplier() > 0.0 && ult.multiplier() <= 0.0;
        for (CombatUnit target : targets) {
            if (!target.isAlive()) {
                continue;
            }
            if (isHealSkill) {
                int healAmt = (int) Math.round(actor.getEffectiveAtk() * ult.healMultiplier());
                int actualHeal = target.heal(healAmt);
                StatusEffectType applied = null;
                if (ult.effectType() == StatusEffectType.ATK_UP || ult.effectType() == StatusEffectType.SHIELD) {
                    double val = ult.effectType() == StatusEffectType.SHIELD
                            ? actor.getEffectiveAtk() * ult.effectPower()
                            : ult.effectPower();
                    target.applyStatus(ult.effectType(), ult.effectDuration(), val);
                    applied = ult.effectType();
                }
                events.add(new BattleEventDto(
                        round, BattleEventType.HEAL, actor.getUnitId(), target.getUnitId(),
                        ult.name(), actualHeal, target.getShield(), target.getCurrentHp(),
                        actor.getRage(), target.getRage(), false, false,
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        actor.getTemplate().name() + " thi triển " + ult.name()
                                + " hồi " + actualHeal + " HP cho " + target.getTemplate().name()
                ));
            } else {
                boolean bonusCrit = ult.targetType() == SkillTargetType.LOWEST_HP_ENEMY;
                DamageResult dmg = computeDamage(actor, target, ult.multiplier(), bonusCrit, rng);
                target.applyDamage(dmg.damage());
                if (target.isAlive()) {
                    target.addRage(20);
                }

                StatusEffectType applied = null;
                if (ult.effectType() != null && ult.effectType() != StatusEffectType.SHIELD
                        && target.isAlive() && rng.nextDouble() <= ult.effectChance()) {
                    double val = ult.effectType() == StatusEffectType.BURN
                            ? actor.getEffectiveAtk() * ult.effectPower()
                            : ult.effectPower();
                    target.applyStatus(ult.effectType(), ult.effectDuration(), val);
                    applied = ult.effectType();
                }

                events.add(new BattleEventDto(
                        round, BattleEventType.ULTIMATE, actor.getUnitId(), target.getUnitId(),
                        ult.name(), dmg.damage(), target.getShield(), target.getCurrentHp(),
                        actor.getRage(), target.getRage(), dmg.crit(), dmg.counter(),
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        actor.getTemplate().name() + " tung Tuyệt Kỹ [" + ult.name() + "] vào "
                                + target.getTemplate().name() + " gây " + dmg.damage() + " ST"
                                + (dmg.crit() ? " [BẠO KÍCH!]" : "")
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                ));

                if (!target.isAlive()) {
                    events.add(deathEvent(round, target));
                }
            }
        }

        // Team Shield secondary or tank ultimate
        if (ult.grantsTeamShield() || (!isHealSkill && ult.effectType() == StatusEffectType.SHIELD)) {
            double shieldMult = ult.grantsTeamShield() ? ult.teamShieldMult() : ult.effectPower();
            int shieldDur = Math.max(2, ult.effectDuration());
            int shieldVal = (int) Math.round(actor.getEffectiveAtk() * shieldMult);
            for (CombatUnit ally : allies) {
                if (ally.isAlive()) {
                    ally.applyShield(shieldVal, shieldDur);
                    events.add(new BattleEventDto(
                            round, BattleEventType.BUFF, actor.getUnitId(), ally.getUnitId(),
                            ult.name(), shieldVal, ally.getShield(), ally.getCurrentHp(),
                            actor.getRage(), ally.getRage(), false, false,
                            StatusEffectType.SHIELD, ally.activeStatusList(), actor.activeStatusList(),
                            actor.getTemplate().name() + " tạo Khiên (" + shieldVal + ") cho " + ally.getTemplate().name()
                    ));
                }
            }
        }
    }

    private record DamageResult(int damage, boolean crit, boolean counter) {
    }

    private DamageResult computeDamage(CombatUnit actor, CombatUnit target, double multiplier,
                                       boolean extraCrit, Random rng) {
        double atk = actor.getEffectiveAtk() * multiplier;
        double def = Math.max(0, target.getEffectiveDef());
        double mitigation = 1000.0 / (1000.0 + def);

        boolean counter = actor.getTemplate().faction().counters(target.getTemplate().faction());
        double counterMult = counter ? 1.25 : 1.0;
        double critChance = actor.getCritRate() + (counter ? 0.10 : 0.0) + (extraCrit ? 0.15 : 0.0);
        boolean crit = rng.nextDouble() < Math.min(0.85, critChance);
        double critMult = crit ? 1.50 : 1.0;

        double variance = 0.95 + rng.nextDouble() * 0.10;
        int finalDmg = Math.max(1, (int) Math.round(atk * mitigation * counterMult * critMult * variance));
        return new DamageResult(finalDmg, crit, counter);
    }

    private List<CombatUnit> resolveTargets(SkillTargetType type, List<CombatUnit> allies, List<CombatUnit> foes) {
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        if (aliveFoes.isEmpty() && (type != SkillTargetType.ALL_ALLIES && type != SkillTargetType.LOWEST_HP_ALLY)) {
            return List.of();
        }
        return switch (type) {
            case FRONT_SINGLE -> {
                CombatUnit u = selectSingleFront(aliveFoes);
                yield u != null ? List.of(u) : List.of();
            }
            case BACK_SINGLE -> {
                List<CombatUnit> back = aliveFoes.stream().filter(u -> !u.isFrontRow()).toList();
                List<CombatUnit> pool = back.isEmpty() ? aliveFoes : back;
                yield List.of(pool.get(0));
            }
            case FRONT_ROW -> {
                List<CombatUnit> front = aliveFoes.stream().filter(CombatUnit::isFrontRow).toList();
                yield front.isEmpty() ? aliveFoes : front;
            }
            case BACK_ROW -> {
                List<CombatUnit> back = aliveFoes.stream().filter(u -> !u.isFrontRow()).toList();
                yield back.isEmpty() ? aliveFoes : back;
            }
            case ALL_ENEMIES -> aliveFoes;
            case LOWEST_HP_ENEMY -> aliveFoes.stream()
                    .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .map(List::of).orElse(List.of());
            case LOWEST_HP_ALLY -> aliveAllies.stream()
                    .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .map(List::of).orElse(List.of());
            case ALL_ALLIES -> aliveAllies;
        };
    }

    private CombatUnit selectSingleFront(List<CombatUnit> foes) {
        return foes.stream()
                .filter(CombatUnit::isAlive)
                .sorted(Comparator.comparingInt(CombatUnit::getSlotIndex))
                .findFirst()
                .orElse(null);
    }

    private boolean hasAlive(List<CombatUnit> units) {
        return units.stream().anyMatch(CombatUnit::isAlive);
    }

    private BattleEventDto deathEvent(int round, CombatUnit unit) {
        return new BattleEventDto(
                round, BattleEventType.DEATH, unit.getUnitId(), unit.getUnitId(),
                null, 0, 0, 0, unit.getRage(), unit.getRage(),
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
                    ev.actorRageAfter(),
                    ev.targetRageAfter(),
                    ev.crit(),
                    ev.factionCounter(),
                    ev.appliedStatus(),
                    actorIsTarget ? latestStatuses : ev.targetStatuses(),
                    actorIsActor ? latestStatuses : ev.actorStatuses(),
                    ev.message()
            ));
        }
    }
}
