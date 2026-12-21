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
import java.util.LinkedHashMap;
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
            ArtifactDefinition definition,
            double refineDmgBonusPct,
            double blessingAtkPct,
            double extraTargetChance
    ) {
        public ArtifactCombatSpec(
                String code,
                String name,
                String colorHex,
                int level,
                ArtifactDefinition definition) {
            this(code, name, colorHex, level, definition, 0.0, 0.0, 0.0);
        }
    }

    public record DuelMonsterCombatSlot(
            DuelMonsterCode code,
            String name,
            String skillName,
            String colorHex,
            int skillLevel,
            int originalCardId,
            int originalCardType,
            int originalCardQuality,
            int slotIndex
    ) {
        public DuelMonsterCombatSlot(DuelMonsterCode code, String name, String skillName, String colorHex, int skillLevel) {
            this(code, name, skillName, colorHex, skillLevel, 0, 0, 0, -1);
        }

        public DuelMonsterCombatSlot(DuelMonsterCode code, String name, String skillName, String colorHex, int skillLevel,
                                     int originalCardId, int originalCardType, int originalCardQuality) {
            this(code, name, skillName, colorHex, skillLevel, originalCardId, originalCardType, originalCardQuality, -1);
        }
    }

    public record DuelDiskCombatSpec(
            int level,
            int tier,
            long duelHp,
            long duelAtk,
            List<DuelMonsterCombatSlot> slots
    ) {
    }

    /** Đặc tả nhân vật Tiếp Ứng xuất chiến + Linh Sủng phối hợp (TAB_Hearten 101..110 + TAB_HeartenSprite + TAB_Rule[34]: kích hoạt từ hiệp 2, chu kỳ 4 hiệp). */
    public record SupportCombatSpec(
            int heartenId,
            String name,
            int icon,
            String skillName,
            int skillLv,
            int spriteStar,
            String spriteName
    ) {
        public SupportCombatSpec(int heartenId, String name, int icon, String skillName, int skillLv, int spriteStar) {
            this(heartenId, name, icon, skillName, skillLv, spriteStar, defaultSpriteName(heartenId));
        }

        public static String defaultSpriteName(int heartenId) {
            return switch (heartenId) {
                case 101 -> "Puck";
                case 102 -> "Bicorn";
                case 103 -> "Ukogi";
                case 104 -> "Leo";
                case 105 -> "Salome";
                case 106 -> "Nhẫn Phong";
                case 107 -> "Cheese Kun";
                case 108 -> "Chocobo";
                case 109 -> "Thỏ";
                case 110 -> "Tử Hồn Trùng";
                default -> "Linh Sủng";
            };
        }
    }

    /** Đặc tả Chiến Xa / Thần Giáp Cơ (TAB_SupportUpgrade + TAB_SupportReform) cho chiến đấu và hiệu ứng đầu trận. */
    public record SupportVehicleCombatSpec(
            int strengLevel,
            int reformLevel,
            int modelId,
            String name,
            int animation,
            String effectDesc,
            double reinforcementSpdBonusPct
    ) {
        public BattleReportDto.SupportVehicleBattleDto toDto() {
            return new BattleReportDto.SupportVehicleBattleDto(
                    strengLevel, reformLevel, modelId, name, animation, effectDesc, reinforcementSpdBonusPct);
        }
    }

    /** Bộ đệm thread-safe theo từng lần simulate() để không phải sửa chữ ký 15 hàm xử lý hạ gục nội bộ. */
    private static final class ReinforcementHolder {
        final SupportVehicleCombatSpec vehicle;
        final CombatUnit reinforcement;
        boolean deployed = false;
        int pendingEntrySlot = -1;

        ReinforcementHolder(SupportVehicleCombatSpec vehicle, CombatUnit reinforcement) {
            this.vehicle = vehicle;
            this.reinforcement = reinforcement;
        }
    }

    private static final ThreadLocal<ReinforcementHolder> ACTIVE_REINFORCEMENT = new ThreadLocal<>();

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
        return simulate(stageNumber, stageCode, stageTitle, backgroundKey,
                playerUnits, enemyUnits, playerAura, enemyAura, seed, playerArtifact, playerDuelDisk, null);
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
            DuelDiskCombatSpec playerDuelDisk,
            SupportCombatSpec playerSupport
    ) {
        return simulate(stageNumber, stageCode, stageTitle, backgroundKey,
                playerUnits, enemyUnits, playerAura, enemyAura, seed,
                playerArtifact, playerDuelDisk, playerSupport, null, null);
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
            DuelDiskCombatSpec playerDuelDisk,
            SupportCombatSpec playerSupport,
            SupportVehicleCombatSpec playerVehicle,
            CombatUnit playerReinforcement
    ) {
        Random rng = new Random(seed);
        List<CombatUnit> activePlayerUnits = new ArrayList<>(playerUnits);
        List<CombatUnit> activeEnemyUnits = new ArrayList<>(enemyUnits);

        List<BattleUnitSnapshotDto> initialSnapshots = new ArrayList<>();
        activePlayerUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));
        activeEnemyUnits.forEach(u -> initialSnapshots.add(u.toSnapshot()));

        // Chụp snapshot tướng Viện Quân thứ 6 trước trận (nếu hợp lệ và không trùng ID trong đội chính)
        CombatUnit validReinforcement = (playerReinforcement != null && playerReinforcement.isAlive())
                ? playerReinforcement : null;
        if (validReinforcement != null) {
            String rid = validReinforcement.getUnitId();
            if (activePlayerUnits.stream().anyMatch(u -> rid.equals(u.getUnitId()))) {
                validReinforcement = null;
            }
        }
        BattleUnitSnapshotDto reinforcementSnapshot = validReinforcement != null ? validReinforcement.toSnapshot() : null;
        ReinforcementHolder holder = validReinforcement != null ? new ReinforcementHolder(playerVehicle, validReinforcement) : null;

        List<BattleEventDto> events = new ArrayList<>();
        int lastRound = 1;
        activePlayerUnits.forEach(u -> { u.setTeam(activePlayerUnits); u.setOpponents(activeEnemyUnits); });
        activeEnemyUnits.forEach(u -> { u.setTeam(activeEnemyUnits); u.setOpponents(activePlayerUnits); });

        ACTIVE_REINFORCEMENT.set(holder);
        try {
        for (int round = 1; round <= MAX_ROUNDS; round++) {
            lastRound = round;
            events.add(new BattleEventDto(
                    round, BattleEventType.ROUND_START, null, null, null,
                    0, 0, 0, 0, 0, false, false, null, List.of(), List.of(),
                    "Hiệp " + round + " bắt đầu!"
            ));

            // Cooldowns tick down at the start of each round after Round 1 (Học Viện Bá Vương rules)
            if (round > 1) {
                activePlayerUnits.stream().filter(CombatUnit::isAlive).forEach(CombatUnit::tickCooldownsForNewRound);
                activeEnemyUnits.stream().filter(CombatUnit::isAlive).forEach(CombatUnit::tickCooldownsForNewRound);
            }

            // Thiên phú đầu trận / Thánh Linh hồi sinh đầu hiệp
            triggerRoundStartTalents(round, activePlayerUnits, rng, events);
            triggerRoundStartTalents(round, activeEnemyUnits, rng, events);

            // Start-of-round Skill 4 (Combat Passive) triggers
            triggerStartOfRoundPassives(round, activePlayerUnits, events);
            triggerStartOfRoundPassives(round, activeEnemyUnits, events);
            if (round == 1) {
                triggerGojoBattleStart(round, activePlayerUnits, activeEnemyUnits, events);
                triggerGojoBattleStart(round, activeEnemyUnits, activePlayerUnits, events);
                // UIFight.lua: khi Chiến Xa đã cải tạo lên Thần Giáp Cơ (reformLevel >= 1), phát hoạt ảnh buff đầu trận uieffect_241
                // (Lưu ý: chỉ số teamAttrs đã được áp sẵn trong CombatTeamBuilderService để tránh cộng chồng 2 lần)
                if (playerVehicle != null && playerVehicle.reformLevel() >= 1) {
                    events.add(new BattleEventDto(
                            round, BattleEventType.SUPPORT_VEHICLE_BUFF,
                            "VEHICLE:" + playerVehicle.modelId() + ":" + Math.max(1, playerVehicle.animation()),
                            null,
                            playerVehicle.name(),
                            playerVehicle.reformLevel(), 0, 0, 0, 0,
                            false, false, null, List.of(), List.of(),
                            playerVehicle.effectDesc() != null && !playerVehicle.effectDesc().isBlank()
                                    ? playerVehicle.effectDesc()
                                    : (playerVehicle.name() + " khai trận tăng cường toàn đội!")
                    ));
                }
            }

            // Đầu hiệp kích hoạt Duel Disk theo đúng chu kỳ 4 ô TAB_DueldiskHole (u_SkillRound: 1/5/9/13, 2/6/10/14, 3/7/11/15, 4/8/12)
            if (playerDuelDisk != null && playerDuelDisk.slots() != null && !playerDuelDisk.slots().isEmpty()
                    && hasAlive(activePlayerUnits) && hasAlive(activeEnemyUnits)) {
                boolean hasCanonicalSlotIndex = playerDuelDisk.slots().stream().anyMatch(s -> s.slotIndex() >= 0);
                DuelMonsterCombatSlot activeMon = null;
                if (hasCanonicalSlotIndex) {
                    int roundSlot = (round - 1) % 4;
                    activeMon = playerDuelDisk.slots().stream()
                            .filter(s -> s.slotIndex() == roundSlot)
                            .findFirst()
                            .orElse(null);
                } else {
                    activeMon = playerDuelDisk.slots().get((round - 1) % playerDuelDisk.slots().size());
                }
                if (activeMon != null) {
                    executeDuelDiskSkill(round, playerDuelDisk, activeMon, activePlayerUnits, activeEnemyUnits, rng, events);
                    flushPendingReinforcement(round, activePlayerUnits, activeEnemyUnits, events);
                }
            }
            if (!hasAlive(activePlayerUnits) || !hasAlive(activeEnemyUnits)) {
                break;
            }

            // Kỹ năng Tiếp Ứng xuất chiến chuẩn TAB_Rule[34]: sau hiệp 1 (từ hiệp 2), cứ 4 hiệp thi triển 1 lần (hiệp 2, 6, 10, 14)
            if (playerSupport != null && round >= 2 && (round - 2) % 4 == 0
                    && hasAlive(activePlayerUnits) && hasAlive(activeEnemyUnits)) {
                executeSupportSkill(round, playerSupport, activePlayerUnits, activeEnemyUnits, rng, events);
                flushPendingReinforcement(round, activePlayerUnits, activeEnemyUnits, events);
            }

            List<CombatUnit> turnOrder = new ArrayList<>();
            activePlayerUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            activeEnemyUnits.stream().filter(CombatUnit::isAlive).forEach(turnOrder::add);
            turnOrder.sort(Comparator
                    .comparingInt(CombatUnit::getEffectiveSpd).reversed()
                    .thenComparing(CombatUnit::isPlayerSide, Comparator.reverseOrder())
                    .thenComparingInt(CombatUnit::getSlotIndex));

            for (CombatUnit actor : turnOrder) {
                if (!actor.isAlive()) {
                    continue;
                }
                if (!hasAlive(activePlayerUnits) || !hasAlive(activeEnemyUnits)) {
                    break;
                }

                // 0. Đầu lượt: Tịnh Hóa / Tái Sinh
                actor.resetTurnCounters();
                maybeTriggerPurifyTalent(round, actor, rng, events);
                maybeTriggerRegeneration(round, actor, events);

                // 1. Start-of-turn DoTs (BURN, BLEED, POISON, CURSE) with independent status stacks
                boolean diedFromDot = false;
                for (StatusEffectType dotType : List.of(StatusEffectType.BURN, StatusEffectType.BLEED, StatusEffectType.POISON, StatusEffectType.CURSE)) {
                    if (!actor.isAlive() || !actor.hasStatus(dotType)) {
                        continue;
                    }
                    CombatUnit.ActiveStatus dot = actor.getStatus(dotType);
                    int stacks = Math.max(1, dot.getStacks());
                    double rawDot = dot.getValue() * stacks * actor.getDamageTakenMultiplier()
                            * (1.0 - actor.talentSecondary(TalentCode.TENACITY))
                            - actor.talentPrimary(TalentCode.ODD_GUARD);
                    long dotDmg = Math.max(10L, Math.round(rawDot));
                    if (dot.getSourceUnit() != null) {
                        actor.setLastAttacker(dot.getSourceUnit());
                    }
                    // Periodic damage is passive: it bypasses Belldandy's active-damage sharing.
                    applyDirectDamage(round, dot.getSourceUnit(), actor, dotDmg, false, rng, events, false, false);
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
                            if (dot.getSourceUnit() != null) {
                                maybeTriggerExecuteHeal(round, dot.getSourceUnit(), events);
                            }
                            diedFromDot = true;
                            break;
                        }
                    }
                }
                if (diedFromDot) {
                    continue;
                }

                // 1b. Kiểm tra Biến Hình đầu lượt (Songoku/Asta nếu HP tụt do DoT; Orochi chuyển hình thái <40%/≥40%; Asuka Bạo tẩu từ Hiệp 2)
                maybeTriggerHpThresholdTransform(round, actor, events);
                maybeTriggerTurnStartTransform(round, actor, events);

                List<CombatUnit> allies = actor.isPlayerSide() ? playerUnits : enemyUnits;
                List<CombatUnit> foes = actor.isPlayerSide() ? enemyUnits : playerUnits;
                SkillDefinition skill1 = actor.getEffectiveSkill1();
                SkillDefinition skill2 = actor.getEffectiveUltimate();
                boolean skill2Ready = round >= skill2.firstCastRound() && actor.getSkill2Cd() == 0;
                boolean skill1Ready = round >= skill1.firstCastRound() && actor.getSkill1Cd() == 0;
                boolean hasIgnoreControlUlt = skill2Ready && skill2.ignoreControl();
                boolean hasIgnoreControlS1 = skill1Ready && skill1.ignoreControl();

                // 2. Crowd Control skip check (STUN / FREEZE — chuẩn TAB_Skill.IgnoreCtr: Mikasa/Thor/Iori/Sasuke bỏ qua khống chế)
                if ((actor.hasStatus(StatusEffectType.STUN) || actor.hasStatus(StatusEffectType.FREEZE))
                        && !hasIgnoreControlUlt && !hasIgnoreControlS1) {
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
                    checkSoulBarrierExpiry(round, playerUnits, events);
                    checkSoulBarrierExpiry(round, enemyUnits, events);
                    continue;
                }

                int turnStartEventIdx = events.size();
                // 3. Action priority (Học Viện Bá Vương rules: SILENCE forces Basic Attack, trừ kỹ năng IgnoreCtr)
                boolean actedThisTurn = true;
                boolean hardControlled = actor.hasStatus(StatusEffectType.STUN) || actor.hasStatus(StatusEffectType.FREEZE);

                if (actor.getGojoKit() != null) {
                    // Gojo Satoru (TAB_Skill 525171): 10 lượt đầu không hành động; từ lượt 11 đánh thường hệ số 50% ma pháp
                    if (round <= 10) {
                        actedThisTurn = false;
                    } else {
                        executeBasicAttack(round, actor, foes, rng, events, actor.getGojoKit().basicAfter10Mult());
                    }
                } else if (hardControlled) {
                    if (hasIgnoreControlUlt) {
                        executeActiveSkill(round, actor, skill2, true, allies, foes, rng, events);
                        maybeTriggerUltRecast(round, actor, skill2, true, allies, foes, rng, events);
                    } else {
                        executeActiveSkill(round, actor, skill1, false, allies, foes, rng, events);
                        if (skill2.firstCastRound() == Integer.MAX_VALUE) {
                            maybeTriggerUltRecast(round, actor, skill1, false, allies, foes, rng, events);
                        }
                    }
                } else if ((actor.hasStatus(StatusEffectType.SILENCE)
                        || (actor.hasStatus(StatusEffectType.PROVOKED) && provokerOf(actor, foes) != null))
                        && !hasIgnoreControlUlt && !hasIgnoreControlS1) {
                    executeBasicAttack(round, actor, foes, rng, events);
                } else if (skill2Ready) {
                    executeActiveSkill(round, actor, skill2, true, allies, foes, rng, events);
                    maybeTriggerUltRecast(round, actor, skill2, true, allies, foes, rng, events);
                } else if (skill1Ready) {
                    executeActiveSkill(round, actor, skill1, false, allies, foes, rng, events);
                    if (skill2.firstCastRound() == Integer.MAX_VALUE) {
                        maybeTriggerUltRecast(round, actor, skill1, false, allies, foes, rng, events);
                    }
                } else {
                    executeBasicAttack(round, actor, foes, rng, events);
                }

                actor.tickStatusesEndOfTurn();
                maybeTickTimedTransformExpiry(round, actor, events);
                syncActorEndOfTurnStatuses(events, turnStartEventIdx, actor);
                checkSoulBarrierExpiry(round, activePlayerUnits, events);
                checkSoulBarrierExpiry(round, activeEnemyUnits, events);
                flushPendingReinforcement(round, activePlayerUnits, activeEnemyUnits, events);

                // Gojo Satoru (525171): khi địch hành động, Gojo phe đối diện lập tức phản kích bằng Thuật thức Phản Chuyển-Hách
                if (actedThisTurn && actor.isAlive() && hasAlive(activePlayerUnits) && hasAlive(activeEnemyUnits)) {
                    triggerGojoRedCounters(round, actor, foes, rng, events);
                    flushPendingReinforcement(round, activePlayerUnits, activeEnemyUnits, events);
                }

                if (!hasAlive(activePlayerUnits) || !hasAlive(activeEnemyUnits)) {
                    break;
                }
            }

            // 4. End-of-round Artifact trigger (chuẩn Weapon.lua: mỗi 3 hiệp 3, 6, 9, 12, 15)
            if (playerArtifact != null && hasAlive(activePlayerUnits) && hasAlive(activeEnemyUnits)
                    && shouldTriggerArtifact(playerArtifact, round)) {
                executeArtifactSkill(round, playerArtifact, activePlayerUnits, activeEnemyUnits, rng, events);
                flushPendingReinforcement(round, activePlayerUnits, activeEnemyUnits, events);
            }

            if (!hasAlive(activePlayerUnits) || !hasAlive(activeEnemyUnits)) {
                break;
            }
        }
        // Bảo vệ cuối cùng nếu Viện Quân chưa kịp vào sân sau pha DOT/sát thương kết thúc hiệp
        flushPendingReinforcement(lastRound, activePlayerUnits, activeEnemyUnits, events);
        } finally {
            ACTIVE_REINFORCEMENT.remove();
        }

        boolean playerAliveEnd = activePlayerUnits.stream().anyMatch(CombatUnit::isAlive);
        boolean enemyAliveEnd = activeEnemyUnits.stream().anyMatch(CombatUnit::isAlive);
        boolean victory = playerAliveEnd && !enemyAliveEnd;
        String endMsg = victory
                ? "Chiến thắng! Đội hình bạn đã hạ gục toàn bộ kẻ địch."
                : (enemyAliveEnd && playerAliveEnd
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
                new RewardBundleDto(0, 0, 0, 0, 0, false, null),
                playerVehicle != null ? playerVehicle.toDto() : null,
                reinforcementSnapshot
        );
    }

    private void triggerStartOfRoundPassives(int round, List<CombatUnit> team, List<BattleEventDto> events) {
        for (CombatUnit unit : team) {
            if (!unit.isAlive()) {
                continue;
            }
            CombatUnit.ThorAssistSpec thor = unit.getThorAssistSpec();
            if (thor != null) {
                if (thor.selfDamageReduction() > 0.0) {
                    unit.applyStatus(StatusEffectType.DAMAGE_REDUCTION, MAX_ROUNDS, thor.selfDamageReduction(), true);
                }
                List<CombatUnit> protectedAllies = team.stream()
                        .filter(a -> a.isAlive() && a.isBackRow() && !a.getUnitId().equals(unit.getUnitId()))
                        .sorted(Comparator.comparingLong(CombatUnit::getCurrentHp))
                        .limit(thor.protectedTargetCount()).toList();
                for (CombatUnit ally : protectedAllies) {
                    ally.applyStatus(StatusEffectType.DAMAGE_GUARD, 1, 0.50, true, unit);
                    if (thor.allyDamageReduction() > 0.0) {
                        ally.applyStatus(StatusEffectType.DAMAGE_REDUCTION, 1, thor.allyDamageReduction(), true, unit);
                    }
                    events.add(new BattleEventDto(
                            round, BattleEventType.PASSIVE_TRIGGER, unit.getUnitId(), ally.getUnitId(),
                            "Tia Chớp Hiệp Trợ", 50L, ally.getShield(), ally.getCurrentHp(),
                            unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, StatusEffectType.DAMAGE_GUARD,
                            ally.activeStatusList(), unit.activeStatusList(),
                            "⚡ " + unit.getTemplate().name() + " bảo hộ " + ally.getTemplate().name()
                                    + ": hấp thu 50% sát thương trong 1 lượt"
                    ));
                }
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

    // Bảng ST thực & Thiêu đốt cố định theo cấp kỹ năng Lv.1..16 của 5 Thần Khí gốc (TAB_Skill 600001..600005)
    private static final long[] ORIGINAL_ARTIFACT_TRUE_DMG = {
            1680L, 2190L, 3037L, 4567L, 7122L, 11048L, 16688L, 24386L,
            34486L, 47333L, 63270L, 82642L, 105792L, 133066L, 164806L, 201358L
    };
    private static final long[] ORIGINAL_ARTIFACT_BURN_DOT = {
            52L, 137L, 300L, 569L, 988L, 1609L, 2500L, 3737L,
            5412L, 7625L, 10492L, 14137L, 18700L, 24329L, 31188L, 39449L
    };

    private void executeArtifactSkill(int round, ArtifactCombatSpec spec,
                                      List<CombatUnit> allies, List<CombatUnit> foes,
                                      Random rng, List<BattleEventDto> events) {
        ArtifactDefinition def = spec.definition();
        boolean isOriginalArtifact = def.code() != null && def.code().startsWith("ORIG_ART_");
        int origArtId = 0;
        if (isOriginalArtifact) {
            try {
                origArtId = Integer.parseInt(def.code().substring("ORIG_ART_".length()));
            } catch (NumberFormatException ignored) { }
        }
        String actorTag = isOriginalArtifact && origArtId > 0 ? ("ARTIFACT:" + origArtId) : null;
        int slvIdx = Math.max(0, Math.min(ORIGINAL_ARTIFACT_TRUE_DMG.length - 1, Math.max(1, spec.level()) - 1));
        double lvScale = isOriginalArtifact ? 1.0 : (1.0 + (Math.max(1, spec.level()) - 1) * 0.08);
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty()) return;

        double avgTeamAtk = aliveAllies.stream().mapToLong(CombatUnit::getEffectiveAtk).average().orElse(300.0);
        // Luật 116 #2 (Chúc Phúc Thần Khí): lấy lực công của anh hùng lực chiến thấp nhất trong đội hình ra trận chuyển đổi
        long lowestPowerAllyAtk = aliveAllies.stream()
                .min(java.util.Comparator.comparingLong(u -> u.getMaxHp() / 8L + u.getEffectiveAtk() * 3L + u.getEffectiveDef() * 2L + u.getEffectiveSpd() * 25L))
                .map(CombatUnit::getEffectiveAtk)
                .orElse(0L);
        List<CombatUnit> targets = new ArrayList<>(resolveTargets(null, def.skillTargetType(), allies, foes, rng));
        // Luật 116 #3 (Giải Phong Ấn Thần Khí): khi thi triển có xác suất tấn công thêm +1 mục tiêu địch
        if (isOriginalArtifact && def.damageMult() > 0.0 && spec.extraTargetChance() > 0.0
                && rng.nextDouble() < spec.extraTargetChance()) {
            List<CombatUnit> extraPool = foes.stream()
                    .filter(CombatUnit::isAlive)
                    .filter(f -> !targets.contains(f))
                    .toList();
            if (!extraPool.isEmpty()) {
                targets.add(extraPool.get(rng.nextInt(extraPool.size())));
            }
        }

        List<CombatUnit> defeatedFoes = new ArrayList<>();
        List<BattleEventDto> postReactions = new ArrayList<>();
        for (CombatUnit target : targets) {
            if (!target.isAlive()) continue;
            if (def.damageMult() > 0.0) {
                long dmg;
                if (isOriginalArtifact) {
                    // Chuẩn TAB_Skill 600001..600005 + Luật 6 #4 (Tinh Luyện) + Luật 116 #2 (Chúc Phúc)
                    long baseTrue = ORIGINAL_ARTIFACT_TRUE_DMG[slvIdx];
                    double refineMult = 1.0 + Math.max(0.0, spec.refineDmgBonusPct());
                    long blessBonus = spec.blessingAtkPct() > 0.0
                            ? Math.round(lowestPowerAllyAtk * spec.blessingAtkPct()) : 0L;
                    dmg = Math.max(1L, Math.round(baseTrue * refineMult) + blessBonus);
                } else {
                    double raw = avgTeamAtk * def.damageMult() * lvScale;
                    double mitigation = 1000.0 / (1000.0 + Math.max(0L, target.getEffectiveDef()));
                    double drMult = target.getDirectDamageReductionMultiplier();
                    dmg = Math.max(1L, Math.round(raw * mitigation * target.getDamageTakenMultiplier() * drMult));
                }
                DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                dmg = damageApplication.primaryDamage();

                StatusEffectType applied = null;
                boolean blockedByImmunity = false;
                double effChance = Math.max(0.05, Math.min(1.0, def.effectChance() - target.getEffectiveEffectResist() * 0.5));
                if (def.statusEffect() != null && target.isAlive() && rng.nextDouble() <= effChance) {
                    double val;
                    if (isOriginalArtifact && origArtId == 1 && def.statusEffect() == StatusEffectType.BURN) {
                        val = ORIGINAL_ARTIFACT_BURN_DOT[slvIdx];
                    } else if (isOriginalArtifact && origArtId == 2 && def.statusEffect() == StatusEffectType.ATK_DOWN) {
                        val = Math.min(0.40, 0.10 + slvIdx * 0.02);
                    } else if (isOriginalArtifact && origArtId == 3 && def.statusEffect() == StatusEffectType.DEF_DOWN) {
                        val = Math.min(0.20, 0.05 + slvIdx * 0.01);
                    } else {
                        val = def.statusEffect().isDamageOverTime() ? avgTeamAtk * 0.35 * lvScale : 0.20;
                    }
                    if (target.applyStatus(def.statusEffect(), def.effectDuration(), val)) {
                        applied = def.statusEffect();
                    } else {
                        blockedByImmunity = true;
                    }
                }

                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, actorTag, target.getUnitId(),
                        spec.name(), dmg, target.getShield(), target.getCurrentHp(),
                        target.getSkill1Cd(), target.getSkill2Cd(), false, false, applied,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] đánh " + target.getTemplate().name() + " gây " + dmg
                                + (isOriginalArtifact ? " ST thực" : " ST")
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                                + (blockedByImmunity ? " [Miễn Nhiễm!]" : "")
                ));
                if (!target.isAlive()) {
                    defeatedFoes.add(target);
                }
            } else if (def.healHpPct() > 0.0) {
                long healAmt = Math.round(target.getMaxHp() * def.healHpPct() * lvScale);
                long actualHeal = target.heal(healAmt);
                boolean shielded = def.shieldHpPct() > 0.0;
                if (shielded) {
                    long shieldAmt = Math.round(target.getMaxHp() * def.shieldHpPct() * lvScale);
                    target.applyShield(shieldAmt, def.effectDuration());
                }
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, actorTag, target.getUnitId(),
                        spec.name(), actualHeal, target.getShield(), target.getCurrentHp(),
                        target.getSkill1Cd(), target.getSkill2Cd(), false, false, shielded ? StatusEffectType.SHIELD : null,
                        target.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] hồi " + actualHeal + " HP"
                                + (shielded ? " & tạo Khiên" : "") + " cho " + target.getTemplate().name()
                ));
            }
        }
        if (!defeatedFoes.isEmpty()) {
            resolveBatchDefeats(round, defeatedFoes, rng, events, postReactions);
        }

        // Chén Thánh (ORIG_ART_4): sau khi gây ST thực lên 2 địch, hồi thêm 5%..12.5% giới hạn HP cho 2 đồng minh HP thấp nhất
        if (isOriginalArtifact && def.damageMult() > 0.0 && def.healHpPct() > 0.0) {
            List<CombatUnit> lowest2 = resolveTargets(null, SkillTargetType.LOWEST_HP_ALLIES_2, allies, foes, rng);
            for (CombatUnit ally : lowest2) {
                if (!ally.isAlive()) continue;
                long healAmt = Math.max(1L, Math.round(ally.getMaxHp() * def.healHpPct()));
                long actualHeal = ally.heal(healAmt);
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, actorTag, ally.getUnitId(),
                        spec.name(), actualHeal, ally.getShield(), ally.getCurrentHp(),
                        ally.getSkill1Cd(), ally.getSkill2Cd(), false, false, null,
                        ally.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] hồi " + actualHeal + " HP cho " + ally.getTemplate().name()
                ));
            }
        }

        if (def.cooldownReduction() > 0) {
            for (CombatUnit ally : aliveAllies) {
                ally.reduceCooldowns(def.cooldownReduction());
                events.add(new BattleEventDto(
                        round, BattleEventType.ARTIFACT_SKILL, actorTag, ally.getUnitId(),
                        spec.name(), def.cooldownReduction(), ally.getShield(), ally.getCurrentHp(),
                        ally.getSkill1Cd(), ally.getSkill2Cd(), false, false, null,
                        ally.activeStatusList(), List.of(),
                        "🔱 Thần Khí [" + spec.name() + "] giảm -" + def.cooldownReduction()
                                + " lượt hồi chiêu cho " + ally.getTemplate().name()
                ));
            }
        }
        if (!postReactions.isEmpty()) {
            events.addAll(postReactions);
        }
    }

    private void executeDuelDiskSkill(int round, DuelDiskCombatSpec disk, DuelMonsterCombatSlot mon,
                                      List<CombatUnit> allies, List<CombatUnit> foes,
                                      Random rng, List<BattleEventDto> events) {
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty() || aliveFoes.isEmpty()) return;

        int lv = Math.max(1, Math.min(10, mon.skillLevel()));
        double lvScale = 1.0 + (lv - 1) * 0.12;
        double teamAvgAtk = aliveAllies.stream().mapToLong(CombatUnit::getEffectiveAtk).average().orElse(300.0);
        double effectiveDuelAtk = Math.max(disk.duelAtk() * 0.55, teamAvgAtk * 0.65) * lvScale;
        if (mon.originalCardType() > 0) {
            executeOriginalDuelCardSkill(round, disk, effectiveDuelAtk, mon, aliveAllies, aliveFoes, rng, events);
            return;
        }
        String actorTag = "DUEL:" + mon.code().name();
        String label = mon.name() + " • " + mon.skillName();
        List<CombatUnit> defeatedFoes = new ArrayList<>();
        List<BattleEventDto> postReactions = new ArrayList<>();

        switch (mon.code()) {
            case RA_PHOENIX -> {
                for (CombatUnit target : aliveFoes) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.15, target);
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.BURN, 2, effectiveDuelAtk * 0.25)
                            ? StatusEffectType.BURN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] thiêu đốt " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
                }
            }
            case DARK_MAGICIAN -> {
                List<CombatUnit> picked = pickRandomAlive(aliveFoes, 3, rng);
                for (CombatUnit target : picked) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.35, target);
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.DEF_DOWN, 2, 0.20)
                            ? StatusEffectType.DEF_DOWN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] đánh " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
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
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    emitDuelEvent(round, actorTag, target, label, dmg, null,
                            "🎴 Duel Disk [" + label + "] xung kích " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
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
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    emitDuelEvent(round, actorTag, target, label, dmg, null,
                            "🎴 Duel Disk [" + label + "] nghiền nát " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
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
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.ATK_DOWN, 2, 0.15)
                            ? StatusEffectType.ATK_DOWN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] giật sét " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
                }
            }
            case RED_EYES_DRAGON -> {
                List<CombatUnit> back = resolveTargets(null, SkillTargetType.BACK_ROW, allies, foes, rng);
                for (CombatUnit target : back) {
                    if (!target.isAlive()) continue;
                    long dmg = computeDuelDamage(effectiveDuelAtk * 1.42, target);
                    DamageApplication damageApplication = applyDirectDamage(round, null, target, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = target.isAlive() && target.applyStatus(StatusEffectType.BURN, 2, effectiveDuelAtk * 0.28)
                            ? StatusEffectType.BURN : null;
                    emitDuelEvent(round, actorTag, target, label, dmg, st,
                            "🎴 Duel Disk [" + label + "] thiêu đốt " + target.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!target.isAlive()) defeatedFoes.add(target);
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
        if (!defeatedFoes.isEmpty()) {
            resolveBatchDefeats(round, defeatedFoes, rng, events, postReactions);
            events.addAll(postReactions);
        }
    }

    /** Thi triển kỹ năng của 19 dòng Thẻ Quyết Đấu gốc (TAB_DuelCard Type 11..40). */
    private void executeOriginalDuelCardSkill(int round, DuelDiskCombatSpec disk, double duelAtk, DuelMonsterCombatSlot mon,
                                              List<CombatUnit> aliveAllies, List<CombatUnit> aliveFoes,
                                              Random rng, List<BattleEventDto> events) {
        String actorTag = "DUEL_CARD:" + mon.originalCardId() + ":" + Math.max(2, mon.originalCardQuality()) + ":" + Math.max(0, mon.slotIndex());
        String label = mon.name() + " • " + mon.skillName();
        int q = Math.max(2, mon.originalCardQuality());
        int lv = Math.max(1, mon.skillLevel());
        double qScale = 1.0 + (q - 2) * 0.16;
        double atk = duelAtk * qScale;
        double teamAvgMaxHp = aliveAllies.stream().mapToLong(CombatUnit::getMaxHp).average().orElse(1000.0);
        double duelHpPool = Math.max(disk.duelHp(), teamAvgMaxHp) * (1.0 + (lv - 1) * 0.08);
        List<CombatUnit> defeatedFoes = new ArrayList<>();
        List<BattleEventDto> postReactions = new ArrayList<>();

        switch (mon.originalCardType()) {
            case 11 -> { // Hắc Long Mắt Đỏ: 255% ST địch HP thấp nhất + choáng 1 lượt
                CombatUnit t = aliveFoes.stream().min(Comparator.comparingLong(CombatUnit::getCurrentHp)).orElse(null);
                if (t != null) {
                    long dmg = computeDuelDamage(atk * 2.05, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    double stunChance = Math.min(0.40, 0.15 + (lv - 1) * 0.04);
                    StatusEffectType st = t.isAlive() && rng.nextDouble() < stunChance && t.applyStatus(StatusEffectType.STUN, 1, 0)
                            ? StatusEffectType.STUN : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] đánh " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 12 -> { // Cự Nhân Máy Cổ Đại: 3 địch ngẫu nhiên 122% ST + Phá Giáp 2 lượt
                for (CombatUnit t : pickRandomAlive(aliveFoes, 3, rng)) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.22, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    double defDown = Math.min(0.25, 0.10 + (lv - 1) * 0.02);
                    StatusEffectType st = t.isAlive() && t.applyStatus(StatusEffectType.DEF_DOWN, 2, defDown) ? StatusEffectType.DEF_DOWN : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] phá giáp " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 13 -> { // Thần Rắn: địch HP thấp nhất 255% ST + giảm Công + Trúng Độc
                CombatUnit t = aliveFoes.stream().min(Comparator.comparingLong(CombatUnit::getCurrentHp)).orElse(null);
                if (t != null) {
                    long dmg = computeDuelDamage(atk * 2.05, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = null;
                    if (t.isAlive()) {
                        if (t.applyStatus(StatusEffectType.ATK_DOWN, 2, 0.10 + (lv - 1) * 0.015)) st = StatusEffectType.ATK_DOWN;
                        if (rng.nextDouble() < Math.min(0.45, 0.15 + (lv - 1) * 0.04)
                                && t.applyStatus(StatusEffectType.POISON, 2, atk * 0.28)) {
                            st = StatusEffectType.POISON;
                        }
                    }
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] đầu độc " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 14 -> { // Silent Magician: hồi 10% HP tối đa Duel Disk cho 1 đồng minh HP thấp nhất (1.2x nếu <30% HP)
                CombatUnit lowAlly = aliveAllies.stream()
                        .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .orElse(null);
                if (lowAlly != null) {
                    double lowMult = lowAlly.getCurrentHp() * 100L < lowAlly.getMaxHp() * 30L ? 1.2 : 1.0;
                    long rawHeal = Math.max(1L, Math.round(duelHpPool * (0.10 + (lv - 1) * 0.015) * lowMult));
                    long actualHeal = lowAlly.heal(rawHeal);
                    emitDuelEvent(round, actorTag, lowAlly, label, actualHeal, null,
                            "🎴 Thẻ Quyết Đấu [" + label + "] hồi " + actualHeal + " HP cho " + lowAlly.getTemplate().name(), events);
                }
            }
            case 15 -> { // Black Luster Soldier: tăng tỉ lệ bạo kích 2 lượt cho đồng minh Công cao nhất
                CombatUnit topAlly = aliveAllies.stream()
                        .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk))
                        .orElse(null);
                if (topAlly != null) {
                    double critBonus = Math.min(0.25, 0.08 + (lv - 1) * 0.02);
                    topAlly.applyStatus(StatusEffectType.CRIT_UP, 2, critBonus);
                    emitDuelEvent(round, actorTag, topAlly, label, 0L, StatusEffectType.CRIT_UP,
                            "🎴 Thẻ Quyết Đấu [" + label + "] tăng Bạo Kích cho " + topAlly.getTemplate().name(), events);
                }
            }
            case 21 -> { // Cyber End Dragon: địch HP thấp nhất 364% ST + hồi 100% lượng ST cho đồng minh HP thấp nhất
                CombatUnit t = aliveFoes.stream().min(Comparator.comparingLong(CombatUnit::getCurrentHp)).orElse(null);
                if (t != null) {
                    long dmg = computeDuelDamage(atk * 2.40, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    emitDuelEvent(round, actorTag, t, label, dmg, null,
                            "🎴 Thẻ Quyết Đấu [" + label + "] xuyên phá " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                    CombatUnit lowAlly = aliveAllies.stream()
                            .min(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                            .orElse(null);
                    if (lowAlly != null) {
                        long heal = lowAlly.heal(dmg);
                        emitDuelEvent(round, actorTag, lowAlly, label, heal, null,
                                "🎴 Thẻ Quyết Đấu [" + label + "] hút máu hồi " + heal + " HP cho " + lowAlly.getTemplate().name(), events);
                    }
                }
            }
            case 22 -> { // Elemental HERO: 3 địch ngẫu nhiên 174% ST + Giảm Tốc 2 lượt + 25% Đóng Băng nếu đang giảm tốc
                for (CombatUnit t : pickRandomAlive(aliveFoes, 3, rng)) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.48, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = null;
                    if (t.isAlive()) {
                        boolean wasSlowed = t.hasStatus(StatusEffectType.SPD_DOWN);
                        if (t.applyStatus(StatusEffectType.SPD_DOWN, 2, 0.12 + (lv - 1) * 0.015)) {
                            st = StatusEffectType.SPD_DOWN;
                        }
                        if ((wasSlowed || st == StatusEffectType.SPD_DOWN) && rng.nextDouble() < 0.25
                                && t.applyStatus(StatusEffectType.FREEZE, 1, 0)) {
                            st = StatusEffectType.FREEZE;
                        }
                    }
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] làm chậm " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 23 -> { // Người Hùng Vận Mệnh: 3 địch ngẫu nhiên 174% ST + Mất HP (1.2x nếu mục tiêu đang Mất HP)
                for (CombatUnit t : pickRandomAlive(aliveFoes, 3, rng)) {
                    if (!t.isAlive()) continue;
                    double bleedBonus = t.hasStatus(StatusEffectType.BLEED) ? 1.2 : 1.0;
                    long dmg = computeDuelDamage(atk * 1.48 * bleedBonus, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = t.isAlive() && rng.nextDouble() < Math.min(0.65, 0.30 + (lv - 1) * 0.04)
                            && t.applyStatus(StatusEffectType.BLEED, 2, atk * 0.30)
                            ? StatusEffectType.BLEED : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] gây xuất huyết " + t.getTemplate().name() + " (" + dmg + " ST)", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 24 -> { // Nữ Hắc Ma Thuật Sư: hồi 6% HP tối đa Duel Disk cho 3 đồng minh HP thấp nhất (1.5x nếu <30% HP) + Tăng Thủ 2 lượt
                List<CombatUnit> lowest3 = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .limit(3).toList();
                for (CombatUnit ally : lowest3) {
                    double lowMult = ally.getCurrentHp() * 100L < ally.getMaxHp() * 30L ? 1.5 : 1.0;
                    long rawHeal = Math.max(1L, Math.round(duelHpPool * (0.06 + (lv - 1) * 0.01) * lowMult));
                    long actualHeal = ally.heal(rawHeal);
                    ally.applyStatus(StatusEffectType.DEF_UP, 2, Math.min(0.25, 0.10 + (lv - 1) * 0.015));
                    emitDuelEvent(round, actorTag, ally, label, actualHeal, StatusEffectType.DEF_UP,
                            "🎴 Thẻ Quyết Đấu [" + label + "] hồi " + actualHeal + " HP & tăng thủ cho " + ally.getTemplate().name(), events);
                }
            }
            case 31 -> { // Rồng Trắng Mắt Xanh: toàn địch 190% ST + Tăng Tốc toàn phe ta 2 lượt
                for (CombatUnit t : aliveFoes) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.45, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    emitDuelEvent(round, actorTag, t, label, dmg, null,
                            "🎴 Thẻ Quyết Đấu [" + label + "] oanh kích " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
                double spdBonus = Math.min(0.22, 0.08 + (lv - 1) * 0.015);
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.SPD_UP, 2, spdBonus);
                    emitDuelEvent(round, actorTag, ally, label, 0L, StatusEffectType.SPD_UP,
                            "🎴 Thẻ Quyết Đấu [" + label + "] tăng tốc cho " + ally.getTemplate().name(), events);
                }
            }
            case 32 -> { // Đại Lính Thần Obelisk: toàn địch 190% ST, +5% ST mỗi debuff trên mục tiêu
                for (CombatUnit t : aliveFoes) {
                    if (!t.isAlive()) continue;
                    int debuffs = t.countDebuffs();
                    double debuffMult = 1.0 + Math.min(0.50, debuffs * 0.05);
                    long dmg = computeDuelDamage(atk * 1.45 * debuffMult, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = t.isAlive() && debuffs >= 3 && rng.nextDouble() < 0.25
                            && t.applyStatus(StatusEffectType.STUN, 1, 0) ? StatusEffectType.STUN : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] nghiền nát " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 33 -> { // Hắc Ma Thuật Sư: nguyền rủa 2 địch Công cao nhất (Giảm Công/Thiêu Đốt) + Tăng 15% Công cho đồng minh Công cao nhất
                List<CombatUnit> topFoes = aliveFoes.stream()
                        .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                        .limit(2).toList();
                for (CombatUnit t : topFoes) {
                    if (!t.isAlive()) continue;
                    t.applyStatus(StatusEffectType.ATK_DOWN, 2, Math.min(0.25, 0.10 + (lv - 1) * 0.015));
                    StatusEffectType st = t.applyStatus(StatusEffectType.BURN, 2, atk * 0.28) ? StatusEffectType.BURN : StatusEffectType.ATK_DOWN;
                    emitDuelEvent(round, actorTag, t, label, 0L, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] nguyền rủa " + t.getTemplate().name(), events);
                }
                CombatUnit topAlly = aliveAllies.stream()
                        .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk))
                        .orElse(null);
                if (topAlly != null) {
                    topAlly.applyStatus(StatusEffectType.ATK_UP, 2, Math.min(0.30, 0.15 + (lv - 1) * 0.015));
                    emitDuelEvent(round, actorTag, topAlly, label, 0L, StatusEffectType.ATK_UP,
                            "🎴 Thẻ Quyết Đấu [" + label + "] tăng Công cho " + topAlly.getTemplate().name(), events);
                }
            }
            case 34 -> { // Exodia: 1-5 địch ngẫu nhiên ST ma pháp (càng ít mục tiêu càng mạnh) + tỉ lệ Choáng 1 lượt
                int nTargets = 1 + rng.nextInt(Math.max(1, Math.min(5, aliveFoes.size())));
                List<CombatUnit> picked = pickRandomAlive(aliveFoes, nTargets, rng);
                double mult = switch (picked.size()) {
                    case 1 -> 2.85;
                    case 2 -> 2.05;
                    case 3 -> 1.75;
                    case 4 -> 1.55;
                    default -> 1.42;
                };
                double stunChance = picked.size() == 1 ? 0.35 : (picked.size() == 2 ? 0.28 : 0.22);
                for (CombatUnit t : picked) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * mult, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = t.isAlive() && rng.nextDouble() < stunChance && t.applyStatus(StatusEffectType.STUN, 1, 0)
                            ? StatusEffectType.STUN : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] hủy diệt " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 35 -> { // Winged Kuriboh: hồi 6% HP tối đa Duel Disk toàn phe ta + Khiên bảo hộ lớn cho đồng minh <30% HP
                for (CombatUnit ally : aliveAllies) {
                    long rawHeal = Math.max(1L, Math.round(duelHpPool * (0.06 + (lv - 1) * 0.01)));
                    long actualHeal = ally.heal(rawHeal);
                    StatusEffectType st = null;
                    if (ally.getCurrentHp() * 100L < ally.getMaxHp() * 35L) {
                        long shieldAmt = Math.max(1L, Math.round(ally.getMaxHp() * (0.18 + (lv - 1) * 0.02)));
                        ally.applyShield(shieldAmt, 2);
                        st = StatusEffectType.SHIELD;
                    }
                    emitDuelEvent(round, actorTag, ally, label, actualHeal, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] hồi " + actualHeal + " HP"
                                    + (st != null ? " & Bảo hộ" : "") + " cho " + ally.getTemplate().name(), events);
                }
            }
            case 36 -> { // Thiên Long Osiris: 50% giáng thiên lôi 1 địch (583% ST) hoặc 50% oanh kích toàn địch (229% ST)
                if (rng.nextBoolean()) {
                    CombatUnit t = aliveFoes.get(rng.nextInt(aliveFoes.size()));
                    long dmg = computeDuelDamage(atk * 2.95, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    emitDuelEvent(round, actorTag, t, label, dmg, null,
                            "🎴 Thẻ Quyết Đấu [" + label + "] giáng Thiên Lôi lên " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                } else {
                    for (CombatUnit t : aliveFoes) {
                        if (!t.isAlive()) continue;
                        long dmg = computeDuelDamage(atk * 1.65, t);
                        DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                        emitDuelEvent(round, actorTag, t, label, dmg, null,
                                "🎴 Thẻ Quyết Đấu [" + label + "] giáng sấm sét lên " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                        if (!t.isAlive()) defeatedFoes.add(t);
                    }
                }
            }
            case 37 -> { // Dực Thần Long Ra: hấp thu tốc độ toàn địch (Giảm Tốc) truyền cho toàn phe ta (Tăng Tốc) 2 lượt
                double spdDelta = Math.min(0.24, 0.10 + (lv - 1) * 0.015);
                for (CombatUnit t : aliveFoes) {
                    if (!t.isAlive()) continue;
                    StatusEffectType st = t.applyStatus(StatusEffectType.SPD_DOWN, 2, spdDelta) ? StatusEffectType.SPD_DOWN : null;
                    emitDuelEvent(round, actorTag, t, label, 0L, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] hấp thu tốc độ của " + t.getTemplate().name(), events);
                }
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.SPD_UP, 2, spdDelta);
                    emitDuelEvent(round, actorTag, ally, label, 0L, StatusEffectType.SPD_UP,
                            "🎴 Thẻ Quyết Đấu [" + label + "] tăng tốc độ cho " + ally.getTemplate().name(), events);
                }
            }
            case 38 -> { // Raviel: thanh tẩy toàn bộ debuff & hồi 12% HP tối đa Duel Disk cho 2 đồng minh HP thấp nhất
                List<CombatUnit> lowest2 = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .limit(2).toList();
                for (CombatUnit ally : lowest2) {
                    ally.cleanseDebuffs(10);
                    long rawHeal = Math.max(1L, Math.round(duelHpPool * (0.12 + (lv - 1) * 0.015)));
                    long actualHeal = ally.heal(rawHeal);
                    emitDuelEvent(round, actorTag, ally, label, actualHeal, null,
                            "🎴 Thẻ Quyết Đấu [" + label + "] thanh tẩy & hồi " + actualHeal + " HP cho " + ally.getTemplate().name(), events);
                }
            }
            case 39 -> { // Hamon: toàn địch 190% ST + 60% triệt tiêu buff mục tiêu Công cao nhất
                CombatUnit highestAtkFoe = aliveFoes.stream()
                        .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk))
                        .orElse(null);
                for (CombatUnit t : aliveFoes) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.45, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = null;
                    if (t.isAlive() && t == highestAtkFoe && rng.nextDouble() < Math.min(0.90, 0.60 + (lv - 1) * 0.05)) {
                        t.dispelBuffs(3);
                        if (t.applyStatus(StatusEffectType.SILENCE, 1, 0)) st = StatusEffectType.SILENCE;
                    }
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] giáng lôi phạt " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            case 40 -> { // Uria: 3 địch Công cao nhất 232% ST ma pháp + 70% Mất HP 2 lượt + Cấm Trị Liệu lên 1 mục tiêu
                List<CombatUnit> topAtk = aliveFoes.stream()
                        .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                        .limit(3).toList();
                CombatUnit healBlockTarget = topAtk.isEmpty() ? null : topAtk.get(rng.nextInt(topAtk.size()));
                for (CombatUnit t : topAtk) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.65, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = null;
                    if (t.isAlive()) {
                        if (rng.nextDouble() < Math.min(0.95, 0.70 + (lv - 1) * 0.04)
                                && t.applyStatus(StatusEffectType.BLEED, 2, atk * 0.30)) {
                            st = StatusEffectType.BLEED;
                        }
                        if (t == healBlockTarget && t.applyStatus(StatusEffectType.HEAL_BLOCK, 1, 0)) {
                            st = StatusEffectType.HEAL_BLOCK;
                        }
                    }
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] thiêu rụi " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
            default -> {
                for (CombatUnit t : pickRandomAlive(aliveFoes, 3, rng)) {
                    if (!t.isAlive()) continue;
                    long dmg = computeDuelDamage(atk * 1.35, t);
                    DamageApplication damageApplication = applyDirectDamage(round, null, t, dmg, false, rng, events);
                    dmg = damageApplication.primaryDamage();
                    StatusEffectType st = t.isAlive() && t.applyStatus(StatusEffectType.DEF_DOWN, 2, 0.18) ? StatusEffectType.DEF_DOWN : null;
                    emitDuelEvent(round, actorTag, t, label, dmg, st,
                            "🎴 Thẻ Quyết Đấu [" + label + "] tấn công " + t.getTemplate().name() + " gây " + dmg + " ST", events);
                    if (!t.isAlive()) defeatedFoes.add(t);
                }
            }
        }
        if (!defeatedFoes.isEmpty()) {
            resolveBatchDefeats(round, defeatedFoes, rng, events, postReactions);
            events.addAll(postReactions);
        }
    }

    /**
     * Thi triển kỹ năng Tiếp Ứng xuất chiến chuẩn TAB_Hearten (101..110) + TAB_Rule[34]:
     * Kích hoạt từ hiệp 2, lặp lại mỗi 4 hiệp (hiệp 2, 6, 10, 14), duy trì 1 lượt.
     */
    private void executeSupportSkill(int round, SupportCombatSpec spec,
                                     List<CombatUnit> allies, List<CombatUnit> foes,
                                     Random rng, List<BattleEventDto> events) {
        List<CombatUnit> aliveAllies = allies.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        if (aliveAllies.isEmpty() || aliveFoes.isEmpty()) return;

        String actorTag = "SUPPORT:" + spec.heartenId() + ":" + spec.icon();
        String label = spec.name() + " • " + spec.skillName();
        double t = Math.max(0, Math.min(10, spec.skillLv() - 1)) / 10.0;

        switch (spec.heartenId()) {
            case 101 -> { // Emilia (Frozen Bonds): +10%..+30% Thủ cho 3 đồng minh có tỉ lệ HP thấp nhất (1 lượt)
                double val = 0.10 + 0.20 * t;
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .limit(3).toList();
                for (CombatUnit ally : picked) {
                    ally.applyStatus(StatusEffectType.DEF_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.DEF_UP,
                            "💖 Tiếp Ứng [" + label + "] tăng +" + Math.round(val * 100) + "% Thủ cho " + ally.getTemplate().name(), events);
                }
            }
            case 102 -> { // Albedo (Sức Mạnh Nazarick): +10%..+20% Công cho toàn bộ phe ta (1 lượt)
                double val = 0.10 + 0.10 * t;
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.ATK_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.ATK_UP,
                            "💖 Tiếp Ứng [" + label + "] tăng +" + Math.round(val * 100) + "% Công cho " + ally.getTemplate().name(), events);
                }
            }
            case 103 -> { // Kamado Nezuko (Huyết Quỷ Thuật-Bạo Huyết): giảm 10%..30% miễn ST (tăng ST nhận) 3 địch ngẫu nhiên
                double val = 0.10 + 0.20 * t;
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 3, rng)) {
                    foe.applyStatus(StatusEffectType.DEF_DOWN, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.DEF_DOWN,
                            "💖 Tiếp Ứng [" + label + "] phá phòng thủ (-" + Math.round(val * 100) + "%) của " + foe.getTemplate().name(), events);
                }
            }
            case 104 -> { // Roxy (Thủy Triều Phù Hộ): +10%..+30% Công cho 3 đồng minh Công cao nhất (1 lượt)
                double val = 0.10 + 0.20 * t;
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                        .limit(3).toList();
                for (CombatUnit ally : picked) {
                    ally.applyStatus(StatusEffectType.ATK_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.ATK_UP,
                            "💖 Tiếp Ứng [" + label + "] tăng +" + Math.round(val * 100) + "% Công cho " + ally.getTemplate().name(), events);
                }
            }
            case 105 -> { // Hancock (Ngọt ngào): giảm 5%..15% kháng bạo toàn thể phe địch (1 lượt — hiệu ứng seffect_700005 nổ lên toàn địch)
                double val = 0.05 + 0.10 * t;
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.CRIT_UP, 1, val);
                }
                for (CombatUnit foe : aliveFoes) {
                    foe.applyStatus(StatusEffectType.DEF_DOWN, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.DEF_DOWN,
                            "💖 Tiếp Ứng [" + label + "] giảm -" + Math.round(val * 100) + "% Kháng Bạo của " + foe.getTemplate().name(), events);
                }
            }
            case 106 -> { // Mai Shiranui (Siêu Tất Sát Nhẫn Phong): giảm 10%..20% Công toàn địch (1 lượt)
                double val = 0.10 + 0.10 * t;
                for (CombatUnit foe : aliveFoes) {
                    foe.applyStatus(StatusEffectType.ATK_DOWN, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.ATK_DOWN,
                            "💖 Tiếp Ứng [" + label + "] giảm -" + Math.round(val * 100) + "% Công của " + foe.getTemplate().name(), events);
                }
            }
            case 107 -> { // C.C. (Code): Hộ Thuẫn 10%..20% HP tối đa cho 3 đồng minh Công cao nhất (1 lượt)
                double pct = 0.10 + 0.10 * t;
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                        .limit(3).toList();
                for (CombatUnit ally : picked) {
                    long sh = Math.max(1L, Math.round(ally.getMaxHp() * pct));
                    ally.applyShield(sh, 1);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, sh, StatusEffectType.SHIELD,
                            "💖 Tiếp Ứng [" + label + "] tạo Hộ Thuẫn " + sh + " cho " + ally.getTemplate().name(), events);
                }
            }
            case 108 -> { // Đế Pháp (Lốc Dolphin): +10%..+20% Bạo Kích cho 3 đồng minh Bạo Kích cao nhất (1 lượt)
                double val = 0.10 + 0.10 * t;
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(CombatUnit::getEffectiveCritRate).reversed())
                        .limit(3).toList();
                for (CombatUnit ally : picked) {
                    ally.applyStatus(StatusEffectType.CRIT_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.CRIT_UP,
                            "💖 Tiếp Ứng [" + label + "] tăng +" + Math.round(val * 100) + "% Bạo Kích cho " + ally.getTemplate().name(), events);
                }
            }
            case 109 -> { // Hoshino Ai (Ánh sao lấp lánh): xóa Cấm Trị Liệu + hồi 8%..18% (+5%..10% tổng 13%..28%) HP tối đa cho 2 đồng minh HP thấp nhất
                double pct = (0.08 + 0.10 * t) + (0.05 + 0.05 * t);
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .limit(2).toList();
                for (CombatUnit ally : picked) {
                    ally.removeStatus(StatusEffectType.HEAL_BLOCK);
                    long rawHeal = Math.max(1L, Math.round(ally.getMaxHp() * pct));
                    long healed = ally.heal(rawHeal);
                    emitSupportEvent(round, BattleEventType.HEAL, actorTag, ally, label, healed, null,
                            "💖 Tiếp Ứng [" + label + "] xóa Cấm Hồi & hồi " + healed + " HP cho " + ally.getTemplate().name(), events);
                }
            }
            case 110 -> { // Kikyo (Phá Ma Tiễn): tăng 30%..40% miễn giảm bạo thương / phòng hộ toàn phe ta (TAB_Effect[70001001..11])
                double val = 0.30 + 0.10 * t;
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.DEF_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.DEF_UP,
                            "💖 Tiếp Ứng [" + label + "] tăng +" + Math.round(val * 100) + "% Miễn Giảm Bạo Thương cho " + ally.getTemplate().name(), events);
                }
            }
            default -> {
                double val = 0.10 + 0.10 * t;
                for (CombatUnit ally : aliveAllies) {
                    ally.applyStatus(StatusEffectType.ATK_UP, 1, val);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.ATK_UP,
                            "💖 Tiếp Ứng [" + label + "] cổ vũ " + ally.getTemplate().name(), events);
                }
            }
        }

        // Phối hợp Linh Sủng (TAB_HeartenSprite + TAB_Skill[70000011..70000103]): 1★=10%, 2★=20%, 3★=40%
        if (spec.spriteStar() >= 1) {
            executeSupportSpriteSkill(round, spec, aliveAllies, aliveFoes, rng, events);
        }
    }

    /**
     * Thi triển kỹ năng phối hợp của 10 Linh Sủng (TAB_HeartenSprite 101..110 / TAB_Skill[70000011..70000103]):
     * Tỉ lệ phối hợp ra trận chuẩn APK: 1★ = 10%, 2★ = 20%, 3★ = 40%.
     */
    private void executeSupportSpriteSkill(int round, SupportCombatSpec spec,
                                           List<CombatUnit> aliveAllies, List<CombatUnit> aliveFoes,
                                           Random rng, List<BattleEventDto> events) {
        if (aliveAllies.isEmpty() || aliveFoes.isEmpty()) return;
        int star = Math.max(1, Math.min(3, spec.spriteStar()));
        double procChance = switch (star) {
            case 1 -> 0.10;
            case 2 -> 0.20;
            default -> 0.40;
        };
        if (rng.nextDouble() >= procChance) return;

        String spriteName = (spec.spriteName() != null && !spec.spriteName().isBlank())
                ? spec.spriteName()
                : SupportCombatSpec.defaultSpriteName(spec.heartenId());
        String actorTag = "SUPPORT_SPRITE:" + spec.heartenId() + ":" + spec.icon() + ":" + star;
        String label = spriteName + " • Linh Sủng";

        switch (spec.heartenId()) {
            case 101 -> { // Puck: Mê hoặc (STUN) 1 kẻ địch ngẫu nhiên, 1 lượt
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 1, rng)) {
                    foe.applyStatus(StatusEffectType.STUN, 1, 0.0);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.STUN,
                            "🐾 Linh Sủng [" + spriteName + "] mê hoặc " + foe.getTemplate().name() + " (1 lượt)!", events);
                }
            }
            case 102 -> { // Bicorn: Giảm 15% Tốc Độ lên 2 kẻ địch ngẫu nhiên, 1 lượt
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 2, rng)) {
                    foe.applyStatus(StatusEffectType.SPD_DOWN, 1, 0.15);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.SPD_DOWN,
                            "🐾 Linh Sủng [" + spriteName + "] giảm -15% Tốc Độ của " + foe.getTemplate().name() + "!", events);
                }
            }
            case 103 -> { // Ukogi: 1 đồng minh ngẫu nhiên nhận Miễn Khống (IMMUNITY), 1 lượt
                for (CombatUnit ally : pickRandomAlive(aliveAllies, 1, rng)) {
                    ally.applyStatus(StatusEffectType.IMMUNITY, 1, 0.0);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.IMMUNITY,
                            "🐾 Linh Sủng [" + spriteName + "] ban Miễn Khống cho " + ally.getTemplate().name() + "!", events);
                }
            }
            case 104 -> { // Leo: Gây Cấm Trị Liệu (HEAL_BLOCK) lên 2 kẻ địch ngẫu nhiên, 1 lượt
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 2, rng)) {
                    foe.applyStatus(StatusEffectType.HEAL_BLOCK, 1, 0.0);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.HEAL_BLOCK,
                            "🐾 Linh Sủng [" + spriteName + "] gây Cấm Trị Liệu lên " + foe.getTemplate().name() + "!", events);
                }
            }
            case 105 -> { // Salome: Thanh tẩy 1 hiệu quả debuff cho 2 đồng minh Công cao nhất phe ta
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                        .limit(2).toList();
                for (CombatUnit ally : picked) {
                    List<StatusEffectType> removed = ally.cleanseDebuffs(1);
                    String detail = removed.isEmpty() ? "tinh lọc trạng thái" : ("thanh tẩy " + removed.get(0).getDisplayName());
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.IMMUNITY,
                            "🐾 Linh Sủng [" + spriteName + "] " + detail + " cho " + ally.getTemplate().name() + "!", events);
                }
            }
            case 106 -> { // Nhẫn Phong: Tăng 10% kháng bạo / phòng hộ cho 2 đồng minh HP thấp nhất phe ta, 1 lượt
                List<CombatUnit> picked = aliveAllies.stream()
                        .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())))
                        .limit(2).toList();
                for (CombatUnit ally : picked) {
                    ally.applyStatus(StatusEffectType.DEF_UP, 1, 0.10);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.DEF_UP,
                            "🐾 Linh Sủng [" + spriteName + "] tăng +10% Kháng Bạo/Phòng Hộ cho " + ally.getTemplate().name() + "!", events);
                }
            }
            case 107 -> { // Cheese Kun: Thanh tẩy 1 hiệu quả buff của 2 kẻ địch ngẫu nhiên
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 2, rng)) {
                    List<StatusEffectType> dispelled = foe.dispelBuffs(1);
                    String detail = dispelled.isEmpty() ? "áp chế hào quang" : ("xóa buff " + dispelled.get(0).getDisplayName());
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.DEF_DOWN,
                            "🐾 Linh Sủng [" + spriteName + "] " + detail + " của " + foe.getTemplate().name() + "!", events);
                }
            }
            case 108 -> { // Chocobo: Không Ngừng Mất HP (BLEED, 15% Công mục tiêu/lượt) lên 2 kẻ địch ngẫu nhiên, 2 lượt
                for (CombatUnit foe : pickRandomAlive(aliveFoes, 2, rng)) {
                    long bleedDmg = Math.max(1L, Math.round(foe.getEffectiveAtk() * 0.15));
                    foe.applyStatus(StatusEffectType.BLEED, 2, bleedDmg);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, foe, label, 0L, StatusEffectType.BLEED,
                            "🐾 Linh Sủng [" + spriteName + "] gây Chảy Máu (" + bleedDmg + "/lượt) lên " + foe.getTemplate().name() + "!", events);
                }
            }
            case 109 -> { // Thỏ: Tăng 10% kháng bạo / phòng hộ cho 2 đồng minh Công cao nhất (★1: thấp nhất), 1 lượt
                Comparator<CombatUnit> cmp = Comparator.comparingLong(CombatUnit::getEffectiveAtk);
                if (star >= 2) cmp = cmp.reversed();
                List<CombatUnit> picked = aliveAllies.stream().sorted(cmp).limit(2).toList();
                for (CombatUnit ally : picked) {
                    ally.applyStatus(StatusEffectType.DEF_UP, 1, 0.10);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.DEF_UP,
                            "🐾 Linh Sủng [" + spriteName + "] tăng +10% Kháng Bạo/Phòng Hộ cho " + ally.getTemplate().name() + "!", events);
                }
            }
            case 110 -> { // Tử Hồn Trùng: 2 đồng minh ngẫu nhiên nhận 1 tầng triệt tiêu Debuff (IMMUNITY), 1 lượt
                for (CombatUnit ally : pickRandomAlive(aliveAllies, 2, rng)) {
                    ally.applyStatus(StatusEffectType.IMMUNITY, 1, 0.0);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.IMMUNITY,
                            "🐾 Linh Sủng [" + spriteName + "] ban 1 tầng Triệt Tiêu Debuff cho " + ally.getTemplate().name() + "!", events);
                }
            }
            default -> {
                for (CombatUnit ally : pickRandomAlive(aliveAllies, 1, rng)) {
                    ally.applyStatus(StatusEffectType.DEF_UP, 1, 0.10);
                    emitSupportEvent(round, BattleEventType.BUFF, actorTag, ally, label, 0L, StatusEffectType.DEF_UP,
                            "🐾 Linh Sủng [" + spriteName + "] bảo vệ " + ally.getTemplate().name() + "!", events);
                }
            }
        }
    }

    private void emitSupportEvent(int round, BattleEventType type, String actorTag, CombatUnit target, String skillLabel,
                                  long amount, StatusEffectType appliedStatus, String msg, List<BattleEventDto> events) {
        events.add(new BattleEventDto(
                round, type, actorTag, target.getUnitId(),
                skillLabel, amount, target.getShield(), target.getCurrentHp(),
                target.getSkill1Cd(), target.getSkill2Cd(), false, false, appliedStatus,
                target.activeStatusList(), List.of(), msg
        ));
    }

    private long computeDuelDamage(double raw, CombatUnit target) {
        double mitigation = 1000.0 / (1000.0 + Math.max(0L, target.getEffectiveDef()));
        return Math.max(1L, Math.round(raw * mitigation * target.getDamageTakenMultiplier()
                * target.getDirectDamageReductionMultiplier()));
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

    /** Kiểm tra Né Tránh (PHANTOM_STEP, ECHO_DODGE, CELESTIAL_GRACE) trừ Chính Xác (EAGLE_EYE + Khắc chế) cho mọi đòn đánh/kỹ năng. */
    private boolean checkDodge(int round, CombatUnit actor, CombatUnit target, Random rng, List<BattleEventDto> events) {
        if (target.getEffectiveDodge() <= 0.0) {
            return false;
        }
        double counterAcc = actor.getTemplate().faction().counterAccuracyBonus(target.getTemplate().faction());
        double dodgeChance = Math.max(0.0, Math.min(0.45, target.getEffectiveDodge() - (actor.getEffectiveAccuracy() - 1.0 + counterAcc)));
        if (dodgeChance > 0.0 && rng.nextDouble() < dodgeChance) {
            events.add(new BattleEventDto(
                    round, BattleEventType.PASSIVE_TRIGGER, target.getUnitId(), target.getUnitId(),
                    "Né tránh", 0L, target.getShield(), target.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                    null, target.activeStatusList(), actor.activeStatusList(),
                    "💨 " + target.getTemplate().name() + " né tránh đòn đánh của " + actor.getTemplate().name() + "!"
            ));
            return true;
        }
        return false;
    }

    private void executeBasicAttack(int round, CombatUnit actor, List<CombatUnit> foes,
                                    Random rng, List<BattleEventDto> events, double damageMultiplier) {
        // Asuka Langley (435173 — Bạo tẩu): cường hóa đánh thường bắn 3 mục tiêu ngẫu nhiên & gắn Ấn Ký Sứ Đồ
        CombatUnit.TransformKitSpec tk = actor.getTransformKit();
        if (actor.isTransformed() && tk != null && tk.kind() == CombatUnit.TransformKind.ASUKA_BERSERK && tk.asukaBasicMult() > 0.0) {
            executeAsukaBerserkBasicAttack(round, actor, tk, foes, rng, events);
            return;
        }
        CombatUnit target = selectSingleFront(actor, foes);
        if (target == null) {
            return;
        }
        if (checkDodge(round, actor, target, rng, events)) {
            return;
        }
        DamageResult dmg = computeDamage(actor, target, damageMultiplier, false, rng);
        DamageApplication damage = applyDirectDamage(round, actor, target, dmg.damage(), dmg.crit(), rng, events);
        long hpDamage = damage.primaryHpDamage();
        for (int i = 0; i < damage.secondaryKills(); i++) maybeTriggerExecuteHeal(round, actor, events);

        events.add(new BattleEventDto(
                round, BattleEventType.BASIC_ATTACK, actor.getUnitId(), target.getUnitId(),
                actor.getTemplate().normalSkillName(), damage.primaryDamage(), target.getShield(), target.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), dmg.crit(), dmg.counter(),
                null, target.activeStatusList(), actor.activeStatusList(),
                actor.getTemplate().name() + " dùng " + actor.getTemplate().normalSkillName()
                        + " đánh " + target.getTemplate().name() + " gây " + damage.primaryDamage() + " ST"
                        + (damage.recipients().size() > 1 ? " (đã chia sẻ sát thương)" : "")
                        + (dmg.crit() ? " [BẠO KÍCH!]" : "") + (dmg.counter() ? " [KHẮC CHẾ]" : "")
        ));

        if (dmg.crit() && actor.isAlive()) {
            actor.onAstaCritAction();
        }
        // Diệt Hồn phải roll TRƯỚC handleUnitDefeated để kịp cấm hồi sinh ngay cả khi đòn đánh kết liễu trực tiếp!
        if (actor.isAlive()) maybeTriggerSoulSever(round, actor, target, rng, events);
        boolean targetDied = false;
        if (!target.isAlive()) {
            targetDied = handleUnitDefeated(round, target, rng, events);
            if (targetDied) {
                maybeTriggerExecuteHeal(round, actor, events);
            }
        } else {
            if (actor.isAlive()) {
                applyOnHitTalents(round, actor, target, damage.primaryDamage(), rng, events);
                applyTransformOnHitEffects(round, actor, target, dmg.crit(), rng, events);
            }
            maybeTriggerHpThresholdTransform(round, target, events);
        }
        maybeTriggerLifeSteal(round, actor, damage.totalHpDamage(), events);
        if (actor.isAlive()) {
            maybeTriggerThornsReflect(round, target, actor, hpDamage, rng, events);
            maybeTriggerHpThresholdTransform(round, actor, events);
        }
        if (actor.isAlive() && !targetDied && target.isAlive()) {
            maybeTriggerCounterAttack(round, target, actor, rng, events);
        }
        if (actor.isAlive()) {
            maybeTriggerPursuits(round, actor, targetDied || damage.secondaryKills() > 0, dmg.crit(), foes, rng, events);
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

        boolean isSupportSkill = skill.multiplier() <= 0.0 && skill.selfMaxHpTrueDamagePct() <= 0.0;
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

        // Kỹ năng hồi sinh chủ động (Miku, Rem, Kaguya, Orihime): ưu tiên hồi sinh đồng đội đã tử vong (chưa bị cấm hồi sinh)
        if (isSupportSkill && skill.revivesAlly()) {
            List<CombatUnit> deadAllies = allies.stream()
                    .filter(a -> !a.isAlive() && !a.isReviveBlocked(round) && !a.isSoulBanned())
                    .toList();
            if (!deadAllies.isEmpty()) {
                double reviveMult = skill.healMultiplier() > 0.0 ? skill.healMultiplier() : 1.0;
                boolean chainsSecondRevive = skill.description() != null
                        && skill.description().toLowerCase(java.util.Locale.ROOT).contains("hồi sinh mục tiêu tiếp theo");
                int reviveCount = chainsSecondRevive ? Math.min(2, deadAllies.size()) : 1;
                List<BattleEventDto> reviveReactions = new ArrayList<>();
                for (int ri = 0; ri < reviveCount; ri++) {
                    CombatUnit deadAlly = deadAllies.get(ri);
                    double chainScale = ri == 0 ? 1.0 : 0.50;
                    long reviveHp = Math.max(1L, Math.round(actor.getEffectiveAtk() * reviveMult * chainScale
                            * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                            * (1.0 + actor.getEffectiveHealBonus()) * effectScale));
                    long actualHp = deadAlly.revive(reviveHp);
                    healedAny = true;
                    events.add(new BattleEventDto(
                            round, BattleEventType.HEAL, actor.getUnitId(), deadAlly.getUnitId(),
                            skill.name(), actualHp, deadAlly.getShield(), deadAlly.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                            deadAlly.activeStatusList(), actor.activeStatusList(),
                            "✨ " + actor.getTemplate().name() + castPrefix + skill.name() + "] hồi sinh "
                                    + deadAlly.getTemplate().name() + " với " + actualHp + " HP!"
                    ));
                    startAura(round, deadAlly, TalentCode.ECHO_DODGE, "🔔", "tăng " + pct(deadAlly.talentPrimary(TalentCode.ECHO_DODGE)) + " Né tránh", false, reviveReactions);
                    startAura(round, deadAlly, TalentCode.DESCEND, "🌟", "tăng " + pct(deadAlly.talentPrimary(TalentCode.DESCEND)) + " Tấn công", false, reviveReactions);
                    triggerGojoSixEyesChaseOnRevive(round, deadAlly, rng, reviveReactions);
                }
                events.addAll(reviveReactions);
                maybeTriggerClearHeart(round, actor, allies, rng, events);
                triggerPostSkillPassives(round, actor, allies, events);
                return;
            }
        }

        long aliveTargetCount = targets.stream().filter(CombatUnit::isAlive).count();
        boolean splitAcross = !isSupportSkill && skill.splitsDamageAcrossTargets() && aliveTargetCount > 1;
        record SkillHitRecord(CombatUnit target, DamageResult dmg, long primaryDamage) {}
        List<SkillHitRecord> skillHitRecords = new ArrayList<>();
        List<BattleEventDto> postHitReactions = new ArrayList<>();
        boolean teamShieldAppliedInSupportLoop = isSupportSkill && skill.grantsTeamShield()
                && skill.targetType() == SkillTargetType.ALL_ALLIES
                && skill.healMultiplier() <= 0.0 && skill.healMaxHpPct() <= 0.0;
        long supportTeamShieldVal = 0L;
        int supportTeamShieldDur = Math.max(2, skill.effectDuration());
        if (teamShieldAppliedInSupportLoop) {
            double shieldMult = skill.teamShieldMult() > 0.0 ? skill.teamShieldMult() : skill.effectPower();
            supportTeamShieldVal = skill.shieldScalesWithHp()
                    ? Math.max(1L, Math.round(actor.getMaxHp() * shieldMult * effectScale))
                    : Math.max(1L, Math.round(actor.getEffectiveAtk() * shieldMult * effectScale));
        }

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
                long appliedShieldAmt = 0L;
                if (teamShieldAppliedInSupportLoop && supportTeamShieldVal > 0L) {
                    boolean selfApplied = target.getUnitId().equals(actor.getUnitId());
                    target.applyShield(supportTeamShieldVal, supportTeamShieldDur, selfApplied);
                    appliedShieldAmt = supportTeamShieldVal;
                    applied = StatusEffectType.SHIELD;
                }
                if (skill.effectType() != null && skill.effectType().isBuff()
                        && !(skill.effectType() == StatusEffectType.SHIELD && skill.grantsTeamShield())
                        && rng.nextDouble() <= skill.effectChance() * effectScale) {
                    double val = skill.effectType() == StatusEffectType.SHIELD
                            ? (skill.shieldScalesWithHp()
                                    ? actor.getMaxHp() * skill.effectPower() * effectScale
                                    : actor.getEffectiveAtk() * skill.effectPower()
                                            * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel()) * effectScale)
                            : skill.effectPower() * effectScale;
                    boolean selfApplied = target.getUnitId().equals(actor.getUnitId());
                    target.applyStatus(skill.effectType(), skill.effectDuration(), val, selfApplied);
                    if (applied == null) {
                        applied = skill.effectType();
                    }
                }
                BattleEventType supportEvtType = actualHeal > 0 || healAmt > 0
                        ? BattleEventType.HEAL : BattleEventType.BUFF;
                long supportAmt = supportEvtType == BattleEventType.HEAL ? actualHeal : appliedShieldAmt;
                String supportDesc = actor.getTemplate().name() + castPrefix + skill.name() + "] cho "
                        + target.getTemplate().name()
                        + (actualHeal > 0 ? " hồi " + actualHeal + " HP" : (healBlocked ? " [Cấm Hồi!]" : ""))
                        + (appliedShieldAmt > 0 ? " tạo Khiên (" + appliedShieldAmt + ")" : "")
                        + (!cleansed.isEmpty() ? " (Thanh Tẩy " + cleansed.size() + " hiệu ứng xấu)" : "")
                        + (applied != null && applied != StatusEffectType.SHIELD ? " (+" + applied.getDisplayName() + ")" : "");
                events.add(new BattleEventDto(
                        round, supportEvtType, actor.getUnitId(), target.getUnitId(),
                        skill.name(), supportAmt, target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        supportDesc
                ));
            } else {
                if (checkDodge(round, actor, target, rng, postHitReactions)) {
                    continue;
                }
                DamageResult dmg;
                if (skill.selfMaxHpTrueDamagePct() > 0.0 && skill.multiplier() <= 0.0) {
                    // Sát thương thực theo % giới hạn HP bản thân (VD: Sasuke 535163 Viêm Độn-Sasuke 15%–21% Max HP)
                    long trueDmgVal = Math.max(1L, Math.round(actor.getMaxHp() * skill.selfMaxHpTrueDamagePct() * effectScale));
                    dmg = new DamageResult(trueDmgVal, false, false);
                } else {
                    boolean bonusCrit = skill.targetType() == SkillTargetType.LOWEST_HP_ENEMY;
                    double skillMult = skill.multiplier() * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                            * effectScale;
                    if (splitAcross) {
                        skillMult = Math.min(4.0, skillMult / aliveTargetCount);
                    }
                    dmg = computeDamage(actor, target, skillMult, bonusCrit, rng);
                }
                DamageApplication damage = applyDirectDamage(round, actor, target, dmg.damage(), dmg.crit(), rng, postHitReactions);
                long hpDamage = damage.totalHpDamage();
                killedCount += damage.secondaryKills();
                for (DamageRecipient recipient : damage.recipients()) {
                    if (!recipient.primary() && recipient.unit().isAlive()) counterDefenders.add(recipient.unit());
                }

                List<StatusEffectType> dispelled = (skill.dispelsEnemies() && target.isAlive())
                        ? target.dispelBuffs(1)
                        : List.of();

                StatusEffectType applied = null;
                boolean blockedByImmunity = false;
                double effectiveDebuffChance = skill.effectChance() <= 0.0
                        ? 0.0
                        : Math.max(0.15, Math.min(1.0,
                                skill.effectChance() + actor.getEffectiveEffectHit() - target.getEffectiveEffectResist()))
                                * effectScale;
                if (skill.effectType() != null && !skill.effectType().isBuff()
                        && target.isAlive() && effectiveDebuffChance > 0.0 && rng.nextDouble() <= effectiveDebuffChance) {
                    double val = skill.effectType().isDamageOverTime()
                            ? actor.getEffectiveAtk() * skill.effectPower() * effectScale
                            : skill.effectPower();
                    if (target.applyStatus(skill.effectType(), skill.effectDuration(), val, false, actor)) {
                        applied = skill.effectType();
                    } else {
                        blockedByImmunity = true;
                    }
                }

                List<Long> hitDamages = splitDamageIntoHits(damage.primaryDamage(), skill.hitCount(), round, target.getUnitId());
                events.add(new BattleEventDto(
                        round, hitEventType, actor.getUnitId(), target.getUnitId(),
                        skill.name(), damage.primaryDamage(), target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), dmg.crit(), dmg.counter(),
                        applied, target.activeStatusList(), actor.activeStatusList(),
                        actor.getTemplate().name() + castPrefix + skill.name() + "] vào "
                                + target.getTemplate().name() + " gây " + damage.primaryDamage() + " ST"
                                + (damage.recipients().size() > 1 ? " (đã chia sẻ sát thương)" : "")
                                + (hitDamages.size() > 1 ? " (" + hitDamages.size() + " hit)" : "")
                                + (dmg.crit() ? " [BẠO KÍCH!]" : "")
                                + (!dispelled.isEmpty() ? " [Giải Buff]" : "")
                                + (applied != null ? " (+" + applied.getDisplayName() + ")" : "")
                                + (blockedByImmunity ? " [Miễn Nhiễm!]" : ""),
                        hitDamages
                ));

                totalDirectDamage += hpDamage;
                anyCrit |= dmg.crit();
                lastDamagedTarget = target;
                damagedTargets.add(new DamagedTarget(target, damage.primaryHpDamage()));
                skillHitRecords.add(new SkillHitRecord(target, dmg, damage.primaryDamage()));
            }
        }
        // Pass 2 sau khi ghi liền mạch toàn bộ hit AoE: xử lý Diệt Hồn -> hạ gục đồng loạt (gom DEATH liên tiếp) -> phản ứng (Gojo Lục Nhãn / thiên phú / biến hình)
        if (!skillHitRecords.isEmpty() || !postHitReactions.isEmpty()) {
            List<CombatUnit> defeatedTargets = new ArrayList<>();
            for (SkillHitRecord hr : skillHitRecords) {
                if (actor.isAlive()) maybeTriggerSoulSever(round, actor, hr.target(), rng, postHitReactions);
                if (!hr.target().isAlive()) {
                    defeatedTargets.add(hr.target());
                }
            }
            if (!defeatedTargets.isEmpty()) {
                killedCount += resolveBatchDefeats(round, defeatedTargets, rng, events, postHitReactions);
            }
            for (SkillHitRecord hr : skillHitRecords) {
                if (hr.target().isAlive()) {
                    if (actor.isAlive()) {
                        counterDefenders.add(hr.target());
                        applyOnHitTalents(round, actor, hr.target(), hr.primaryDamage(), rng, postHitReactions);
                        applyTransformOnHitEffects(round, actor, hr.target(), hr.dmg().crit(), rng, postHitReactions);
                    }
                    maybeTriggerHpThresholdTransform(round, hr.target(), postHitReactions);
                }
            }
            events.addAll(postHitReactions);
        }
        if (anyCrit && actor.isAlive()) {
            actor.onAstaCritAction();
        }

        // Self or Team Buff on Attack Skills (excluding SHIELD / TAUNT which have dedicated blocks below)
        if (actor.isAlive() && !isSupportSkill && skill.effectType() != null
                && skill.effectType().isBuff()
                && skill.effectType() != StatusEffectType.SHIELD
                && skill.effectType() != StatusEffectType.TAUNT
                && rng.nextDouble() <= skill.effectChance() * effectScale) {
            int buffDur = Math.max(1, skill.effectDuration());
            double scaledBuffPower = skill.effectPower() * effectScale;
            if (skill.grantsTeamBuff()) {
                for (CombatUnit ally : allies) {
                    if (ally.isAlive()) {
                        boolean selfApplied = ally.getUnitId().equals(actor.getUnitId());
                        ally.applyStatus(skill.effectType(), buffDur, scaledBuffPower, selfApplied);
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
                actor.applyStatus(skill.effectType(), buffDur, scaledBuffPower, true);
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

        // Self Shield (Tank / Asuka / Kamuy)
        if (actor.isAlive() && skill.selfShieldMult() > 0.0) {
            long selfShieldVal = skill.shieldScalesWithHp()
                    ? Math.max(1L, Math.round(actor.getMaxHp() * skill.selfShieldMult() * effectScale))
                    : Math.max(1L, Math.round(actor.getEffectiveAtk() * skill.selfShieldMult() * effectScale));
            int shieldDur = Math.max(2, skill.effectDuration());
            actor.applyShield(selfShieldVal, shieldDur, true);
            events.add(new BattleEventDto(
                    round, BattleEventType.BUFF, actor.getUnitId(), actor.getUnitId(),
                    skill.name(), selfShieldVal, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                    StatusEffectType.SHIELD, actor.activeStatusList(), actor.activeStatusList(),
                    actor.getTemplate().name() + " tự tạo Khiên (" + selfShieldVal + ")"
            ));
            // Nếu kỹ năng bảo vệ đồng đội (VD: Asuka 435171 Vách Tim kèm Khiên lên bản thân và mục tiêu)
            if (isSupportSkill && skill.targetType() == SkillTargetType.HIGHEST_ATK_ALLY) {
                for (CombatUnit ally : targets) {
                    if (ally.isAlive() && !ally.getUnitId().equals(actor.getUnitId())) {
                        ally.applyShield(selfShieldVal, shieldDur, false);
                        events.add(new BattleEventDto(
                                round, BattleEventType.BUFF, actor.getUnitId(), ally.getUnitId(),
                                skill.name(), selfShieldVal, ally.getShield(), ally.getCurrentHp(),
                                actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                                StatusEffectType.SHIELD, ally.activeStatusList(), actor.activeStatusList(),
                                actor.getTemplate().name() + " tạo Khiên (" + selfShieldVal + ") bảo vệ " + ally.getTemplate().name()
                        ));
                    }
                }
            }
        }

        // Self Taunt (Tanks attract single-target & lane-pierce attacks)
        if (actor.isAlive() && !isSupportSkill && skill.effectType() == StatusEffectType.TAUNT
                && rng.nextDouble() <= skill.effectChance() * effectScale) {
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

        // Team Shield secondary or tank ultimate (bỏ qua nếu đã cộng trực tiếp trong vòng hỗ trợ toàn đội như Tuyệt Kỹ Inori)
        if (!teamShieldAppliedInSupportLoop && actor.isAlive()
                && (skill.grantsTeamShield() || (!isSupportSkill && skill.effectType() == StatusEffectType.SHIELD))) {
            double shieldMult = skill.grantsTeamShield() ? skill.teamShieldMult() : skill.effectPower();
            int shieldDur = Math.max(2, skill.effectDuration());
            long shieldVal = skill.shieldScalesWithHp()
                    ? Math.max(1L, Math.round(actor.getMaxHp() * shieldMult * effectScale))
                    : Math.max(1L, Math.round(actor.getEffectiveAtk() * shieldMult * effectScale));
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

        // Kỹ năng lai vừa tấn công vừa hồi máu / hút máu / thanh tẩy (VD: 2B, Rei, Orihime...)
        if (!isSupportSkill && actor.isAlive()) {
            if (skill.skillLifeStealPct() > 0.0 && totalDirectDamage > 0L) {
                long lsHeal = Math.max(1L, Math.round(totalDirectDamage * skill.skillLifeStealPct()));
                long actual = actor.heal(lsHeal);
                if (actual > 0L) {
                    healedAny = true;
                    events.add(new BattleEventDto(
                            round, BattleEventType.HEAL, actor.getUnitId(), actor.getUnitId(),
                            skill.name(), actual, actor.getShield(), actor.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                            actor.activeStatusList(), actor.activeStatusList(),
                            "💚 [" + skill.name() + "] hút sát thương hồi " + actual + " HP cho " + actor.getTemplate().name()
                    ));
                }
            }
            if (skill.healMultiplier() > 0.0 || skill.healMaxHpPct() > 0.0) {
                String dLow = skill.description() == null ? "" : skill.description().toLowerCase(java.util.Locale.ROOT);
                int healCount = skill.healSelfOnly() ? 1 : (dLow.contains("3 mục tiêu") || dLow.contains("3 đơn vị") ? 3 : 1);
                List<CombatUnit> healTargets = skill.healSelfOnly()
                        ? List.of(actor)
                        : allies.stream().filter(CombatUnit::isAlive)
                                .sorted(Comparator.comparingDouble(a -> (double) a.getCurrentHp() / a.getMaxHp()))
                                .limit(healCount)
                                .toList();
                for (CombatUnit healTarget : healTargets) {
                    if (healTarget != null && healTarget.isAlive()) {
                        long hAmt = skill.healMaxHpPct() > 0.0
                                ? Math.round(healTarget.getMaxHp() * skill.healMaxHpPct() * (1.0 + actor.getEffectiveHealBonus()) * effectScale)
                                : Math.round(actor.getEffectiveAtk() * skill.healMultiplier()
                                        * StatCalculatorService.getSkillLevelMultiplier(actor.getSkillLevel())
                                        * (1.0 + actor.getEffectiveHealBonus()) * effectScale);
                        long actual = hAmt > 0 ? healTarget.heal(hAmt) : 0L;
                        if (actual > 0L) {
                            healedAny = true;
                            events.add(new BattleEventDto(
                                    round, BattleEventType.HEAL, actor.getUnitId(), healTarget.getUnitId(),
                                    skill.name(), actual, healTarget.getShield(), healTarget.getCurrentHp(),
                                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                                    healTarget.activeStatusList(), actor.activeStatusList(),
                                    "💚 [" + skill.name() + "] hồi " + actual + " HP cho " + healTarget.getTemplate().name()
                            ));
                        }
                    }
                }
            }
            if (skill.cleansesAllies()) {
                String dLow = skill.description() == null ? "" : skill.description().toLowerCase(java.util.Locale.ROOT);
                List<CombatUnit> cleanseTargets;
                if (dLow.contains("3 đơn vị công cao nhất")) {
                    cleanseTargets = allies.stream().filter(CombatUnit::isAlive)
                            .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed())
                            .limit(3).toList();
                } else if (dLow.contains("2 mục tiêu tốc độ thấp nhất")) {
                    cleanseTargets = allies.stream().filter(CombatUnit::isAlive)
                            .sorted(Comparator.comparingInt(CombatUnit::getEffectiveSpd))
                            .limit(2).toList();
                } else {
                    cleanseTargets = List.of(actor);
                }
                for (CombatUnit ct : cleanseTargets) {
                    List<StatusEffectType> removed = ct.cleanseDebuffs(dLow.contains("toàn bộ") ? 6 : (isUltimate ? 2 : 1));
                    if (!removed.isEmpty()) {
                        events.add(new BattleEventDto(
                                round, BattleEventType.BUFF, actor.getUnitId(), ct.getUnitId(),
                                skill.name(), 0L, ct.getShield(), ct.getCurrentHp(),
                                actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                                ct.activeStatusList(), actor.activeStatusList(),
                                "💧 [" + skill.name() + "] thanh tẩy " + removed.size() + " hiệu ứng xấu cho " + ct.getTemplate().name()
                        ));
                    }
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
        if (healedAny) {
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
        if (rng.nextDouble() >= defender.getPassiveCounterChance()) {
            return;
        }
        if (checkDodge(round, defender, attacker, rng, events)) {
            return;
        }
        DamageResult counterDmg = computeDamage(defender, attacker, defender.getTemplate().passive2Value(), false, rng);
        // Phản kích là đòn TẤN CÔNG → vẫn được Kết Giới Linh Hồn chia đều (chỉ không kích phản ứng on-hit lần 2)
        DamageApplication damage = applyDirectDamage(round, defender, attacker, counterDmg.damage(), counterDmg.crit(), rng, events, false, true);
        long hpDamage = damage.primaryHpDamage();
        for (int i = 0; i < damage.secondaryKills(); i++) maybeTriggerExecuteHeal(round, defender, events);
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, defender.getUnitId(), attacker.getUnitId(),
                defender.getTemplate().passive2Name(), damage.primaryDamage(), attacker.getShield(), attacker.getCurrentHp(),
                defender.getSkill1Cd(), defender.getSkill2Cd(), counterDmg.crit(), counterDmg.counter(),
                null, attacker.activeStatusList(), defender.activeStatusList(),
                "✨ " + defender.getTemplate().name() + " phản công [" + defender.getTemplate().passive2Name()
                        + "] đánh " + attacker.getTemplate().name() + " gây " + damage.primaryDamage() + " ST"
        ));
        if (defender.isAlive()) maybeTriggerSoulSever(round, defender, attacker, rng, events);
        maybeTriggerLifeSteal(round, defender, damage.totalHpDamage(), events);
        if (defender.isAlive()) {
            maybeTriggerThornsReflect(round, attacker, defender, hpDamage, rng, events);
        }
        if (!attacker.isAlive()) {
            if (handleUnitDefeated(round, attacker, rng, events, true)) {
                maybeTriggerExecuteHeal(round, defender, events);
            }
        } else {
            if (defender.isAlive()) applyOnHitTalents(round, defender, attacker, damage.primaryDamage(), rng, events);
            maybeTriggerHpThresholdTransform(round, attacker, events);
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
                reviveUnit(round, u, TalentCode.HOLY_SPIRIT, u.talentSecondary(TalentCode.HOLY_SPIRIT), "👼", rng, events);
            }
        }
    }

    private void startAura(int round, CombatUnit u, TalentCode code, String emoji, String what, List<BattleEventDto> events) {
        startAura(round, u, code, emoji, what, false, events);
    }

    private void startAura(int round, CombatUnit u, TalentCode code, String emoji, String what,
                           boolean skipNextTick, List<BattleEventDto> events) {
        if (!u.hasTalent(code)) {
            return;
        }
        int turns = (int) Math.round(u.talentSecondary(code));
        u.startTalentAura(code, Math.max(1, turns), skipNextTick);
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
    }

    /** Diệt Hồn: roll cấm hồi sinh 2 lượt (gọi trước handleUnitDefeated để ăn cả đòn kết liễu trực tiếp). */
    private void maybeTriggerSoulSever(int round, CombatUnit actor, CombatUnit target, Random rng, List<BattleEventDto> events) {
        int g = actor.getTalentGrade(TalentCode.SOUL_SEVER);
        if (g > 0 && rng.nextDouble() < TalentCode.SOUL_SEVER.getPrimaryValue(g)) {
            target.blockRevive(round + 1);
            talentEvent(round, actor, target, TalentCode.SOUL_SEVER, 0L, null, events,
                    "💀 Thiên Phú [" + TalentCode.SOUL_SEVER.getDisplayName() + "]: " + target.getTemplate().name()
                            + " không thể hồi sinh trong 2 lượt");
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

    /**
     * Belldandy Lv2+: Kết Giới Linh Hồn là hào quang toàn đội — khi không còn đồng đội sống nào mang Kết Giới
     * (hết lượt hoặc bị xua tan) thì cả đội hồi HP bằng X% lực công của Belldandy, đúng 1 lần cho mỗi lần thi triển.
     */
    private void checkSoulBarrierExpiry(int round, List<CombatUnit> team, List<BattleEventDto> events) {
        if (team == null || team.isEmpty()) return;
        boolean active = team.stream().anyMatch(u -> u.isAlive() && u.hasStatus(StatusEffectType.DAMAGE_SHARE));
        for (CombatUnit caster : team) {
            if (caster.getSoulBarrierExpireHealPct() <= 0.0) continue;
            if (active) {
                caster.setSoulBarrierArmed(true);
                continue;
            }
            if (!caster.isSoulBarrierArmed()) continue;
            caster.setSoulBarrierArmed(false);
            long amount = Math.max(1L, Math.round(caster.getEffectiveAtk() * caster.getSoulBarrierExpireHealPct()));
            for (CombatUnit ally : team) {
                if (!ally.isAlive()) continue;
                long healed = ally.heal(amount);
                events.add(new BattleEventDto(
                        round, BattleEventType.HEAL, caster.getUnitId(), ally.getUnitId(),
                        "Kết Giới Linh Hồn", healed, ally.getShield(), ally.getCurrentHp(),
                        caster.getSkill1Cd(), caster.getSkill2Cd(), false, false, null,
                        ally.activeStatusList(), caster.activeStatusList(),
                        "🔗 Kết Giới Linh Hồn tan biến: " + ally.getTemplate().name() + " hồi " + healed + " HP"
                                + " (" + Math.round(caster.getSoulBarrierExpireHealPct() * 100) + "% lực công)"));
            }
        }
    }

    private record DamageRecipient(CombatUnit unit, long allocatedDamage, long hpDamage, boolean primary) { }
    private record DamageApplication(long totalHpDamage, long primaryHpDamage, long primaryDamage, int secondaryKills,
                                     List<DamageRecipient> recipients) { }

    /** Active attacks/artifact actions may share damage; passive damage must opt out explicitly. */
    private DamageApplication applyDirectDamage(int round, CombatUnit attacker, CombatUnit primaryTarget,
                                                long rawDamage, boolean critical, Random rng, List<BattleEventDto> events) {
        return applyDirectDamage(round, attacker, primaryTarget, rawDamage, critical, rng, events, true, true);
    }

    private DamageApplication applyDirectDamage(int round, CombatUnit attacker, CombatUnit primaryTarget,
                                                long rawDamage, boolean critical, Random rng, List<BattleEventDto> events,
                                                boolean triggerOnHitReactions) {
        return applyDirectDamage(round, attacker, primaryTarget, rawDamage, critical, rng, events,
                triggerOnHitReactions, true);
    }

    /**
     * Shared damage resolver. Belldandy ("chia đều ST tấn công") shares every ATTACK from the opposing team:
     * basic/active skills, artifact & Duel Disk, counter attacks, talent extra hits, Gojo counters/chases.
     * Non-attack damage — DoT ticks, thorns reflection and Apostle Mark detonation — hits its original target only.
     */
    private DamageApplication applyDirectDamage(int round, CombatUnit attacker, CombatUnit primaryTarget,
                                                long rawDamage, boolean critical, Random rng, List<BattleEventDto> events,
                                                boolean triggerOnHitReactions, boolean allowDamageShare) {
        long remaining = Math.max(0L, rawDamage);
        if (remaining == 0L) return new DamageApplication(0L, 0L, 0L, 0, List.of());
        Map<CombatUnit, Long> allocations = new LinkedHashMap<>();
        Map<CombatUnit, Long> guardAllocations = new LinkedHashMap<>();
        Map<CombatUnit, Long> shareAllocations = new LinkedHashMap<>();
        CombatUnit.ActiveStatus guard = primaryTarget.getStatus(StatusEffectType.DAMAGE_GUARD);
        if (guard != null && guard.getSourceUnit() != null) {
            CombatUnit candidate = guard.getSourceUnit();
            if (candidate.isAlive() && candidate != primaryTarget && candidate.isPlayerSide() == primaryTarget.isPlayerSide()) {
                long intercepted = Math.min(remaining, Math.max(0L, Math.round(remaining * Math.max(0.0, Math.min(1.0, guard.getValue())))));
                if (intercepted > 0L) {
                    guardAllocations.merge(candidate, intercepted, Long::sum);
                    allocations.merge(candidate, intercepted, Long::sum);
                    remaining -= intercepted;
                }
            }
        }
        List<CombatUnit> livingTeam = primaryTarget.getTeam().stream().filter(CombatUnit::isAlive)
                .sorted(Comparator.comparingInt(CombatUnit::getSlotIndex)).toList();
        // The barrier is a team aura; one ally's per-unit duration ticking down must not disable it
        // while another living ally still carries the active Kết Giới status.
        boolean hostileDamage = attacker == null || attacker.isPlayerSide() != primaryTarget.isPlayerSide();
        boolean teamBarrierActive = allowDamageShare && hostileDamage
                && livingTeam.stream().anyMatch(u -> u.hasStatus(StatusEffectType.DAMAGE_SHARE));
        if (remaining > 0L && teamBarrierActive) {
            List<CombatUnit> living = livingTeam;
            if (living.size() > 1) {
                long each = remaining / living.size(), remainder = remaining % living.size();
                for (int i = 0; i < living.size(); i++) {
                    long share = each + (i < remainder ? 1L : 0L);
                    if (share > 0L) {
                        shareAllocations.merge(living.get(i), share, Long::sum);
                        allocations.merge(living.get(i), share, Long::sum);
                    }
                }
            } else allocations.merge(primaryTarget, remaining, Long::sum);
        } else if (remaining > 0L) allocations.merge(primaryTarget, remaining, Long::sum);

        long totalHpDamage = 0L, primaryHpDamage = 0L, primaryDamage = allocations.getOrDefault(primaryTarget, 0L);
        int secondaryKills = 0;
        List<DamageRecipient> recipients = new ArrayList<>();
        for (Map.Entry<CombatUnit, Long> entry : allocations.entrySet()) {
            CombatUnit recipient = entry.getKey();
            boolean primary = recipient == primaryTarget;
            long guardDamage = guardAllocations.getOrDefault(recipient, 0L);
            long sharedDamage = shareAllocations.getOrDefault(recipient, 0L);
            double thorReduction = 0.0;
            if (!primary) {
                CombatUnit.ActiveStatus reduction = recipient.getStatus(StatusEffectType.DAMAGE_REDUCTION);
                if (reduction != null) thorReduction = Math.max(0.0, Math.min(0.60, reduction.getValue()));
            }
            guardDamage = Math.round(guardDamage * (1.0 - thorReduction));
            sharedDamage = Math.round(sharedDamage * (1.0 - thorReduction));
            long allocated = primary ? entry.getValue() : guardDamage + sharedDamage;
            if (allocated <= 0L || !recipient.isAlive()) continue;
            recipient.setLastAttacker(attacker);
            recipient.applyDamage(allocated);
            long hpLoss = recipient.getLastHpDamageDealt();
            recipients.add(new DamageRecipient(recipient, allocated, hpLoss, primary)); totalHpDamage += hpLoss;
            if (primary) { primaryHpDamage = hpLoss; continue; }
            if (guardDamage > 0L) {
                events.add(new BattleEventDto(round, BattleEventType.DAMAGE_SHARED,
                        null, recipient.getUnitId(),
                        "Tia Chớp Hiệp Trợ", guardDamage, recipient.getShield(), recipient.getCurrentHp(),
                        0, 0, false, false,
                        StatusEffectType.DAMAGE_GUARD, recipient.activeStatusList(), List.of(),
                        "⚡ Thor chuyển hướng " + guardDamage + " sát thương cho " + recipient.getTemplate().name()));
            }
            if (sharedDamage > 0L) {
                // Recipient damage is a result record, not a new attack by the original attacker.
                // A null actor prevents the replay layer from animating an enemy/Belldandy hitting an ally.
                events.add(new BattleEventDto(round, BattleEventType.DAMAGE_SHARED,
                        null, recipient.getUnitId(),
                        "Kết Giới Linh Hồn", sharedDamage, recipient.getShield(), recipient.getCurrentHp(),
                        0, 0, false, false,
                        StatusEffectType.DAMAGE_SHARE, recipient.activeStatusList(), List.of(),
                        "🔗 Kết Giới Linh Hồn phân bổ " + sharedDamage + " sát thương cho " + recipient.getTemplate().name()));
            }
            if (!recipient.isAlive()) {
                if (triggerOnHitReactions && attacker != null && attacker.isAlive()) maybeTriggerSoulSever(round, attacker, recipient, rng, events);
                if (handleUnitDefeated(round, recipient, rng, events)) secondaryKills++;
            } else {
                if (triggerOnHitReactions && attacker != null && attacker.isAlive()) {
                    applyOnHitTalents(round, attacker, recipient, allocated, rng, events);
                    applyTransformOnHitEffects(round, attacker, recipient, critical, rng, events);
                }
                maybeTriggerHpThresholdTransform(round, recipient, events);
            }
            if (triggerOnHitReactions && attacker != null && attacker.isAlive()) {
                maybeTriggerThornsReflect(round, recipient, attacker, hpLoss, rng, events);
            }
        }
        return new DamageApplication(totalHpDamage, primaryHpDamage, primaryDamage, secondaryKills, List.copyOf(recipients));
    }

    private void maybeTriggerLifeSteal(int round, CombatUnit actor, long directDamage, List<BattleEventDto> events) {
        double lsPct = actor.getEffectiveLifeSteal();
        if (lsPct <= 0.0 || !actor.isAlive() || directDamage <= 0L) {
            return;
        }
        // Không nhân thêm healBonus ở đây vì actor.heal() đã áp dụng incoming SACRED_MEND (tránh cộng kép 1.44x)
        long healAmt = Math.max(1L, Math.round(directDamage * lsPct));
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
        DamageApplication reflected = applyDirectDamage(round, defender, attacker, reflectDmg, false, rng, events, false, false);
        long primaryReflectDamage = reflected.primaryDamage();
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, defender.getUnitId(), attacker.getUnitId(),
                TalentCode.THORNS_REFLECT.getDisplayName(), primaryReflectDamage, attacker.getShield(), attacker.getCurrentHp(),
                defender.getSkill1Cd(), defender.getSkill2Cd(), false, false, null,
                attacker.activeStatusList(), defender.activeStatusList(),
                "✴️ Thiên Phú [" + TalentCode.THORNS_REFLECT.getDisplayName() + "] của " + defender.getTemplate().name()
                        + " phản " + reflectDmg + " ST cho " + attacker.getTemplate().name()
        ));
        if (!attacker.isAlive()) {
            handleUnitDefeated(round, attacker, rng, events, true);
        }
    }

    /**
     * Thiên phú Liên Phát (bản gốc: Vật Liên / Pháp Liên, gộp làm một): tỉ lệ 20/30/40/50% thi triển lại Tuyệt Kỹ
     * ngay sau khi tung, hiệu quả (sát thương, khống chế, hồi phục, khiên) của lần liên phát giảm 50%.
     * Mỗi lần chỉ liên phát 1 lần (không nối chuỗi).
     */
    private void maybeTriggerUltRecast(int round, CombatUnit actor, SkillDefinition ult, boolean isUltimate,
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
                "🔁 Thiên Phú [Liên Phát]! " + actor.getTemplate().name() + " liên phát "
                        + (isUltimate ? "Tuyệt Kỹ [" : "Kỹ Năng [") + ult.name()
                        + "] (hiệu quả " + pct(scale) + ")"
        ));
        executeActiveSkill(round, actor, ult, isUltimate, allies, foes, rng, events, scale);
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
        if (checkDodge(round, actor, target, rng, events)) {
            return;
        }
        DamageResult hit = computeDamage(actor, target, code.getSecondaryValue(grade), false, rng);
        // Đòn đánh thêm của thiên phú là sát thương tấn công → được chia sẻ
        DamageApplication damage = applyDirectDamage(round, actor, target, hit.damage(), hit.crit(), rng, events, false, true);
        long hpDamage = damage.primaryHpDamage();
        for (int i = 0; i < damage.secondaryKills(); i++) maybeTriggerExecuteHeal(round, actor, events);
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), target.getUnitId(),
                code.getDisplayName(), damage.primaryDamage(), target.getShield(), target.getCurrentHp(),
                actor.getSkill1Cd(), actor.getSkill2Cd(), hit.crit(), hit.counter(),
                null, target.activeStatusList(), actor.activeStatusList(),
                "⚔️ Thiên Phú [" + code.getDisplayName() + "]! " + actor.getTemplate().name() + " đánh thêm "
                        + target.getTemplate().name() + " gây " + damage.primaryDamage() + " ST"
                        + (hit.crit() ? " [BẠO KÍCH!]" : "")
        ));
        if (actor.isAlive()) maybeTriggerSoulSever(round, actor, target, rng, events);
        maybeTriggerLifeSteal(round, actor, damage.totalHpDamage(), events);
        if (actor.isAlive()) {
            maybeTriggerThornsReflect(round, target, actor, hpDamage, rng, events);
        }
        boolean died = false;
        if (!target.isAlive()) {
            died = handleUnitDefeated(round, target, rng, events);
            if (died) {
                maybeTriggerExecuteHeal(round, actor, events);
            }
        } else {
            if (actor.isAlive()) applyOnHitTalents(round, actor, target, damage.primaryDamage(), rng, events);
            maybeTriggerHpThresholdTransform(round, target, events);
        }
        if (actor.isAlive()) maybeTriggerPursuits(round, actor, died, hit.crit(), foes, rng, events);
    }

    /**
     * Xử lý tử vong: Thần Hộ / Hộ Mệnh (hồi sinh ngay, mỗi trận 1 lần) → nếu chết hẳn: Thánh Linh hóa linh hồn,
     * Vinh Quang buff đồng đội. Diệt Hồn chặn mọi hồi sinh; Xua Hồn hạ gục thì cấm Thánh Linh.
     */
    private boolean handleUnitDefeated(int round, CombatUnit unit, Random rng, List<BattleEventDto> events) {
        return handleUnitDefeated(round, unit, rng, events, false);
    }

    private boolean handleUnitDefeated(int round, CombatUnit unit, Random rng, List<BattleEventDto> events,
                                       boolean diedDuringOwnTurn) {
        return handleUnitDefeatedSplit(round, unit, rng, events, events, diedDuringOwnTurn);
    }

    /**
     * Xử lý hạ gục đồng loạt cho nhóm mục tiêu trong cùng 1 chiêu AoE/Thần Khí/Duel Disk:
     * ghi toàn bộ DEATH liên tiếp vào `deathOut`, đẩy mọi phản ứng (Gojo Lục Nhãn, hồi sinh, Thánh Linh, Vinh Quang)
     * sang `reactionOut` để không cắt ngang nhóm mục tiêu AoE và để FE hạ gục tất cả cùng 1 lúc.
     */
    private int resolveBatchDefeats(int round, List<CombatUnit> defeatedCandidates,
                                    Random rng, List<BattleEventDto> deathOut,
                                    List<BattleEventDto> reactionOut) {
        int killed = 0;
        for (CombatUnit u : defeatedCandidates) {
            if (u == null || u.isAlive()) {
                continue;
            }
            if (handleUnitDefeatedSplit(round, u, rng, deathOut, reactionOut, false)) {
                killed++;
            }
        }
        return killed;
    }

    private boolean handleUnitDefeatedSplit(int round, CombatUnit unit, Random rng,
                                            List<BattleEventDto> deathOut, List<BattleEventDto> reactionOut,
                                            boolean diedDuringOwnTurn) {
        // Một đơn vị đã phát DEATH (vd: chết vì phần ST chia sẻ giữa chiêu AoE) không được xử lý hạ gục lần 2:
        // tránh DEATH kép, đếm mạng kép và tung lại xác suất hồi sinh.
        if (unit.isAlive() || unit.isDefeatResolved()) {
            return false;
        }
        boolean blocked = unit.isReviveBlocked(round);
        if (!blocked) {
            // Asta (515192 — Đồng Hóa Ác Ma): khi tử vong trong hình thái Ác Ma, lập tức hồi sinh 1 lần với 25% HP
            if (unit.isTransformReviveReady()) {
                CombatUnit.TransformKitSpec tk = unit.getTransformKit();
                unit.markTransformReviveUsed();
                long revivedHp = unit.revive(Math.max(1L, Math.round(unit.getMaxHp() * tk.reviveHpPct())));
                reactionOut.add(new BattleEventDto(
                        round, BattleEventType.HEAL, unit.getUnitId(), unit.getUnitId(),
                        tk.formName(), revivedHp, unit.getShield(), unit.getCurrentHp(),
                        unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, null,
                        unit.activeStatusList(), unit.activeStatusList(),
                        "😈 [" + tk.formName() + "]! " + unit.getTemplate().name()
                                + " không chịu khuất phục, hồi sinh với " + revivedHp + " HP!"
                ));
                triggerGojoSixEyesChaseOnRevive(round, unit, rng, reactionOut);
                return false;
            }
            int g = unit.getTalentGrade(TalentCode.RESURRECTION);
            if (g > 0 && !unit.isResurrectionUsed() && rng.nextDouble() < TalentCode.RESURRECTION.getPrimaryValue(g)) {
                unit.markResurrectionUsed();
                reviveUnit(round, unit, TalentCode.RESURRECTION, TalentCode.RESURRECTION.getSecondaryValue(g), "🔥", diedDuringOwnTurn, rng, reactionOut);
                return false;
            }
            g = unit.getTalentGrade(TalentCode.GUARDIAN_LIFE);
            if (g > 0 && !unit.isGuardianLifeUsed() && rng.nextDouble() < TalentCode.GUARDIAN_LIFE.getPrimaryValue(g)) {
                unit.markGuardianLifeUsed();
                reviveUnit(round, unit, TalentCode.GUARDIAN_LIFE, TalentCode.GUARDIAN_LIFE.getSecondaryValue(g), "🕯️", diedDuringOwnTurn, rng, reactionOut);
                return false;
            }
        }
        unit.markDefeatResolved();
        deathOut.add(deathEvent(round, unit));
        if (unit.isPlayerSide()) {
            ReinforcementHolder holder = ACTIVE_REINFORCEMENT.get();
            if (holder != null && !holder.deployed && holder.pendingEntrySlot < 0) {
                holder.pendingEntrySlot = Math.max(0, Math.min(8, unit.getSlotIndex()));
            }
        }
        triggerGojoSixEyesOnEnemyDeath(round, unit, reactionOut);
        if (!blocked && unit.hasTalent(TalentCode.HOLY_SPIRIT) && !unit.isHolySpiritUsed() && !unit.isSoulBanned()) {
            CombatUnit killer = unit.getLastAttacker();
            if (killer != null && killer.hasTalent(TalentCode.SOUL_BANISH)) {
                unit.banSoul();
                talentEvent(round, killer, unit, TalentCode.SOUL_BANISH, 0L, null, reactionOut,
                        "☠️ Thiên Phú [" + TalentCode.SOUL_BANISH.getDisplayName() + "]: " + killer.getTemplate().name()
                                + " cấm Thánh Linh của " + unit.getTemplate().name());
            } else {
                unit.becomeSoul();
                talentEvent(round, unit, unit, TalentCode.HOLY_SPIRIT, 0L, null, reactionOut,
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
                ally.applyStatusKeepStronger(StatusEffectType.ATK_UP, 3, v);
                talentEvent(round, unit, ally, TalentCode.GLORY, Math.round(v * 100), StatusEffectType.ATK_UP, reactionOut,
                        "👑 Thiên Phú [" + TalentCode.GLORY.getDisplayName() + "] của " + unit.getTemplate().name()
                                + ": " + ally.getTemplate().name() + " +" + pct(v) + " Tấn công 3 lượt");
            }
        }
        return true;
    }

    private void reviveUnit(int round, CombatUnit unit, TalentCode source, double hpPct, String emoji,
                            Random rng, List<BattleEventDto> events) {
        reviveUnit(round, unit, source, hpPct, emoji, false, rng, events);
    }

    private void reviveUnit(int round, CombatUnit unit, TalentCode source, double hpPct, String emoji,
                            boolean skipNextAuraTick, Random rng, List<BattleEventDto> events) {
        long revivedHp = unit.revive(Math.max(1L, Math.round(unit.getMaxHp() * hpPct)));
        events.add(new BattleEventDto(
                round, BattleEventType.HEAL, unit.getUnitId(), unit.getUnitId(),
                source.getDisplayName(), revivedHp, unit.getShield(), unit.getCurrentHp(),
                unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, null,
                unit.activeStatusList(), unit.activeStatusList(),
                emoji + " Thiên Phú [" + source.getDisplayName() + "]! " + unit.getTemplate().name()
                        + " hồi sinh với " + revivedHp + " HP!"
        ));
        startAura(round, unit, TalentCode.ECHO_DODGE, "🔔", "tăng " + pct(unit.talentPrimary(TalentCode.ECHO_DODGE)) + " Né tránh", skipNextAuraTick, events);
        startAura(round, unit, TalentCode.DESCEND, "🌟", "tăng " + pct(unit.talentPrimary(TalentCode.DESCEND)) + " Tấn công", skipNextAuraTick, events);
        triggerGojoSixEyesChaseOnRevive(round, unit, rng, events);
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
            if (checkDodge(round, gojo, actingEnemy, rng, events)) continue;
            DamageResult dmg = computeDamage(gojo, actingEnemy, kit.redCounterMult(), false, rng);
            // Gojo phản kích (Phản Chuyển-Hách) là sát thương tấn công → Kết Giới Linh Hồn của phe bị đánh chia đều
            DamageApplication damage = applyDirectDamage(round, gojo, actingEnemy, dmg.damage(), dmg.crit(), rng, events, false, true);
            long hpDamage = damage.primaryHpDamage();
            for (int i = 0; i < damage.secondaryKills(); i++) maybeTriggerExecuteHeal(round, gojo, events);
            actingEnemy.setLastAttacker(gojo);
            events.add(new BattleEventDto(
                    round, BattleEventType.ACTIVE_SKILL, gojo.getUnitId(), actingEnemy.getUnitId(),
                    "Thuật thức Phản Chuyển-Hách", damage.primaryDamage(), actingEnemy.getShield(), actingEnemy.getCurrentHp(),
                    gojo.getSkill1Cd(), gojo.getSkill2Cd(), dmg.crit(), dmg.counter(), null,
                    actingEnemy.activeStatusList(), gojo.activeStatusList(),
                    "🔴 " + gojo.getTemplate().name() + " phản kích [Thuật thức Phản Chuyển-Hách] lên "
                            + actingEnemy.getTemplate().name() + " gây " + damage.primaryDamage() + " ST ma pháp"
                            + (dmg.crit() ? " [BẠO KÍCH!]" : "")
            ));
            if (gojo.isAlive()) maybeTriggerSoulSever(round, gojo, actingEnemy, rng, events);
            maybeTriggerLifeSteal(round, gojo, damage.totalHpDamage(), events);
            if (gojo.isAlive()) {
                maybeTriggerThornsReflect(round, actingEnemy, gojo, hpDamage, rng, events);
            }
            if (!actingEnemy.isAlive()) {
                if (handleUnitDefeated(round, actingEnemy, rng, events)) {
                    break;
                }
            } else {
                if (gojo.isAlive()) applyOnHitTalents(round, gojo, actingEnemy, damage.primaryDamage(), rng, events);
                maybeTriggerHpThresholdTransform(round, actingEnemy, events);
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
    private void triggerGojoSixEyesChaseOnRevive(int round, CombatUnit revivedUnit, Random rng, List<BattleEventDto> events) {
        for (CombatUnit gojo : revivedUnit.getOpponents()) {
            CombatUnit.GojoKitSpec kit = gojo.getGojoKit();
            if (kit == null || !kit.sixEyesUnlocked() || !gojo.isAlive() || !revivedUnit.isAlive()) continue;
            if (checkDodge(round, gojo, revivedUnit, rng, events)) continue;
            DamageResult dmg = computeDamage(gojo, revivedUnit, kit.sixEyesChaseMult(), false, rng);
            // Lục Nhãn truy kích là sát thương tấn công → được chia sẻ
            DamageApplication damage = applyDirectDamage(round, gojo, revivedUnit, dmg.damage(), dmg.crit(), rng, events, false, true);
            long hpDamage = damage.primaryHpDamage();
            for (int i = 0; i < damage.secondaryKills(); i++) maybeTriggerExecuteHeal(round, gojo, events);
            revivedUnit.setLastAttacker(gojo);
            events.add(new BattleEventDto(
                    round, BattleEventType.ACTIVE_SKILL, gojo.getUnitId(), revivedUnit.getUnitId(),
                    "Lục Nhãn", damage.primaryDamage(), revivedUnit.getShield(), revivedUnit.getCurrentHp(),
                    gojo.getSkill1Cd(), gojo.getSkill2Cd(), dmg.crit(), dmg.counter(), null,
                    revivedUnit.activeStatusList(), gojo.activeStatusList(),
                    "👁️ " + gojo.getTemplate().name() + " truy kích [Lục Nhãn] lên " + revivedUnit.getTemplate().name()
                            + " vừa hồi sinh, gây " + damage.primaryDamage() + " ST ma pháp"
            ));
            maybeTriggerLifeSteal(round, gojo, damage.totalHpDamage(), events);
            if (!revivedUnit.isAlive()) {
                if (handleUnitDefeated(round, revivedUnit, rng, events)) {
                    break;
                }
            }
        }
    }

    // ==================== HỆ THỐNG BIẾN HÌNH CHUẨN APK (GameConst.BUFFER.TYPE_108) ====================

    /**
     * Kích hoạt biến hình theo ngưỡng HP (Songoku Super Saiyan <50%, Asta Đồng Hóa Ác Ma <80%, 1 lần/trận, 4 lượt, không thanh tẩy).
     */
    private void maybeTriggerHpThresholdTransform(int round, CombatUnit unit, List<BattleEventDto> events) {
        if (unit == null || !unit.isAlive()) {
            return;
        }
        CombatUnit.TransformKitSpec kit = unit.getTransformKit();
        if (kit == null || !kit.unlocked() || unit.isTransformed() || unit.isTransformUsedOnce()) {
            return;
        }
        if (kit.kind() != CombatUnit.TransformKind.GOKU_SUPER_SAIYAN
                && kit.kind() != CombatUnit.TransformKind.ASTA_DEVIL_UNION) {
            return;
        }
        if (unit.getMaxHp() <= 0L || (double) unit.getCurrentHp() / unit.getMaxHp() >= kit.triggerHpThreshold()) {
            return;
        }
        List<StatusEffectType> cleansed = unit.cleanseDebuffs(99);
        long healed = 0L;
        if (kit.healMaxHpPct() > 0.0) {
            healed = unit.heal(Math.max(1L, Math.round(unit.getMaxHp() * kit.healMaxHpPct())));
        }
        unit.enterTransformedState(kit.durationTurns(), true);
        // Kaioken Kamehameha & Sao Băng Đen đều có CD = 0 khi vào hình thái biến hình
        unit.setSkill1Cd(0);

        StringBuilder msg = new StringBuilder("⚡ ")
                .append(unit.getTemplate().name())
                .append(" kích hoạt BIẾN HÌNH [").append(kit.formName()).append("] (")
                .append(kit.durationTurns()).append(" lượt, miễn khống chế");
        if (kit.atkBonusPct() > 0.0) {
            msg.append(", +").append(pct(kit.atkBonusPct())).append(" Công");
        }
        if (kit.dmgReductionPct() > 0.0) {
            msg.append(", +").append(pct(kit.dmgReductionPct())).append(" Miễn ST");
        }
        if (kit.dmgBonusPct() > 0.0) {
            msg.append(", +").append(pct(kit.dmgBonusPct())).append(" ST");
        }
        if (kit.lifeStealPct() > 0.0) {
            msg.append(", +").append(pct(kit.lifeStealPct())).append(" Hút HP");
        }
        msg.append(")");
        if (!cleansed.isEmpty()) {
            msg.append(", thanh tẩy ").append(cleansed.size()).append(" debuff");
        }
        if (healed > 0L) {
            msg.append(", hồi ").append(healed).append(" HP");
        }
        msg.append("!");

        events.add(new BattleEventDto(
                round, BattleEventType.TRANSFORM, unit.getUnitId(), unit.getUnitId(),
                kit.formName(), healed, unit.getShield(), unit.getCurrentHp(),
                unit.getSkill1Cd(), unit.getSkill2Cd(), false, false, null,
                unit.activeStatusList(), unit.activeStatusList(),
                msg.toString(), List.of(), kit.transformedModelKey()
        ));
    }

    /**
     * Biến hình đầu lượt: Orochi (HP < 40% <-> >= 40% chuyển đổi Trước/Sau biến hình) & Asuka Langley (Bạo tẩu từ Hiệp 2).
     */
    private void maybeTriggerTurnStartTransform(int round, CombatUnit actor, List<BattleEventDto> events) {
        if (actor == null || !actor.isAlive()) {
            return;
        }
        CombatUnit.TransformKitSpec kit = actor.getTransformKit();
        if (kit == null || !kit.unlocked()) {
            return;
        }
        if (kit.kind() == CombatUnit.TransformKind.OROCHI_DUAL_FORM) {
            boolean lowHp = actor.getMaxHp() > 0L
                    && (double) actor.getCurrentHp() / actor.getMaxHp() < kit.triggerHpThreshold();
            if (lowHp) {
                boolean newlyTransformed = !actor.isTransformed();
                actor.enterTransformedState(1, false);
                long shieldAmt = 0L;
                if (actor.getOrochiShieldCd() == 0 && kit.shieldAtkMult() > 0.0) {
                    shieldAmt = Math.max(1L, Math.round(actor.getEffectiveAtk() * kit.shieldAtkMult()));
                    actor.applyShield(shieldAmt, 2, true);
                    actor.setOrochiShieldCd(3);
                }
                if (newlyTransformed) {
                    events.add(new BattleEventDto(
                            round, BattleEventType.TRANSFORM, actor.getUnitId(), actor.getUnitId(),
                            kit.formName(), shieldAmt, actor.getShield(), actor.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false,
                            shieldAmt > 0 ? StatusEffectType.SHIELD : null,
                            actor.activeStatusList(), actor.activeStatusList(),
                            "🐍 " + actor.getTemplate().name() + " tiến vào [" + kit.formName() + "]"
                                    + (shieldAmt > 0 ? " (Khiên " + shieldAmt + ")" : "")
                                    + ", +" + pct(kit.dmgReductionPct()) + " Miễn ST!",
                            List.of(), kit.transformedModelKey()
                    ));
                } else if (shieldAmt > 0L) {
                    events.add(new BattleEventDto(
                            round, BattleEventType.BUFF, actor.getUnitId(), actor.getUnitId(),
                            kit.formName(), shieldAmt, actor.getShield(), actor.getCurrentHp(),
                            actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, StatusEffectType.SHIELD,
                            actor.activeStatusList(), actor.activeStatusList(),
                            "🐍 " + actor.getTemplate().name() + " làm mới Khiên [" + kit.formName() + "] (" + shieldAmt + ")"
                    ));
                }
            } else if (actor.isTransformed()) {
                actor.exitTransformedState();
                events.add(new BattleEventDto(
                        round, BattleEventType.TRANSFORM, actor.getUnitId(), actor.getUnitId(),
                        "Trước khi biến hình", 0L, actor.getShield(), actor.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                        actor.activeStatusList(), actor.activeStatusList(),
                        "↩ " + actor.getTemplate().name() + " trở về [Trước khi biến hình] (+"
                                + pct(kit.baseStanceDmgBonusPct()) + " ST ma pháp)",
                        List.of(), kit.baseModelKey()
                ));
            }
        } else if (kit.kind() == CombatUnit.TransformKind.ASUKA_BERSERK) {
            if (round >= 2 && !actor.isTransformed()) {
                actor.enterTransformedState(kit.durationTurns(), true);
                events.add(new BattleEventDto(
                        round, BattleEventType.TRANSFORM, actor.getUnitId(), actor.getUnitId(),
                        kit.formName(), 0L, actor.getShield(), actor.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                        actor.activeStatusList(), actor.activeStatusList(),
                        "🔥 " + actor.getTemplate().name() + " kích hoạt [" + kit.formName()
                                + "]: cường hóa đánh thường bắn 3 mục tiêu & gắn Ấn Ký Sứ Đồ!",
                        List.of(), kit.transformedModelKey()
                ));
            }
        }
    }

    /** Hết 4 lượt biến hình (Songoku / Asta) → hồi nguyên dạng về model Spine & bộ kỹ năng ban đầu. */
    private void maybeTickTimedTransformExpiry(int round, CombatUnit actor, List<BattleEventDto> events) {
        if (actor == null || !actor.isAlive()) {
            return;
        }
        CombatUnit.TransformKitSpec kit = actor.getTransformKit();
        if (kit == null) {
            return;
        }
        if (actor.tickTimedTransformEndOfTurn()) {
            events.add(new BattleEventDto(
                    round, BattleEventType.TRANSFORM, actor.getUnitId(), actor.getUnitId(),
                    "Hồi nguyên dạng", 0L, actor.getShield(), actor.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, null,
                    actor.activeStatusList(), actor.activeStatusList(),
                    "↩ " + actor.getTemplate().name() + " kết thúc [" + kit.formName() + "], trở về hình thái ban đầu.",
                    List.of(), kit.baseModelKey()
            ));
        }
    }

    /** Asuka Langley (435173 — Bạo tẩu): đánh thường cường hóa đánh 3 địch ngẫu nhiên & gắn Ấn Ký Sứ Đồ. */
    private void executeAsukaBerserkBasicAttack(int round, CombatUnit actor, CombatUnit.TransformKitSpec tk,
                                                List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        List<CombatUnit> aliveFoes = foes.stream().filter(CombatUnit::isAlive).toList();
        if (aliveFoes.isEmpty()) {
            return;
        }
        List<CombatUnit> targets = pickRandomAlive(aliveFoes, 3, rng);
        long totalHpDamage = 0L;
        int killedCount = 0;
        boolean anyCrit = false;
        record BerserkHit(CombatUnit target, DamageResult dmg, long primaryDamage) {}
        List<BerserkHit> hitList = new ArrayList<>();
        List<BattleEventDto> berserkReactions = new ArrayList<>();
        for (CombatUnit target : targets) {
            if (!target.isAlive() || checkDodge(round, actor, target, rng, berserkReactions)) {
                continue;
            }
            DamageResult dmg = computeDamage(actor, target, tk.asukaBasicMult(), false, rng);
            DamageApplication damage = applyDirectDamage(round, actor, target, dmg.damage(), dmg.crit(), rng, berserkReactions);
            long hpDamage = damage.primaryHpDamage();
            totalHpDamage += damage.totalHpDamage();
            killedCount += damage.secondaryKills();
            anyCrit |= dmg.crit();
            events.add(new BattleEventDto(
                    round, BattleEventType.BASIC_ATTACK, actor.getUnitId(), target.getUnitId(),
                    "Bạo tẩu", damage.primaryDamage(), target.getShield(), target.getCurrentHp(),
                    actor.getSkill1Cd(), actor.getSkill2Cd(), dmg.crit(), dmg.counter(),
                    null, target.activeStatusList(), actor.activeStatusList(),
                    "🔥 " + actor.getTemplate().name() + " dùng [Bạo tẩu] đánh " + target.getTemplate().name()
                            + " gây " + damage.primaryDamage() + " ST" + (dmg.crit() ? " [BẠO KÍCH!]" : "")
            ));
            hitList.add(new BerserkHit(target, dmg, damage.primaryDamage()));
        }
        if (!hitList.isEmpty() || !berserkReactions.isEmpty()) {
            List<BattleEventDto> postReactions = berserkReactions;
            List<CombatUnit> defeatedTargets = new ArrayList<>();
            for (BerserkHit bh : hitList) {
                if (actor.isAlive()) maybeTriggerSoulSever(round, actor, bh.target(), rng, postReactions);
                if (!bh.target().isAlive()) {
                    defeatedTargets.add(bh.target());
                }
            }
            if (!defeatedTargets.isEmpty()) {
                killedCount += resolveBatchDefeats(round, defeatedTargets, rng, events, postReactions);
            }
            for (int k = 0; k < killedCount; k++) {
                maybeTriggerExecuteHeal(round, actor, postReactions);
            }
            for (BerserkHit bh : hitList) {
                CombatUnit target = bh.target();
                if (target.isAlive()) {
                    if (actor.isAlive()) {
                        applyOnHitTalents(round, actor, target, bh.primaryDamage(), rng, postReactions);
                    }
                    if (actor.isAlive() && rng.nextDouble() < tk.asukaMarkChance()) {
                        int stacks = target.addApostleMark(actor, tk.asukaMarkCritResistDown(), tk.asukaMarkDetonateHpPct());
                        if (stacks >= 8) {
                            maybeDetonateApostleMarks(round, actor, target, rng, postReactions, false);
                        }
                    }
                    if (actor.isAlive() && bh.dmg().crit() && target.isAlive()) {
                        maybeDetonateApostleMarks(round, actor, target, rng, postReactions, true);
                    }
                    if (target.isAlive()) {
                        maybeTriggerHpThresholdTransform(round, target, postReactions);
                    }
                }
            }
            events.addAll(postReactions);
        }
        maybeTriggerLifeSteal(round, actor, totalHpDamage, events);
        if (actor.isAlive()) {
            maybeTriggerPursuits(round, actor, killedCount > 0, anyCrit, foes, rng, events);
        }
    }

    /** Hiệu ứng kèm khi đánh trúng/bị đánh liên quan 4 tướng biến hình (Goku chuyển buff→Lời nguyền, Asuka Ấn Ký Sứ Đồ). */
    private void applyTransformOnHitEffects(int round, CombatUnit actor, CombatUnit target, boolean crit,
                                            Random rng, List<BattleEventDto> events) {
        if (!target.isAlive()) {
            return;
        }
        // Songoku (515024 — Chủng Tộc Hiếu Chiến): khi tấn công 50% chuyển hóa 1 Buff địch thành Lời nguyền (BURN)
        CombatUnit.TransformKitSpec atkKit = actor.getTransformKit();
        if (atkKit != null && atkKit.kind() == CombatUnit.TransformKind.GOKU_SUPER_SAIYAN
                && atkKit.passive4Unlocked() && rng.nextDouble() < 0.50) {
            List<StatusEffectType> dispelled = target.dispelBuffs(1);
            if (!dispelled.isEmpty()) {
                double burnVal = Math.max(1.0, actor.getEffectiveAtk() * 0.22);
                target.applyStatus(StatusEffectType.CURSE, 2, burnVal, false, actor);
                events.add(new BattleEventDto(
                        round, BattleEventType.PASSIVE_TRIGGER, actor.getUnitId(), target.getUnitId(),
                        "Chủng Tộc Hiếu Chiến", 0L, target.getShield(), target.getCurrentHp(),
                        actor.getSkill1Cd(), actor.getSkill2Cd(), false, false, StatusEffectType.CURSE,
                        target.activeStatusList(), actor.activeStatusList(),
                        "⚡ " + actor.getTemplate().name() + " chuyển hóa [" + dispelled.get(0).getDisplayName()
                                + "] của " + target.getTemplate().name() + " thành Lời Nguyền!"
                ));
            }
        }
        // Asuka Langley (435174 — Sứ Đồ Hóa): khi bị tấn công có tỉ lệ gắn Ấn Ký Sứ Đồ lên kẻ tấn công
        CombatUnit.TransformKitSpec defKit = target.getTransformKit();
        if (defKit != null && defKit.kind() == CombatUnit.TransformKind.ASUKA_BERSERK
                && defKit.passive4Unlocked() && actor.isAlive()
                && rng.nextDouble() < defKit.asukaMarkChance()) {
            int stacks = actor.addApostleMark(target, defKit.asukaMarkCritResistDown(), defKit.asukaMarkDetonateHpPct());
            if (stacks >= 8) {
                maybeDetonateApostleMarks(round, target, actor, rng, events, false);
            }
        }
        // Khi bất kỳ mục tiêu nào có Ấn Ký Sứ Đồ bị bạo kích → kích nổ sát thương thực!
        if (crit && target.isAlive() && target.getApostleMarkStacks() > 0) {
            maybeDetonateApostleMarks(round, actor, target, rng, events, true);
        }
    }

    private void maybeDetonateApostleMarks(int round, CombatUnit triggerSource, CombatUnit markedTarget,
                                           Random rng, List<BattleEventDto> events, boolean byCrit) {
        if (!markedTarget.isAlive() || markedTarget.getApostleMarkStacks() <= 0) {
            return;
        }
        int stacks = markedTarget.getApostleMarkStacks();
        long trueDmg = markedTarget.consumeApostleMarkDetonationDamage();
        if (trueDmg <= 0L) {
            return;
        }
        DamageApplication detonation = applyDirectDamage(round, triggerSource, markedTarget, trueDmg, false, rng, events, false, false);
        long primaryDetonationDamage = detonation.primaryDamage();
        events.add(new BattleEventDto(
                round, BattleEventType.PASSIVE_TRIGGER, triggerSource.getUnitId(), markedTarget.getUnitId(),
                "Ấn Ký Sứ Đồ", primaryDetonationDamage, markedTarget.getShield(), markedTarget.getCurrentHp(),
                triggerSource.getSkill1Cd(), triggerSource.getSkill2Cd(), false, false, null,
                markedTarget.activeStatusList(), triggerSource.activeStatusList(),
                "💥 [Ấn Ký Sứ Đồ] x" + stacks + " phát nổ (" + (byCrit ? "bạo kích" : "đủ 8 tầng")
                        + ") gây " + trueDmg + " ST thực lên " + markedTarget.getTemplate().name() + "!"
        ));
        if (!markedTarget.isAlive()) {
            handleUnitDefeated(round, markedTarget, rng, events);
        } else {
            maybeTriggerHpThresholdTransform(round, markedTarget, events);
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
                long healAmt = Math.max(1L, Math.round(actor.getEffectiveAtk() * actor.getTemplate().passive2Value()
                        * (1.0 + actor.getEffectiveHealBonus())));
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
        // Asta (515194 — Phản Ma Pháp): khi tấn công mục tiêu mang Thiêu Đốt, sát thương tăng thêm +10%
        if (actor.getTransformKit() != null
                && actor.getTransformKit().kind() == CombatUnit.TransformKind.ASTA_DEVIL_UNION
                && actor.getTransformKit().passive4Unlocked()
                && target.hasStatus(StatusEffectType.BURN)) {
            passiveBonusMult += 0.10;
        }

        double def = Math.max(0L, target.getEffectiveDef());
        double pierce = actor.getEffectiveArmorPierce();
        if (pierce > 0.0) {
            def *= Math.max(0.0, 1.0 - pierce);
        }
        double mitigation = 1000.0 / (1000.0 + def);

        double counterDmgBonus = actor.getTemplate().faction().counterDamageBonus(target.getTemplate().faction());
        boolean counter = counterDmgBonus > 0.0;
        double counterMult = 1.0 + counterDmgBonus;
        double critChance = Math.max(0.0,
                actor.getEffectiveCritRate() + (extraCrit ? 0.15 : 0.0) - target.getEffectiveCritResist());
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
                * target.getDamageTakenMultiplier() * target.getDirectDamageReductionMultiplier(actor.isMagicDamage()) * variance * talentMult));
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
        boolean isAllyTarget = (type == SkillTargetType.SELF
                || type == SkillTargetType.ALL_ALLIES
                || type == SkillTargetType.BACK_ROW_ALLIES
                || type == SkillTargetType.RANDOM_ALLIES_3
                || type == SkillTargetType.LOWEST_HP_ALLY
                || type == SkillTargetType.LOWEST_HP_ALLIES_2
                || type == SkillTargetType.LOWEST_HP_ALLIES_3
                || type == SkillTargetType.HIGHEST_ATK_ALLY
                || type == SkillTargetType.HIGHEST_ATK_ALLIES_2);
        if (aliveFoes.isEmpty() && !isAllyTarget) {
            return List.of();
        }
        int actorLane = actor != null ? actor.getLane() : 1;
        if (type == SkillTargetType.FRONT_SINGLE || type == SkillTargetType.FRONT_MID_SINGLE
                || type == SkillTargetType.BACK_SINGLE
                || type == SkillTargetType.HIGHEST_ATK_ENEMY || type == SkillTargetType.LOWEST_HP_ENEMY) {
            CombatUnit provoker = provokerOf(actor, aliveFoes);
            if (provoker != null) {
                return List.of(provoker);
            }
        }
        return switch (type) {
            case SELF -> (actor != null && actor.isAlive()) ? List.of(actor) : List.of();
            case FRONT_SINGLE -> {
                CombatUnit u = selectSingleFront(actor, aliveFoes);
                yield u != null ? List.of(u) : List.of();
            }
            case FRONT_MID_SINGLE -> {
                List<CombatUnit> fm = aliveFoes.stream().filter(u -> u.getColumn() <= 1).toList();
                List<CombatUnit> pool = fm.isEmpty() ? aliveFoes : fm;
                yield List.of(pool.get(rng.nextInt(pool.size())));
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
            case HIGHEST_ATK_ENEMIES_3 -> aliveFoes.stream()
                    .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed()
                            .thenComparing(Comparator.comparingLong(CombatUnit::getMaxHp).reversed())
                            .thenComparingInt(CombatUnit::getSlotIndex))
                    .limit(3)
                    .toList();
            case LOWEST_HP_ENEMIES_3 -> aliveFoes.stream()
                    .sorted(Comparator.comparingDouble((CombatUnit u) -> (double) u.getCurrentHp() / u.getMaxHp())
                            .thenComparingInt(CombatUnit::getSlotIndex))
                    .limit(3)
                    .toList();
            case HIGHEST_SPD_ENEMIES_3 -> aliveFoes.stream()
                    .sorted(Comparator.comparingInt(CombatUnit::getEffectiveSpd).reversed()
                            .thenComparingInt(CombatUnit::getSlotIndex))
                    .limit(3)
                    .toList();
            case MOST_CROWDED_ROW -> {
                Map<Integer, Long> colCounts = aliveFoes.stream()
                        .collect(Collectors.groupingBy(CombatUnit::getColumn, Collectors.counting()));
                int bestCol = colCounts.entrySet().stream()
                        .max(Comparator.comparingLong(Map.Entry<Integer, Long>::getValue)
                                .thenComparing(Comparator.comparingInt(Map.Entry<Integer, Long>::getKey).reversed()))
                        .map(Map.Entry::getKey).orElse(0);
                yield aliveFoes.stream().filter(u -> u.getColumn() == bestCol).toList();
            }
            case MID_BACK_RANDOM_2 -> {
                List<CombatUnit> mb = new ArrayList<>(aliveFoes.stream().filter(u -> u.getColumn() >= 1).toList());
                List<CombatUnit> pool = mb.isEmpty() ? new ArrayList<>(aliveFoes) : mb;
                Collections.shuffle(pool, rng);
                yield pool.subList(0, Math.min(2, pool.size()));
            }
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
            case RANDOM_4 -> {
                List<CombatUnit> copy = new ArrayList<>(aliveFoes);
                Collections.shuffle(copy, rng);
                yield copy.subList(0, Math.min(4, copy.size()));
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
            case LOWEST_HP_ALLIES_3 -> aliveAllies.stream()
                    .sorted(Comparator.comparingDouble(u -> (double) u.getCurrentHp() / u.getMaxHp()))
                    .limit(3)
                    .toList();
            case HIGHEST_ATK_ALLY -> aliveAllies.stream()
                    .filter(u -> actor == null || !u.getUnitId().equals(actor.getUnitId()))
                    .max(Comparator.comparingLong(CombatUnit::getEffectiveAtk)
                            .thenComparingLong(CombatUnit::getMaxHp))
                    .or(() -> aliveAllies.stream().findFirst())
                    .map(List::of).orElse(List.of());
            case HIGHEST_ATK_ALLIES_2 -> aliveAllies.stream()
                    .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed()
                            .thenComparing(Comparator.comparingLong(CombatUnit::getMaxHp).reversed()))
                    .limit(2)
                    .toList();
            case RANDOM_ALLIES_3 -> {
                List<CombatUnit> copy = new ArrayList<>(aliveAllies);
                Collections.shuffle(copy, rng);
                yield copy.subList(0, Math.min(3, copy.size()));
            }
            case BACK_ROW_ALLIES -> {
                int maxCol = aliveAllies.stream().mapToInt(CombatUnit::getColumn).max().orElse(2);
                List<CombatUnit> back = aliveAllies.stream().filter(u -> u.getColumn() == maxCol).toList();
                yield back.isEmpty() ? aliveAllies : back;
            }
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

    private void flushPendingReinforcement(int round, List<CombatUnit> activePlayerUnits,
                                           List<CombatUnit> activeEnemyUnits, List<BattleEventDto> events) {
        ReinforcementHolder holder = ACTIVE_REINFORCEMENT.get();
        if (holder == null || holder.deployed || holder.pendingEntrySlot < 0) {
            return;
        }
        if (activeEnemyUnits.stream().noneMatch(u -> u.isAlive() || u.isSoulPending())) {
            return;
        }
        int entrySlot = holder.pendingEntrySlot;
        CombatUnit relief = holder.reinforcement;
        holder.deployed = true;
        holder.pendingEntrySlot = -1;

        relief.setSlotIndex(entrySlot);
        relief.setTeam(activePlayerUnits);
        relief.setOpponents(activeEnemyUnits);
        activePlayerUnits.add(relief);

        String vehicleName = holder.vehicle != null && holder.vehicle.name() != null && !holder.vehicle.name().isBlank()
                ? holder.vehicle.name() : "Chiến Xa";
        events.add(new BattleEventDto(
                round,
                BattleEventType.REINFORCEMENT_ENTER,
                relief.getUnitId(),
                relief.getUnitId(),
                vehicleName,
                entrySlot,
                relief.getShield(),
                relief.getCurrentHp(),
                relief.getSkill1Cd(),
                relief.getSkill2Cd(),
                false, false, null,
                relief.activeStatusList(),
                relief.activeStatusList(),
                "🚀 [Viện Quân] " + relief.getTemplate().name() + " từ [" + vehicleName + "] vào ô " + (entrySlot + 1) + "!"
        ));
    }

    private boolean hasAlive(List<CombatUnit> units) {
        return units.stream().anyMatch(u -> u.isAlive() || u.isSoulPending());
    }

    private boolean shouldTriggerArtifact(ArtifactCombatSpec spec, int round) {
        if (spec == null || spec.definition() == null) {
            return false;
        }
        int interval = Math.max(1, spec.definition().triggerEveryRounds());
        return round % interval == 0;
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
            // Duel Disk is a player-side combat source (actor tag is DUEL:... or DUEL_CARD:...).
            case DUEL_DISK_SKILL -> ev.actorUnitId() != null
                    && (ev.actorUnitId().startsWith("DUEL:") || ev.actorUnitId().startsWith("DUEL_CARD:"));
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
