package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.StatusEffectType;

import java.util.ArrayList;
import java.util.List;

/**
 * Phần tác dụng của một kỹ năng chủ động gốc mà các ô đơn của {@link SkillDefinition} không diễn tả được:
 * nhiều hiệu ứng cùng lúc, tăng chỉ số chỉ trong lần tấn công này, điều kiện theo mục tiêu, truy kích khi hạ gục...
 * Dựng từ mô tả của cấp đang mở trong ActiveSkillBook; CombatEngineService chỉ đọc.
 */
public final class ActiveSkillKit {

    /** Điều kiện xét trên mục tiêu của đòn (hoặc người nhận buff). */
    public enum When {
        ALWAYS, HP_BELOW, HP_ABOVE, SLOWER, FIGHTER, ATTACKER, GUARDIAN, MAGE, TANK, SUPPORT,
        LOSING_HP, NOT_LOSING_HP, DEBUFFED, STUNNED, SLOWED, BURNING, ARMOR_BROKEN
    }

    public record Cond(When when, double value) {
        public static final Cond ALWAYS = new Cond(When.ALWAYS, 0.0);
    }

    /** Chỉ số tăng riêng cho lần tấn công đang tung (TAB_Buffer LastTime 1, u_OverValue {5}). */
    public enum BoostType { DAMAGE, DAMAGE_PER_DEBUFF, CRIT, CRIT_DAMAGE, PIERCE, ACCURACY, FORCE_CRIT }

    public record Boost(BoostType type, double value, Cond cond) { }

    /** Người nhận hiệu ứng kèm theo. HIT = từng mục tiêu của chiêu (kể cả đồng đội khi là chiêu hỗ trợ). */
    public enum To {
        HIT, HIT_AND_SELF, SELF, ALL_ALLIES, OTHER_ALLIES, RANDOM_OTHER_ALLIES_2, DEMON_ALLIES, FRONT_ROW_ALLIES,
        LOWEST_HP_ALLY, LOWEST_HP_ALLIES_3, TOP_ATK_ALLY, TOP_ATK_ALLIES_3, SLOWEST_ALLY, SLOWEST_ALLIES_2,
        LOWEST_HP_ENEMY, RANDOM_ENEMIES_3
    }

    /**
     * @param value      phần trăm; ST mất HP tính theo lực công; TRÚNG ĐỘC là trần theo bội số lực công; SPD_UP là điểm tốc độ
     * @param condChance tỉ lệ dùng thay {@code chance} khi mục tiêu thỏa {@code cond}
     * @param linked     cùng một lần gieo tỉ lệ với hiệu ứng đứng trước
     * @param rolls      số nhịp đánh, mỗi nhịp gieo tỉ lệ riêng
     * @param sticky     không thể thanh tẩy
     */
    public record Rider(To to, StatusEffectType type, double chance, double value, double value2, int turns,
                        Cond cond, double condChance, boolean linked, int rolls, boolean sticky) { }

    /** Sát thương thực theo % HP tối đa của mục tiêu, không quá {@code capAtk} lần lực công. */
    public record MaxHpHit(double pct, double capAtk, Cond cond, boolean perDispel) { }

    public enum ShieldBase { ATK, DAMAGE_DEALT, SELF_MAX_HP }

    private final List<Boost> boosts = new ArrayList<>();
    private final List<Rider> riders = new ArrayList<>();
    private int randomRiders;
    private boolean ridersFirst;
    private boolean mikasaMarks;
    private double chase;
    private double killHealMaxHp;
    private boolean killBansRevive;
    private MaxHpHit maxHpHit;
    private double trueHitAtk;
    private double lostHpHit;
    private double executeBelow;
    private double executeCapAtk;
    private double splitCapAtk = 4.0;
    private double stealAtk;
    private int stealTurns;
    private double dispelChance;
    private int dispelCount;
    private To cleanseTo;
    private double cleanseChance;
    private int cleanseCount;
    private boolean cleanseControlOnly;
    private To healTo;
    private double healAtk;
    private double healCapAtk;
    private Cond lifeStealCond = Cond.ALWAYS;
    private double reviveElseHeal;
    private int reviveElseCount = 1;
    private double exhaustChance;
    private int exhaustTurns;
    private To shieldTo;
    private ShieldBase shieldBase;
    private double shieldValue;
    private int shieldTurns;
    private double guardPct;
    private int guardTurns;
    private double soulHeal;
    private SkillDefinition alternative;
    private double alternativeChance;

    // ---- khai báo (giá trị 0 = cấp này chưa có phần đó, bỏ qua) ----

    public ActiveSkillKit boost(BoostType type, double value, Cond cond) {
        if (value > 0.0) boosts.add(new Boost(type, value, cond));
        return this;
    }

    public ActiveSkillKit boost(BoostType type, double value) { return boost(type, value, Cond.ALWAYS); }

    public ActiveSkillKit rider(Rider r) {
        if (r.chance() > 0.0 || r.condChance() > 0.0 || r.linked()) riders.add(r);
        return this;
    }

    public ActiveSkillKit rider(To to, StatusEffectType type, double chance, double value, int turns) {
        return rider(new Rider(to, type, chance, value, 0.0, turns, Cond.ALWAYS, 0.0, false, 1, false));
    }

    /** Buff / debuff chắc chắn dính; bỏ qua nếu cấp này chưa ghi con số. */
    public ActiveSkillKit grant(To to, StatusEffectType type, double value, int turns) {
        return value > 0.0 ? rider(to, type, 1.0, value, turns) : this;
    }

    public ActiveSkillKit randomRiders(int count) { randomRiders = count; return this; }
    public ActiveSkillKit ridersFirst() { ridersFirst = true; return this; }
    public ActiveSkillKit mikasaMarks() { mikasaMarks = true; return this; }
    public ActiveSkillKit chase(double coefficient) { chase = coefficient; return this; }
    public ActiveSkillKit killHeal(double maxHpPct) { killHealMaxHp = maxHpPct; return this; }
    public ActiveSkillKit killBansRevive(boolean on) { killBansRevive = on; return this; }
    public ActiveSkillKit maxHpHit(double pct, double capAtk, Cond cond) {
        if (pct > 0.0) maxHpHit = new MaxHpHit(pct, capAtk, cond, false);
        return this;
    }
    public ActiveSkillKit maxHpHitPerDispel(double pct, double capAtk) {
        if (pct > 0.0) maxHpHit = new MaxHpHit(pct, capAtk, Cond.ALWAYS, true);
        return this;
    }
    public ActiveSkillKit trueHit(double atkPct) { trueHitAtk = atkPct; return this; }
    public ActiveSkillKit lostHpHit(double coefficient) { lostHpHit = coefficient; return this; }
    public ActiveSkillKit execute(double below, double capAtk) { executeBelow = below; executeCapAtk = capAtk; return this; }
    public ActiveSkillKit splitCap(double atkMult) { splitCapAtk = atkMult; return this; }
    public ActiveSkillKit steal(double atkPct, int turns) { stealAtk = atkPct; stealTurns = turns; return this; }
    public ActiveSkillKit dispel(double chance, int count) { dispelChance = chance; dispelCount = count; return this; }
    public ActiveSkillKit cleanse(To to, double chance, int count) {
        if (chance > 0.0 && count > 0) { cleanseTo = to; cleanseChance = chance; cleanseCount = count; }
        return this;
    }
    public ActiveSkillKit cleanseControl(To to) { cleanse(to, 1.0, 99); cleanseControlOnly = true; return this; }
    public ActiveSkillKit heal(To to, double atkPct) {
        if (atkPct > 0.0) { healTo = to; healAtk = atkPct; }
        return this;
    }
    public ActiveSkillKit healCap(double atkMult) { healCapAtk = atkMult; return this; }
    public ActiveSkillKit lifeStealWhen(Cond cond) { lifeStealCond = cond; return this; }
    public ActiveSkillKit reviveElse(double atkPct, int count) { reviveElseHeal = atkPct; reviveElseCount = count; return this; }
    public ActiveSkillKit exhaust(double chance, int turns) { exhaustChance = chance; exhaustTurns = turns; return this; }
    public ActiveSkillKit shield(To to, ShieldBase base, double value, int turns) {
        if (value > 0.0) { shieldTo = to; shieldBase = base; shieldValue = value; shieldTurns = turns; }
        return this;
    }
    /** Madoka: mỗi đồng đội mang Ấn Ký Linh Hồn tử vong thì tăng trị liệu đến hết trận. */
    public ActiveSkillKit soulHeal(double pct) { soulHeal = pct; return this; }
    public ActiveSkillKit guard(double pct, int turns) { guardPct = pct; guardTurns = turns; return this; }
    public ActiveSkillKit alternative(SkillDefinition other, double chance) {
        alternative = other;
        alternativeChance = chance;
        return this;
    }

    // ---- đọc ----

    public List<Boost> boosts() { return boosts; }
    public List<Rider> riders() { return riders; }
    public int randomRiders() { return randomRiders; }
    public boolean areRidersFirst() { return ridersFirst; }
    public boolean usesMikasaMarks() { return mikasaMarks; }
    public double chase() { return chase; }
    public double killHealMaxHp() { return killHealMaxHp; }
    public boolean isKillBansRevive() { return killBansRevive; }
    public MaxHpHit maxHpHit() { return maxHpHit; }
    public double trueHitAtk() { return trueHitAtk; }
    public double lostHpHit() { return lostHpHit; }
    public double executeBelow() { return executeBelow; }
    public double executeCapAtk() { return executeCapAtk; }
    public double splitCapAtk() { return splitCapAtk; }
    public double stealAtk() { return stealAtk; }
    public int stealTurns() { return stealTurns; }
    public double dispelChance() { return dispelChance; }
    public int dispelCount() { return dispelCount; }
    public To cleanseTo() { return cleanseTo; }
    public double cleanseChance() { return cleanseChance; }
    public int cleanseCount() { return cleanseCount; }
    public boolean isCleanseControlOnly() { return cleanseControlOnly; }
    public To healTo() { return healTo; }
    public double healAtk() { return healAtk; }
    public double healCapAtk() { return healCapAtk; }
    public Cond lifeStealCond() { return lifeStealCond; }
    public double reviveElseHeal() { return reviveElseHeal; }
    public int reviveElseCount() { return reviveElseCount; }
    public double exhaustChance() { return exhaustChance; }
    public int exhaustTurns() { return exhaustTurns; }
    public To shieldTo() { return shieldTo; }
    public ShieldBase shieldBase() { return shieldBase; }
    public double shieldValue() { return shieldValue; }
    public int shieldTurns() { return shieldTurns; }
    public double guardPct() { return guardPct; }
    public int guardTurns() { return guardTurns; }
    public double soulHeal() { return soulHeal; }
    public SkillDefinition alternative() { return alternative; }
    public double alternativeChance() { return alternativeChance; }

    /** Hiệu ứng đầu tiên thuộc loại này, null nếu chiêu không có. */
    public Rider riderOf(StatusEffectType type) {
        return riders.stream().filter(r -> r.type() == type).findFirst().orElse(null);
    }
}
