package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

import java.time.Instant;

/**
 * Bản ghi Video phát lại trận đấu gốc (G7 — UIVideo / UIVideoRecords / UIVideoCollect / TAB_ReVideo).
 */
@Entity
@Table(
        name = "original_battle_videos",
        indexes = {
                @Index(name = "idx_orig_video_owner", columnList = "owner_player_id,id"),
                @Index(name = "idx_orig_video_cat", columnList = "category,id")
        }
)
public class OriginalBattleVideo {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "owner_player_id", nullable = false)
    private Long ownerPlayerId;

    @Column(name = "owner_name", nullable = false, length = 64)
    private String ownerName;

    @Column(name = "owner_level", nullable = false)
    private int ownerLevel;

    @Column(name = "owner_power", nullable = false)
    private long ownerPower;

    @Column(name = "enemy_name", nullable = false, length = 96)
    private String enemyName;

    @Column(name = "enemy_level", nullable = false)
    private int enemyLevel;

    @Column(name = "enemy_power", nullable = false)
    private long enemyPower;

    /** CAMPAIGN | TOWER | ARENA | BOSS | GUILD | SPAR */
    @Column(name = "category", nullable = false, length = 24)
    private String category;

    @Column(name = "mode_title", nullable = false, length = 128)
    private String modeTitle;

    @Column(name = "victory", nullable = false)
    private boolean victory;

    @Column(name = "total_rounds", nullable = false)
    private int totalRounds;

    @Column(name = "likes_count", nullable = false)
    private int likesCount;

    @Column(name = "views_count", nullable = false)
    private int viewsCount;

    @Column(name = "shares_count")
    private Integer sharesCount = 0;

    @Column(name = "atk_team_json", nullable = false, columnDefinition = "TEXT")
    private String atkTeamJson = "[]";

    @Column(name = "def_team_json", nullable = false, columnDefinition = "TEXT")
    private String defTeamJson = "[]";

    @Column(name = "report_json", nullable = false, columnDefinition = "LONGTEXT")
    private String reportJson = "{}";

    @Column(name = "created_at", nullable = false)
    private Instant createdAt = Instant.now();

    public Long getId() { return id; }
    public Long getOwnerPlayerId() { return ownerPlayerId; }
    public void setOwnerPlayerId(Long ownerPlayerId) { this.ownerPlayerId = ownerPlayerId; }
    public String getOwnerName() { return ownerName; }
    public void setOwnerName(String ownerName) { this.ownerName = ownerName; }
    public int getOwnerLevel() { return ownerLevel; }
    public void setOwnerLevel(int ownerLevel) { this.ownerLevel = ownerLevel; }
    public long getOwnerPower() { return ownerPower; }
    public void setOwnerPower(long ownerPower) { this.ownerPower = ownerPower; }
    public String getEnemyName() { return enemyName; }
    public void setEnemyName(String enemyName) { this.enemyName = enemyName; }
    public int getEnemyLevel() { return enemyLevel; }
    public void setEnemyLevel(int enemyLevel) { this.enemyLevel = enemyLevel; }
    public long getEnemyPower() { return enemyPower; }
    public void setEnemyPower(long enemyPower) { this.enemyPower = enemyPower; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getModeTitle() { return modeTitle; }
    public void setModeTitle(String modeTitle) { this.modeTitle = modeTitle; }
    public boolean isVictory() { return victory; }
    public void setVictory(boolean victory) { this.victory = victory; }
    public int getTotalRounds() { return totalRounds; }
    public void setTotalRounds(int totalRounds) { this.totalRounds = totalRounds; }
    public int getLikesCount() { return likesCount; }
    public void setLikesCount(int likesCount) { this.likesCount = likesCount; }
    public int getViewsCount() { return viewsCount; }
    public void setViewsCount(int viewsCount) { this.viewsCount = viewsCount; }
    public int getSharesCount() { return sharesCount == null ? 0 : sharesCount; }
    public void setSharesCount(int sharesCount) { this.sharesCount = sharesCount; }
    public String getAtkTeamJson() { return atkTeamJson; }
    public void setAtkTeamJson(String atkTeamJson) { this.atkTeamJson = atkTeamJson; }
    public String getDefTeamJson() { return defTeamJson; }
    public void setDefTeamJson(String defTeamJson) { this.defTeamJson = defTeamJson; }
    public String getReportJson() { return reportJson; }
    public void setReportJson(String reportJson) { this.reportJson = reportJson; }
    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
