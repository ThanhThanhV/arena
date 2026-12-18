package com.academy.arena.dto;

import com.academy.arena.service.OriginalPveService.FloorDto;
import com.academy.arena.service.OriginalPveService.StageClearDto;
import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho C5 — Tháp Hệ gốc (TAB_RaceTowerOpen, TAB_ClimbTower Type 2..6, TAB_StageClear Type 12..16). */
public final class OriginalRaceTowerDtos {

    private OriginalRaceTowerDtos() {
    }

    public record RaceTowerSummaryDto(
            int raceType,
            int heroRace,
            int stageClearType,
            String name,
            int openLevel,
            int banner,
            List<Integer> openDays,
            String openDesc,
            boolean openByLevel,
            boolean openToday,
            boolean unlocked,
            int floor,
            int maxFloor,
            int todayCleared,
            int dailyLimit,
            int claimableStageClearCount
    ) { }

    public record RaceTowerDetailDto(
            RaceTowerSummaryDto info,
            List<FloorDto> floors,
            List<StageClearDto> stageClear
    ) { }

    public record RaceTowerBattleResultDto(
            BattleReportDto battle,
            boolean victory,
            List<GrantedItem> award,
            int floor,
            int todayCleared,
            int dailyLimit
    ) { }
}
