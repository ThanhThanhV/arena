package com.academy.arena.dto;

import java.util.List;

/** DTO cho Thức Tỉnh (TAB_ElevateStar), Tái Sinh (Reset) và Điều Trả (Dismantle) tướng gốc. */
public final class OriginalHeroAwakeningDtos {

    private OriginalHeroAwakeningDtos() {
    }

    public record FodderRequirementDto(
            String matchKind, // SELF, SPECIFIC_HERO, SAME_RACE, ANY_RACE
            long targetValue, // 0, specific heroGroup/id, race 1..5, or -1
            String label,
            int requiredStars,
            int count,
            int quality,          // u_Consume1[i][4]: khung quality_bg_N của ô tiêu hao
            String targetModelId  // SELF / SPECIFIC_HERO: model đầu tướng; còn lại rỗng (herohead_0)
    ) {
    }

    /** Búp Bê (TAB_Item ItemType 1023): thay thế 1 tướng cùng hệ/bất kỳ đúng số sao (không thay Bản Thể). */
    public record FodderItemCandidateDto(
            int itemId,
            String name,
            int race,
            int stars,
            long icon,
            long count
    ) {
    }

    /** u_NeedStar (10★→13★): cần sở hữu đủ số tướng ≥ X sao. */
    public record StarGateDto(
            boolean met,
            int have,
            int need,
            String text
    ) {
    }

    public record FodderCandidateDto(
            long instanceId,
            long originalHeroId,
            long heroGroupId,
            String name,
            int race,
            int stars,
            int level,
            String modelId,
            boolean locked,       // Image_lock_0 + tip 1724, không chọn được
            boolean deployed,     // đang ra trận → UISureAgainUnloads, gỡ khỏi đội hình khi tiêu hao
            boolean inResonance,  // đang ở ô Cộng Hưởng → gỡ khi tiêu hao
            boolean coreHero,     // TAB_Hero.IsCoreHero: hỏi xác nhận 2264 khi đặt vào ô hệ/bất kỳ
            int quality           // TAB_StarModel[tướng, sao].Quality → khung ItemHero
    ) {
    }

    /** UIMyHero.getSkillUp: kỹ năng tăng cấp khi lên sao (so u_Unlock sao hiện tại và sao kế). */
    public record SkillUpDto(
            int skillIndex,       // vị trí trong u_Unlock (1-based) = vị trí trong TAB_Hero.u_SkillID
            long skillGroupId,
            int now,
            int next
    ) {
    }

    public record HeroLockDto(long instanceId, boolean locked) {
    }

    public record AwakenPreviewDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int currentStars,
            int nextStars,
            boolean canAwakenFurther,
            int nextMaxLevel,
            int nextMaxBreakthrough,
            long breakthroughStoneCost,
            long soulCoinCost,     // giữ tương thích: = soulEssenceCost (vật phẩm 1032, KHÔNG phải Xu 8015)
            List<FodderRequirementDto> requirements,
            List<FodderCandidateDto> candidates,
            long breakthroughStoneOwned,
            int soulEssenceItemId,
            long soulEssenceCost,
            long soulEssenceOwned,
            List<FodderItemCandidateDto> itemCandidates,
            StarGateDto starGate,
            int currentMaxLevel,       // TAB_ElevateStar[sao hiện tại].MaxLevel (Text_level_now)
            String explanation,        // TAB_ElevateStar[sao hiện tại].s_Explain (Text_skill_att)
            List<SkillUpDto> skillUps,
            boolean hasItemCost        // u_Consume2[1] có → Button_star_lv_cost "Thức Tỉnh"
    ) {
    }

    /** fodderItemIds: mỗi phần tử = 1 Búp Bê (itemId lặp lại nếu dùng nhiều con). */
    public record AwakenRequestDto(List<Long> fodderInstanceIds, List<Integer> fodderItemIds) {
    }

    public record RefundSummaryDto(
            long goldRefunded,
            long heroExpRefunded,
            long breakthroughStonesRefunded,
            long soulCoinsRefunded
    ) {
    }

    public record AwakenResultDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int newStars,
            int newMaxLevel,
            int newMaxBreakthrough,
            int foddersConsumed,
            RefundSummaryDto fodderRefund,
            String message
    ) {
    }

    public record ResetOrDismantleResultDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            String action,
            RefundSummaryDto refund,
            String message
    ) {
    }

    public record BatchDismantleRequestDto(List<Long> instanceIds) {
    }

    public record BatchDismantleResultDto(
            int dismantledCount,
            RefundSummaryDto refund,
            String message
    ) {
    }
}
