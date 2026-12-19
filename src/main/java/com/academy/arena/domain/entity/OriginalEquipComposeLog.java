package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

import java.time.Instant;

/** F18 — Lịch sử ghép / ghép nhanh / nung chảy trang bị gốc (MSG_ITEM_COMPOSE_LOG / UIEquipRecord). */
@Entity
@Table(name = "original_equip_compose_logs", indexes = {
        @Index(name = "idx_orig_equip_log_player_time", columnList = "player_id, created_at")
})
public class OriginalEquipComposeLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** COMPOSE | AUTO_COMPOSE | SMELT */
    @Column(name = "action_type", nullable = false, length = 24)
    private String actionType = "COMPOSE";

    /** Vàng tiêu hao (COMPOSE / AUTO_COMPOSE) hoặc Vàng nhận được (SMELT). */
    @Column(name = "gold_amount", nullable = false)
    private long goldAmount;

    @Column(name = "items_json", nullable = false, columnDefinition = "TEXT")
    private String itemsJson = "[]";

    @Column(name = "created_at", nullable = false)
    private Instant createdAt = Instant.now();

    public OriginalEquipComposeLog() {
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public String getActionType() { return actionType; }
    public void setActionType(String actionType) { this.actionType = actionType; }
    public long getGoldAmount() { return goldAmount; }
    public void setGoldAmount(long goldAmount) { this.goldAmount = goldAmount; }
    public String getItemsJson() { return itemsJson; }
    public void setItemsJson(String itemsJson) { this.itemsJson = itemsJson; }
    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
