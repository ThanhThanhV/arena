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
@Table(name = "arena_profiles")
public class ArenaProfile {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int rating;

    @Column(nullable = false)
    private int peakRating;

    @Column(nullable = false)
    private int wins;

    @Column(nullable = false)
    private int losses;

    @Column(nullable = false)
    private long arenaCoins;

    @Column(nullable = false)
    private int dailyAttemptsUsed;

    @Column(nullable = false)
    private LocalDate dailyResetDate;

    @Column
    private LocalDate lastDailyRewardDate;

    @Column(length = 120)
    private String defenseSlotHeroIds;

    @Column(nullable = false, length = 120)
    private String shopPurchasedCodes = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    // Epic 12 / BL-58 — Đấu Trường theo bản gốc
    @Column(nullable = false, columnDefinition = "int default 0")
    private int challengeTickets;

    /** Lịch sử 10 trận gần nhất: "epochSec|tên|W/L|delta" nối bằng ';' */
    @Column(length = 1200)
    private String battleHistory;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int seasonBattles;

    @Column(length = 60)
    private String seasonChestsClaimed;

    @Column
    private LocalDate seasonStart;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int opponentShift;

    public int getChallengeTickets() { return challengeTickets; }
    public void setChallengeTickets(int v) { this.challengeTickets = v; }
    public String getBattleHistory() { return battleHistory; }
    public void setBattleHistory(String v) { this.battleHistory = v; }
    public int getSeasonBattles() { return seasonBattles; }
    public void setSeasonBattles(int v) { this.seasonBattles = v; }
    public String getSeasonChestsClaimed() { return seasonChestsClaimed; }
    public void setSeasonChestsClaimed(String v) { this.seasonChestsClaimed = v; }
    public LocalDate getSeasonStart() { return seasonStart; }
    public void setSeasonStart(LocalDate v) { this.seasonStart = v; }
    public int getOpponentShift() { return opponentShift; }
    public void setOpponentShift(int v) { this.opponentShift = v; }

    public ArenaProfile() {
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

    public int getRating() {
        return rating;
    }

    public void setRating(int rating) {
        this.rating = rating;
    }

    public int getPeakRating() {
        return peakRating;
    }

    public void setPeakRating(int peakRating) {
        this.peakRating = peakRating;
    }

    public int getWins() {
        return wins;
    }

    public void setWins(int wins) {
        this.wins = wins;
    }

    public int getLosses() {
        return losses;
    }

    public void setLosses(int losses) {
        this.losses = losses;
    }

    public long getArenaCoins() {
        return arenaCoins;
    }

    public void setArenaCoins(long arenaCoins) {
        this.arenaCoins = arenaCoins;
    }

    public int getDailyAttemptsUsed() {
        return dailyAttemptsUsed;
    }

    public void setDailyAttemptsUsed(int dailyAttemptsUsed) {
        this.dailyAttemptsUsed = dailyAttemptsUsed;
    }

    public LocalDate getDailyResetDate() {
        return dailyResetDate;
    }

    public void setDailyResetDate(LocalDate dailyResetDate) {
        this.dailyResetDate = dailyResetDate;
    }

    public LocalDate getLastDailyRewardDate() {
        return lastDailyRewardDate;
    }

    public void setLastDailyRewardDate(LocalDate lastDailyRewardDate) {
        this.lastDailyRewardDate = lastDailyRewardDate;
    }

    public String getDefenseSlotHeroIds() {
        return defenseSlotHeroIds;
    }

    public void setDefenseSlotHeroIds(String defenseSlotHeroIds) {
        this.defenseSlotHeroIds = defenseSlotHeroIds;
    }

    public String getShopPurchasedCodes() {
        return shopPurchasedCodes == null ? "" : shopPurchasedCodes;
    }

    public void setShopPurchasedCodes(String shopPurchasedCodes) {
        this.shopPurchasedCodes = shopPurchasedCodes == null ? "" : shopPurchasedCodes;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
