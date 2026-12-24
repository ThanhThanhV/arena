package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;

import java.util.List;

public record SkillDefinition(
        String name,
        String description,
        SkillTargetType targetType,
        double multiplier,
        double healMultiplier,
        StatusEffectType effectType,
        double effectChance,
        int effectDuration,
        double effectPower,
        boolean grantsTeamShield,
        double teamShieldMult,
        double selfShieldMult,
        int firstCastRound,
        int cooldown,
        boolean cleansesAllies,
        boolean dispelsEnemies,
        boolean grantsTeamBuff,
        int hitCount,
        double healMaxHpPct,
        boolean splitsDamageAcrossTargets,
        boolean revivesAlly,
        boolean shieldScalesWithHp,
        double skillLifeStealPct,
        boolean healSelfOnly,
        boolean ignoreControl,
        double selfMaxHpTrueDamagePct,
        CurseSpec curse,
        String script
) {
    /**
     * Cơ chế {Lời nguyền} (TAB_Buffer.Type = 48) của một kỹ năng chủ động.
     *
     * @param chances            xác suất của từng tầng được gắn độc lập (Meliodas: 100% + 25%)
     * @param atkPct             TAB_Effect.u_ParamVal1: % lực công người thi triển mỗi tầng
     * @param duration           TAB_Buffer.LastTime: số lượt trước khi bộc phát
     * @param requiresDebuff     chỉ gắn khi mục tiêu đang mang debuff (Orochi 525133 / 525137)
     * @param debuffLayerBonus   hệ số kỹ năng tăng thêm theo mỗi tầng debuff trên mục tiêu
     * @param debuffLayerCap     trần của phần tăng thêm trên
     * @param detonatesExisting  kích nổ ngay lời nguyền đang có trên mục tiêu (TAB_Effect Type 52 {99,48})
     * @param surgeChance        tỉ lệ rơi vào nhánh cường hóa của kỹ năng (Ainz 525113, trọng số trong s_Script)
     * @param surgeDamageMult    hệ số nhân sát thương ở nhánh cường hóa
     * @param surgeCurseChance   xác suất gắn lời nguyền ở nhánh cường hóa
     */
    public record CurseSpec(
            List<Double> chances,
            double atkPct,
            int duration,
            boolean requiresDebuff,
            double debuffLayerBonus,
            double debuffLayerCap,
            boolean detonatesExisting,
            double surgeChance,
            double surgeDamageMult,
            double surgeCurseChance
    ) {
        public CurseSpec {
            chances = List.copyOf(chances);
        }

        public static CurseSpec attach(double atkPct, double... chances) {
            return new CurseSpec(java.util.Arrays.stream(chances).boxed().toList(), atkPct, 2,
                    false, 0.0, 0.0, false, 0.0, 1.0, 0.0);
        }
    }

    public SkillDefinition {
        hitCount = Math.max(1, hitCount);
        healMaxHpPct = Math.max(0.0, healMaxHpPct);
        skillLifeStealPct = Math.max(0.0, Math.min(1.0, skillLifeStealPct));
        selfMaxHpTrueDamagePct = Math.max(0.0, Math.min(0.50, selfMaxHpTrueDamagePct));
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff,
            int hitCount,
            double healMaxHpPct,
            boolean splitsDamageAcrossTargets,
            boolean revivesAlly,
            boolean shieldScalesWithHp,
            double skillLifeStealPct,
            boolean healSelfOnly,
            boolean ignoreControl,
            double selfMaxHpTrueDamagePct
    ) {
        this(name, description, targetType, multiplier, healMultiplier, effectType, effectChance, effectDuration, effectPower, grantsTeamShield, teamShieldMult, selfShieldMult, firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct, splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly, ignoreControl, selfMaxHpTrueDamagePct, null, null);
    }

    /** Bỏ hiệu ứng đơn khi SkillExtraKit đã mô tả đầy đủ hiệu ứng đó (điều kiện, tỉ lệ riêng). */
    public SkillDefinition withoutEffect() {
        return new SkillDefinition(name, description, targetType, multiplier, healMultiplier, null, 0.0, effectDuration, 0.0, grantsTeamShield, teamShieldMult, selfShieldMult, firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct, splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly, ignoreControl, selfMaxHpTrueDamagePct, curse, script);
    }

    /** Bản kỹ năng đã cộng hiệu quả của Vũ Khí Độc Quyền cho đúng một lần thi triển. */
    public SkillDefinition boosted(SkillTargetType newTarget, double coefficientBonus,
                                   double effectChanceBonus, double lifeStealBonus) {
        double chance = effectType != null && !effectType.isBuff() && effectChance > 0.0
                ? Math.min(1.0, effectChance + effectChanceBonus) : effectChance;
        return new SkillDefinition(name, description, newTarget == null ? targetType : newTarget, multiplier * (1.0 + coefficientBonus), healMultiplier, effectType, chance, effectDuration, effectPower, grantsTeamShield, teamShieldMult, selfShieldMult, firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct, splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct + lifeStealBonus, healSelfOnly, ignoreControl, selfMaxHpTrueDamagePct, curse, script);
    }

    /** Gắn thêm cơ chế {Lời nguyền} cho kỹ năng. */
    public SkillDefinition withCurse(CurseSpec spec) {
        return new SkillDefinition(name, description, targetType, multiplier, healMultiplier, effectType, effectChance, effectDuration, effectPower, grantsTeamShield, teamShieldMult, selfShieldMult, firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct, splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly, ignoreControl, selfMaxHpTrueDamagePct, spec, script);
    }

    /** Gắn TAB_Skill.s_Script: có script thì trận đấu chạy thẳng theo bảng gốc, các trường hiệu ứng ở trên chỉ để hiển thị. */
    public SkillDefinition withScript(String value) {
        return new SkillDefinition(name, description, targetType, multiplier, healMultiplier, effectType, effectChance, effectDuration, effectPower, grantsTeamShield, teamShieldMult, selfShieldMult, firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct, splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly, ignoreControl, selfMaxHpTrueDamagePct, curse, value);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff,
            int hitCount,
            double healMaxHpPct,
            boolean splitsDamageAcrossTargets,
            boolean revivesAlly,
            boolean shieldScalesWithHp,
            double skillLifeStealPct,
            boolean healSelfOnly
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct,
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly,
                false, 0.0);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff,
            int hitCount,
            double healMaxHpPct
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct,
                false, false, false, 0.0, false);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff,
            int hitCount
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, 0.0);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower, false, 0.0, 0.0,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, 0.0,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, 1);
    }

    public SkillDefinition withHitCount(int hits) {
        return new SkillDefinition(
                name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, Math.max(1, hits), healMaxHpPct,
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly
        ).withCurse(curse);
    }

    public SkillDefinition withMaxHpHealPct(double pct) {
        return new SkillDefinition(
                name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, Math.max(0.0, pct),
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly
        ).withCurse(curse);
    }
}
