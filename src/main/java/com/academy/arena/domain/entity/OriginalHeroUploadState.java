package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

/** Trạng thái Điện Anh Linh ({@code UIHeroUpload} / {@code herosave_pb}) của mỗi người chơi. */
@Entity
@Table(name = "original_hero_upload_states")
public class OriginalHeroUploadState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private Long playerId;

    /** Mảng JSON các anh linh đã tải lên: [{heroId, stars, score, uploadedAt}]. */
    @Column(columnDefinition = "TEXT")
    private String uploadedJson = "[]";

    /** Danh sách ID mốc thành tựu TAB_HeroSoulReward (1..17) đã nhận, phân cách dấu phẩy. */
    @Column(length = 255)
    private String claimedAchieveIds = "";

    /** Ngày gần nhất đã nhận Anh Linh Chi Lễ hằng ngày. */
    private LocalDate lastDailyGiftDate;

    /** Điểm Anh Linh cao nhất từng đạt (reader.herosave.maxsouce — dùng xét mốc Thành Tựu). */
    @Column(name = "peak_score", nullable = false, columnDefinition = "int default 0")
    private int peakScore = 0;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public String getUploadedJson() { return uploadedJson; }
    public void setUploadedJson(String uploadedJson) { this.uploadedJson = uploadedJson; }

    public String getClaimedAchieveIds() { return claimedAchieveIds; }
    public void setClaimedAchieveIds(String claimedAchieveIds) { this.claimedAchieveIds = claimedAchieveIds; }

    public LocalDate getLastDailyGiftDate() { return lastDailyGiftDate; }
    public void setLastDailyGiftDate(LocalDate lastDailyGiftDate) { this.lastDailyGiftDate = lastDailyGiftDate; }

    public int getPeakScore() { return peakScore; }
    public void setPeakScore(int peakScore) { this.peakScore = Math.max(0, peakScore); }
}
