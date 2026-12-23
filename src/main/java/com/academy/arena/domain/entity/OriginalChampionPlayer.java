package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** Trạng thái Giải Vô Địch của người chơi: Xu Dự Đoán của kỳ đang diễn ra, hạng cao nhất, lượt thích trong ngày. */
@Entity
@Table(name = "original_champion_players",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_champion_player", columnNames = "player_id"))
public class OriginalChampionPlayer {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** Kỳ giải mà {@link #chips} thuộc về. */
    @Column(name = "tournament_id")
    private Long tournamentId;

    @Column(nullable = false)
    private long chips;

    /** 0 = chưa từng có hạng. */
    @Column(name = "best_rank", nullable = false)
    private int bestRank;

    @Column(name = "praise_day")
    private LocalDate praiseDay;

    /** Các khóa đã thích trong ngày, cách nhau dấu phẩy. */
    @Column(name = "praised_keys", length = 200)
    private String praisedKeys = "";

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public Long getTournamentId() { return tournamentId; }
    public void setTournamentId(Long tournamentId) { this.tournamentId = tournamentId; }
    public long getChips() { return chips; }
    public void setChips(long chips) { this.chips = chips; }
    public int getBestRank() { return bestRank; }
    public void setBestRank(int bestRank) { this.bestRank = bestRank; }
    public LocalDate getPraiseDay() { return praiseDay; }
    public void setPraiseDay(LocalDate praiseDay) { this.praiseDay = praiseDay; }
    public String getPraisedKeys() { return praisedKeys; }
    public void setPraisedKeys(String praisedKeys) { this.praisedKeys = praisedKeys; }
}
