package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.LocalDate;
import java.time.LocalDateTime;

/** Một kỳ Giải Vô Địch Chiến Đấu (mỗi ngày một kỳ). */
@Entity
@Table(name = "original_champion_tournaments",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_champion_day", columnNames = "play_day"))
public class OriginalChampionTournament {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "play_day", nullable = false)
    private LocalDate playDay;

    @Column(name = "start_at", nullable = false)
    private LocalDateTime startAt;

    /** Số giai đoạn đã bắt đầu (mỗi vòng 3 giai đoạn: chuẩn bị, dự đoán, thi đấu). */
    @Column(name = "section_count", nullable = false)
    private int sectionCount;

    @Column(nullable = false)
    private boolean finished;

    /** JSON danh sách tuyển thủ (OriginalChampionService.Entrant). */
    @Column(name = "entrants_json", nullable = false, columnDefinition = "LONGTEXT")
    private String entrantsJson = "[]";

    /** JSON {khóa tuyển thủ: lượt thích} của Top 3. */
    @Column(name = "praise_json", columnDefinition = "TEXT")
    private String praiseJson = "{}";

    public Long getId() { return id; }
    public LocalDate getPlayDay() { return playDay; }
    public void setPlayDay(LocalDate playDay) { this.playDay = playDay; }
    public LocalDateTime getStartAt() { return startAt; }
    public void setStartAt(LocalDateTime startAt) { this.startAt = startAt; }
    public int getSectionCount() { return sectionCount; }
    public void setSectionCount(int sectionCount) { this.sectionCount = sectionCount; }
    public boolean isFinished() { return finished; }
    public void setFinished(boolean finished) { this.finished = finished; }
    public String getEntrantsJson() { return entrantsJson; }
    public void setEntrantsJson(String entrantsJson) { this.entrantsJson = entrantsJson; }
    public String getPraiseJson() { return praiseJson; }
    public void setPraiseJson(String praiseJson) { this.praiseJson = praiseJson; }
}
