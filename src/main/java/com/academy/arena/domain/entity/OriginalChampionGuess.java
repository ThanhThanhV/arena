package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

/** Lượt dự đoán của người chơi: mỗi vòng một lần, không đổi được. */
@Entity
@Table(name = "original_champion_guesses",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_champion_guess", columnNames = {"player_id", "match_id"}))
public class OriginalChampionGuess {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "tournament_id", nullable = false)
    private Long tournamentId;

    @Column(name = "match_id", nullable = false)
    private Long matchId;

    @Column(name = "pick_atk", nullable = false)
    private boolean pickAtk;

    @Column(nullable = false)
    private int amount;

    /** null = chưa có kết quả; 0 = đoán sai. */
    @Column
    private Integer award;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public Long getTournamentId() { return tournamentId; }
    public void setTournamentId(Long tournamentId) { this.tournamentId = tournamentId; }
    public Long getMatchId() { return matchId; }
    public void setMatchId(Long matchId) { this.matchId = matchId; }
    public boolean isPickAtk() { return pickAtk; }
    public void setPickAtk(boolean pickAtk) { this.pickAtk = pickAtk; }
    public int getAmount() { return amount; }
    public void setAmount(int amount) { this.amount = amount; }
    public Integer getAward() { return award; }
    public void setAward(Integer award) { this.award = award; }
}
