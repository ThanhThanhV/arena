package com.academy.arena.dto;

public record AfkStatusDto(
        long elapsedSeconds,
        long maxSeconds,
        long accruedGold,
        long accruedExp,
        long accruedStones,
        double goldPerMin,
        double expPerMin,
        double stonesPerMin,
        String currentAfkStageCode,
        // Epic 11: vật phẩm rơi thêm theo thời gian treo máy (nguồn cho Triệu hồi Thường / Tình bạn)
        int accruedNormalTickets,
        int accruedFriendshipPoints,
        // Epic 11 / BL-52: Tốc chiến — 1 lần miễn phí, sau đó trả Kim Cương; -1 = hết lượt hôm nay
        int quickBattleUsedToday,
        int quickBattleMaxDaily,
        long nextQuickBattleGemCost
) {
}
