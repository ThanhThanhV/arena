package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

/**
 * Trạng thái người chơi cho G7 Video (lượt thích nhận Vàng hằng ngày, danh sách video đã thích & Bộ sưu tập tối đa 20 trận).
 */
@Entity
@Table(name = "original_video_user_states")
public class OriginalVideoUserState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "praise_date")
    private LocalDate praiseDate;

    @Column(name = "praise_count_today", nullable = false)
    private int praiseCountToday;

    @Column(name = "praised_ids_json", nullable = false, columnDefinition = "TEXT")
    private String praisedIdsJson = "[]";

    @Column(name = "collected_ids_json", nullable = false, columnDefinition = "TEXT")
    private String collectedIdsJson = "[]";

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getPraiseDate() { return praiseDate; }
    public void setPraiseDate(LocalDate praiseDate) { this.praiseDate = praiseDate; }
    public int getPraiseCountToday() { return praiseCountToday; }
    public void setPraiseCountToday(int praiseCountToday) { this.praiseCountToday = praiseCountToday; }
    public String getPraisedIdsJson() { return praisedIdsJson; }
    public void setPraisedIdsJson(String praisedIdsJson) { this.praisedIdsJson = praisedIdsJson; }
    public String getCollectedIdsJson() { return collectedIdsJson; }
    public void setCollectedIdsJson(String collectedIdsJson) { this.collectedIdsJson = collectedIdsJson; }
}
