package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.time.LocalDate;

/** Trạng thái Cửa hàng gốc, Mua Vàng (TAB_Gold) & Quà Online (TAB_HangupTime) theo ngày. */
@Entity
@Table(name = "original_shop_extras_states")
public class OriginalShopExtrasState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** JSON map shopId -> list of displayed goodsId (cho cửa hàng ngẫu nhiên như Tiệm Tinh Linh shopId=1). */
    @Column(name = "shop_stock_json", length = 2000)
    private String shopStockJson;

    /** JSON map goodsId -> số lần đã mua trong ngày. */
    @Column(name = "shop_bought_json", length = 2000)
    private String shopBoughtJson;

    /** JSON map shopId -> số lần làm mới trong ngày. */
    @Column(name = "shop_refresh_json", length = 500)
    private String shopRefreshJson;

    /** JSON map goldTierId -> số lần đã mua vàng trong ngày. */
    @Column(name = "gold_used_json", length = 200)
    private String goldUsedJson;

    @Column(name = "online_seconds", nullable = false)
    private int onlineSeconds;

    @Column(name = "online_last_beat")
    private Instant onlineLastBeat;

    @Column(name = "online_claimed_ids", length = 200)
    private String onlineClaimedIds;

    @Column(name = "signin_days_claimed")
    private Integer signinDaysClaimed = 0;

    @Column(name = "signin_last_date")
    private LocalDate signinLastDate;

    @Column(name = "signin_sum_claimed_csv", length = 120)
    private String signinSumClaimedCsv;

    public OriginalShopExtrasState() {
    }

    public OriginalShopExtrasState(Long playerId) {
        this.playerId = playerId;
        this.resetDate = LocalDate.now();
        this.onlineLastBeat = Instant.now();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }
    public String getShopStockJson() { return shopStockJson; }
    public void setShopStockJson(String shopStockJson) { this.shopStockJson = shopStockJson; }
    public String getShopBoughtJson() { return shopBoughtJson; }
    public void setShopBoughtJson(String shopBoughtJson) { this.shopBoughtJson = shopBoughtJson; }
    public String getShopRefreshJson() { return shopRefreshJson; }
    public void setShopRefreshJson(String shopRefreshJson) { this.shopRefreshJson = shopRefreshJson; }
    public String getGoldUsedJson() { return goldUsedJson; }
    public void setGoldUsedJson(String goldUsedJson) { this.goldUsedJson = goldUsedJson; }
    public int getOnlineSeconds() { return onlineSeconds; }
    public void setOnlineSeconds(int onlineSeconds) { this.onlineSeconds = onlineSeconds; }
    public Instant getOnlineLastBeat() { return onlineLastBeat; }
    public void setOnlineLastBeat(Instant onlineLastBeat) { this.onlineLastBeat = onlineLastBeat; }
    public String getOnlineClaimedIds() { return onlineClaimedIds; }
    public void setOnlineClaimedIds(String onlineClaimedIds) { this.onlineClaimedIds = onlineClaimedIds; }
    public int getSigninDaysClaimed() { return signinDaysClaimed == null ? 0 : signinDaysClaimed; }
    public void setSigninDaysClaimed(int signinDaysClaimed) { this.signinDaysClaimed = signinDaysClaimed; }
    public LocalDate getSigninLastDate() { return signinLastDate; }
    public void setSigninLastDate(LocalDate signinLastDate) { this.signinLastDate = signinLastDate; }
    public String getSigninSumClaimedCsv() { return signinSumClaimedCsv; }
    public void setSigninSumClaimedCsv(String signinSumClaimedCsv) { this.signinSumClaimedCsv = signinSumClaimedCsv; }
}
