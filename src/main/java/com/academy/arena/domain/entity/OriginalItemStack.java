package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

/**
 * Túi đồ gốc: một chồng vật phẩm theo đúng TAB_Item.id (mảnh tướng, rương, vé, nguyên liệu, EXP nhân vật 8004…)
 * cho những vật phẩm chưa có cột riêng trong PlayerProfile.
 */
@Entity
@Table(name = "original_item_stacks",
        uniqueConstraints = @UniqueConstraint(columnNames = {"player_id", "item_id"}),
        indexes = @Index(columnList = "player_id"))
public class OriginalItemStack {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version = 0L;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "item_id", nullable = false)
    private int itemId;

    @Column(name = "item_count", nullable = false)
    private long count;

    public OriginalItemStack() {
    }

    public OriginalItemStack(Long playerId, int itemId, long count) {
        this.playerId = playerId;
        this.itemId = itemId;
        this.count = count;
    }

    public Long getId() { return id; }
    public Long getVersion() { return version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getItemId() { return itemId; }
    public void setItemId(int itemId) { this.itemId = itemId; }
    public long getCount() { return count; }
    public void setCount(long count) { this.count = count; }
}
