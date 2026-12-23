package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** Trận Chiến Chén Thánh, Kho Báu Đế Vương, Cửa Hàng Bảo Khí. */
public final class OriginalGrailDtos {

    private OriginalGrailDtos() { }

    public record ItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record ConditionDto(String text, boolean done) { }

    public record LevelDto(int level, String name, boolean boss, int picture, long recommend, boolean cleared, boolean unlocked, int stars,
                           List<ConditionDto> conditions, List<ItemDto> firstReward, List<ItemDto> sweepReward) { }

    public record StarBoxDto(int pos, int star, boolean claimed, boolean claimable, List<ItemDto> reward) { }

    /** clearedPrevious: đã vượt hết ải chương trước; levels rỗng khi chương chưa mở. */
    public record StageDto(int stage, String name, int progress, int banner, int background, boolean unlocked, boolean clearedPrevious,
                           int stars, int maxStars, List<StarBoxDto> boxes, List<LevelDto> levels) { }

    public record WarDto(boolean open, String openText, int count, int maxCount, int buyLeft, long buyPrice, int totalStars,
                         List<StageDto> stages) { }

    /** battles có 2 trận ở ải Boss nếu thắng đội đầu. */
    public record WarBattleDto(boolean victory, int stage, int level, boolean firstClear, List<ConditionDto> conditions,
                               List<BattleReportDto> battles, List<GrantedItem> award, WarDto war) { }

    public record WarAwardDto(List<GrantedItem> award, WarDto war) { }

    public record DrawCostDto(int itemId, long icon, String name, long amount, boolean gems) { }

    public record DrawBoxDto(int pos, int num, boolean claimed, boolean claimable, List<ItemDto> reward) { }

    public record DrawLogDto(String player, String item, int quality, long count) { }

    /** showRates: tỉ lệ % theo cột Show 1..6 của nhóm 1 (UITreasureFete.lua → Luật 76). */
    public record FeteDto(boolean open, String openText, int total, int luckyLeft, boolean free, long keys, long gems, int gemUsed, int gemLimit,
                          DrawCostDto costOne, DrawCostDto costTen, List<DrawBoxDto> boxes, List<ItemDto> showItems,
                          List<Integer> showRates, List<DrawLogDto> myLog, List<DrawLogDto> serverLog) { }

    public record DrawResultDto(int count, List<GrantedItem> award, long bonusGold, FeteDto fete) { }

    /** random: mua ra Bảo Khí cùng loại, phẩm ngẫu nhiên. */
    public record ShopGoodsDto(int id, ItemDto item, boolean random, long price, int limitType, int buyLimit, int bought) { }

    public record ShopDto(int suit, String suitName, long shards, List<ShopGoodsDto> goods) { }

    public record ShopBuyDto(List<GrantedItem> award, ShopDto shop) { }
}
