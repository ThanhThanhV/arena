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

/**
 * Tiến độ Chinh chiến gốc của người chơi — các trường đúng tên client gốc:
 * levelid (ải cao nhất đã qua, 0 = chưa qua ải nào), boxaward_time (mốc treo máy), exta_award_levelid
 * (quà vượt ải TAB_Level.ExtraDropid đã nhận tới ải nào), planlist[tid=1].rewardindex (TAB_StageClear Type 1),
 * fast_free_count / fast_count (Tốc chiến dùng trong ngày).
 */
@Entity
@Table(name = "original_campaign_states")
public class OriginalCampaignState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version = 0L;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "level_id", nullable = false)
    private int levelId;

    @Column(name = "hangup_chapter_id", nullable = false)
    private int hangupChapterId = 1;

    @Column(name = "box_award_at", nullable = false)
    private Instant boxAwardAt;

    @Column(name = "extra_award_level_id", nullable = false)
    private int extraAwardLevelId;

    @Column(name = "stage_clear_index", nullable = false)
    private int stageClearIndex;

    @Column(name = "fast_free_used", nullable = false)
    private int fastFreeUsed;

    @Column(name = "fast_buy_used", nullable = false)
    private int fastBuyUsed;

    @Column(name = "fast_reset_date")
    private LocalDate fastResetDate;

    public OriginalCampaignState() {
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getLevelId() { return levelId; }
    public void setLevelId(int levelId) { this.levelId = levelId; }
    public int getHangupChapterId() { return hangupChapterId; }
    public void setHangupChapterId(int hangupChapterId) { this.hangupChapterId = hangupChapterId; }
    public Instant getBoxAwardAt() { return boxAwardAt; }
    public void setBoxAwardAt(Instant boxAwardAt) { this.boxAwardAt = boxAwardAt; }
    public int getExtraAwardLevelId() { return extraAwardLevelId; }
    public void setExtraAwardLevelId(int extraAwardLevelId) { this.extraAwardLevelId = extraAwardLevelId; }
    public int getStageClearIndex() { return stageClearIndex; }
    public void setStageClearIndex(int stageClearIndex) { this.stageClearIndex = stageClearIndex; }
    public int getFastFreeUsed() { return fastFreeUsed; }
    public void setFastFreeUsed(int fastFreeUsed) { this.fastFreeUsed = fastFreeUsed; }
    public int getFastBuyUsed() { return fastBuyUsed; }
    public void setFastBuyUsed(int fastBuyUsed) { this.fastBuyUsed = fastBuyUsed; }
    public LocalDate getFastResetDate() { return fastResetDate; }
    public void setFastResetDate(LocalDate fastResetDate) { this.fastResetDate = fastResetDate; }
}
