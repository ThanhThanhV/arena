package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** C7/F11 — Trạng thái Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox) theo người chơi. */
@Entity
@Table(name = "original_lucky_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_lucky_player", columnNames = "player_id"))
public class OriginalLuckyState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "normal_luck", nullable = false, columnDefinition = "int default 0")
    private int normalLuck;

    @Column(name = "premium_luck", nullable = false, columnDefinition = "int default 0")
    private int premiumLuck;

    @Column(name = "normal_claimed_mask", nullable = false, columnDefinition = "int default 0")
    private int normalClaimedMask;

    @Column(name = "premium_claimed_mask", nullable = false, columnDefinition = "int default 0")
    private int premiumClaimedMask;

    @Column(name = "normal_free_refresh_at", nullable = false, columnDefinition = "bigint default 0")
    private long normalFreeRefreshAt;

    @Column(name = "premium_free_refresh_at", nullable = false, columnDefinition = "bigint default 0")
    private long premiumFreeRefreshAt;

    @Column(name = "normal_wheel_json", nullable = false, columnDefinition = "TEXT")
    private String normalWheelJson = "[]";

    @Column(name = "premium_wheel_json", nullable = false, columnDefinition = "TEXT")
    private String premiumWheelJson = "[]";

    @Column(name = "history_json", nullable = false, columnDefinition = "TEXT")
    private String historyJson = "[]";

    @Column(name = "reset_date")
    private LocalDate resetDate;

    public OriginalLuckyState() {
    }

    public OriginalLuckyState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public Long getVersion() { return version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getNormalLuck() { return normalLuck; }
    public void setNormalLuck(int normalLuck) { this.normalLuck = normalLuck; }
    public int getPremiumLuck() { return premiumLuck; }
    public void setPremiumLuck(int premiumLuck) { this.premiumLuck = premiumLuck; }
    public int getNormalClaimedMask() { return normalClaimedMask; }
    public void setNormalClaimedMask(int normalClaimedMask) { this.normalClaimedMask = normalClaimedMask; }
    public int getPremiumClaimedMask() { return premiumClaimedMask; }
    public void setPremiumClaimedMask(int premiumClaimedMask) { this.premiumClaimedMask = premiumClaimedMask; }
    public long getNormalFreeRefreshAt() { return normalFreeRefreshAt; }
    public void setNormalFreeRefreshAt(long normalFreeRefreshAt) { this.normalFreeRefreshAt = normalFreeRefreshAt; }
    public long getPremiumFreeRefreshAt() { return premiumFreeRefreshAt; }
    public void setPremiumFreeRefreshAt(long premiumFreeRefreshAt) { this.premiumFreeRefreshAt = premiumFreeRefreshAt; }
    public String getNormalWheelJson() { return normalWheelJson; }
    public void setNormalWheelJson(String normalWheelJson) { this.normalWheelJson = normalWheelJson; }
    public String getPremiumWheelJson() { return premiumWheelJson; }
    public void setPremiumWheelJson(String premiumWheelJson) { this.premiumWheelJson = premiumWheelJson; }
    public String getHistoryJson() { return historyJson; }
    public void setHistoryJson(String historyJson) { this.historyJson = historyJson; }
    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }
}
