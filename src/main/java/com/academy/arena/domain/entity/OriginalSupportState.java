package com.academy.arena.domain.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.time.LocalDate;

/**
 * G5 — Trạng thái Hệ thống Tiếp Ứng gốc ({@code hearten_pb}) của mỗi người chơi.
 */
@Entity
@Table(name = "original_support_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_support_player", columnNames = "player_id"))
public class OriginalSupportState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** JSON map: {"101":{"lv":1,"exp":0,"sealCount":0,"skillLv":1,"refineLv":0}, ...} */
    @Column(name = "heartens_json", nullable = false, columnDefinition = "TEXT")
    private String heartensJson = "{}";

    /** JSON map: {"1":0,"2":0,"3":0,"4":0} (bậc hiện tại của 4 Linh Thú Thanh Long / Bạch Hổ / Chu Tước / Huyền Vũ). */
    @Column(name = "equips_json", nullable = false, length = 256)
    private String equipsJson = "{\"1\":0,\"2\":0,\"3\":0,\"4\":0}";

    /** ID nhân vật Tiếp Ứng đang xuất chiến (0 = không chọn, 101..110). */
    @Column(name = "deployed_hearten_id", nullable = false)
    private int deployedHeartenId = 101;

    /** Điểm tâm tình hẹn ngẫu nhiên hiện tại (tối đa theo VIP0 = 5, hồi 1 điểm / 3 giờ). */
    @Column(name = "free_count", nullable = false)
    private int freeCount = 5;

    @Column(name = "last_free_regen_at")
    private Instant lastFreeRegenAt;

    @Column(name = "daily_box_date")
    private LocalDate dailyBoxDate;

    public OriginalSupportState() {
    }

    public OriginalSupportState(Long playerId) {
        this.playerId = playerId;
        this.lastFreeRegenAt = Instant.now();
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public String getHeartensJson() { return heartensJson; }
    public void setHeartensJson(String heartensJson) { this.heartensJson = heartensJson; }
    public String getEquipsJson() { return equipsJson; }
    public void setEquipsJson(String equipsJson) { this.equipsJson = equipsJson; }
    public int getDeployedHeartenId() { return deployedHeartenId; }
    public void setDeployedHeartenId(int deployedHeartenId) { this.deployedHeartenId = deployedHeartenId; }
    public int getFreeCount() { return freeCount; }
    public void setFreeCount(int freeCount) { this.freeCount = freeCount; }
    public Instant getLastFreeRegenAt() { return lastFreeRegenAt; }
    public void setLastFreeRegenAt(Instant lastFreeRegenAt) { this.lastFreeRegenAt = lastFreeRegenAt; }
    public LocalDate getDailyBoxDate() { return dailyBoxDate; }
    public void setDailyBoxDate(LocalDate dailyBoxDate) { this.dailyBoxDate = dailyBoxDate; }
}
