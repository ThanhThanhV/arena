package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/**
 * Trạng thái nhận Quà VIP gốc (recharge_pb: MSG_RECHARGE_GETVIPGIFT_REQ, TAB_VipPrivilege).
 * Bảng mới độc lập — an toàn với spring.jpa.hibernate.ddl-auto=update.
 */
@Entity
@Table(name = "original_vip_states")
public class OriginalVipState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    /** Danh sách cấp VIP (0..21) đã nhận gói quà một lần, phân tách dấu phẩy. */
    @Column(name = "claimed_gift_levels", nullable = false, length = 200)
    private String claimedGiftLevels = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public OriginalVipState() {
    }

    public OriginalVipState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public String getClaimedGiftLevels() { return claimedGiftLevels == null ? "" : claimedGiftLevels; }
    public void setClaimedGiftLevels(String claimedGiftLevels) { this.claimedGiftLevels = claimedGiftLevels == null ? "" : claimedGiftLevels; }

    public long getVersion() { return version; }
    public void setVersion(long version) { this.version = version; }
}
