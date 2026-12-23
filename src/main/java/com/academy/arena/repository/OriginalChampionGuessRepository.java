package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalChampionGuess;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface OriginalChampionGuessRepository extends JpaRepository<OriginalChampionGuess, Long> {
    Optional<OriginalChampionGuess> findByPlayerIdAndMatchId(Long playerId, Long matchId);

    List<OriginalChampionGuess> findByMatchIdAndAwardIsNull(Long matchId);

    List<OriginalChampionGuess> findByPlayerIdAndTournamentIdOrderByIdDesc(Long playerId, Long tournamentId);

    void deleteByPlayerId(Long playerId);

    @Modifying
    @Query("DELETE FROM OriginalChampionGuess g WHERE g.tournamentId = :t")
    void deleteOfTournament(@Param("t") Long tournamentId);
}
