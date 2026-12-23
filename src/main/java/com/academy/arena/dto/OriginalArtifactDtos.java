package com.academy.arena.dto;

import java.util.List;

/** DTO cho Hệ thống Thần Khí gốc (artifact_pb / UIMagic). */
public final class OriginalArtifactDtos {

    private OriginalArtifactDtos() {
    }

    public record AttrDto(int attrId, String name, int icon, int percent, long value) { }
    public record CostDto(int itemId, String name, int quality, long icon, long required, long owned) { }

    /** Nhiệm vụ mở khóa Thần Khí (TAB_ArtifactOpen); đủ 4 lần nhận thưởng thì Thần Khí tự mở. */
    public record OpenTaskDto(int id, int type, String desc, long progress, long target, boolean claimed, boolean claimable,
                              int rewardItemId, long rewardCount) { }

    /** shape / displayName là hình dáng và tên đang hiện (theo Ảo Hóa nếu có). */
    public record ArtifactViewDto(
            int id,
            String name,
            int quality,
            int icon,
            boolean unlocked,
            boolean equipped,
            List<OpenTaskDto> openTasks,
            int shape,
            String displayName,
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

    public record MagicExtraTargetDto(
            int magicId,
            String name,
            int icon,
            int extraTargetBps
    ) { }

    public record SmeltRecipeDto(
            int smeltItemId,
            String smeltItemName,
            long owned,
            int targetItemId,
            String targetItemName,
            int targetCount
    ) { }

    public record WishOverviewDto(
            int playerLevel,
            int unlockRoleLv,
            boolean unlocked,
            int reopenLv,
            int maxReopenLv,
            int nextReopenNeedRoleLv,
            String nextReopenDesc,
            List<CostDto> reopenCost,
            boolean canReopen,
            int blessingLv,
            int blessingCapForReopen,
            int maxBlessingLv,
            int blessingAttGetBps,
            int nextBlessingAttGetBps,
            List<AttrDto> blessingAttrs,
            List<AttrDto> nextBlessingAttrs,
            List<CostDto> blessingCost,
            boolean canBless,
            List<MagicExtraTargetDto> magicExtraTargets,
            List<SmeltRecipeDto> smeltRecipes,
            long stone1192Owned,
            long stone1193Owned,
            long token1054Owned,
            String message
    ) { }

    public record AincradBoxDto(
            int boxIndex,
            int requireStage,
            boolean firstTime,
            boolean reached,
            boolean claimed,
            boolean claimable
    ) { }

    public record AincradOverviewDto(
            int playerLevel,
            int unlockRoleLv,
            boolean unlocked,
            int currentFloor,
            int maxFloor,
            int highestClearedFloor,
            int clearedStagesInFloor,
            int totalStagesInFloor,
            long recommendFight,
            String nextStageName,
            int nextStageWaveCount,
            int minHeroRequired,
            List<AincradBoxDto> boxes,
            long stone1192Owned,
            long stone1193Owned,
            String message
    ) { }

    public record AincradChallengeResultDto(
            boolean victory,
            boolean survivalMet,
            int aliveCount,
            String message,
            com.academy.arena.dto.BattleReportDto battle,
            List<com.academy.arena.service.OriginalRewardService.GrantedItem> rewards,
            AincradOverviewDto overview
    ) { }
}
