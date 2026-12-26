package com.academy.arena.service;

import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Phần "Khi thi triển {kỹ năng}..." của Vũ Khí Độc Quyền (TAB_ExclusiveGrade.u_Skill → TAB_Skill 1xxxxxxx).
 * Phần thuộc tính (u_Attribute) nằm trong original-hero-expansions.json và cộng ở OriginalHeroExpansionService.
 * Số liệu theo s_AttDes / s_Describe; mã trong ngoặc của từng dòng là TAB_Skill.id.
 */
public final class ExclusiveSkillCatalog {

    private ExclusiveSkillCatalog() { }

    /** Nhóm nhận trạng thái kèm theo sau khi thi triển. */
    public enum Receiver { HIT_TARGET, SELF, ALL_ALLIES, ALLIES_NOT_FIGHTER, TOP_ATK_ALLY, BACK_ROW_ALLIES }

    /** Nội tại thường trực, không gắn với một lần thi triển. */
    public enum Passive {
        OPENING_GUARD, BLEED_ATTACKER, SLUGGISH_IMMUNE, OPENING_ATK_DOWN, ABSORB_AURA, LIFE_STEAL_20, MARK_ALWAYS,
        CRIT_WITH_POWER_TALENT, HEAL_TO_PHYSICAL, TRANSFORM_HEAL, EXTRA_ATTACK_UP, BATTLE_DEF_5, BATTLE_DEF_5_HIDDEN
    }

    /**
     * @param value    giá trị phần trăm; riêng SPD_UP là điểm tốc độ
     * @param stackCap số tầng cộng dồn tối đa (1 = không cộng dồn)
     */
    public record Grant(Receiver receiver, StatusEffectType type, double chance, double value, int turns, int stackCap) { }

    /** Hiệu quả áp cho một ô kỹ năng (kỹ năng 1 hoặc tuyệt kỹ). */
    public static final class CastEffect {
        double coefficient;
        double crit;
        double critDamage;
        double control;
        double heal;
        double damage;
        double damageVsShield;
        double pierce;
        double atkFromMaxHp;
        double drain;
        double effectChance;
        double selfHealMaxHp;
        double targetHealSelfMaxHp;
        double killHealMaxHp;
        double lowestTwoHealAtk;
        double talentChance;
        int extraTargets;
        int mikasaMarks;
        int cleanseTargets;
        boolean ignoreShield;
        /** Hades Bậc 4: {Không Gian Tử Vong} không còn khiến bản thân {Suy yếu}. */
        boolean noSelfStun;
        boolean onlyTransformed;
        TalentCode requiredTalent;
        SkillTargetType target;
        /** TAB_Effect Type 125 {nhóm kỹ năng, $op cũ, $op mới}: đổi nhóm mục tiêu của một bước trong kịch bản. */
        int swapFrom;
        int swapTo;
        final List<Grant> grants = new ArrayList<>();

        CastEffect coefficient(double v) { coefficient = v; return this; }
        CastEffect crit(double v) { crit = v; return this; }
        CastEffect critDamage(double v) { critDamage = v; return this; }
        CastEffect control(double v) { control = v; return this; }
        CastEffect heal(double v) { heal = v; return this; }
        CastEffect damage(double v) { damage = v; return this; }
        CastEffect damageVsShield(double v) { damageVsShield = v; return this; }
        CastEffect pierce(double v) { pierce = v; return this; }
        CastEffect atkFromMaxHp(double v) { atkFromMaxHp = v; return this; }
        CastEffect drain(double v) { drain = v; return this; }
        CastEffect effectChance(double v) { effectChance = v; return this; }
        CastEffect selfHealMaxHp(double v) { selfHealMaxHp = v; return this; }
        CastEffect targetHealSelfMaxHp(double v) { targetHealSelfMaxHp = v; return this; }
        CastEffect killHealMaxHp(double v) { killHealMaxHp = v; return this; }
        CastEffect lowestTwoHealAtk(double v) { lowestTwoHealAtk = v; return this; }
        CastEffect talentChance(double v) { talentChance = v; return this; }
        CastEffect extraTargets(int v) { extraTargets = v; return this; }
        CastEffect mikasaMarks(int v) { mikasaMarks = v; return this; }
        CastEffect cleanseTargets(int v) { cleanseTargets = v; return this; }
        CastEffect ignoreShield() { ignoreShield = true; return this; }
        CastEffect noSelfStun() { noSelfStun = true; return this; }
        CastEffect onlyTransformed() { onlyTransformed = true; return this; }
        CastEffect requires(TalentCode v) { requiredTalent = v; return this; }
        CastEffect target(SkillTargetType v) { target = v; return this; }
        CastEffect swapTargets(int from, int to) { swapFrom = from; swapTo = to; return this; }
        CastEffect grant(Receiver r, StatusEffectType t, double value, int turns) { return grant(r, t, 1.0, value, turns); }
        CastEffect grant(Receiver r, StatusEffectType t, double chance, double value, int turns) {
            grants.add(new Grant(r, t, chance, value, turns, 1));
            return this;
        }
        CastEffect stacking(Receiver r, StatusEffectType t, double value, int turns, int cap) {
            grants.add(new Grant(r, t, 1.0, value, turns, cap));
            return this;
        }
    }

    private static final Map<Integer, CastEffect> SKILL_1 = new HashMap<>();
    private static final Map<Integer, CastEffect> ULTIMATE = new HashMap<>();
    private static final Map<Integer, Set<Passive>> PASSIVES = new HashMap<>();

    private static CastEffect s1(int id) { return SKILL_1.computeIfAbsent(id, k -> new CastEffect()); }

    private static CastEffect ult(int id) { return ULTIMATE.computeIfAbsent(id, k -> new CastEffect()); }

    private static void passive(int id, Passive... p) { PASSIVES.put(id, EnumSet.copyOf(List.of(p))); }

    static {
        // Mikasa
        s1(11151221).mikasaMarks(2);
        passive(11151231, Passive.OPENING_GUARD);
        ult(11151241).drain(0.25);
        // Saitama
        s1(11151421).coefficient(0.15);
        ult(11151441).grant(Receiver.HIT_TARGET, StatusEffectType.STUN, 0.30, 0.0, 2);
        // Miku
        s1(11451021).grant(Receiver.ALL_ALLIES, StatusEffectType.ACC_UP, 0.15, 2);
        ult(11451041).grant(Receiver.TOP_ATK_ALLY, StatusEffectType.DAMAGE_REDUCTION, 0.20, 2);
        // Ayanami Rei: tốc độ +70 (2 lượt) và Công +25% (1 lượt) của chiêu áp cho toàn đội
        s1(11451121).grant(Receiver.ALL_ALLIES, StatusEffectType.SPD_UP, 70, 2)
                .grant(Receiver.ALL_ALLIES, StatusEffectType.ATK_UP, 0.25, 1);
        ult(11451141).heal(0.15);
        // Ichigo
        s1(12151221).stacking(Receiver.SELF, StatusEffectType.CRIT_UP, 0.10, 3, 3);
        ult(12151241).drain(0.10);
        // Shana
        s1(12251521).damageVsShield(0.20);
        ult(12251541).extraTargets(1);
        // Esdese
        s1(12251621).grant(Receiver.HIT_TARGET, StatusEffectType.GUARD_DOWN, 0.60, 0.10, 2);
        ult(12251641).effectChance(0.10);
        // Jotaro
        s1(12350921).grant(Receiver.HIT_TARGET, StatusEffectType.PHYS_GUARD_DOWN, 0.10, 2);
        ult(12350941).selfHealMaxHp(0.10).targetHealSelfMaxHp(0.10);
        // Rem
        s1(12451121).extraTargets(1);
        ult(12451141).grant(Receiver.TOP_ATK_ALLY, StatusEffectType.DAMAGE_REDUCTION, 0.20, 2);
        // Akame
        s1(13151021).coefficient(0.30);
        ult(13151041).drain(0.15);
        // Asuna
        s1(13151421).coefficient(0.20).target(SkillTargetType.RANDOM_3);
        passive(13151431, Passive.BLEED_ATTACKER);
        // Akuma
        s1(13350821).grant(Receiver.HIT_TARGET, StatusEffectType.INNER_BLEED, 0.80, 0.07, 1);
        s1(13350841).target(SkillTargetType.MOST_CROWDED_ROW);
        // Tsunade
        s1(13450921).coefficient(0.20).target(SkillTargetType.ALL_ENEMIES);
        ult(13450941).grant(Receiver.ALL_ALLIES, StatusEffectType.CRIT_UP, 0.10, 2);
        // Ishtar
        s1(14151221).coefficient(0.10).effectChance(0.10);
        ult(14151241).crit(0.20);
        // Gilgamesh
        s1(14250221).grant(Receiver.HIT_TARGET, StatusEffectType.SILENCE, 0.10, 0.0, 2);
        ult(14250241).crit(0.20);
        // Kurumi
        s1(14250921).coefficient(0.30);
        ult(14250941).coefficient(0.10);
        // Mikoto
        s1(14251021).coefficient(0.10).effectChance(0.20);
        ult(14251041).coefficient(0.10).control(0.10);
        // Saber
        passive(14350341, Passive.EXTRA_ATTACK_UP);
        s1(14350321).coefficient(0.30);
        // Thor
        s1(14351321).effectChance(0.20);
        passive(14351341, Passive.SLUGGISH_IMMUNE);
        // Belldandy
        s1(14450621).target(SkillTargetType.ALL_ALLIES)
                .grant(Receiver.ALLIES_NOT_FIGHTER, StatusEffectType.CRIT_UP, 0.10, 2);
        ult(14450641).grant(Receiver.ALL_ALLIES, StatusEffectType.PHYS_GUARD_UP, 0.10, 2);
        // Madoka
        s1(14450821).grant(Receiver.ALL_ALLIES, StatusEffectType.ATK_UP, 0.10, 2);
        ult(14450841).grant(Receiver.TOP_ATK_ALLY, StatusEffectType.DAMAGE_REDUCTION, 0.20, 2);
        // Songoku (Bậc 2 xem skill1ExtraCurseChance)
        s1(15150241).onlyTransformed().target(SkillTargetType.MOST_CROWDED_ROW);
        passive(15150241, Passive.TRANSFORM_HEAL);
        // Hades
        s1(15150721).target(SkillTargetType.RANDOM_3);
        passive(15150731, Passive.BATTLE_DEF_5);
        ult(15150741).drain(0.25).noSelfStun();
        // Beerus
        s1(15150821).coefficient(0.15);
        passive(15150831, Passive.BATTLE_DEF_5);
        ult(15150841).crit(0.20);
        // Sesshomaru
        s1(15150921).coefficient(0.10).requires(TalentCode.ARMOR_PIERCE);
        ult(15150941).damage(0.20);
        // Meliodas, Ainz (Bậc 2 của Meliodas / Orochi xem skill1ExtraCurseChance)
        ult(15250141).crit(0.20);
        s1(15251121).grant(Receiver.HIT_TARGET, StatusEffectType.GUARD_DOWN, 0.10, 2)
                .grant(Receiver.HIT_TARGET, StatusEffectType.ATK_DOWN, 0.10, 2);
        ult(15251141).crit(0.20);
        // Menethil
        s1(15350521).grant(Receiver.HIT_TARGET, StatusEffectType.DEF_DOWN, 0.40, 2);
        ult(15350541).effectChance(0.05);
        // Homura
        s1(15450621).target(SkillTargetType.RANDOM_3).ignoreShield();
        passive(15450641, Passive.OPENING_ATK_DOWN);
        // Inori
        s1(15451421).grant(Receiver.ALL_ALLIES, StatusEffectType.ACC_UP, 0.15, 2);
        ult(15451441).grant(Receiver.ALL_ALLIES, StatusEffectType.DAMAGE_REDUCTION, 0.05, 2);
        // Rimuru
        s1(16350121).pierce(0.30);
        ult(16350141).atkFromMaxHp(0.02);
        // Iori
        s1(15151521).coefficient(0.15);
        ult(15151541).critDamage(0.30);
        // Kirito
        s1(13151721).coefficient(0.15);
        passive(13151731, Passive.BATTLE_DEF_5_HIDDEN);
        ult(13151741).killHealMaxHp(0.15);
        // Athena
        s1(14450721).grant(Receiver.HIT_TARGET, StatusEffectType.HEAL_REDUCE, 0.10, 2);
        ult(14450741).grant(Receiver.ALL_ALLIES, StatusEffectType.DAMAGE_REDUCTION, 0.05, 2);
        // Tohka
        s1(14151421).grant(Receiver.SELF, StatusEffectType.CRIT_UP, 0.10, 2);
        passive(14151431, Passive.BATTLE_DEF_5_HIDDEN);
        ult(14151441).coefficient(0.15);
        // Sasuke: miễn vật lý + miễn ma pháp 10%
        s1(15351621).grant(Receiver.SELF, StatusEffectType.DAMAGE_REDUCTION, 0.10, 2);
        ult(15351641).drain(0.25).cleanseTargets(3);
        // Kaguya
        s1(16450221).grant(Receiver.ALL_ALLIES, StatusEffectType.CRIT_UP, 0.10, 2)
                .grant(Receiver.ALL_ALLIES, StatusEffectType.DAMAGE_REDUCTION, 0.10, 2);
        ult(16450241).lowestTwoHealAtk(1.0).grant(Receiver.ALL_ALLIES, StatusEffectType.ATK_UP, 0.10, 2);
        // Lelouch
        s1(14251521).grant(Receiver.HIT_TARGET, StatusEffectType.PROVOKED, 0.25, 0.0, 1);
        // Gojo
        passive(15251721, Passive.ABSORB_AURA);
        passive(15251741, Passive.LIFE_STEAL_20);
        // Yhwach
        s1(16150321).coefficient(0.10).effectChance(0.10);
        ult(16150341).drain(0.25);
        // Orihime: TAB_Effect[144516210] {445161, 38, 40}, cùng một buff bạo của chiêu mở từ 1 lên 3 đồng đội công cao nhất
        s1(14451621).swapTargets(38, 40);
        passive(14451641, Passive.HEAL_TO_PHYSICAL);
        // Bayonetta
        s1(15451821).grant(Receiver.HIT_TARGET, StatusEffectType.ATK_DOWN, 0.10, 2);
        ult(15451841).grant(Receiver.BACK_ROW_ALLIES, StatusEffectType.ATK_UP, 0.10, 2);
        // Asuka
        s1(14351721).grant(Receiver.TOP_ATK_ALLY, StatusEffectType.CRIT_UP, 0.10, 3)
                .grant(Receiver.TOP_ATK_ALLY, StatusEffectType.DAMAGE_REDUCTION, 0.10, 3);
        passive(14351741, Passive.MARK_ALWAYS, Passive.SLUGGISH_IMMUNE);
        // DIO
        ult(16250441).talentChance(0.15);
        s1(16250421).effectChance(0.10).grant(Receiver.SELF, StatusEffectType.DAMAGE_REDUCTION, 0.10, 2);
        // Naruto
        s1(15151821).grant(Receiver.SELF, StatusEffectType.CRIT_UP, 0.10, 3);
        ult(15151841).coefficient(0.10);
        // Asta
        s1(15151921).crit(0.15);
        passive(15151941, Passive.CRIT_WITH_POWER_TALENT);
        // Luffy
        s1(14151821).coefficient(0.10).target(SkillTargetType.HIGHEST_ATK_ENEMIES_3);
        ult(14151841).ignoreShield().damage(0.10);
    }

    /** Các bậc đang mở cùng tác động một ô kỹ năng (Akuma Bậc 2 + 4) được gộp lại. */
    public static CastEffect castEffect(List<Integer> skillIds, boolean ultimate) {
        CastEffect merged = null;
        for (Integer id : skillIds) {
            CastEffect e = (ultimate ? ULTIMATE : SKILL_1).get(id);
            if (e == null) continue;
            if (merged == null) {
                merged = e;
                continue;
            }
            CastEffect both = new CastEffect();
            for (CastEffect part : List.of(merged, e)) {
                both.coefficient += part.coefficient;
                both.crit += part.crit;
                both.effectChance += part.effectChance;
                both.drain += part.drain;
                both.extraTargets += part.extraTargets;
                if (part.target != null) both.target = part.target;
                if (part.swapFrom != 0) both.swapTargets(part.swapFrom, part.swapTo);
                both.grants.addAll(part.grants);
            }
            merged = both;
        }
        return merged;
    }

    public static Set<Passive> passives(List<Integer> skillIds) {
        Set<Passive> out = EnumSet.noneOf(Passive.class);
        for (Integer id : skillIds) {
            out.addAll(PASSIVES.getOrDefault(id, Set.of()));
        }
        return out;
    }

    public static boolean isDefined(int skillId) {
        return SKILL_1.containsKey(skillId) || ULTIMATE.containsKey(skillId) || PASSIVES.containsKey(skillId);
    }
}
