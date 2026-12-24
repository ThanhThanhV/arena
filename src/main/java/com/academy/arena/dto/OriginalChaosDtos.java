package com.academy.arena.dto;

import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO Thế Giới Hỗn Loạn (chaos_pb). */
public final class OriginalChaosDtos {
    private OriginalChaosDtos() { }

    public record SkillDto(long id, long icon, int level, String name, String desc) { }

    /** level: tầng đã vượt trong tuần; maxLevel: tầng cao nhất từng đạt (đủ 10 thì mở Khiêu chiến nhanh). */
    public record WorldDto(int race, String name, String describe, String heroName, boolean openToday, String openText,
                           int level, int maxLevel, List<SkillDto> skills, List<LevelDto> levels) { }

    public record LevelDto(int level, long power, List<ItemDto> firstReward, List<ItemDto> sweepReward) { }

    /** buyPrices: giá của các lượt mua còn lại hôm nay, theo thứ tự. */
    public record ChaosDto(boolean open, String openText, int count, int maxCount, int buyLeft, List<Long> buyPrices,
                           long secondsToMidnight, int weekClears, List<WorldDto> worlds) { }

    public record BattleDto(boolean victory, int race, int level, BattleReportDto battle, List<GrantedItem> award, ChaosDto chaos) { }

    public record AwardDto(int firstClears, int sweeps, List<GrantedItem> award, ChaosDto chaos) { }

    public record RankRewardDto(int from, int to, List<ItemDto> reward) { }
}
