package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho G5 — Hệ thống Tiếp Ứng gốc (hearten_pb / UISupport). */
public final class OriginalSupportDtos {

    private OriginalSupportDtos() {
    }

    public record AttrValueDto(int attrId, String name, int icon, int percent, long value) { }

    public record CostItemDto(int itemId, String name, int quality, long icon, long required, long owned) { }

    public record SpriteViewDto(
            int id,
            String name,
            int activeStar,
            int maxStar,
            int icon,
            int draw,
            int curSkillId,
            String curSkillDesc,
            int nextStar,
            String nextSkillDesc
    ) { }

    public record HeartenViewDto(
            int id,
            String name,
            int quality,
            int icon,
            String description,
            String openDesc,
            List<String> voices,
            boolean unlocked,
            boolean deployed,
            long unlockGemCost,
            int lv,
            int maxLv,
            int exp,
            int expNeed,
            int sealCount,
            int maxSealForLv,
            int maxSealTotal,
            int skillLv,
            int maxSkillForLv,
            int maxSkillTotal,
            int nextSkillUnlockLv,
            int refineLv,
            int maxRefineForLv,
            int maxRefineTotal,
            int holySealItemId,
            String holySealName,
            long holySealOwned,
            List<AttrValueDto> dateAttrs,
            List<AttrValueDto> giftAttrs,
            List<AttrValueDto> refineAttrs,
            List<AttrValueDto> refineNextAttrs,
            List<AttrValueDto> refineMaxAttrs,
            List<CostItemDto> dateCost,
            int skillId,
            String skillName,
            int skillIcon,
            String skillDesc,
            String nextSkillDesc,
            List<CostItemDto> skillCost,
            List<CostItemDto> refineCost,
            SpriteViewDto sprite
    ) { }

    public record EquipSlotDto(
            int pos,
            int star,
            int maxStar,
            int itemId,
            String name,
            String typeDesc,
            List<AttrValueDto> curAttrs,
            List<AttrValueDto> nextAttrs,
            List<CostItemDto> upgradeCost
    ) { }

    public record EquipSuiteDto(
            int stage,
            int spriteStar,
            int appointmentPct,
            int giftPct,
            String description,
            boolean active
    ) { }

    public record EquipHandbookDto(
            int pos,
            int itemId,
            String name,
            int star,
            String description,
            String source
    ) { }

    public record OverviewDto(
            int freeCount,
            int freeCap,
            long nextFreeRegenSeconds,
            int resetSkillGemCost,
            int deployedHeartenId,
            int suitStage,
            int activeSpriteStar,
            boolean canClaimDailyBox,
            List<HeartenViewDto> heartens,
            List<EquipSlotDto> equips,
            List<EquipSuiteDto> equipSuites,
            List<EquipHandbookDto> equipHandbook,
            List<AttrValueDto> totalBaseAttrs,
            List<AttrValueDto> totalRefineAttrs,
            List<AttrValueDto> totalEquipAttrs
    ) { }

    public record FreeDateEntryDto(int heartenId, String name, int icon, int addExp, int oldLv, int newLv) { }

    public record ActionResultDto(
            String message,
            boolean leveledUp,
            Integer heartenId,
            Integer oldLv,
            Integer newLv,
            List<FreeDateEntryDto> freeResults,
            List<GrantedItem> rewards,
            OverviewDto overview
    ) { }
}
