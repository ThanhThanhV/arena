package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.time.Instant;

import java.time.LocalDate;

@Entity
@Table(name = "shop_daily_state")
public class ShopDailyState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private LocalDate shopDate;

    @Column(nullable = false)
    private int refreshesUsedToday;

    @Column(nullable = false, length = 400)
    private String purchasedCodes;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    // Epic 12 / BL-56 — Tiệm theo bản gốc: 1 lượt làm mới miễn phí mỗi giờ, tích tối đa 5 lượt
    @Column(nullable = false, columnDefinition = "int default 5")
    private int freeRefreshTokens = 5;

    @Column
    private Instant tokensUpdatedAt;

    public int getFreeRefreshTokens() {
        return freeRefreshTokens;
    }

    public void setFreeRefreshTokens(int freeRefreshTokens) {
        this.freeRefreshTokens = freeRefreshTokens;
    }

    public Instant getTokensUpdatedAt() {
        return tokensUpdatedAt;
    }

    public void setTokensUpdatedAt(Instant tokensUpdatedAt) {
        this.tokensUpdatedAt = tokensUpdatedAt;
    }

    public ShopDailyState() {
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

    public LocalDate getShopDate() {
        return shopDate;
    }

    public void setShopDate(LocalDate shopDate) {
        this.shopDate = shopDate;
    }

    public int getRefreshesUsedToday() {
        return refreshesUsedToday;
    }

    public void setRefreshesUsedToday(int refreshesUsedToday) {
        this.refreshesUsedToday = refreshesUsedToday;
    }

    public String getPurchasedCodes() {
        return purchasedCodes;
    }

    public void setPurchasedCodes(String purchasedCodes) {
        this.purchasedCodes = purchasedCodes;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
