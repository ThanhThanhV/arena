package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

/** Ghi chép Kho Báu Đế Vương (UIITreasureRecord): mỗi người giữ tối đa TAB_GlobleValue[10224] dòng. */
@Entity
@Table(name = "original_treasure_draw_logs", indexes = @Index(name = "idx_treasure_draw_player", columnList = "player_id"))
public class OriginalTreasureDrawLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "player_name", nullable = false, length = 64)
    private String playerName;

    /** Dòng TAB_TreasureLotteryWeight. */
    @Column(name = "reward_id", nullable = false)
    private int rewardId;

    /** Vật phẩm giá trị (IsValue = 1) mới lên ghi chép toàn server. */
    @Column(name = "valuable", nullable = false)
    private boolean valuable;

    protected OriginalTreasureDrawLog() { }

    public OriginalTreasureDrawLog(Long playerId, String playerName, int rewardId, boolean valuable) {
        this.playerId = playerId;
        this.playerName = playerName;
        this.rewardId = rewardId;
        this.valuable = valuable;
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public String getPlayerName() { return playerName; }
    public int getRewardId() { return rewardId; }
    public boolean isValuable() { return valuable; }
}
