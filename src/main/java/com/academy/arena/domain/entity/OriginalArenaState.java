package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** Trạng thái Đấu Trường gốc (C1 — arena_pb) cho từng người chơi. */
@Entity
@Table(name = "original_arena_states")
public class OriginalArenaState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int score = 1000;

    @Column(nullable = false)
    private int peakScore = 1000;

    @Column(nullable = false)
    private int wins = 0;

    @Column(nullable = false)
    private int losses = 0;

    @Column(nullable = false, length = 32)
    private String seasonKey = "";

    @Column
    private LocalDate dailyDate;

    @Column(nullable = false)
    private int freeAttacksUsedToday = 0;

    @Column(nullable = false)
    private int seasonBattleCount = 0;

    @Column(nullable = false)
    private int seasonChestMask = 0;

    @Column
    private LocalDate dailyRewardClaimedDate;

    @Column(length = 32)
    private String seasonRewardClaimedKey;

    @Column(nullable = false)
    private int praiseCountToday = 0;

    @Column(columnDefinition = "TEXT")
    private String praisedTargetsJson = "[]";

    @Column(nullable = false, length = 32)
    private String defensePattern = "APK_RING_WIND";

    @Column(columnDefinition = "TEXT")
    private String defenseSlotsJson = "[]";

    @Column(columnDefinition = "TEXT")
    private String rivalsJson = "[]";

    @Column(columnDefinition = "TEXT")
    private String battleLogsJson = "[]";

    @Column(nullable = false)
    private boolean starterTicketsGranted = false;

    @Version
    private Long version;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getScore() { return score; }
    public void setScore(int score) { this.score = score; }
    public int getPeakScore() { return peakScore; }
    public void setPeakScore(int peakScore) { this.peakScore = peakScore; }
    public int getWins() { return wins; }
    public void setWins(int wins) { this.wins = wins; }
    public int getLosses() { return losses; }
    public void setLosses(int losses) { this.losses = losses; }
    public String getSeasonKey() { return seasonKey; }
    public void setSeasonKey(String seasonKey) { this.seasonKey = seasonKey; }
    public LocalDate getDailyDate() { return dailyDate; }
    public void setDailyDate(LocalDate dailyDate) { this.dailyDate = dailyDate; }
    public int getFreeAttacksUsedToday() { return freeAttacksUsedToday; }
    public void setFreeAttacksUsedToday(int freeAttacksUsedToday) { this.freeAttacksUsedToday = freeAttacksUsedToday; }
    public int getSeasonBattleCount() { return seasonBattleCount; }
    public void setSeasonBattleCount(int seasonBattleCount) { this.seasonBattleCount = seasonBattleCount; }
    public int getSeasonChestMask() { return seasonChestMask; }
    public void setSeasonChestMask(int seasonChestMask) { this.seasonChestMask = seasonChestMask; }
    public LocalDate getDailyRewardClaimedDate() { return dailyRewardClaimedDate; }
    public void setDailyRewardClaimedDate(LocalDate dailyRewardClaimedDate) { this.dailyRewardClaimedDate = dailyRewardClaimedDate; }
    public String getSeasonRewardClaimedKey() { return seasonRewardClaimedKey; }
    public void setSeasonRewardClaimedKey(String seasonRewardClaimedKey) { this.seasonRewardClaimedKey = seasonRewardClaimedKey; }
    public int getPraiseCountToday() { return praiseCountToday; }
    public void setPraiseCountToday(int praiseCountToday) { this.praiseCountToday = praiseCountToday; }
    public String getPraisedTargetsJson() { return praisedTargetsJson; }
    public void setPraisedTargetsJson(String praisedTargetsJson) { this.praisedTargetsJson = praisedTargetsJson; }
    public String getDefensePattern() { return defensePattern; }
    public void setDefensePattern(String defensePattern) { this.defensePattern = defensePattern; }
    public String getDefenseSlotsJson() { return defenseSlotsJson; }
    public void setDefenseSlotsJson(String defenseSlotsJson) { this.defenseSlotsJson = defenseSlotsJson; }
    public String getRivalsJson() { return rivalsJson; }
    public void setRivalsJson(String rivalsJson) { this.rivalsJson = rivalsJson; }
    public String getBattleLogsJson() { return battleLogsJson; }
    public void setBattleLogsJson(String battleLogsJson) { this.battleLogsJson = battleLogsJson; }
    public boolean isStarterTicketsGranted() { return starterTicketsGranted; }
    public void setStarterTicketsGranted(boolean starterTicketsGranted) { this.starterTicketsGranted = starterTicketsGranted; }
}
