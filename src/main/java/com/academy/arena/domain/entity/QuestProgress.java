package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

@Entity
@Table(name = "quest_progress")
public class QuestProgress {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private LocalDate dailyResetDate;

    @Column(nullable = false)
    private LocalDate weekStartDate;

    @Column(nullable = false)
    private int dailyBattles;

    @Column(nullable = false)
    private int dailySummons;

    @Column(nullable = false)
    private int dailyHeroUpgrades;

    @Column(nullable = false)
    private int dailyAfkClaims;

    @Column(nullable = false)
    private int dailyArenaBattles;

    @Column(nullable = false)
    private int dailyGuildActions;

    @Column(nullable = false, length = 300)
    private String dailyClaimedCodes = "";

    @Column(nullable = false)
    private int weeklyBattles;

    @Column(nullable = false)
    private int weeklySummons;

    @Column(nullable = false)
    private int weeklyArenaWins;

    @Column(nullable = false)
    private int weeklyBossBattles;

    @Column(nullable = false)
    private int weeklyShopBuys;

    @Column(nullable = false, length = 300)
    private String weeklyClaimedCodes = "";

    @Column(nullable = false)
    private int totalSummons;

    @Column(nullable = false)
    private int totalBattlesWon;

    @Column(nullable = false, length = 400)
    private String achievementClaimedCodes = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public QuestProgress() {
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getPlayerId() {
        return playerId;
    }

    public void setPlayerId(Long playerId) {
        this.playerId = playerId;
    }

    public LocalDate getDailyResetDate() {
        return dailyResetDate;
    }

    public void setDailyResetDate(LocalDate dailyResetDate) {
        this.dailyResetDate = dailyResetDate;
    }

    public LocalDate getWeekStartDate() {
        return weekStartDate;
    }

    public void setWeekStartDate(LocalDate weekStartDate) {
        this.weekStartDate = weekStartDate;
    }

    public int getDailyBattles() {
        return dailyBattles;
    }

    public void setDailyBattles(int dailyBattles) {
        this.dailyBattles = dailyBattles;
    }

    public int getDailySummons() {
        return dailySummons;
    }

    public void setDailySummons(int dailySummons) {
        this.dailySummons = dailySummons;
    }

    public int getDailyHeroUpgrades() {
        return dailyHeroUpgrades;
    }

    public void setDailyHeroUpgrades(int dailyHeroUpgrades) {
        this.dailyHeroUpgrades = dailyHeroUpgrades;
    }

    public int getDailyAfkClaims() {
        return dailyAfkClaims;
    }

    public void setDailyAfkClaims(int dailyAfkClaims) {
        this.dailyAfkClaims = dailyAfkClaims;
    }

    public int getDailyArenaBattles() {
        return dailyArenaBattles;
    }

    public void setDailyArenaBattles(int dailyArenaBattles) {
        this.dailyArenaBattles = dailyArenaBattles;
    }

    public int getDailyGuildActions() {
        return dailyGuildActions;
    }

    public void setDailyGuildActions(int dailyGuildActions) {
        this.dailyGuildActions = dailyGuildActions;
    }

    public String getDailyClaimedCodes() {
        return dailyClaimedCodes == null ? "" : dailyClaimedCodes;
    }

    public void setDailyClaimedCodes(String dailyClaimedCodes) {
        this.dailyClaimedCodes = dailyClaimedCodes == null ? "" : dailyClaimedCodes;
    }

    public int getWeeklyBattles() {
        return weeklyBattles;
    }

    public void setWeeklyBattles(int weeklyBattles) {
        this.weeklyBattles = weeklyBattles;
    }

    public int getWeeklySummons() {
        return weeklySummons;
    }

    public void setWeeklySummons(int weeklySummons) {
        this.weeklySummons = weeklySummons;
    }

    public int getWeeklyArenaWins() {
        return weeklyArenaWins;
    }

    public void setWeeklyArenaWins(int weeklyArenaWins) {
        this.weeklyArenaWins = weeklyArenaWins;
    }

    public int getWeeklyBossBattles() {
        return weeklyBossBattles;
    }

    public void setWeeklyBossBattles(int weeklyBossBattles) {
        this.weeklyBossBattles = weeklyBossBattles;
    }

    public int getWeeklyShopBuys() {
        return weeklyShopBuys;
    }

    public void setWeeklyShopBuys(int weeklyShopBuys) {
        this.weeklyShopBuys = weeklyShopBuys;
    }

    public String getWeeklyClaimedCodes() {
        return weeklyClaimedCodes == null ? "" : weeklyClaimedCodes;
    }

    public void setWeeklyClaimedCodes(String weeklyClaimedCodes) {
        this.weeklyClaimedCodes = weeklyClaimedCodes == null ? "" : weeklyClaimedCodes;
    }

    public int getTotalSummons() {
        return totalSummons;
    }

    public void setTotalSummons(int totalSummons) {
        this.totalSummons = totalSummons;
    }

    public int getTotalBattlesWon() {
        return totalBattlesWon;
    }

    public void setTotalBattlesWon(int totalBattlesWon) {
        this.totalBattlesWon = totalBattlesWon;
    }

    public String getAchievementClaimedCodes() {
        return achievementClaimedCodes == null ? "" : achievementClaimedCodes;
    }

    public void setAchievementClaimedCodes(String achievementClaimedCodes) {
        this.achievementClaimedCodes = achievementClaimedCodes == null ? "" : achievementClaimedCodes;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
