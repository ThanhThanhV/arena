package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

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
}
