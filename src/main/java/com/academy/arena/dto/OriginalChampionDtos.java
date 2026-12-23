package com.academy.arena.dto;

import java.util.List;

/** Giải Vô Địch Chiến Đấu (UIArenaMain trang Đấu Quán Quân, UIArenaHigh*). */
public final class OriginalChampionDtos {

    private OriginalChampionDtos() { }

    /** Các mốc thời gian là epoch mili giây; stage / round / section theo TAB_ChampionRule, 0 khi không thi đấu. */
    public record OverviewDto(
            long serverNow, String state, long startsAt, long endsAt,
            int stage, int round, int section, long sectionEndsAt, long revealAt,
            MeDto me, long chips, int maxBet, Long myMatchId, VersusDto guess, GuessDto myGuess,
            List<TopDto> top, int praiseLeft, String playDay, Long tournamentId
    ) { }

    public record MeDto(boolean entrant, int rank, int score, int fights, int wins, int bestRank) { }

    public record TopDto(int rank, String key, Long playerId, String name, int level, String headModelId,
                         long power, int praise, boolean praised, boolean self) { }

    public record HeroDto(int cell, Long instanceId, long heroId, String name, String modelId, int quality, int race,
                          int level, int stars, boolean relief) { }

    public record FighterDto(String key, Long playerId, String name, int level, String headModelId, long power,
                             int formationId, int artifactIcon, List<HeroDto> heroes) { }

    /** atkWin = null khi chưa tới lúc công bố; replay = đã có trận để xem. */
    public record VersusDto(Long id, int stage, int round, FighterDto atk, FighterDto def, int atkOdds, int defOdds,
                            Boolean atkWin, boolean replay) { }

    public record GuessDto(Long matchId, boolean pickAtk, int amount, Integer award) { }

    /** Một dòng nhánh đấu / ghi chép. score = điểm nhận được; guess chỉ có ở ghi chép dự đoán. */
    public record MatchRowDto(Long id, int stage, int round, int group, int slot,
                              String atkName, String defName, String atkHead, String defHead,
                              boolean atkSelf, boolean defSelf, Boolean atkWin, boolean replay, int score, GuessDto guess) { }

    public record RankRowDto(int rank, String key, Long playerId, String name, int level, String headModelId,
                             long power, int score, boolean self) { }

    public record RewardRowDto(int rankMin, int rankMax, List<ItemDto> items) { }

    public record ItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record BulletDto(long id, boolean self, String text) { }

    public record ReplayDto(String title, String atkName, String defName, int fightGround, BattleReportDto report) { }

    public record PraiseResultDto(String message, List<ItemDto> rewards, OverviewDto overview) { }
}
