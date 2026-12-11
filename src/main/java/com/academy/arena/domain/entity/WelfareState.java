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
@Table(name = "welfare_states")
public class WelfareState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int loginDaysClaimed;

    @Column
    private LocalDate lastCheckInDate;

    @Column(nullable = false)
    private long vipExp;

    @Column(nullable = false, length = 120)
    private String claimedVipGiftLevels = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public WelfareState() {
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

    public int getLoginDaysClaimed() {
        return loginDaysClaimed;
    }

    public void setLoginDaysClaimed(int loginDaysClaimed) {
        this.loginDaysClaimed = loginDaysClaimed;
    }

    public LocalDate getLastCheckInDate() {
        return lastCheckInDate;
    }

    public void setLastCheckInDate(LocalDate lastCheckInDate) {
        this.lastCheckInDate = lastCheckInDate;
    }

    public long getVipExp() {
        return vipExp;
    }

    public void setVipExp(long vipExp) {
        this.vipExp = vipExp;
    }

    public String getClaimedVipGiftLevels() {
        return claimedVipGiftLevels == null ? "" : claimedVipGiftLevels;
    }

    public void setClaimedVipGiftLevels(String claimedVipGiftLevels) {
        this.claimedVipGiftLevels = claimedVipGiftLevels == null ? "" : claimedVipGiftLevels;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
