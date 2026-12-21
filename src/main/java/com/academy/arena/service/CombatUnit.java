package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroDamageType;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.HeroStatsDto;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

public class CombatUnit {

    public static class ActiveStatus {
        private int remainingTurns;
        private double value;
        private int stacks = 1;
        private boolean skipNextTick = false;
        private CombatUnit sourceUnit;

        public ActiveStatus(int remainingTurns, double value) {
            this(remainingTurns, value, false, null);
        }

        public ActiveStatus(int remainingTurns, double value, boolean skipNextTick) {
            this(remainingTurns, value, skipNextTick, null);
        }

        public ActiveStatus(int remainingTurns, double value, boolean skipNextTick, CombatUnit sourceUnit) {
            this.remainingTurns = remainingTurns;
            this.value = value;
            this.stacks = 1;
            this.skipNextTick = skipNextTick;
            this.sourceUnit = sourceUnit;
        }

        public boolean consumeSkipNextTick() {
            if (skipNextTick) {
                skipNextTick = false;
                return true;
            }
            return false;
        }

        public void markSkipNextTick() {
            this.skipNextTick = true;
        }

        public CombatUnit getSourceUnit() {
            return sourceUnit;
        }

        public void setSourceUnit(CombatUnit sourceUnit) {
            if (sourceUnit != null) {
                this.sourceUnit = sourceUnit;
            }
        }

        public int getRemainingTurns() {
            return remainingTurns;
        }

        public void setRemainingTurns(int remainingTurns) {
            this.remainingTurns = remainingTurns;
        }

        public double getValue() {
            return value;
        }

        public void setValue(double value) {
            this.value = value;
        }

        public int getStacks() {
            return stacks;
        }

        public void setStacks(int stacks) {
            this.stacks = Math.max(1, Math.min(3, stacks));
        }
    }

    public record ThorAssistSpec(int protectedTargetCount, double allyDamageReduction, double selfDamageReduction) { }

    public record GojoKitSpec(
            double redCounterMult,
            double basicAfter10Mult,
            boolean sixEyesUnlocked,
            double sixEyesDrPerStack,
            double sixEyesAtkOnKill,
            double sixEyesChaseMult,
            boolean domainUnlocked,
            double domainDmgTakenBonus
    ) { }

    /** Chuẩn APK GameConst.BUFFER.TYPE_108: 4 tướng có cơ chế Biến Hình / Chuyển Hình Thái trong trận. */
    public enum TransformKind {
        GOKU_SUPER_SAIYAN,
        ASTA_DEVIL_UNION,
        OROCHI_DUAL_FORM,
        ASUKA_BERSERK
    }

    public record TransformKitSpec(
            TransformKind kind,
            boolean unlocked,
            String formName,
            String baseModelKey,
            String transformedModelKey,
            double triggerHpThreshold,
            int durationTurns,
            double healMaxHpPct,
            double shieldAtkMult,
            double atkBonusPct,
            double dmgBonusPct,
            double baseStanceDmgBonusPct,
            double dmgReductionPct,
            double lifeStealPct,
            boolean ccImmune,
            double reviveHpPct,
            SkillDefinition transformedSkill1,
            SkillDefinition transformedUltimate,
            // Asuka Bạo tẩu (435173): đánh thường 3 mục tiêu + Ấn Ký Sứ Đồ
            double asukaBasicMult,
            double asukaMarkChance,
            double asukaMarkCritResistDown,
            double asukaMarkDetonateHpPct,
            // Nội tại 4 liên quan biến hình (Asta Phản Ma Pháp / Songoku Chủng Tộc Hiếu Chiến)
            boolean passive4Unlocked
    ) { }

    private final String unitId;
    private final boolean playerSide;
    private int slotIndex;
    private boolean reinforcement = false;
    private final HeroTemplate template;
    private final int level;
    private final boolean boss;

    private final long maxHp;
    private long currentHp;
    private final long combatPower;
    private final long baseAtk;
    private final long baseDef;
    private final int spd;
    private final double critRate;
    private final double critResist;
    private final double critDamage;
    private final double accuracy;
    private final double dodge;
    private final double armorPierce;
    private final double damageBonus;
    private final double damageReduction;
    private final double effectHit;
    private final double effectResist;
    private final double lifeSteal;
    private final double healBonus;
    private final boolean talentsAppliedToStats;
    private final boolean passive2Unlocked;
    private final int skillLevel;
    private int skill1Cd;
    private int skill2Cd;
    private int rampingAtkStacks;
    private double permanentAtkBonusPct;
    private long shield;

    private final Map<StatusEffectType, ActiveStatus> statuses = new EnumMap<>(StatusEffectType.class);
    private final Map<TalentCode, Integer> talents = new EnumMap<>(TalentCode.class);
    private boolean resurrectionUsed = false;
    /** Đã phát DEATH và xử lý hạ gục (hồi sinh/Thánh Linh/Vinh Quang) — chặn xử lý lần 2 khi bị chia sát thương. */
    private boolean defeatResolved = false;
    /** Belldandy (445063 Lv2+): % lực công hồi cho cả đội khi Kết Giới Linh Hồn mất đi. */
    private double soulBarrierExpireHealPct = 0.0;
    private boolean soulBarrierArmed = false;
    // ---- Trạng thái thiên phú gốc HVBV ----
    private final boolean magicDamage;
    /** Hiệu ứng thiên phú có thời hạn, không thể thanh tẩy / xóa (Miễn S.Thương, Anh Dũng, Chuyên Chú, Hồi Âm, Giáng Lâm). */
    private final Map<TalentCode, Integer> talentAuras = new EnumMap<>(TalentCode.class);
    private final Set<TalentCode> talentAurasSkipNextTick = EnumSet.noneOf(TalentCode.class);
    private double passiveCounterChance = 0.50;
    private boolean guardianLifeUsed = false;
    private boolean holySpiritUsed = false;
    private boolean soulPending = false;
    private int soulRounds = 0;
    private boolean soulBanned = false;
    private int reviveBlockedUntilRound = 0;
    private String provokerId;
    private int pursuitsThisTurn = 0;
    private CombatUnit lastAttacker;
    private List<CombatUnit> team = List.of();
    private List<CombatUnit> opponents = List.of();
    private GojoKitSpec gojoKit;
    private ThorAssistSpec thorAssistSpec;
    private TransformKitSpec transformKit;
    private boolean transformed = false;
    private boolean transformUsedOnce = false;
    private int transformRemainingTurns = 0;
    private boolean transformReviveUsed = false;
    private int orochiShieldCd = 0;
    private int astaCritAtkStacks = 0;
    private int astaCritAtkTurns = 0;
    private int astaDevilDmgStacks = 0;
    private int astaDevilDmgTurns = 0;
    // Ấn Ký Sứ Đồ của Asuka Langley (435173/435174): không thể thanh tẩy, tử vong không mất, tối đa 8 tầng
    private int apostleMarkStacks = 0;
    private double apostleCritResistDownPerStack = 0.0;
    private double apostleDetonateHpPct = 0.0;
    private long apostleSourceMaxHp = 0L;
    private double domainVulnerabilityBonus = 0.0;
    private int sixEyesDrTurns = 0;
    private double sixEyesDrTotal = 0.0;
    private int sixEyesAtkStacks = 0;
    private double sixEyesAtkBonusTotal = 0.0;

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, boolean boss, HeroStatsDto stats) {
        this(unitId, playerSide, slotIndex, template, level, (level >= 15 || boss) ? 2 : 1, boss, stats, Map.of());
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, boolean boss, HeroStatsDto stats) {
        this(unitId, playerSide, slotIndex, template, level, tier, boss, stats, Map.of());
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents) {
        this(unitId, playerSide, slotIndex, template, level, tier, 1, boss, stats, unitTalents);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, int skillLevel, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents) {
        this(unitId, playerSide, slotIndex, template, level, tier, skillLevel, boss, stats, unitTalents, false);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, int skillLevel, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents, boolean talentsAppliedToStats) {
        this(unitId, playerSide, slotIndex, template, level, tier, skillLevel, boss, stats, unitTalents, talentsAppliedToStats, null);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, int skillLevel, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents, boolean talentsAppliedToStats,
                      Boolean magicDamageOverride) {
        this.unitId = unitId;
        this.playerSide = playerSide;
        this.slotIndex = slotIndex;
        this.template = template;
        this.level = level;
        this.boss = boss;
        this.maxHp = stats.hp();
        this.currentHp = stats.hp();
        this.combatPower = stats.combatPower();
        this.baseAtk = stats.atk();
        this.baseDef = stats.def();
        this.spd = stats.spd();
        this.critRate = stats.critRate();
        this.critResist = stats.critResist();
        this.critDamage = stats.critDamage() > 0 ? stats.critDamage() : 1.50;
        this.accuracy = stats.accuracy() > 0 ? stats.accuracy() : 1.00;
        this.dodge = stats.dodge();
        this.armorPierce = stats.armorPierce();
        this.damageBonus = stats.damageBonus();
        this.damageReduction = stats.damageReduction();
        this.effectHit = stats.effectHit();
        this.effectResist = stats.effectResist();
        this.lifeSteal = stats.lifeSteal();
        this.healBonus = stats.healBonus();
        this.talentsAppliedToStats = talentsAppliedToStats;
        this.magicDamage = magicDamageOverride != null ? magicDamageOverride : HeroDamageType.isMagic(template);
        this.passive2Unlocked = tier >= 2;
        this.skillLevel = Math.max(1, skillLevel);
        this.skill1Cd = 0;
        this.skill2Cd = 0;
        this.rampingAtkStacks = 0;
        this.permanentAtkBonusPct = 0.0;
        this.shield = 0;
        if (unitTalents != null && !unitTalents.isEmpty()) {
            this.talents.putAll(unitTalents);
        }
    }

    public boolean isAlive() {
        return currentHp > 0;
    }

    public int getColumn() {
        return Math.max(0, Math.min(2, slotIndex / 3));
    }

    public int getLane() {
        return ((slotIndex % 3) + 3) % 3; // 0 = Top, 1 = Mid, 2 = Bottom
    }

    public boolean isFrontRow() {
        return getColumn() == 0;
    }

    public boolean isBackRow() {
        return getColumn() == 2;
    }

    public long getEffectiveAtk() {
        ActiveStatus atkUp = statuses.get(StatusEffectType.ATK_UP);
        ActiveStatus atkDown = statuses.get(StatusEffectType.ATK_DOWN);
        double upMult = atkUp != null ? (1.0 + atkUp.getValue()) : 1.0;
        double downMult = atkDown != null ? Math.max(0.3, 1.0 - atkDown.getValue()) : 1.0;
        double auraMult = 1.0 + talentAuraValue(TalentCode.DESCEND);
        double base = baseAtk;
        if (!talentsAppliedToStats) {
            double pctTalent = talentPrimary(TalentCode.DIVINE_PARDON) + talentSecondary(TalentCode.SOUL_BANISH);
            long flatTalent = Math.round(talentSecondary(TalentCode.DAMAGE_AMP) + talentSecondary(TalentCode.ARCANE_POWER));
            base = base * (1.0 + pctTalent) + flatTalent;
        }
        double transformAtk = (transformed && transformKit != null) ? transformKit.atkBonusPct() : 0.0;
        double astaAtk = astaCritAtkTurns > 0 ? (astaCritAtkStacks * 0.04) : 0.0;
        double mult = upMult * downMult * (1.0 + permanentAtkBonusPct + sixEyesAtkBonusTotal + transformAtk + astaAtk) * auraMult;
        return Math.round(base * mult);
    }

    public long getEffectiveDef() {
        ActiveStatus defUp = statuses.get(StatusEffectType.DEF_UP);
        ActiveStatus defDown = statuses.get(StatusEffectType.DEF_DOWN);
        double upMult = defUp != null ? (1.0 + defUp.getValue()) : 1.0;
        double downMult = defDown != null ? Math.max(0.2, 1.0 - defDown.getValue()) : 1.0;
        return Math.round(baseDef * upMult * downMult);
    }

    public int getEffectiveSpd() {
        ActiveStatus spdUp = statuses.get(StatusEffectType.SPD_UP);
        ActiveStatus spdDown = statuses.get(StatusEffectType.SPD_DOWN);
        double upMult = spdUp != null ? (1.0 + spdUp.getValue()) : 1.0;
        double downMult = spdDown != null ? Math.max(0.3, 1.0 - spdDown.getValue()) : 1.0;
        return (int) Math.max(1L, Math.round(spd * upMult * downMult));
    }

    public double getEffectiveCritRate() {
        ActiveStatus critUp = statuses.get(StatusEffectType.CRIT_UP);
        double val = critRate + (critUp != null ? critUp.getValue() : 0.0);
        if (!talentsAppliedToStats) {
            val += talentPrimary(TalentCode.FURY_CRIT);
        }
        return Math.min(0.95, val);
    }

    public double getEffectiveCritResist() {
        double val = critResist;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.CRIT_WARD);
            if (g > 0) val += TalentCode.CRIT_WARD.getPrimaryValue(g);
        }
        if (apostleMarkStacks > 0 && apostleCritResistDownPerStack > 0.0) {
            val -= apostleMarkStacks * apostleCritResistDownPerStack;
        }
        return Math.max(0.0, Math.min(0.60, val));
    }

    public double getEffectiveCritDamage() {
        double val = critDamage;
        if (!talentsAppliedToStats) {
            int brutalGrade = getTalentGrade(TalentCode.BRUTAL_CRIT);
            if (brutalGrade > 0) {
                val += TalentCode.BRUTAL_CRIT.getPrimaryValue(brutalGrade);
            }
        }
        return Math.max(1.20, Math.min(3.50, val));
    }

    public double getEffectiveAccuracy() {
        double val = accuracy;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.EAGLE_EYE);
            if (g > 0) val += TalentCode.EAGLE_EYE.getPrimaryValue(g);
        }
        return Math.max(0.50, Math.min(1.80, val));
    }

    public double getEffectiveDodge() {
        double val = dodge;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.PHANTOM_STEP);
            if (g > 0) val += TalentCode.PHANTOM_STEP.getPrimaryValue(g);
        }
        val += talentAuraValue(TalentCode.ECHO_DODGE);
        return Math.max(0.0, Math.min(0.60, val));
    }

    public double getEffectiveArmorPierce() {
        double val = armorPierce;
        if (!talentsAppliedToStats) {
            int pierceGrade = getTalentGrade(TalentCode.ARMOR_PIERCE);
            if (pierceGrade > 0) {
                val += TalentCode.ARMOR_PIERCE.getPrimaryValue(pierceGrade);
            }
        }
        return Math.max(0.0, Math.min(0.80, val));
    }

    public double getEffectiveDamageBonus() {
        double val = damageBonus;
        if (!talentsAppliedToStats) {
        }
        // Thần Lực (ST vật lý) / Ma Lực (ST ma pháp) — phụ thuộc loại sát thương nên luôn tính trong trận
        val += talentPrimary(magicDamage ? TalentCode.ARCANE_POWER : TalentCode.DAMAGE_AMP);
        val += talentAuraValue(magicDamage ? TalentCode.SOUL_FOCUS : TalentCode.VALOR);
        int will = getTalentGrade(TalentCode.BATTLE_WILL);
        if (will > 0 && maxHp > 0) {
            double lostPct = Math.max(0.0, 100.0 * (maxHp - currentHp) / maxHp);
            val += lostPct * TalentCode.BATTLE_WILL.getPrimaryValue(will);
        }
        if (transformKit != null && transformKit.unlocked()) {
            if (transformed) {
                val += transformKit.dmgBonusPct();
            } else {
                val += transformKit.baseStanceDmgBonusPct();
            }
        }
        if (astaDevilDmgTurns > 0 && astaDevilDmgStacks > 0) {
            val += astaDevilDmgStacks * 0.06;
        }
        return Math.max(0.0, Math.min(1.50, val));
    }

    public double getEffectiveEffectHit() {
        double val = effectHit;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.CONTROL_HIT);
            if (g > 0) val += TalentCode.CONTROL_HIT.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getEffectiveEffectResist() {
        double val = effectResist;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.IRON_WILL);
            if (g > 0) val += TalentCode.IRON_WILL.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(0.85, val));
    }

    public double getEffectiveLifeSteal() {
        double val = lifeSteal;
        val += talentPrimary(magicDamage ? TalentCode.GREED : TalentCode.LIFE_STEAL);
        if (transformed && transformKit != null) {
            val += transformKit.lifeStealPct();
        }
        return Math.max(0.0, Math.min(0.65, val));
    }

    public double getEffectiveHealBonus() {
        double val = healBonus;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.SACRED_MEND);
            if (g > 0) val += TalentCode.SACRED_MEND.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getDamageTakenMultiplier() {
        double mult = hasStatus(StatusEffectType.FREEZE) ? 1.15 : 1.0;
        if (domainVulnerabilityBonus > 0.0) {
            mult *= (1.0 + domainVulnerabilityBonus);
        }
        return mult;
    }

    public double getDirectDamageReductionMultiplier() {
        return getDirectDamageReductionMultiplier(false);
    }

    public double getDirectDamageReductionMultiplier(boolean magicDamageTaken) {
        double dr = damageReduction;
        ActiveStatus extraReduction = statuses.get(StatusEffectType.DAMAGE_REDUCTION);
        if (extraReduction != null) dr += extraReduction.getValue();
        ActiveStatus soulBarrier = statuses.get(StatusEffectType.DAMAGE_SHARE);
        if (magicDamageTaken && soulBarrier != null) dr += soulBarrier.getValue();
        // Miễn S.Thương: đầu trận +Miễn sát thương 4 lượt, không thể thanh tẩy
        dr += talentAuraValue(TalentCode.START_GUARD);
        if (sixEyesDrTurns > 0 && sixEyesDrTotal > 0.0) {
            dr += sixEyesDrTotal;
        }
        if (transformed && transformKit != null) {
            dr += transformKit.dmgReductionPct();
        }
        return Math.max(0.40, 1.0 - Math.min(0.60, dr));
    }

    public int getTalentGrade(TalentCode code) {
        return code == null ? 0 : talents.getOrDefault(code, 0);
    }

    public boolean hasTalent(TalentCode code) {
        return getTalentGrade(code) > 0;
    }

    public boolean hasAnyTalent() {
        return !talents.isEmpty();
    }

    /** Chỉ số chính của thiên phú (0 nếu không có). */
    public double talentPrimary(TalentCode code) {
        int g = getTalentGrade(code);
        return g > 0 ? code.getPrimaryValue(g) : 0.0;
    }

    public double talentSecondary(TalentCode code) {
        int g = getTalentGrade(code);
        return g > 0 ? code.getSecondaryValue(g) : 0.0;
    }

    public boolean isMagicDamage() {
        return magicDamage;
    }

    // ---- Hiệu ứng thiên phú có thời hạn (không thể thanh tẩy) ----
    public void startTalentAura(TalentCode code, int turns) {
        startTalentAura(code, turns, false);
    }

    public void startTalentAura(TalentCode code, int turns, boolean skipNextTick) {
        if (getTalentGrade(code) > 0 && turns > 0) {
            talentAuras.put(code, turns);
            if (skipNextTick) {
                talentAurasSkipNextTick.add(code);
            }
        }
    }

    public double getPassiveCounterChance() {
        return passiveCounterChance;
    }

    public void setPassiveCounterChance(double passiveCounterChance) {
        this.passiveCounterChance = Math.max(0.05, Math.min(1.0, passiveCounterChance));
    }

    public boolean hasTalentAura(TalentCode code) {
        return talentAuras.containsKey(code);
    }

    private double talentAuraValue(TalentCode code) {
        return talentAuras.containsKey(code) ? talentPrimary(code) : 0.0;
    }

    public boolean isGuardianLifeUsed() {
        return guardianLifeUsed;
    }

    public void markGuardianLifeUsed() {
        this.guardianLifeUsed = true;
    }

    public boolean isHolySpiritUsed() {
        return holySpiritUsed;
    }

    public boolean isSoulPending() {
        return soulPending;
    }

    public void becomeSoul() {
        this.soulPending = true;
        this.soulRounds = 0;
    }

    /** Tăng số lượt đã làm linh hồn, trả về số lượt sau khi tăng. */
    public int advanceSoulRound() {
        return ++soulRounds;
    }

    public void endSoul(boolean revived) {
        this.soulPending = false;
        if (revived) {
            this.holySpiritUsed = true;
        }
    }

    public boolean isSoulBanned() {
        return soulBanned;
    }

    public void banSoul() {
        this.soulBanned = true;
        this.soulPending = false;
    }

    public boolean isReviveBlocked(int round) {
        return round <= reviveBlockedUntilRound;
    }

    public void blockRevive(int untilRound) {
        this.reviveBlockedUntilRound = Math.max(this.reviveBlockedUntilRound, untilRound);
    }

    public String getProvokerId() {
        return hasStatus(StatusEffectType.PROVOKED) ? provokerId : null;
    }

    public boolean applyProvoke(CombatUnit provoker, int duration) {
        if (applyStatus(StatusEffectType.PROVOKED, duration, 0.0)) {
            this.provokerId = provoker.getUnitId();
            return true;
        }
        return false;
    }

    public int getPursuitsThisTurn() {
        return pursuitsThisTurn;
    }

    public void addPursuit() {
        pursuitsThisTurn++;
    }

    public void resetTurnCounters() {
        pursuitsThisTurn = 0;
    }

    public CombatUnit getLastAttacker() {
        return lastAttacker;
    }

    public void setLastAttacker(CombatUnit attacker) {
        this.lastAttacker = attacker;
    }

    public List<CombatUnit> getTeam() {
        return team;
    }

    public void setTeam(List<CombatUnit> team) {
        this.team = team != null ? team : List.of();
    }

    public List<CombatUnit> getOpponents() {
        return opponents;
    }

    public void setOpponents(List<CombatUnit> opponents) {
        this.opponents = opponents != null ? opponents : List.of();
    }

    public GojoKitSpec getGojoKit() {
        return gojoKit;
    }

    public void setGojoKit(GojoKitSpec gojoKit) {
        this.gojoKit = gojoKit;
    }

    public ThorAssistSpec getThorAssistSpec() { return thorAssistSpec; }

    public void setThorAssistSpec(ThorAssistSpec thorAssistSpec) { this.thorAssistSpec = thorAssistSpec; }

    public TransformKitSpec getTransformKit() {
        return transformKit;
    }

    public void setTransformKit(TransformKitSpec transformKit) {
        this.transformKit = transformKit;
    }

    public boolean isTransformed() {
        return transformed;
    }

    public boolean isTransformUsedOnce() {
        return transformUsedOnce;
    }

    public int getTransformRemainingTurns() {
        return transformRemainingTurns;
    }

    public boolean isTransformCcImmune() {
        return transformed && transformKit != null && transformKit.ccImmune();
    }

    public boolean isTransformReviveReady() {
        return transformed && transformKit != null && transformKit.reviveHpPct() > 0.0 && !transformReviveUsed;
    }

    public void markTransformReviveUsed() {
        this.transformReviveUsed = true;
    }

    public void enterTransformedState(int durationTurns, boolean markUsedOnce) {
        this.transformed = true;
        this.transformRemainingTurns = Math.max(1, durationTurns);
        if (markUsedOnce) {
            this.transformUsedOnce = true;
        }
    }

    public void exitTransformedState() {
        this.transformed = false;
        this.transformRemainingTurns = 0;
    }

    /** Giảm 1 lượt biến hình cuối lượt (Goku / Asta); trả về true nếu vừa hết thời hạn cần hồi nguyên dạng. */
    public boolean tickTimedTransformEndOfTurn() {
        if (!transformed || transformKit == null) {
            return false;
        }
        if (transformKit.kind() != TransformKind.GOKU_SUPER_SAIYAN
                && transformKit.kind() != TransformKind.ASTA_DEVIL_UNION) {
            return false;
        }
        transformRemainingTurns--;
        if (transformRemainingTurns <= 0) {
            exitTransformedState();
            return true;
        }
        return false;
    }

    public int getOrochiShieldCd() {
        return orochiShieldCd;
    }

    public void setOrochiShieldCd(int cd) {
        this.orochiShieldCd = Math.max(0, cd);
    }

    public void onAstaCritAction() {
        if (transformKit == null || transformKit.kind() != TransformKind.ASTA_DEVIL_UNION || !transformKit.passive4Unlocked()) {
            return;
        }
        if (transformed) {
            astaDevilDmgStacks = Math.min(3, astaDevilDmgStacks + 1);
            astaDevilDmgTurns = 3;
        } else {
            astaCritAtkStacks = Math.min(4, astaCritAtkStacks + 1);
            astaCritAtkTurns = 3;
        }
    }

    public int addApostleMark(CombatUnit asukaSource, double critResistDown, double detonateHpPct) {
        this.apostleMarkStacks = Math.min(8, this.apostleMarkStacks + 1);
        this.apostleCritResistDownPerStack = Math.max(this.apostleCritResistDownPerStack, critResistDown);
        this.apostleDetonateHpPct = Math.max(this.apostleDetonateHpPct, detonateHpPct);
        if (asukaSource != null) {
            this.apostleSourceMaxHp = Math.max(this.apostleSourceMaxHp, asukaSource.getMaxHp());
        }
        return this.apostleMarkStacks;
    }

    public int getApostleMarkStacks() {
        return apostleMarkStacks;
    }

    public long consumeApostleMarkDetonationDamage() {
        if (apostleMarkStacks <= 0 || apostleSourceMaxHp <= 0L || apostleDetonateHpPct <= 0.0) {
            return 0L;
        }
        long dmg = Math.max(1L, Math.round(apostleSourceMaxHp * apostleDetonateHpPct * apostleMarkStacks));
        apostleMarkStacks = 0;
        return dmg;
    }

    public SkillDefinition getEffectiveSkill1() {
        if (transformed && transformKit != null && transformKit.transformedSkill1() != null) {
            return transformKit.transformedSkill1();
        }
        return template.activeSkill1();
    }

    public SkillDefinition getEffectiveUltimate() {
        if (transformed && transformKit != null && transformKit.transformedUltimate() != null) {
            return transformKit.transformedUltimate();
        }
        return template.ultimateSkill();
    }

    public void applyDomainVulnerability(double bonus) {
        this.domainVulnerabilityBonus = Math.max(this.domainVulnerabilityBonus, Math.max(0.0, bonus));
    }

    public double getDomainVulnerabilityBonus() {
        return domainVulnerabilityBonus;
    }

    public void activateSixEyesDr(double drTotal, int rounds) {
        this.sixEyesDrTotal = Math.max(0.0, drTotal);
        this.sixEyesDrTurns = Math.max(0, rounds);
    }

    public int getSixEyesDrTurns() {
        return sixEyesDrTurns;
    }

    public boolean addSixEyesAtkStack(double pctPerStack) {
        if (sixEyesAtkStacks >= 3) return false;
        sixEyesAtkStacks++;
        sixEyesAtkBonusTotal += pctPerStack;
        return true;
    }

    public int getSixEyesAtkStacks() {
        return sixEyesAtkStacks;
    }

    public boolean isResurrectionUsed() {
        return resurrectionUsed;
    }

    public void markResurrectionUsed() {
        this.resurrectionUsed = true;
    }

    public boolean isDefeatResolved() { return defeatResolved; }

    public void markDefeatResolved() { this.defeatResolved = true; }

    public double getSoulBarrierExpireHealPct() { return soulBarrierExpireHealPct; }

    public void setSoulBarrierExpireHealPct(double pct) { this.soulBarrierExpireHealPct = Math.max(0.0, pct); }

    public boolean isSoulBarrierArmed() { return soulBarrierArmed; }

    public void setSoulBarrierArmed(boolean armed) { this.soulBarrierArmed = armed; }

    public long revive(long hpAmount) {
        this.defeatResolved = false;
        this.currentHp = Math.min(maxHp, Math.max(1L, hpAmount));
        this.soulPending = false;
        cleanseDebuffs(10);
        return this.currentHp;
    }

    public void tickCooldownsForNewRound() {
        this.skill1Cd = Math.max(0, this.skill1Cd - 1);
        this.skill2Cd = Math.max(0, this.skill2Cd - 1);
        if (this.sixEyesDrTurns > 0) {
            this.sixEyesDrTurns--;
        }
        if (this.orochiShieldCd > 0) {
            this.orochiShieldCd--;
        }
    }

    public void reduceCooldowns(int delta) {
        if (delta <= 0) {
            return;
        }
        this.skill1Cd = Math.max(0, this.skill1Cd - delta);
        this.skill2Cd = Math.max(0, this.skill2Cd - delta);
    }

    public boolean addRampingAtkBonus(double pctPerStack) {
        if (rampingAtkStacks >= 5) {
            return false;
        }
        rampingAtkStacks++;
        permanentAtkBonusPct += pctPerStack;
        return true;
    }

    public boolean hasAnyDebuff() {
        return statuses.keySet().stream().anyMatch(t -> !t.isBuff());
    }

    private long lastHpDamageDealt = 0L;

    public long getLastHpDamageDealt() {
        return lastHpDamageDealt;
    }

    public long applyDamage(long rawDamage) {
        long remaining = Math.max(1L, rawDamage);
        if (shield > 0L) {
            long absorbed = Math.min(shield, remaining);
            shield -= absorbed;
            remaining -= absorbed;
            if (shield == 0L) {
                statuses.remove(StatusEffectType.SHIELD);
            }
        }
        long hpLoss = Math.min(currentHp, remaining);
        currentHp -= hpLoss;
        this.lastHpDamageDealt = hpLoss;
        return Math.max(1L, rawDamage);
    }

    public long heal(long amount) {
        if (!isAlive() || hasStatus(StatusEffectType.HEAL_BLOCK)) {
            return 0L;
        }
        double mult = 1.0 + talentPrimary(TalentCode.SACRED_MEND);
        ActiveStatus healReduce = statuses.get(StatusEffectType.HEAL_REDUCE);
        if (healReduce != null) {
            mult *= Math.max(0.0, 1.0 - healReduce.getValue());
        }
        long gained = Math.min(maxHp - currentHp, Math.max(0L, Math.round(amount * mult)));
        currentHp += gained;
        return gained;
    }

    public void applyShield(long amount, int duration) {
        applyShield(amount, duration, false);
    }

    public void applyShield(long amount, int duration, boolean skipNextTick) {
        if (amount <= 0L) {
            return;
        }
        this.shield = Math.max(this.shield, amount);
        ActiveStatus existing = statuses.get(StatusEffectType.SHIELD);
        if (existing != null) {
            existing.setRemainingTurns(Math.max(existing.getRemainingTurns(), duration));
            existing.setValue(this.shield);
            if (skipNextTick) {
                existing.markSkipNextTick();
            }
        } else {
            statuses.put(StatusEffectType.SHIELD, new ActiveStatus(duration, this.shield, skipNextTick));
        }
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value) {
        return applyStatus(type, duration, value, false, null);
    }

    /** Áp dụng buff nhưng không ghi đè giá trị yếu hơn lên buff cùng loại đang tồn tại (VD: Vinh Quang). */
    public boolean applyStatusKeepStronger(StatusEffectType type, int duration, double value) {
        return applyStatus(type, duration, value, false, null);
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value, boolean skipNextTick) {
        return applyStatus(type, duration, value, skipNextTick, null);
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value, boolean skipNextTick, CombatUnit sourceUnit) {
        if (type == null) {
            return false;
        }
        if (!type.isBuff() && hasStatus(StatusEffectType.IMMUNITY)) {
            return false;
        }
        if (!type.isBuff() && type.isCrowdControl() && isTransformCcImmune()) {
            return false;
        }
        if (type == StatusEffectType.SHIELD) {
            applyShield(Math.round(value), duration, skipNextTick);
            return true;
        }
        ActiveStatus cur = statuses.get(type);
        if (type.isDamageOverTime()) {
            if (cur != null) {
                cur.setStacks(cur.getStacks() + 1);
                cur.setRemainingTurns(Math.max(cur.getRemainingTurns(), duration));
                if (value >= cur.getValue()) {
                    cur.setValue(value);
                    cur.setSourceUnit(sourceUnit);
                } else if (cur.getSourceUnit() == null) {
                    cur.setSourceUnit(sourceUnit);
                }
                return true;
            }
            statuses.put(type, new ActiveStatus(duration, value, skipNextTick, sourceUnit));
            return true;
        }
        if (cur != null) {
            // Không hạ cấp giá trị mạnh hơn hoặc rút ngắn thời gian của buff/debuff đang tồn tại
            cur.setRemainingTurns(Math.max(cur.getRemainingTurns(), duration));
            if (sourceUnit != null && (cur.getSourceUnit() == null || !cur.getSourceUnit().isAlive() || value >= cur.getValue())) {
                cur.setSourceUnit(sourceUnit);
            }
            cur.setValue(Math.max(cur.getValue(), value));
            if (skipNextTick) {
                cur.markSkipNextTick();
            }
            return true;
        }
        statuses.put(type, new ActiveStatus(duration, value, skipNextTick, sourceUnit));
        return true;
    }

    public List<StatusEffectType> cleanseDebuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        List<StatusEffectType> debuffs = statuses.keySet().stream()
                .filter(t -> !t.isBuff())
                .sorted((a, b) -> Boolean.compare(b.isCrowdControl(), a.isCrowdControl()))
                .toList();
        for (StatusEffectType t : debuffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            statuses.remove(t);
            removed.add(t);
        }
        return removed;
    }

    public List<StatusEffectType> dispelBuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        List<StatusEffectType> buffs = statuses.keySet().stream()
                .filter(StatusEffectType::isBuff)
                .toList();
        for (StatusEffectType t : buffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            statuses.remove(t);
            if (t == StatusEffectType.SHIELD) {
                this.shield = 0L;
            }
            removed.add(t);
        }
        return removed;
    }

    public boolean hasStatus(StatusEffectType type) {
        return statuses.containsKey(type);
    }

    public boolean removeStatus(StatusEffectType type) {
        if (type == null) return false;
        ActiveStatus removed = statuses.remove(type);
        if (removed != null && type == StatusEffectType.SHIELD) {
            this.shield = 0L;
        }
        return removed != null;
    }

    public int countDebuffs() {
        return (int) statuses.keySet().stream().filter(t -> !t.isBuff()).count();
    }

    public ActiveStatus getStatus(StatusEffectType type) {
        return statuses.get(type);
    }

    public void tickStatusesEndOfTurn() {
        List<StatusEffectType> expired = new ArrayList<>();
        for (Map.Entry<StatusEffectType, ActiveStatus> entry : statuses.entrySet()) {
            if (entry.getValue().consumeSkipNextTick()) {
                continue;
            }
            int next = entry.getValue().getRemainingTurns() - 1;
            if (next <= 0) {
                expired.add(entry.getKey());
            } else {
                entry.getValue().setRemainingTurns(next);
            }
        }
        for (StatusEffectType t : expired) {
            statuses.remove(t);
            if (t == StatusEffectType.SHIELD) {
                shield = 0;
            }
        }
        talentAuras.replaceAll((k, v) -> talentAurasSkipNextTick.remove(k) ? v : (v - 1));
        talentAuras.values().removeIf(v -> v <= 0);
        if (astaCritAtkTurns > 0) {
            astaCritAtkTurns--;
            if (astaCritAtkTurns == 0) astaCritAtkStacks = 0;
        }
        if (astaDevilDmgTurns > 0) {
            astaDevilDmgTurns--;
            if (astaDevilDmgTurns == 0) astaDevilDmgStacks = 0;
        }
    }

    public List<StatusEffectType> activeStatusList() {
        return new ArrayList<>(statuses.keySet());
    }

    public BattleUnitSnapshotDto toSnapshot() {
        return new BattleUnitSnapshotDto(
                unitId,
                playerSide,
                slotIndex,
                template.code(),
                template.name(),
                template.faction(),
                template.faction().getColorHex(),
                template.role(),
                template.rarity(),
                level,
                boss,
                maxHp,
                currentHp,
                combatPower,
                baseAtk,
                baseDef,
                spd,
                skill1Cd,
                skill2Cd,
                shield,
                template.assetKey(),
                template.primaryColor(),
                template.accentColor()
        );
    }

    public String getUnitId() {
        return unitId;
    }

    public boolean isPlayerSide() {
        return playerSide;
    }

    public int getSlotIndex() {
        return slotIndex;
    }

    public HeroTemplate getTemplate() {
        return template;
    }

    public int getLevel() {
        return level;
    }

    public boolean isBoss() {
        return boss;
    }

    public long getMaxHp() {
        return maxHp;
    }

    public long getCurrentHp() {
        return currentHp;
    }

    public long getBaseAtk() {
        return baseAtk;
    }

    public long getBaseDef() {
        return baseDef;
    }

    public int getSpd() {
        return spd;
    }

    public double getCritRate() {
        return critRate;
    }

    public int getSkill1Cd() {
        return skill1Cd;
    }

    public void setSkill1Cd(int skill1Cd) {
        this.skill1Cd = Math.max(0, skill1Cd);
    }

    public int getSkill2Cd() {
        return skill2Cd;
    }

    public void setSkill2Cd(int skill2Cd) {
        this.skill2Cd = Math.max(0, skill2Cd);
    }

    public boolean isPassive2Unlocked() {
        return passive2Unlocked;
    }

    public int getSkillLevel() {
        return skillLevel;
    }

    public int getRampingAtkStacks() {
        return rampingAtkStacks;
    }

    public long getShield() {
        return shield;
    }

    public long getCombatPower() {
        return combatPower;
    }

    public void setSlotIndex(int slotIndex) {
        this.slotIndex = slotIndex;
    }

    public boolean isReinforcement() {
        return reinforcement;
    }

    public void setReinforcement(boolean reinforcement) {
        this.reinforcement = reinforcement;
    }

    /** Tạo bản sao đơn vị đứng phía địch (id {@code E_<slot>}, giữ nguyên toàn bộ chỉ số & kỹ năng). */
    public CombatUnit asEnemyCopy() {
        HeroStatsDto stats = new HeroStatsDto(
                maxHp, baseAtk, baseDef, spd, critRate,
                critResist, critDamage, accuracy, dodge, armorPierce,
                damageBonus, damageReduction, effectHit, effectResist, lifeSteal, healBonus,
                combatPower
        );
        CombatUnit copy = new CombatUnit(
                "E_" + slotIndex, false, slotIndex, template,
                level, passive2Unlocked ? 2 : 1, skillLevel, boss,
                stats, talents, talentsAppliedToStats, magicDamage
        );
        copy.setGojoKit(gojoKit);
        copy.setThorAssistSpec(thorAssistSpec);
        copy.setSoulBarrierExpireHealPct(soulBarrierExpireHealPct);
        copy.setTransformKit(transformKit);
        copy.setPassiveCounterChance(passiveCounterChance);
        return copy;
    }
}
