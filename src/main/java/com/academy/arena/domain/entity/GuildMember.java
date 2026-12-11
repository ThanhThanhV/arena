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
@Table(name = "guild_members")
public class GuildMember {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "guild_id")
    private Long guildId;

    @Column(nullable = false, length = 30)
    private String roleTitle;

    @Column(nullable = false)
    private long guildCoins;

    @Column(nullable = false)
    private long totalContribution;

    @Column(nullable = false)
    private LocalDate dailyResetDate;

    @Column(nullable = false)
    private boolean checkedInToday;

    @Column(nullable = false)
    private int donationsUsedToday;

    @Column(nullable = false)
    private int bossAttemptsUsedToday;

    @Column(nullable = false, length = 120)
    private String shopPurchasedCodes = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public GuildMember() {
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

    public Long getGuildId() {
        return guildId;
    }

    public void setGuildId(Long guildId) {
        this.guildId = guildId;
    }

    public String getRoleTitle() {
        return roleTitle;
    }

    public void setRoleTitle(String roleTitle) {
        this.roleTitle = roleTitle;
    }

    public long getGuildCoins() {
        return guildCoins;
    }

    public void setGuildCoins(long guildCoins) {
        this.guildCoins = guildCoins;
    }

    public long getTotalContribution() {
        return totalContribution;
    }

    public void setTotalContribution(long totalContribution) {
        this.totalContribution = totalContribution;
    }

    public LocalDate getDailyResetDate() {
        return dailyResetDate;
    }

    public void setDailyResetDate(LocalDate dailyResetDate) {
        this.dailyResetDate = dailyResetDate;
    }

    public boolean isCheckedInToday() {
        return checkedInToday;
    }

    public void setCheckedInToday(boolean checkedInToday) {
        this.checkedInToday = checkedInToday;
    }

    public int getDonationsUsedToday() {
        return donationsUsedToday;
    }

    public void setDonationsUsedToday(int donationsUsedToday) {
        this.donationsUsedToday = donationsUsedToday;
    }

    public int getBossAttemptsUsedToday() {
        return bossAttemptsUsedToday;
    }

    public void setBossAttemptsUsedToday(int bossAttemptsUsedToday) {
        this.bossAttemptsUsedToday = bossAttemptsUsedToday;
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
