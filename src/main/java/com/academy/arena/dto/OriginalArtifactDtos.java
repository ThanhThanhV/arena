package com.academy.arena.dto;

import java.util.List;

/** DTO cho Hệ thống Thần Khí gốc (artifact_pb / UIMagic). */
public final class OriginalArtifactDtos {

    private OriginalArtifactDtos() {
    }

    public record AttrDto(int attrId, String name, int icon, int percent, long value) { }
    public record CostDto(int itemId, String name, int quality, long icon, long required, long owned) { }

    public record ArtifactViewDto(
            int id,
            String name,
            int quality,
            int icon,
            boolean unlocked,
            boolean equipped,
            long unlockGemCost,
            int lv,
            int maxLv,
            int exp,
            int expNeed,
            int skillLv,
            int maxSkillForLv,
            int maxSkillTotal,
            int refineLv,
            int maxRefineForLv,
            int maxRefineTotal,
            int sealCount,
            int maxSealForLv,
            int holySealItemId,
            long holySealOwned,
            String skillName,
            int skillIcon,
            String skillDesc,
            String nextSkillDesc,
            List<AttrDto> lvAttrs,
            List<AttrDto> nextLvAttrs,
            List<CostDto> lvCost,
            List<AttrDto> skillMilestoneAttrs,
            List<CostDto> skillCost,
            List<AttrDto> refineAttrs,
            List<AttrDto> nextRefineAttrs,
            List<CostDto> refineCost,
            List<AttrDto> sealAttrs
    ) { }

    public record OverviewDto(
            int equippedArtifactId,
            List<ArtifactViewDto> artifacts,
            List<AttrDto> totalTeamAttrs
    ) { }

    public record ActionResultDto(
            String message,
            boolean leveledUp,
            OverviewDto overview
    ) { }
}
