package com.academy.arena.service;

import com.academy.arena.domain.enums.StatusEffectType;

import java.util.List;

/**
 * Phần chiêu và nội tại gốc mà SkillDefinition (mỗi chiêu một hiệu ứng) không diễn tả được:
 * hiệu ứng có điều kiện, nhiều hiệu ứng, bỏ qua phòng ngự, ưu tiên mục tiêu mang ấn ký.
 * Dựng từ s_Describe của cấp đang mở bởi {@link OriginalHeroSkillAdapter#buildSkillExtras}.
 *
 * @param extraAttackChance   Saber {Invisible Air}: tỉ lệ đánh thêm sau mỗi lần tấn công
 * @param frozenDamageBonus   Esdese: tăng ST lên mục tiêu bị Giam cầm
 * @param openingSlow         Esdese {Kết Giới Hàn Băng}: giảm tốc toàn địch 2 lượt đầu trận
 * @param provokedCounterPct  DIO: phản kích mục tiêu bị khiêu khích bằng % HP tối đa của bản thân
 */
public record SkillExtraKit(Slot skill1, Slot ultimate, double extraAttackChance, double extraAttackMult,
                            double frozenDamageBonus, double openingSlow, double provokedCounterPct) {

    /**
     * @param condition       trạng thái mục tiêu cần có để dùng conditionChance thay cho chance
     * @param withPrevious    cùng một lần gieo xác suất với hiệu ứng đứng trước
     */
    public record HitEffect(StatusEffectType type, double chance, double value, int turns,
                            StatusEffectType condition, double conditionChance, boolean withPrevious) {
        static HitEffect of(StatusEffectType type, double chance, double value, int turns) {
            return new HitEffect(type, chance, value, turns, null, 0.0, false);
        }
    }

    /**
     * @param pierceRequires trạng thái mục tiêu cần có để bỏ qua phòng ngự, null = luôn áp dụng
     * @param bonusAgainst   trạng thái mục tiêu khiến ST tăng thêm bonusDamage
     * @param markHunter     Yhwach: ưu tiên mục tiêu mang {Ấn Ký Reishi}, không có thì thi triển lại nửa hệ số
     * @param banRevive      giai đoạn 1 cấm hồi sinh mục tiêu 1 lượt
     */
    public record Slot(List<HitEffect> effects, double pierce, StatusEffectType pierceRequires,
                       StatusEffectType bonusAgainst, double bonusDamage, boolean markHunter, boolean banRevive) {
        static final Slot NONE = effects(List.of());

        static Slot effects(List<HitEffect> effects) {
            return new Slot(effects, 0.0, null, null, 0.0, false, false);
        }

        Slot secondStage() {
            return new Slot(effects, pierce, pierceRequires, bonusAgainst, bonusDamage, false, false);
        }
    }
}
