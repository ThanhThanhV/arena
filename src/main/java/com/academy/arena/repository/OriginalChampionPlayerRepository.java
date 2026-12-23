package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalChampionPlayer;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalChampionPlayerRepository extends JpaRepository<OriginalChampionPlayer, Long> {
    Optional<OriginalChampionPlayer> findByPlayerId(Long playerId);

    List<OriginalChampionPlayer> findByTournamentId(Long tournamentId);

    void deleteByPlayerId(Long playerId);
}
