package com.academy.arena.dto;

import java.util.List;
import java.util.Map;

public final class OriginalHeroExpansionDtos {
    private OriginalHeroExpansionDtos() {}

    public record CostDto(int itemId, String name, int icon, int quality, long need, long owned) {}
    public record AttrDto(int attrId, String name, long value, boolean percent, int icon) {}

    // E7a — Vũ Khí Độc Quyền
    public record ExclusiveGradeDto(int grade, int maxLevel, String desc, int heroStar, int quality, boolean unlocked) {}
    public record ExclusiveDto(
            boolean supported,
            int weaponId,
            int icon,
            String name,
            String desc,
            boolean activated,
            int level,
            int maxLevel,
            int grade,
            int maxGrade,
            List<AttrDto> attributes,
            List<CostDto> activateCost,
            List<CostDto> levelUpCost,
            List<CostDto> gradeUpCost,
            boolean canLevelUp,
            boolean canGradeUp,
            List<ExclusiveGradeDto> grades,
            List<AttrDto> startAttributes,
            List<AttrDto> finalAttributes,
            List<AttrDto> levelGain,
            List<AttrDto> gradeGain,
            List<CostDto> resetRefund,
            long resetCost
    ) {}

    // E7b — Bổ Hoàn
    public record AidSkillDto(int index, int id, int icon, String name, String desc, boolean selected) {}
    public record AidNodeDto(int starId, int lineId, int round, int rate, String name, int iconId, String desc,
                             boolean unlocked, boolean next, List<AttrDto> attributes, List<CostDto> cost,
                             List<AidSkillDto> skills, int tree, int heroCostStar, int heroCostCount) {}
    public record AidProjectDto(
            boolean supported,
            int groupId,
            int unlockStar,
            boolean heroMeetsStar,
            int tree,
            int currentStarId,
            int maxStarId,
            int completionRate,
            List<AttrDto> totalAttributes,
            List<AidNodeDto> nodes,
            /** Sao mở Cây Tà Ác (TAB_GlobleValue 10388). */
            int evilUnlockStar,
            /** Cấp hoàn thiện "+N" (TAB_AidProject.Round của nút hiện tại). */
            int round,
            /** Hệ số đổi 1 điểm tăng trưởng HP / Công / Thủ / Tốc (22..25) ra điểm cộng phẳng ở cấp hiện tại. */
            List<Double> growthFactors,
            /** Đủ 28 nút của hai cây. */
            List<AidNodeDto> allNodes
    ) {}

    // E7c — Tùy Tùng
    public record FollowerStatDto(int slot, int attrId, String name, int value, int quality, String qualityLabel, String color) {}
    /** Phần hiển thị của một dòng ngẫu nhiên, cùng thứ tự với randomStats / pendingStats; max = mức cao nhất của phẩm SS. */
    public record FollowerStatMetaDto(int icon, boolean percent, int max) {}
    public record FollowerDto(
            boolean supported,
            int grade,
            int maxGrade,
            String title,
            String nextTitle,
            List<AttrDto> baseAttributes,
            List<FollowerStatDto> randomStats,
            List<FollowerStatDto> pendingStats,
            List<CostDto> upgradeCost,
            List<CostDto> refreshCost,
            List<CostDto> lockCostPerSlot,
            boolean canUpgrade,
            boolean canRefresh,
            List<AttrDto> nextAttributes,
            List<FollowerStatMetaDto> randomMeta,
            List<FollowerStatMetaDto> pendingMeta,
            List<List<CostDto>> lockCosts,
            List<CostDto> recycleRefund,
            long recycleCost
    ) {}

    // E6 — Stand
    public record StandRadarDto(int type, String name, int level, String rank) {}
    public record StandGradeDto(int grade, int levelLimit, String desc, boolean unlocked) {}
    public record StandDto(
            boolean supported,
            int standId,
            String name,
            int image,
            int icon,
            boolean activated,
            int level,
            int levelLimit,
            int maxLevel,
            int grade,
            int maxGrade,
            long hpBonus,
            long hpMax,
            long atkBonus,
            long atkMax,
            long critResBonus,
            long critResMax,
            List<StandRadarDto> radar,
            List<StandGradeDto> grades,
            List<CostDto> activateCost,
            List<CostDto> trainCost,
            List<CostDto> gradeUpCost,
            boolean canTrain,
            boolean canGradeUp
    ) {}

    // E5 — Máy Dẫn Lực
    public record OrbmentChoiceDto(int id, String name, String groupName, int icon, long owned) {}
    public record OrbmentGemDto(int id, String name, int itemId, int type, int level, long owned,
                                List<AttrDto> attributes, int composeNeed, int composeTargetId) {}
    public record OrbmentHoleDto(int position, boolean unlocked, List<Integer> allowedTypes, OrbmentGemDto equippedGem) {}
    public record OrbmentDto(
            boolean equipped,
            int orbmentId,
            String name,
            String groupName,
            int icon,
            int star,
            int maxStar,
            List<AttrDto> totalAttributes,
            List<CostDto> starUpCost,
            boolean canStarUp,
            List<OrbmentHoleDto> holes,
            List<OrbmentChoiceDto> catalog,
            List<OrbmentGemDto> gems
    ) {}

    // E3 — Totem (Thẻ Tarot, Luật 86)
    public record TotemChoiceDto(
            int id,
            String name,
            String desc,
            int icon,
            Long equippedByHeroInstanceId,
            String equippedByHeroName,
            int equippedLevel,
            int equippedGrade
    ) {}
    public record TotemGradeDto(int grade, int maxLevel, String qualityName, String desc, boolean unlocked, int quality) {}
    public record TotemDto(
            boolean equipped,
            int totemId,
            String name,
            String desc,
            int icon,
            int level,
            int maxLevel,
            int grade,
            int maxGrade,
            int quality,
            String qualityName,
            List<AttrDto> attributes,
            List<CostDto> levelUpCost,
            List<CostDto> gradeUpCost,
            boolean canLevelUp,
            boolean canGradeUp,
            boolean canReset,
            List<CostDto> resetRefundPreview,
            List<TotemGradeDto> grades,
            List<TotemChoiceDto> catalog,
            List<AttrDto> nextAttributes
    ) {}

    public record BonusSummaryDto(long flatHp, long flatAtk, long flatDef, int flatSpd,
                                  double hpPct, double atkPct, double critRate, double dmgBonus, double dmgReduct, long extraPower) {}

    public record OverviewDto(
            long heroInstanceId,
            int originalHeroId,
            String heroName,
            int heroStars,
            int playerLevel,
            ExclusiveDto exclusive,
            AidProjectDto aidProject,
            FollowerDto follower,
            StandDto stand,
            OrbmentDto orbment,
            TotemDto totem,
            BonusSummaryDto totalBonus,
            boolean gearInherited
    ) {}

    public record ActionResultDto(String message, Map<String, Object> extra, OverviewDto overview) {}
}
