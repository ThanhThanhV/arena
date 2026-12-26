package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroDamageType;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.HeroStatsDto;

import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumMap;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

public class CombatUnit {

    /** Trạng thái đang mang nhìn từ ngoài: nhiều lớp cùng loại gộp thành một (giá trị cộng dồn, hiệp còn lại lớn nhất). */
    public static class ActiveStatus {
        private int remainingTurns;
        private double value;
        private int stacks = 1;
        private CombatUnit sourceUnit;

        public ActiveStatus(int remainingTurns, double value) {
            this(remainingTurns, value, null);
        }

        public ActiveStatus(int remainingTurns, double value, CombatUnit sourceUnit) {
            this.remainingTurns = remainingTurns;
            this.value = value;
            this.sourceUnit = sourceUnit;
        }

        public CombatUnit getSourceUnit() {
            return sourceUnit;
        }

        public int getRemainingTurns() {
            return remainingTurns;
        }

        /** Giá trị của một tầng với trạng thái rơi HP, tổng các lớp với trạng thái còn lại. */
        public double getValue() {
            return value;
        }

        public int getStacks() {
            return stacks;
        }
    }

    /**
     * Một thể TAB_Buffer đang mang. Hết ở cuối hiệp thứ {@code rounds} tính cả hiệp được gắn (LastTime);
     * cùng tồn tại hay thay thế theo CoexistType của {@code def}.
     */
    static final class Layer {
        final CombatScript.Buffer def;
        final StatusEffectType show;
        final CombatUnit source;
        final Map<Stat, Double> stats;
        double value;
        int rounds;
        int stacks = 1;
        /** Chỉ có hiệu lực cho đòn đang đánh (điều kiện xét theo từng mục tiêu). */
        boolean perHit;

        Layer(CombatScript.Buffer def, StatusEffectType show, int rounds, double value, Map<Stat, Double> stats, CombatUnit source) {
            this.def = def;
            this.show = show;
            this.rounds = rounds;
            this.value = value;
            this.stats = stats;
            this.source = source;
        }

        int type() { return def != null ? def.type() : typeCode(show); }

        boolean debuff() { return show != null ? !show.isBuff() : def != null && def.flag() == 2; }

        boolean cleansable() { return debuff() && (def == null || def.flag() == 2); }

        boolean dispellable() { return !debuff() && (def == null || def.flag() == 1); }
    }

    /** TAB_Buffer.Type tương ứng của trạng thái dùng trong engine, 0 nếu không có. */
    static int typeCode(StatusEffectType type) {
        if (type == null) return 0;
        return switch (type) {
            case BURN, BLEED, INNER_BLEED -> 21;
            case STUN -> 22;
            case SPD_DOWN -> 24;
            case DEF_DOWN -> 27;
            case CRIT_UP -> 28;
            case ATK_DOWN -> 30;
            case ATK_UP, ATK_STOLEN -> 31;
            case SHIELD -> 32;
            case SILENCE -> 33;
            case HEAL_BLOCK -> 38;
            case PROVOKED -> 39;
            case DAMAGE_REDUCTION -> 40;
            case CRIT_DOWN -> 41;
            case POISON -> 46;
            case CURSE -> 48;
            case REVIVE_BAN -> 52;
            case HEAL_REDUCE -> 55;
            case FREEZE -> 56;
            case ACC_DOWN -> 58;
            case BLIND -> 63;
            case CHARM -> 64;
            case YOKAI_MARK -> 65;
            case MAGIC_GUARD_DOWN -> 69;
            case SEAL -> 70;
            case SPD_UP -> 72;
            case GOD_SLAYER_MARK -> 74;
            case MIKASA_MARK -> 75;
            case SOUL_MARK -> 76;
            case SHOCK -> 77;
            case CRIT_RES_DRAIN -> 82;
            case DAMAGE_GUARD -> 109;
            case GEASS -> 116;
            case REISHI_MARK -> 122;
            case APOSTLE_MARK -> 132;
            case TIME_STOP -> 140;
            case ICE_FIELD -> 1024;
            default -> 0;
        };
    }

    /** Một tầng {Lời nguyền}: đếm ngược riêng, hết lượt thì bộc phát đúng một lần. */
    public static final class CurseStack {
        private final double value;
        private final CombatUnit source;
        private int remainingTurns;

        CurseStack(double value, int remainingTurns, CombatUnit source) {
            this.value = value;
            this.remainingTurns = remainingTurns;
            this.source = source;
        }

        public double value() { return value; }

        public CombatUnit source() { return source; }

        public int remainingTurns() { return remainingTurns; }
    }

    /**
     * Nội tại liên quan {Lời nguyền} (TAB_Skill type 3): 515024 Songoku, 525014 Meliodas, 525114 Ainz,
     * 535054 Menethil, 545144 Inori. Giá trị 0 / false nghĩa là tướng không có phần đó.
     */
    public record CurseKitSpec(
            double basicAttackCurseChance,
            double basicAttackCursePct,
            double basicAttackDamageBonus,
            double curseBonusAtkPct,
            int selfCleanseOnSkill1,
            boolean detonateOnUltimate,
            double onAttackedCurseChance,
            double buffToCurseChance,
            int roundStartCleanseAllies,
            boolean roundStartCurseAllFoes
    ) { }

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
            boolean passive4Unlocked,
            TransformPassive passive4
    ) {
        public TransformKitSpec(TransformKind kind, boolean unlocked, String formName, String baseModelKey,
                                String transformedModelKey, double triggerHpThreshold, int durationTurns,
                                double healMaxHpPct, double shieldAtkMult, double atkBonusPct, double dmgBonusPct,
                                double baseStanceDmgBonusPct, double dmgReductionPct, double lifeStealPct,
                                boolean ccImmune, double reviveHpPct, SkillDefinition transformedSkill1,
                                SkillDefinition transformedUltimate, double asukaBasicMult, double asukaMarkChance,
                                double asukaMarkCritResistDown, double asukaMarkDetonateHpPct, boolean passive4Unlocked) {
            this(kind, unlocked, formName, baseModelKey, transformedModelKey, triggerHpThreshold, durationTurns,
                    healMaxHpPct, shieldAtkMult, atkBonusPct, dmgBonusPct, baseStanceDmgBonusPct, dmgReductionPct,
                    lifeStealPct, ccImmune, reviveHpPct, transformedSkill1, transformedUltimate, asukaBasicMult,
                    asukaMarkChance, asukaMarkCritResistDown, asukaMarkDetonateHpPct, passive4Unlocked, TransformPassive.NONE);
        }
    }

    /** Số liệu theo cấp của nội tại 4: Asta 515194 (3 số đầu), Asuka 435174 (3 số sau). */
    public record TransformPassive(double burnDamage, double critAtkPerStack, double critDamagePerStack,
                                   double markChance, double markCritResistDown, double markDetonateHpPct) {
        public static final TransformPassive NONE = new TransformPassive(0, 0, 0, 0, 0, 0);
    }

    /** Phần cộng thẳng tạm thời ở đầu trận (tỉ lệ: 0.05 = 5%). */
    public record OpeningBuff(double atkPct, double accuracy, double critRate, double critResist) {
        public static final OpeningBuff NONE = new OpeningBuff(0.0, 0.0, 0.0, 0.0);

        public OpeningBuff plusAtk(double extra) {
            return new OpeningBuff(atkPct + extra, accuracy, critRate, critResist);
        }
    }

    private final String unitId;
    private final boolean playerSide;
    private int slotIndex;
    private boolean reinforcement = false;
    /** Viện Quân: % công cộng cho toàn đội 2 hiệp đầu theo cấp sao (TAB_SupportAtt). */
    private double reliefTeamAtkPct = 0.0;
    /** Viện Quân: % tốc độ của Thần Giáp Cơ, chỉ dùng để xếp lượt ở hiệp vào sân (Q32). */
    private double entrySpdPct = 0.0;
    /** Buff đầu trận của Chiến Xa + Viện Quân: không thể thanh tẩy, không hiện icon (TAB_Buffer 201xxx/202xxx). */
    private OpeningBuff openingBuff = OpeningBuff.NONE;
    /** Hiệu ứng sân suốt trận: % công cộng cho đúng hệ (Thế Giới Hỗn Loạn, TAB_Skill 51001..55001). */
    private double fieldAtkPct = 0.0;
    private Faction slayerFaction;
    private double slayerPct;
    private double healReceivedBonus;
    private final HeroTemplate template;
    private final int level;
    private final boolean boss;

    private long maxHp;
    private long currentHp;
    private long combatPower;
    private long baseAtk;
    private long baseDef;
    private int spd;
    private double critRate;
    private double critResist;
    private double critDamage;
    private double accuracy;
    private double dodge;
    private double armorPierce;
    private double damageBonus;
    private double damageReduction;
    private double effectHit;
    private double effectResist;
    private final double lifeSteal;
    private double healBonus;
    private final HeroStatsDto.Extra extra;
    /** Trận giữa hai đội của người chơi: thuộc tính PvP (TAB_Attribute 121..126) có tác dụng. */
    private boolean pvp;
    private final HeroStatsDto initialStats;
    private final boolean talentsAppliedToStats;
    private final boolean passive2Unlocked;
    private final int skillLevel;
    private int skill1Cd;
    private int skill2Cd;
    private int rampingAtkStacks;
    private double permanentAtkBonusPct;

    private final Map<StatusEffectType, ActiveStatus> statuses = new EnumMap<>(StatusEffectType.class);
    /** Các thể buffer chạy từ kịch bản gốc, trạng thái rơi HP và khiên; giữ đúng thứ tự được gắn. */
    private final List<Layer> layers = new ArrayList<>();
    private final Map<TalentCode, Integer> talents = new EnumMap<>(TalentCode.class);
    /** Các tầng Lời nguyền đang chờ bộc phát (TAB_Buffer Type 48, CoexistType 2 / CoexistValue 0: cộng dồn không giới hạn). */
    private final List<CurseStack> curseStacks = new ArrayList<>();
    private final List<CurseStack> expiredCurses = new ArrayList<>();
    private CurseKitSpec curseKit;
    private OriginalHeroExpansionService.CombatExtras expansionSkills;
    private Set<ExclusiveSkillCatalog.Passive> exclusivePassives = Set.of();
    /** Hiệu quả Vũ Khí Độc Quyền của lần thi triển đang diễn ra; null ngoài lúc thi triển. */
    private ExclusiveSkillCatalog.CastEffect castEffect;
    private final List<TimedMod> timedMods = new ArrayList<>();
    private SkillExtraKit skillExtras;
    /** Phần chiêu gốc đang thi triển (SkillExtraKit); null ngoài lúc thi triển. */
    private SkillExtraKit.Slot castSlot;
    private double absorbedControl;
    private double absorbedHealReceived;

    /** Phần chỉ số tạm thời cộng thêm lên trên trạng thái cùng loại (TAB_Buffer khác ID thì cộng dồn). */
    private static final class TimedMod {
        final StatusEffectType type;
        final String source;
        final double value;
        int turns;
        int stacks = 1;

        TimedMod(StatusEffectType type, String source, double value) {
            this.type = type;
            this.source = source;
            this.value = value;
        }
    }
    /** Chỉ số do nội tại riêng của tướng cộng thêm ({@link HeroPassiveEngine}). */
    public enum Stat {
        ATK, DEF, SPD, CRIT, CRIT_DMG, ACC, DODGE, DMG, PHYS_DMG, MAGIC_DMG, DR, PHYS_DR, MAGIC_DR,
        CTRL_RES, CTRL_HIT, LIFE_STEAL, HEAL_RECV, ABN_GUARD, FLAT_GUARD_HP,
        CRIT_RES, HEAL_OUT, HEAL_CRIT, HEAL_CRIT_DMG,
        /** Giá trị cộng thẳng, không theo % chỉ số của người mang. */
        ATK_FLAT, SPD_FLAT,
        /** Phần tăng sát thương phải chịu: mọi loại / vật lý / ma pháp. */
        TAKEN, PHYS_TAKEN, MAGIC_TAKEN,
        /** Miễn giảm bạo thương, phản sát thương, hệ số kỹ năng cộng thêm khi đánh vào người mang. */
        CRIT_GUARD, REFLECT, COEF_TAKEN,
        /** Số lần mỗi hiệp không bị bạo kích (TAB_Effect Type 119). */
        CRIT_BLOCK
    }

    /** Hiệu ứng nội tại không thể xua tan / thanh tẩy; trừ lượt khi sang hiệp mới. */
    private static final class PassiveAura {
        StatusEffectType show;
        int rounds;
        Map<Stat, Double> stats;
        int stacks = 1;
    }

    /** Loại đòn đang tung, để nội tại phân biệt đánh thường / kỹ năng / tuyệt kỹ. NONE = truy kích, phản kích, đòn lan. */
    public enum AttackKind { NONE, BASIC, SKILL1, ULTIMATE }

    static final String DEATH_DELAY_KEY = "DEATH_DELAY";
    /** LastTime 99 / 9999 của bản gốc: giữ tới hết trận. */
    static final int WHOLE_BATTLE_ROUNDS = 50;

    private AttackKind attackKind = AttackKind.NONE;
    private AttackKind lastCastKind = AttackKind.NONE;
    private final Set<CombatUnit> castTargets = new java.util.LinkedHashSet<>();
    private final Map<CombatUnit, List<HeroPassiveEngine.HitDebuff>> hitDebuffs = new java.util.HashMap<>();
    private long castDamage;
    private int castHits;
    private long castSupportDamage;
    private long critDamageDealt;
    private int skillCasts;
    private boolean forceCrit;
    private long actionDamage;
    private boolean freyjaPending;
    /** Tử Vong Duyên Trì: phần HP âm phải trả khi hiệu quả kết thúc. */
    private long hpDebt;

    private final Map<String, PassiveAura> passiveAuras = new java.util.LinkedHashMap<>();
    private HeroPassiveKit passiveKit;
    private TreasureSuitKit treasureSuitKit;
    private CombatUnit treasureBlessSource;
    private long treasureBlessAmount;
    private boolean passivesOpened;
    private boolean passiveReviveUsed;
    private boolean firstSkill1Used;
    private boolean battleSkillsOpened;
    private boolean lastAttackCrit;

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
    private double passiveCounterChance = 0.50;
    private boolean guardianLifeUsed = false;
    private boolean holySpiritUsed = false;
    private boolean soulPending = false;
    private int soulRounds = 0;
    private boolean soulBanned = false;
    private int reviveBlockedUntilRound = 0;
    private String provokerId;
    /** Liên Phát / Truy Kích / Bạo Truy đã nổ trong lượt này (TAB_Describe 1818: tối đa 2 loại, mỗi loại 1 lần). */
    private final java.util.Set<TalentCode> followUpsThisTurn = java.util.EnumSet.noneOf(TalentCode.class);
    private boolean chainReserved = false;
    private double recastScale = 1.0;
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
    // Ấn Ký Sứ Đồ của Asuka Langley (435173/435174): không thể thanh tẩy, tử vong không mất, tối đa 10 tầng (TAB_Buffer.CoexistValue)
    private int apostleMarkStacks = 0;
    private double apostleCritResistDownPerStack = 0.0;
    private double apostleDetonateHpPct = 0.0;
    private long apostleSourceMaxHp = 0L;
    /** Đang ở trong Lĩnh Vực của Gojo; phần tăng sát thương nằm ở chính Gojo (TAB_Effect Type 57), đồng đội không hưởng. */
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
        this.extra = stats.extra();
        this.initialStats = stats;
        this.talentsAppliedToStats = talentsAppliedToStats;
        this.magicDamage = magicDamageOverride != null ? magicDamageOverride : HeroDamageType.isMagic(template);
        this.passive2Unlocked = tier >= 2;
        this.skillLevel = Math.max(1, skillLevel);
        this.skill1Cd = 0;
        this.skill2Cd = 0;
        this.rampingAtkStacks = 0;
        this.permanentAtkBonusPct = 0.0;
        if (unitTalents != null && !unitTalents.isEmpty()) {
            this.talents.putAll(unitTalents);
        }
    }

    /** Chỉ số lúc vào trận, chưa tính hiệu ứng trong trận. */
    public HeroStatsDto getInitialStats() { return initialStats; }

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
        double upMult = 1.0 + (atkUp != null ? atkUp.getValue() : 0.0) + modValue(StatusEffectType.ATK_UP)
                + openingBuff.atkPct() + fieldAtkPct + Math.max(0.0, aura(Stat.ATK)) + HeroPassiveEngine.markAtkBonus(this);
        double downMult = Math.max(0.3, 1.0 - (atkDown != null ? atkDown.getValue() : 0.0) - modValue(StatusEffectType.ATK_DOWN)
                - statusValue(StatusEffectType.REISHI_MARK) + Math.min(0.0, aura(Stat.ATK)));
        double auraMult = 1.0 + talentAuraValue(TalentCode.DESCEND);
        double base = baseAtk;
        if (!talentsAppliedToStats) {
            double pctTalent = talentPrimary(TalentCode.DIVINE_PARDON) + talentSecondary(TalentCode.SOUL_BANISH);
            long flatTalent = Math.round(talentSecondary(TalentCode.DAMAGE_AMP) + talentSecondary(TalentCode.ARCANE_POWER));
            base = base * (1.0 + pctTalent) + flatTalent;
        }
        double transformAtk = (transformed && transformKit != null) ? transformKit.atkBonusPct() : 0.0;
        double astaAtk = astaCritAtkTurns > 0 ? (astaCritAtkStacks * transformKit.passive4().critAtkPerStack()) : 0.0;
        double mult = upMult * downMult * (1.0 + permanentAtkBonusPct + sixEyesAtkBonusTotal + transformAtk + astaAtk) * auraMult;
        double fromMaxHp = castEffect == null ? 0.0 : maxHp * castEffect.atkFromMaxHp;
        return Math.round(base * mult + fromMaxHp + aura(Stat.ATK_FLAT));
    }

    public long getEffectiveDef() {
        ActiveStatus defUp = statuses.get(StatusEffectType.DEF_UP);
        ActiveStatus defDown = statuses.get(StatusEffectType.DEF_DOWN);
        double upMult = Math.max(0.0, 1.0 + (defUp != null ? defUp.getValue() : 0.0) + aura(Stat.DEF));
        double downMult = Math.max(0.2, 1.0 - (defDown != null ? defDown.getValue() : 0.0) - modValue(StatusEffectType.DEF_DOWN));
        return Math.round(baseDef * upMult * downMult);
    }

    public int getEffectiveSpd() {
        ActiveStatus spdUp = statuses.get(StatusEffectType.SPD_UP);
        ActiveStatus spdDown = statuses.get(StatusEffectType.SPD_DOWN);
        double upMult = Math.max(0.3, 1.0 + (spdUp != null ? spdUp.getValue() : 0.0) + entrySpdPct + aura(Stat.SPD));
        double downMult = spdDown != null ? Math.max(0.3, 1.0 - spdDown.getValue()) : 1.0;
        downMult = Math.max(0.3, downMult - statusValue(StatusEffectType.ICE_FIELD));
        return (int) Math.max(1L, Math.round(spd * upMult * downMult + modValue(StatusEffectType.SPD_UP) + aura(Stat.SPD_FLAT)));
    }

    public double getEffectiveCritRate() {
        ActiveStatus critUp = statuses.get(StatusEffectType.CRIT_UP);
        double val = critRate + openingBuff.critRate() + (critUp != null ? critUp.getValue() : 0.0) - statusValue(StatusEffectType.CRIT_DOWN)
                + modValue(StatusEffectType.CRIT_UP) + (castEffect == null ? 0.0 : castEffect.crit)
                + (hasCritWithPowerTalent() ? 0.15 : 0.0) + aura(Stat.CRIT);
        for (CombatUnit foe : opponents) {
            if (foe.isAlive()) val += foe.critResistDrainedBy(this);
        }
        if (!talentsAppliedToStats) {
            val += talentPrimary(TalentCode.FURY_CRIT);
        }
        // Không chặn trần ở đây: phần vượt 100% phải còn để bù kháng bạo của mục tiêu (QUY ƯỚC Q83)
        return val;
    }

    public double getEffectiveCritResist() {
        double val = critResist + openingBuff.critResist() + aura(Stat.CRIT_RES);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.CRIT_WARD);
            if (g > 0) val += TalentCode.CRIT_WARD.getPrimaryValue(g);
        }
        if (apostleMarkStacks > 0 && apostleCritResistDownPerStack > 0.0) {
            val -= apostleMarkStacks * apostleCritResistDownPerStack;
        }
        for (StatusEffectType type : List.of(StatusEffectType.REISHI_MARK, StatusEffectType.CRIT_RES_DRAIN)) {
            ActiveStatus drain = getStatus(type);
            if (drain != null) val -= critResistDrainedBy(drain.getSourceUnit());
        }
        // Bị giảm quá mức đang có thì thành dễ bị bạo kích hơn (415141 mô tả giảm 15% kháng bạo là "thêm 15% bạo kích")
        return Math.max(Math.min(0.0, aura(Stat.CRIT_RES)), Math.min(0.60, val));
    }

    public double getEffectiveCritDamage() {
        double val = critDamage + aura(Stat.CRIT_DMG);
        if (!talentsAppliedToStats) {
            int brutalGrade = getTalentGrade(TalentCode.BRUTAL_CRIT);
            if (brutalGrade > 0) {
                val += TalentCode.BRUTAL_CRIT.getPrimaryValue(brutalGrade);
            }
        }
        val += (castEffect == null ? 0.0 : castEffect.critDamage) - (hasCritWithPowerTalent() ? 0.24 : 0.0);
        return Math.max(1.20, Math.min(3.50, val));
    }

    public double getEffectiveAccuracy() {
        double val = accuracy + openingBuff.accuracy() - statusValue(StatusEffectType.BLIND) + modValue(StatusEffectType.ACC_UP) + aura(Stat.ACC);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.EAGLE_EYE);
            if (g > 0) val += TalentCode.EAGLE_EYE.getPrimaryValue(g);
        }
        return Math.max(0.50, Math.min(1.80, val));
    }

    public double getEffectiveDodge() {
        double val = dodge + aura(Stat.DODGE);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.PHANTOM_STEP);
            if (g > 0) val += TalentCode.PHANTOM_STEP.getPrimaryValue(g);
        }
        val += talentAuraValue(TalentCode.ECHO_DODGE);
        if (aidLevel(1420) > 0) val += 0.10; // Mất Thiên Sứ
        return Math.max(0.0, Math.min(0.60, val));
    }

    public double getEffectiveArmorPierce() {
        double val = armorPierce + (castEffect == null ? 0.0 : castEffect.pierce);
        if (!talentsAppliedToStats) {
            int pierceGrade = getTalentGrade(TalentCode.ARMOR_PIERCE);
            if (pierceGrade > 0) {
                val += TalentCode.ARMOR_PIERCE.getPrimaryValue(pierceGrade);
            }
        }
        return Math.max(0.0, Math.min(0.80, val));
    }

    /** Tăng ST chung (không gồm Tăng ST vật lý / ma pháp), dùng cho ST khác thường theo TAB_Describe[4411]. */
    public double getGeneralDamageBonus() {
        double val = damageBonus + aura(Stat.DMG);
        if (transformed && transformKit != null && transformKit.kind() != TransformKind.OROCHI_DUAL_FORM) {
            val += transformKit.dmgBonusPct();
        }
        return Math.max(0.0, Math.min(1.50, val));
    }

    public double getEffectiveDamageBonus() {
        double val = damageBonus + (castEffect == null ? 0.0 : castEffect.damage)
                + (magicDamage ? aura(Stat.MAGIC_DMG) : modValue(StatusEffectType.PHYS_DMG_UP) + aura(Stat.PHYS_DMG))
                + aura(Stat.DMG);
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
            val += astaDevilDmgStacks * transformKit.passive4().critDamagePerStack();
        }
        return Math.max(0.0, Math.min(1.50, val));
    }

    public double getEffectiveEffectHit() {
        double val = effectHit - (absorbedControl < 0.0 ? -absorbedControl : 0.0)
                + (castEffect == null ? 0.0 : castEffect.control) + aura(Stat.CTRL_HIT);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.CONTROL_HIT);
            if (g > 0) val += TalentCode.CONTROL_HIT.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getEffectiveEffectResist() {
        double val = effectResist + Math.max(0.0, absorbedControl) + aura(Stat.CTRL_RES);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.IRON_WILL);
            if (g > 0) val += TalentCode.IRON_WILL.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(0.85, val));
    }

    public double getEffectiveLifeSteal() {
        double val = lifeSteal + (hasExclusivePassive(ExclusiveSkillCatalog.Passive.LIFE_STEAL_20) ? 0.20 : 0.0)
                + aura(Stat.LIFE_STEAL) + HeroPassiveEngine.lowHpLifeSteal(this);
        val += talentPrimary(magicDamage ? TalentCode.GREED : TalentCode.LIFE_STEAL);
        if (transformed && transformKit != null) {
            val += transformKit.lifeStealPct();
        }
        return Math.max(0.0, Math.min(0.65, val));
    }

    public double getEffectiveHealBonus() {
        double val = healBonus + (castEffect == null ? 0.0 : castEffect.heal) + aura(Stat.HEAL_OUT);
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.SACRED_MEND);
            if (g > 0) val += TalentCode.SACRED_MEND.getPrimaryValue(g);
        }
        return Math.max(Math.min(0.0, aura(Stat.HEAL_OUT)), Math.min(1.00, val));
    }

    /** Phần chịu thêm sát thương theo loại đòn (TAB_Effect Type 16 / 51), Ấn Ký Yêu Lực gắn từ nội tại tính chung ở đây. */
    double getTypedDamageTaken(boolean magic) {
        return 1.0 + (magic ? aura(Stat.MAGIC_TAKEN) : aura(Stat.PHYS_TAKEN) + statusValue(StatusEffectType.YOKAI_MARK));
    }

    double getStat(Stat stat) { return aura(stat); }

    /** Hiệp Trợ cùng loại chỉ một cái có hiệu lực (TAB_EffectShow[85]). */
    ActiveStatus strongestGuard() {
        ActiveStatus best = statuses.get(StatusEffectType.DAMAGE_GUARD);
        for (Layer l : layers) {
            if (l.show == StatusEffectType.DAMAGE_GUARD && l.source != null && l.source.isAlive() && (best == null || l.value >= best.value)) {
                best = new ActiveStatus(l.rounds, l.value, l.source);
            }
        }
        return best;
    }

    /** Thẻ {Tăng Kháng Bạo}: chặn một lần bị bạo kích mỗi hiệp. */
    boolean blockCrit() {
        for (Layer l : layers) {
            if (l.stats.containsKey(Stat.CRIT_BLOCK)) {
                layers.remove(l);
                return true;
            }
        }
        return false;
    }

    public double getDamageTakenMultiplier() {
        double mult = Math.max(0.0, 1.0 + aura(Stat.TAKEN));
        return mult;
    }

    public double getDirectDamageReductionMultiplier() {
        return getDirectDamageReductionMultiplier(false);
    }

    public double getDirectDamageReductionMultiplier(boolean magicDamageTaken) {
        return getDirectDamageReductionMultiplier(magicDamageTaken, 0.0);
    }

    public double getDirectDamageReductionMultiplier(boolean magicDamageTaken, double extraReductionPct) {
        double dr = generalDamageReduction() + extraReductionPct + aura(magicDamageTaken ? Stat.MAGIC_DR : Stat.PHYS_DR);
        if (magicDamageTaken) {
            dr += statusValue(StatusEffectType.DAMAGE_SHARE) - statusValue(StatusEffectType.MAGIC_GUARD_DOWN);
        } else {
            dr += modValue(StatusEffectType.PHYS_GUARD_UP) - modValue(StatusEffectType.PHYS_GUARD_DOWN);
        }
        return remainingAfter(dr);
    }

    /** ST khác thường chỉ chịu Miễn thương chung, không tính miễn vật lý / ma pháp (TAB_Describe[4411]). */
    double getAbnormalDamageReductionMultiplier() { return remainingAfter(generalDamageReduction()); }

    private static double remainingAfter(double dr) { return Math.max(0.40, 1.0 - Math.min(0.60, dr)); }

    /** Miễn thương áp cho mọi loại sát thương. */
    private double generalDamageReduction() {
        double dr = damageReduction + aura(Stat.DR);
        ActiveStatus extraReduction = statuses.get(StatusEffectType.DAMAGE_REDUCTION);
        if (extraReduction != null) dr += extraReduction.getValue();
        dr += modValue(StatusEffectType.DAMAGE_REDUCTION) - modValue(StatusEffectType.GUARD_DOWN);
        // Miễn S.Thương: đầu trận +Miễn sát thương 4 lượt, không thể thanh tẩy
        dr += talentAuraValue(TalentCode.START_GUARD);
        if (sixEyesDrTurns > 0 && sixEyesDrTotal > 0.0) {
            dr += sixEyesDrTotal;
        }
        if (transformed && transformKit != null) {
            dr += transformKit.dmgReductionPct();
        }
        return dr;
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
        if (getTalentGrade(code) > 0 && turns > 0) {
            talentAuras.put(code, turns);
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

    /** Còn được nổ thêm Truy Kích / Bạo Truy không; Liên Phát đã trúng tỉ lệ thì được giữ chỗ trước. */
    public boolean canFollowUp(TalentCode code) {
        return !followUpsThisTurn.contains(code)
                && followUpsThisTurn.size() + (chainReserved ? 1 : 0) < 2;
    }

    public void markFollowUp(TalentCode code) {
        followUpsThisTurn.add(code);
    }

    public void setChainReserved(boolean reserved) {
        chainReserved = reserved;
    }

    /** Hệ số hiệu quả của lần liên phát đang diễn ra (0.5), ngoài lần liên phát là 1.0. */
    double getRecastScale() {
        return recastScale;
    }

    void setRecastScale(double scale) {
        recastScale = scale;
    }

    public void resetTurnCounters() {
        followUpsThisTurn.clear();
        chainReserved = false;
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

    /** Giảm 1 lượt biến hình ở cuối hiệp (Goku / Asta); trả về true nếu vừa hết thời hạn cần hồi nguyên dạng. */
    public boolean tickTimedTransform() {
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
        this.apostleMarkStacks = Math.min(10, this.apostleMarkStacks + 1);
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
        this.hpDebt = 0L;
        this.currentHp = Math.min(maxHp, Math.max(1L, hpAmount));
        this.soulPending = false;
        cleanseDebuffs(99);
        layers.removeIf(l -> l.rounds < WHOLE_BATTLE_ROUNDS);
        // Chỉ hiệu ứng "duy trì đến khi trận đấu kết thúc" còn lại sau khi hồi sinh; Giải Phóng Thần Lực ghi rõ không kế thừa
        passiveAuras.values().removeIf(a -> a.rounds < 50 || a.show == StatusEffectType.DIVINE_RELEASE);
        for (StatusEffectType type : StatusEffectType.values()) {
            if (type.isUncleansable()) removeStatus(type);
        }
        return this.currentHp;
    }

    public void tickCooldownsForNewRound() {
        this.skill1Cd = Math.max(0, this.skill1Cd - 1);
        this.skill2Cd = Math.max(0, this.skill2Cd - 1);
        passiveAuras.values().removeIf(a -> a.rounds < 50 && --a.rounds <= 0);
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

    /** Tổng số tầng debuff đang mang (DoT và Lời nguyền tính theo tầng). */
    public int countDebuffLayers() {
        int count = 0;
        for (Map.Entry<StatusEffectType, ActiveStatus> e : statuses.entrySet()) {
            if (e.getKey().isBuff()) continue;
            count += e.getKey() == StatusEffectType.CURSE ? curseStacks.size() : e.getValue().getStacks();
        }
        for (Layer l : layers) if (l.debuff()) count += l.stacks;
        return count;
    }

    private double statusValue(StatusEffectType type) {
        ActiveStatus s = statuses.get(type);
        double sum = s == null ? 0.0 : s.getValue();
        for (Layer l : layers) if (l.show == type) sum += l.value * l.stacks;
        return sum;
    }

    public void setExpansionSkills(OriginalHeroExpansionService.CombatExtras extras) {
        this.expansionSkills = extras;
        this.exclusivePassives = extras == null ? Set.of() : ExclusiveSkillCatalog.passives(extras.exclusiveSkills());
    }

    public boolean hasExclusivePassive(ExclusiveSkillCatalog.Passive passive) {
        return exclusivePassives.contains(passive);
    }

    /** Kháng bạo bị {@code caster} hấp thu thành bạo kích; trả lại khi một trong hai tử vong. */
    private double critResistDrainedBy(CombatUnit caster) {
        if (caster == null || !caster.isAlive()) return 0.0;
        double sum = 0.0;
        ActiveStatus drain = getStatus(StatusEffectType.CRIT_RES_DRAIN);
        if (drain != null && drain.getSourceUnit() == caster) sum += drain.getValue() * drain.getStacks();
        ActiveStatus mark = getStatus(StatusEffectType.REISHI_MARK);
        if (mark != null && mark.getSourceUnit() == caster) sum += 0.05; // TAB_Effect[61503113]
        return sum;
    }

    public SkillExtraKit getSkillExtras() { return skillExtras; }

    public void setSkillExtras(SkillExtraKit skillExtras) { this.skillExtras = skillExtras; }

    SkillExtraKit.Slot getCastSlot() { return castSlot; }

    void setCastSlot(SkillExtraKit.Slot castSlot) { this.castSlot = castSlot; }

    /** Choáng / Giam cầm / Dừng thời gian: mất lượt và không phản kích được. */
    public StatusEffectType actionBlocker() {
        for (StatusEffectType type : List.of(StatusEffectType.TIME_STOP, StatusEffectType.FREEZE, StatusEffectType.STUN)) {
            if (hasStatus(type)) return type;
        }
        return null;
    }

    private boolean hasCritWithPowerTalent() {
        return hasExclusivePassive(ExclusiveSkillCatalog.Passive.CRIT_WITH_POWER_TALENT)
                && (hasTalent(TalentCode.DAMAGE_AMP) || hasTalent(TalentCode.CRIT_PURSUIT));
    }

    /** Hiệu quả Vũ Khí Độc Quyền cho lần thi triển tới, null nếu bậc hiện tại không tác động ô kỹ năng này. */
    ExclusiveSkillCatalog.CastEffect exclusiveCastEffect(boolean ultimate) {
        return expansionSkills == null ? null
                : ExclusiveSkillCatalog.castEffect(expansionSkills.exclusiveSkills(), ultimate);
    }

    ExclusiveSkillCatalog.CastEffect getCastEffect() { return castEffect; }

    void setCastEffect(ExclusiveSkillCatalog.CastEffect effect) { this.castEffect = effect; }

    /** Phần cộng thêm vào tỉ lệ kích hoạt Thiên Phú trong lần thi triển này (DIO Bậc 4). */
    double castTalentChance() { return castEffect == null ? 0.0 : castEffect.talentChance; }

    /** Gojo Bậc 2: control > 0 là kháng khống chế hấp thu được, < 0 là khống chế bị lấy đi. */
    void addAbsorbed(double control, double healReceived) {
        absorbedControl += control;
        absorbedHealReceived += healReceived;
    }

    void resetAbsorbed() {
        absorbedControl = 0.0;
        absorbedHealReceived = 0.0;
    }

    private double modValue(StatusEffectType type) {
        double sum = 0.0;
        for (TimedMod m : timedMods) {
            if (m.type == type) sum += m.value * m.stacks;
        }
        return sum;
    }

    /**
     * Cộng một phần chỉ số tạm thời riêng theo nguồn: cùng nguồn thì làm mới số lượt (và cộng tầng tới stackCap),
     * khác nguồn thì cộng dồn. HUD vẫn thấy trạng thái cùng loại.
     */
    public boolean addTimedMod(StatusEffectType type, String source, double value, int turns, int stackCap) {
        if (!type.isBuff() && blocksDebuff(type.isCrowdControl(), typeCode(type))) {
            return false;
        }
        if (type.isBuff() && blocksBuff(buffTypeCode(type))) {
            return false;
        }
        TimedMod mod = timedMods.stream().filter(m -> m.type == type && m.source.equals(source)).findFirst().orElse(null);
        if (mod == null) {
            mod = new TimedMod(type, source, value);
            timedMods.add(mod);
        } else {
            mod.stacks = Math.min(Math.max(1, stackCap), mod.stacks + 1);
        }
        mod.turns = turns;
        statuses.putIfAbsent(type, new ActiveStatus(turns, 0.0));
        return true;
    }

    private void clearMods(StatusEffectType type) {
        timedMods.removeIf(m -> m.type == type);
    }

    private void tickTimedMods() {
        for (var it = timedMods.iterator(); it.hasNext(); ) {
            if (--it.next().turns <= 0) it.remove();
        }
    }

    /** Cấp kỹ năng hoàn thiện đang dùng (TAB_Skill.GroupID 1401..1422), 0 nếu không có. */
    public int aidLevel(int groupId) {
        return expansionSkills == null ? 0 : expansionSkills.aidSkillLevels().getOrDefault(groupId, 0);
    }

    /** Vũ Khí Độc Quyền Bậc 2 của Songoku / Meliodas / Orochi: tỉ lệ thêm 1 tầng Lời nguyền ở chiêu 1. */
    public double getSkill1ExtraCurseChance() {
        return expansionSkills == null ? 0.0 : expansionSkills.skill1ExtraCurseChance();
    }

    /** Phòng ST khác thường: Dị Phòng + Thiên Sứ Sa Ngã (thuộc tính 127). */
    public double getAbnormalGuard() {
        double aid = switch (aidLevel(1418)) {
            case 1 -> 200.0;
            case 2 -> 280.0;
            default -> 0.0;
        };
        return talentPrimary(TalentCode.ODD_GUARD) + aid + aura(Stat.ABN_GUARD);
    }

    /** Chủ dự án chốt 1500 (QUY ƯỚC Q82): Dị Phòng IV (800 điểm) giảm 34,8%. */
    private static final double ABNORMAL_GUARD_BASE = 1500.0;

    /** Phần ST khác thường còn phải chịu, giảm theo tỉ lệ như Thủ (TAB_Describe[4443]). */
    double getAbnormalTakenMultiplier() {
        return ABNORMAL_GUARD_BASE / (ABNORMAL_GUARD_BASE + Math.max(0.0, getAbnormalGuard()));
    }

    void setPvp(boolean pvp) { this.pvp = pvp; }

    /** Thuộc tính gốc tách riêng, cộng cùng chỗ với buff cùng loại. */
    private double innate(Stat stat) {
        double v = switch (stat) {
            case PHYS_DR -> extra.physReduction();
            case MAGIC_DR -> extra.magicReduction();
            case HEAL_RECV -> extra.healReceived();
            case CRIT_GUARD -> extra.critGuard();
            case ABN_GUARD -> extra.abnormalGuard();
            default -> 0.0;
        };
        if (!pvp) return v;
        return v + switch (stat) {
            case DMG -> extra.pvpDamage();
            case DR -> extra.pvpReduction();
            case CTRL_HIT -> extra.pvpControl();
            case CTRL_RES -> extra.pvpControlResist();
            case CRIT -> extra.pvpCrit();
            case CRIT_RES -> extra.pvpCritResist();
            default -> 0.0;
        };
    }

    private double aura(Stat stat) {
        double sum = innate(stat);
        for (PassiveAura a : passiveAuras.values()) sum += a.stats.getOrDefault(stat, 0.0) * a.stacks;
        for (Layer l : layers) sum += l.stats.getOrDefault(stat, 0.0) * l.stacks;
        return sum;
    }

    /** Gắn / làm mới hiệu ứng nội tại; trả về true nếu là hiệu ứng mới hoặc vừa thêm được tầng. */
    boolean putAura(String key, StatusEffectType show, int rounds, Map<Stat, Double> stats, int stackCap) {
        if (show != null && show.isBuff() && blocksBuff(buffTypeCode(show))) return false;
        PassiveAura a = passiveAuras.get(key);
        boolean grew = a == null || a.stacks < stackCap;
        if (a == null) {
            passiveAuras.put(key, a = new PassiveAura());
        } else if (grew) {
            a.stacks++;
        }
        a.show = show;
        a.rounds = rounds;
        a.stats = stats;
        return grew;
    }

    /** Kỹ năng trận của Thẻ Tarot, Máy Dẫn Lực, Thế Thân (TAB_Skill.id). */
    List<Integer> battleSkills() { return expansionSkills == null ? List.of() : expansionSkills.battleSkills(); }

    boolean markBattleSkillsOpened() { return !battleSkillsOpened && (battleSkillsOpened = true); }

    boolean lastAttackCrit() { return lastAttackCrit; }

    boolean hasFollowedUp(TalentCode code) { return followUpsThisTurn.contains(code); }

    private RunRelicKit relicKit;

    /** Vật phẩm của chặng (Chip Xeno, Di vật Mê Cung); null nếu không có. */
    RunRelicKit getRelicKit() { return relicKit; }

    void setRelicKit(RunRelicKit relicKit) { this.relicKit = relicKit; }

    AttackKind getAttackKind() { return attackKind; }

    void beginAttack(AttackKind kind) {
        attackKind = kind;
        lastCastKind = kind;
        castTargets.clear();
        hitDebuffs.clear();
        castDamage = 0L;
        castHits = 0;
        castSupportDamage = 0L;
        lastAttackCrit = false;
    }

    void endAttack() { attackKind = AttackKind.NONE; }

    boolean hasHitDebuffs(CombatUnit target) { return hitDebuffs.containsKey(target); }

    void putHitDebuffs(CombatUnit target, List<HeroPassiveEngine.HitDebuff> list) { hitDebuffs.put(target, list); }

    List<HeroPassiveEngine.HitDebuff> takeHitDebuffs(CombatUnit target) { return hitDebuffs.remove(target); }

    AttackKind getLastCastKind() { return lastCastKind; }

    /** Gọi trước khi trừ máu; phần vượt quá máu + khiên của mục tiêu không tính vào hồi HP. */
    void noteHit(CombatUnit target, long damage, boolean crit) {
        long effective = Math.min(damage, target.getCurrentHp() + target.getShield());
        if (crit) critDamageDealt += effective;
        if (attackKind == AttackKind.NONE) return;
        lastAttackCrit |= crit;
        if (target.getTemplate().role() == com.academy.arena.domain.enums.HeroRole.SUPPORT) castSupportDamage += effective;
        castTargets.add(target);
        castDamage += damage;
        castHits++;
    }

    Set<CombatUnit> getCastTargets() { return castTargets; }

    long getCastSupportDamage() { return castSupportDamage; }

    long drainCritDamage() {
        long d = critDamageDealt;
        critDamageDealt = 0L;
        return d;
    }

    void forceNextCrit() { forceCrit = true; }

    boolean consumeForcedCrit() {
        boolean f = forceCrit;
        forceCrit = false;
        return f;
    }

    int nextSkillCast() { return ++skillCasts; }

    long averageCastDamage() { return castHits == 0 ? 0L : castDamage / castHits; }

    void addActionDamage(long damage) { actionDamage += damage; }

    long drainActionDamage() {
        long d = actionDamage;
        actionDamage = 0L;
        return d;
    }

    boolean isFreyjaPending() { return freyjaPending; }

    void setFreyjaPending(boolean pending) { this.freyjaPending = pending; }

    /** Tử Vong Duyên Trì vừa hết mà vẫn còn nợ HP thì tử vong. */
    boolean settleDeathDelay() {
        if (hpDebt <= 0L || hasAura(DEATH_DELAY_KEY) || !isAlive()) return false;
        hpDebt = 0L;
        currentHp = 0L;
        return true;
    }

    boolean hasAura(String key) { return passiveAuras.containsKey(key); }

    boolean removeAura(String key) { return passiveAuras.remove(key) != null; }

    TreasureSuitKit getTreasureSuitKit() { return treasureSuitKit; }

    public void setTreasureSuitKit(TreasureSuitKit kit) { this.treasureSuitKit = kit; }

    void setTreasureBless(CombatUnit source, long amount) {
        this.treasureBlessSource = source;
        this.treasureBlessAmount = amount;
    }

    CombatUnit getTreasureBlessSource() { return treasureBlessSource; }

    long getTreasureBlessAmount() { return treasureBlessAmount; }

    public HeroPassiveKit getPassiveKit() { return passiveKit; }

    public void setPassiveKit(HeroPassiveKit passiveKit) { this.passiveKit = passiveKit; }

    HeroPassiveKit.Passive passive(int group) { return passiveKit == null ? null : passiveKit.get(group); }

    boolean markPassivesOpened() { return !passivesOpened && (passivesOpened = true); }

    boolean markPassiveRevive() { return !passiveReviveUsed && (passiveReviveUsed = true); }

    boolean markFirstSkill1() { return !firstSkill1Used && (firstSkill1Used = true); }

    /** Luffy — Haki Vũ Trang: mỗi đòn giảm cố định một lượng theo % HP tối đa. */
    long getFlatGuard() { return Math.round(maxHp * aura(Stat.FLAT_GUARD_HP)); }

    /** Mã tướng gốc suy từ model (sanim_<heroId><skin>), 0 nếu không phải tướng gốc. */
    long heroId() {
        String k = template.assetKey();
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("^sanim_(\\d{6,7})").matcher(k == null ? "" : k);
        return m.find() ? Long.parseLong(m.group(1).substring(0, 5)) : 0L;
    }

    public CurseKitSpec getCurseKit() { return curseKit; }

    public void setCurseKit(CurseKitSpec curseKit) { this.curseKit = curseKit; }

    public int getCurseStackCount() { return curseStacks.size(); }

    /** Gỡ toàn bộ lời nguyền đang có để kích nổ ngay. */
    public List<CurseStack> takeAllCurses() {
        List<CurseStack> taken = List.copyOf(curseStacks);
        removeStatus(StatusEffectType.CURSE);
        return taken;
    }

    /** Các tầng vừa hết hiệp sau {@link #tickStatusesEndOfRound()}, chờ engine cho bộc phát. */
    public List<CurseStack> drainExpiredCurses() {
        List<CurseStack> due = List.copyOf(expiredCurses);
        expiredCurses.clear();
        return due;
    }

    private void tickCurses() {
        for (var it = curseStacks.iterator(); it.hasNext(); ) {
            CurseStack stack = it.next();
            if (--stack.remainingTurns <= 0) {
                it.remove();
                expiredCurses.add(stack);
            }
        }
        if (curseStacks.isEmpty()) {
            statuses.remove(StatusEffectType.CURSE);
        }
    }

    /** Xóa ngẫu nhiên tối đa {@code count} loại debuff. */
    public List<StatusEffectType> cleanseRandomDebuffs(int count, Random rng) {
        return removeRandom(cleansableTypes(), count, rng);
    }

    /**
     * Inori (TAB_Effect 54514410): xóa 1 debuff không phải khống chế, trừ Lời nguyền.
     * Danh sách loại buff gốc cũng không có 38 (Cấm Trị Liệu).
     */
    public List<StatusEffectType> cleanseOneNonControlDebuffExceptCurse(Random rng) {
        return removeRandom(cleansableTypes().stream()
                .filter(t -> !t.isCrowdControl() && t != StatusEffectType.CURSE && t != StatusEffectType.HEAL_BLOCK)
                .toList(), 1, rng);
    }

    private List<StatusEffectType> removeRandom(List<StatusEffectType> candidates, int count, Random rng) {
        List<StatusEffectType> pool = new ArrayList<>(candidates);
        Collections.shuffle(pool, rng);
        List<StatusEffectType> removed = new ArrayList<>(pool.subList(0, Math.min(count, pool.size())));
        removed.forEach(this::cleanse);
        return removed;
    }

    public boolean hasAnyDebuff() {
        return statuses.keySet().stream().anyMatch(t -> !t.isBuff())
                || layers.stream().anyMatch(Layer::debuff)
                || passiveAuras.values().stream().anyMatch(a -> a.show != null && !a.show.isBuff());
    }

    /** Còn debuff thanh tẩy được; Lời Nguyền và các loại "không thể thanh tẩy" không tính. */
    public boolean hasCleansableDebuff() { return !cleansableTypes().isEmpty(); }

    private long lastHpDamageDealt = 0L;

    public long getLastHpDamageDealt() {
        return lastHpDamageDealt;
    }

    public long applyDamage(long rawDamage) {
        return applyDamage(rawDamage, false);
    }

    public long applyDamage(long rawDamage, boolean ignoreShield) {
        long remaining = Math.max(1L, rawDamage);
        for (Layer l : ignoreShield ? List.<Layer>of() : List.copyOf(layers)) {
            if (l.show != StatusEffectType.SHIELD || remaining <= 0L) continue;
            long absorbed = Math.min((long) l.value, remaining);
            l.value -= absorbed;
            remaining -= absorbed;
            if (l.value < 1.0) layers.remove(l);
        }
        long hpLoss = Math.min(currentHp, remaining);
        if (remaining > 0L && remaining >= currentHp && currentHp > 0L && hasAura(DEATH_DELAY_KEY)) {
            hpLoss = currentHp - 1L;
            hpDebt += remaining - hpLoss;
        }
        currentHp -= hpLoss;
        this.lastHpDamageDealt = hpLoss;
        return Math.max(1L, rawDamage);
    }

    public long heal(long amount) {
        if (!isAlive() || hasStatus(StatusEffectType.HEAL_BLOCK)) {
            return 0L;
        }
        double mult = 1.0 + talentPrimary(TalentCode.SACRED_MEND) + aura(Stat.HEAL_RECV) + healReceivedBonus;
        ActiveStatus healReduce = statuses.get(StatusEffectType.HEAL_REDUCE);
        if (healReduce != null) {
            mult *= Math.max(0.0, 1.0 - healReduce.getValue());
        }
        mult *= Math.max(0.0, 1.0 - modValue(StatusEffectType.HEAL_REDUCE) + absorbedHealReceived);
        long incoming = Math.max(0L, Math.round(amount * mult));
        long repaid = Math.min(hpDebt, incoming);
        hpDebt -= repaid;
        long gained = Math.min(maxHp - currentHp, incoming - repaid);
        currentHp += gained;
        return gained;
    }

    /** Mỗi lần tạo khiên là một lớp riêng (TAB_Buffer Type 32, CoexistType 2). */
    public boolean applyShield(long amount, int duration) {
        if (amount <= 0L || blocksBuff(typeCode(StatusEffectType.SHIELD))) return false;
        layers.add(new Layer(null, StatusEffectType.SHIELD, duration, amount, Map.of(), null));
        return true;
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value) {
        return applyStatus(type, duration, value, null);
    }

    /** Mất tác dụng vì miễn nhiễm, miễn khống chế, hoặc bị {Kháng} / {Triệt tiêu Debuff} chặn (tốn 1 lần chặn). */
    private boolean blocksDebuff(boolean control, int typeCode) {
        if (hasStatus(StatusEffectType.IMMUNITY)
                || control && (isTransformCcImmune() || hasStatus(StatusEffectType.CALM))) {
            return true;
        }
        return consumesBlock(StatusEffectType.NULLIFY, typeCode);
    }

    /** {Triệt tiêu} của thẻ Hamon (TAB_Buffer 1239110 / 1239120): nuốt lần lượt 1 / 2 buff nhận sau đó, buff không sinh hiệu lực. */
    private boolean blocksBuff(int typeCode) { return consumesBlock(StatusEffectType.BUFF_BLOCK, typeCode); }

    /** TAB_Effect Type 135 {số lần chặn, _, các TAB_Buffer.Type bị chặn...}. */
    private boolean consumesBlock(StatusEffectType shield, int typeCode) {
        if (typeCode == 0) return false;
        for (Layer l : layers) {
            if (l.show != shield || l.value < 1.0) continue;
            int[] params = l.def.effect(135).params();
            for (int i = 2; i < params.length; i++) {
                if (params[i] == typeCode) {
                    if (--l.value < 1.0) layers.remove(l);
                    return true;
                }
            }
        }
        return false;
    }

    /** TAB_Buffer.Type của buff gắn thẳng bằng trạng thái, chỉ dùng để xét {Triệt tiêu}. */
    private static int buffTypeCode(StatusEffectType type) {
        return switch (type) {
            case CTRL_RES_UP -> 34;
            case DEF_UP -> 40;
            case DMG_UP -> 43;
            case FLAME_SHIELD, KING_GUARD -> 45;
            case DODGE_UP -> 62;
            default -> typeCode(type);
        };
    }

    /** Gắn một thể buffer theo CoexistType của bản gốc. */
    boolean addLayer(Layer layer) {
        if (layer.debuff() && layer.show != null
                && blocksDebuff(layer.show.isCrowdControl(), layer.type())) {
            return false;
        }
        CombatScript.Buffer def = layer.def;
        // Buffer ẩn là phần cộng nội bộ của một đòn, người chơi không thấy nên không tính là buff nhận được (Q84)
        if (!layer.debuff() && def != null && def.visible() && blocksBuff(def.type())) {
            return false;
        }
        if (def != null) {
            switch (def.coexist()) {
                case 1 -> layers.removeIf(l -> l.def != null && l.def.id() == def.id());
                case 3, 6 -> layers.removeIf(l -> l.def != null && l.def.type() == def.type());
                case 5 -> {
                    Layer same = layers.stream().filter(l -> l.def != null && l.def.id() == def.id()).findFirst().orElse(null);
                    if (same != null) {
                        same.stacks = Math.min(Math.max(1, def.coexistValue()), same.stacks + 1);
                        same.rounds = layer.rounds;
                        return true;
                    }
                }
                default -> {
                    if (def.coexistValue() > 0) {
                        List<Layer> same = layers.stream().filter(l -> l.def != null && l.def.id() == def.id()).toList();
                        if (same.size() >= def.coexistValue()) layers.remove(same.get(0));
                    }
                }
            }
        }
        layers.add(layer);
        return true;
    }

    List<Layer> layers() { return layers; }

    void removeLayer(Layer layer) { layers.remove(layer); }

    /** Đang mang buffer thuộc TAB_Buffer.Type này. */
    boolean carriesType(int type) {
        return layers.stream().anyMatch(l -> l.type() == type)
                || statuses.keySet().stream().anyMatch(t -> typeCode(t) == type)
                || passiveAuras.values().stream().anyMatch(a -> typeCode(a.show) == type);
    }

    /** Số tầng của một trạng thái, kể cả ấn ký do nội tại gắn. */
    int stacksOf(int type) {
        int n = layers.stream().filter(l -> l.type() == type).mapToInt(l -> l.stacks).sum();
        for (PassiveAura a : passiveAuras.values()) if (typeCode(a.show) == type) n += a.stacks;
        return n;
    }

    /**
     * Số tầng debuff Flag 2 theo TAB_Buffer, dùng cho điều kiện chiêu của Orochi. Vẫn tính Lời Nguyền
     * theo bảng gốc dù Q85 không cho thanh tẩy.
     */
    int cleansableStacks() {
        int n = curseStacks.size();
        for (Map.Entry<StatusEffectType, ActiveStatus> e : statuses.entrySet()) {
            if (e.getKey() != StatusEffectType.CURSE && !e.getKey().isBuff() && !uncleansable(e.getKey())) n += e.getValue().getStacks();
        }
        for (Layer l : layers) if (l.cleansable()) n += l.stacks;
        return n;
    }

    /** TAB_Effect Type 52: gỡ mọi buffer thuộc loại này, kể cả loại không thể thanh tẩy. */
    int removeType(int type) {
        int before = layers.size() + statuses.size() + passiveAuras.size();
        layers.removeIf(l -> l.type() == type);
        for (StatusEffectType t : List.copyOf(statuses.keySet())) if (typeCode(t) == type) removeStatus(t);
        passiveAuras.values().removeIf(a -> typeCode(a.show) == type);
        return before - layers.size() - statuses.size() - passiveAuras.size();
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value, CombatUnit sourceUnit) {
        if (type == null) {
            return false;
        }
        if (!type.isBuff() && blocksDebuff(type.isCrowdControl(), typeCode(type))) {
            return false;
        }
        if (type == StatusEffectType.SHIELD) {
            return applyShield(Math.round(value), duration);
        }
        if (type.isBuff() && blocksBuff(buffTypeCode(type))) {
            return false;
        }
        if (type == StatusEffectType.CURSE) {
            // Mỗi lần dính là một tầng riêng: giữ nguyên giá trị, nguồn và số hiệp của các tầng cũ.
            curseStacks.add(new CurseStack(value, Math.max(1, duration), sourceUnit));
            statuses.putIfAbsent(type, new ActiveStatus(duration, value, sourceUnit));
            return true;
        }
        if (type.isDamageOverTime() && type != StatusEffectType.INNER_BLEED) {
            // TAB_Buffer Type 21 / 46, CoexistType 2: mỗi lần dính là một thể riêng, đếm hiệp riêng
            layers.add(new Layer(null, type, duration, value, Map.of(), sourceUnit));
            return true;
        }
        ActiveStatus cur = statuses.get(type);
        if (cur != null && cur.getValue() == 0.0 && timedMods.stream().anyMatch(m -> m.type == type)) {
            cur = null; // chỉ là dấu hiển thị của addTimedMod, không kéo dài trạng thái mới
        }
        if (type == StatusEffectType.GOD_SLAYER_MARK && cur != null) {
            cur.stacks = Math.min(10, cur.stacks + 1); // TAB_Buffer 14511431: CoexistType 5, CoexistValue 10
            return true;
        }
        if (type == StatusEffectType.CRIT_RES_DRAIN && cur != null) {
            cur.stacks = Math.min(5, cur.stacks + 1); // TAB_Skill 415123: tối đa bị hấp thu 5 lần
            return true;
        }
        if (cur != null) {
            // Không hạ cấp giá trị mạnh hơn hoặc rút ngắn thời gian của buff/debuff đang tồn tại
            cur.remainingTurns = Math.max(cur.remainingTurns, duration);
            if (sourceUnit != null && (cur.sourceUnit == null || !cur.sourceUnit.isAlive() || value >= cur.value)) {
                cur.sourceUnit = sourceUnit;
            }
            cur.value = Math.max(cur.value, value);
            return true;
        }
        statuses.put(type, new ActiveStatus(duration, value, sourceUnit));
        return true;
    }

    /** Nội Thương của DIO (TAB_Buffer.Flag 0) không thể thanh tẩy; của Akuma (Flag 2) thì được. */
    private boolean uncleansable(StatusEffectType type) {
        if (type != StatusEffectType.INNER_BLEED) return type.isUncleansable();
        CombatUnit source = statuses.get(type).getSourceUnit();
        return source != null && source.passive(625044) != null;
    }

    private List<StatusEffectType> cleansableTypes() {
        Set<StatusEffectType> types = EnumSet.noneOf(StatusEffectType.class);
        for (StatusEffectType t : statuses.keySet()) if (!t.isBuff() && !uncleansable(t)) types.add(t);
        for (Layer l : layers) if (l.show != null && l.cleansable()) types.add(l.show);
        return List.copyOf(types);
    }

    /** Gỡ phần thanh tẩy được của một loại debuff; thể "không thể thanh tẩy" vẫn còn. */
    private void cleanse(StatusEffectType type) {
        layers.removeIf(l -> l.show == type && l.cleansable());
        removeLegacy(type);
    }

    public List<StatusEffectType> cleanseDebuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        List<StatusEffectType> debuffs = cleansableTypes().stream()
                .sorted((a, b) -> Boolean.compare(b.isCrowdControl(), a.isCrowdControl()))
                .toList();
        for (StatusEffectType t : debuffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            cleanse(t);
            removed.add(t);
        }
        return removed;
    }

    public List<StatusEffectType> dispelBuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        // Mọi buffer Khiên (TAB_Buffer.Type 32) có Flag 0: không thể xua tan
        Set<StatusEffectType> buffs = EnumSet.noneOf(StatusEffectType.class);
        for (StatusEffectType t : statuses.keySet()) if (t.isBuff() && t != StatusEffectType.SHIELD) buffs.add(t);
        for (Layer l : layers) if (l.show != null && l.dispellable()) buffs.add(l.show);
        for (StatusEffectType t : buffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            layers.removeIf(l -> l.show == t && l.dispellable());
            removeLegacy(t);
            removed.add(t);
        }
        return removed;
    }

    public boolean hasStatus(StatusEffectType type) {
        return statuses.containsKey(type) || layers.stream().anyMatch(l -> l.show == type);
    }

    public boolean removeStatus(StatusEffectType type) {
        if (type == null) return false;
        return layers.removeIf(l -> l.show == type) | removeLegacy(type);
    }

    private boolean removeLegacy(StatusEffectType type) {
        clearMods(type);
        if (type == StatusEffectType.CURSE) {
            curseStacks.clear();
        }
        return statuses.remove(type) != null;
    }

    public int countDebuffs() {
        Set<StatusEffectType> types = EnumSet.noneOf(StatusEffectType.class);
        for (StatusEffectType t : statuses.keySet()) if (!t.isBuff()) types.add(t);
        for (Layer l : layers) if (l.show != null && l.debuff()) types.add(l.show);
        return types.size();
    }

    public ActiveStatus getStatus(StatusEffectType type) {
        ActiveStatus legacy = statuses.get(type);
        List<Layer> same = layers.stream().filter(l -> l.show == type).toList();
        if (same.isEmpty()) return legacy;
        ActiveStatus view = new ActiveStatus(0, 0.0, null);
        double strongest = -1.0;
        int stacks = 0;
        for (Layer l : same) {
            double v = l.value != 0.0 ? l.value : l.stats.values().stream().mapToDouble(Math::abs).max().orElse(0.0);
            view.value += v * l.stacks;
            view.remainingTurns = Math.max(view.remainingTurns, l.rounds);
            stacks += l.stacks;
            if (v > strongest) {
                strongest = v;
                view.sourceUnit = l.source;
            }
        }
        if (type.isDamageOverTime()) view.value /= stacks;
        if (legacy != null) {
            view.value += legacy.value * legacy.stacks;
            view.remainingTurns = Math.max(view.remainingTurns, legacy.remainingTurns);
            stacks += legacy.stacks;
        }
        view.stacks = stacks;
        return view;
    }

    /** Cuối hiệp: trừ 1 hiệp cho mọi hiệu ứng, bất kể đơn vị đã hành động hay chưa. */
    public void tickStatusesEndOfRound() {
        tickCurses();
        tickTimedMods();
        statuses.entrySet().removeIf(e -> e.getKey() != StatusEffectType.CURSE && --e.getValue().remainingTurns <= 0);
        for (TimedMod m : timedMods) {
            statuses.putIfAbsent(m.type, new ActiveStatus(m.turns, 0.0));
        }
        layers.removeIf(l -> l.rounds < WHOLE_BATTLE_ROUNDS && --l.rounds <= 0);
        talentAuras.replaceAll((k, v) -> v - 1);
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

    /** Trạng thái gửi cho FE; Lời nguyền lặp lại theo số tầng để HUD hiện số tầng như Hero.lua (Text_lv). */
    public List<StatusEffectType> activeStatusList() {
        List<StatusEffectType> list = new ArrayList<>(statuses.keySet());
        // Kết Giới Linh Hồn là hào quang toàn đội: còn 1 đồng đội mang thì cả đội vẫn bị chia ST, nên cả đội cùng hiện
        if (isAlive() && !hasStatus(StatusEffectType.DAMAGE_SHARE)
                && team.stream().anyMatch(u -> u != this && u.isAlive() && u.hasStatus(StatusEffectType.DAMAGE_SHARE))) {
            list.add(StatusEffectType.DAMAGE_SHARE);
        }
        for (int i = 1; i < curseStacks.size(); i++) {
            list.add(StatusEffectType.CURSE);
        }
        for (Layer l : layers) {
            for (int i = 0; l.show != null && i < l.stacks; i++) list.add(l.show);
        }
        for (int i = 0; isAlive() && i < apostleMarkStacks; i++) list.add(StatusEffectType.APOSTLE_MARK);
        ActiveStatus slayer = statuses.get(StatusEffectType.GOD_SLAYER_MARK);
        for (int i = 1; slayer != null && i < slayer.getStacks(); i++) list.add(StatusEffectType.GOD_SLAYER_MARK);
        for (PassiveAura a : passiveAuras.values()) {
            for (int i = 0; a.show != null && i < a.stacks; i++) list.add(a.show);
        }
        // Gojo — Lục Nhãn (TAB_Buffer 52517331 / 52517332): 5 tầng Miễn S.Thương, tối đa 3 tầng Tăng Công
        for (int i = 0; sixEyesDrTurns > 0 && sixEyesDrTotal > 0.0 && i < 5; i++) list.add(StatusEffectType.DAMAGE_REDUCTION);
        for (int i = 0; i < sixEyesAtkStacks; i++) list.add(StatusEffectType.ATK_UP);
        if (isAlive()) addFormStatuses(list);
        // Gojo, Vũ Khí Độc Quyền Bậc 2 (152517211 / 152517212): biểu tượng nằm trên tướng bị hấp thu
        if (absorbedControl < 0.0) list.add(StatusEffectType.CTRL_ABSORB);
        if (absorbedHealReceived < 0.0) list.add(StatusEffectType.HEAL_ABSORB);
        return list;
    }

    /** Buff của dạng biến hình: chỉ số nằm ở transformKit, đây chỉ là biểu tượng theo TAB_Buffer. */
    private void addFormStatuses(List<StatusEffectType> list) {
        if (transformKit == null) return;
        for (int i = 0; astaCritAtkTurns > 0 && i < astaCritAtkStacks; i++) list.add(StatusEffectType.ATK_UP);
        for (int i = 0; astaDevilDmgTurns > 0 && i < astaDevilDmgStacks; i++) list.add(StatusEffectType.PHYS_DMG_UP);
        if (!transformKit.unlocked()) return;
        if (transformKit.kind() == TransformKind.OROCHI_DUAL_FORM) {
            list.add(transformed ? StatusEffectType.FORM_AFTER : StatusEffectType.FORM_BEFORE);
        } else if (transformed && transformKit.kind() == TransformKind.GOKU_SUPER_SAIYAN) {
            list.addAll(List.of(StatusEffectType.SUPER_ARMOR, StatusEffectType.ATK_UP, StatusEffectType.DMG_UP, StatusEffectType.DAMAGE_REDUCTION));
        }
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
                getShield(),
                template.assetKey(),
                template.primaryColor(),
                template.accentColor(),
                expansionSkills == null ? 0 : expansionSkills.aidRound()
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
        return passive2Unlocked && !hasStatus(StatusEffectType.SEAL);
    }

    public int getSkillLevel() {
        return skillLevel;
    }

    public int getRampingAtkStacks() {
        return rampingAtkStacks;
    }

    public long getShield() {
        double sum = 0.0;
        for (Layer l : layers) if (l.show == StatusEffectType.SHIELD) sum += l.value;
        return (long) sum;
    }

    /** Lực chiến hiển thị sau khi chế độ chỉnh chỉ số của đơn vị. */
    void setCombatPower(long combatPower) { this.combatPower = combatPower; }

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

    public double getReliefTeamAtkPct() {
        return reliefTeamAtkPct;
    }

    public void setReliefTeamAtkPct(double reliefTeamAtkPct) {
        this.reliefTeamAtkPct = Math.max(0.0, reliefTeamAtkPct);
    }

    public void setEntrySpdPct(double entrySpdPct) {
        this.entrySpdPct = Math.max(0.0, entrySpdPct);
    }

    /** Trạng thái mang từ trận trước sang (Khiêu Chiến Giới Hạn, Mê Cung…): % HP còn lại và lượt hồi chiêu. */
    public void carryIn(double hpPct, int cd1, int cd2) {
        this.currentHp = Math.max(0L, Math.min(maxHp, (long) Math.ceil(maxHp * hpPct)));
        setSkill1Cd(cd1);
        setSkill2Cd(cd2);
    }

    /**
     * Buff cả chặng của chế độ, cộng vào chỉ số gốc trước trận. attr là mã TAB_Attribute: 2 HP, 3 Công, 4 Thủ, 5 Tốc độ (nhân %),
     * còn lại cộng thẳng: 102 bạo kích, 103 kháng bạo, 104 né, 105 chính xác, 106 bạo thương, 107 khống chế, 108 kháng khống,
     * 109 tăng sát thương, 110 miễn giảm sát thương, 111 trị liệu, 112 được trị liệu.
     */
    public void boostStat(int attr, double v) {
        switch (attr) {
            case 2 -> {
                double pct = maxHp > 0 ? (double) currentHp / maxHp : 1.0;
                maxHp = Math.max(1L, Math.round(maxHp * (1.0 + v)));
                currentHp = Math.min(maxHp, (long) Math.ceil(maxHp * pct));
            }
            case 3 -> baseAtk = Math.max(1L, Math.round(baseAtk * (1.0 + v)));
            case 4 -> baseDef = Math.max(0L, Math.round(baseDef * (1.0 + v)));
            case 5 -> spd = (int) Math.max(1L, Math.round(spd * (1.0 + v)));
            case 102 -> critRate += v;
            case 103 -> critResist += v;
            case 104 -> dodge += v;
            case 105 -> accuracy += v;
            case 106 -> critDamage += v;
            case 107 -> effectHit += v;
            case 108 -> effectResist += v;
            case 109 -> damageBonus += v;
            case 110 -> damageReduction += v;
            case 111 -> healBonus += v;
            case 112 -> healReceivedBonus += v;
            default -> throw new IllegalArgumentException("Chưa hỗ trợ thuộc tính " + attr);
        }
    }

    public void setFieldAtkPct(double fieldAtkPct) { this.fieldAtkPct = fieldAtkPct; }

    public double getFieldAtkPct() { return fieldAtkPct; }

    public void setFactionSlayer(Faction faction, double pct) {
        this.slayerFaction = faction;
        this.slayerPct = pct;
    }

    /** % sát thương cộng thêm khi đánh đúng hệ (TAB_Skill 12511..12551 của Boss Hỗn Loạn). */
    public double slayerBonusAgainst(CombatUnit target) {
        return slayerFaction != null && target.getTemplate().faction() == slayerFaction ? slayerPct : 0.0;
    }

    public void setOpeningBuff(OpeningBuff openingBuff) {
        this.openingBuff = openingBuff == null ? OpeningBuff.NONE : openingBuff;
    }

    /** Tạo bản sao đơn vị đứng phía địch (id {@code E_<slot>}, giữ nguyên toàn bộ chỉ số & kỹ năng). */
    public CombatUnit asEnemyCopy() {
        HeroStatsDto stats = new HeroStatsDto(
                maxHp, baseAtk, baseDef, spd, critRate,
                critResist, critDamage, accuracy, dodge, armorPierce,
                damageBonus, damageReduction, effectHit, effectResist, lifeSteal, healBonus,
                combatPower, extra
        );
        CombatUnit copy = new CombatUnit(
                reinforcement ? "E_RELIEF" : "E_" + slotIndex, false, slotIndex, template,
                level, passive2Unlocked ? 2 : 1, skillLevel, boss,
                stats, talents, talentsAppliedToStats, magicDamage
        );
        copy.setGojoKit(gojoKit);
        copy.setThorAssistSpec(thorAssistSpec);
        copy.setCurseKit(curseKit);
        copy.setSkillExtras(skillExtras);
        copy.setPassiveKit(passiveKit);
        copy.setTreasureSuitKit(treasureSuitKit);
        copy.setExpansionSkills(expansionSkills);
        copy.setSoulBarrierExpireHealPct(soulBarrierExpireHealPct);
        copy.setTransformKit(transformKit);
        copy.setPassiveCounterChance(passiveCounterChance);
        copy.setReinforcement(reinforcement);
        copy.setReliefTeamAtkPct(getReliefTeamAtkPct());
        copy.setFieldAtkPct(fieldAtkPct);
        copy.setPvp(pvp);
        copy.healReceivedBonus = healReceivedBonus;
        return copy;
    }
}
