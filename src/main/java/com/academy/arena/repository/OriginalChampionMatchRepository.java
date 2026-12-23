package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalChampionMatch;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface OriginalChampionMatchRepository extends JpaRepository<OriginalChampionMatch, Long> {
    String HEAD = "SELECT new com.academy.arena.repository.OriginalChampionMatchHead(m.id, m.roundIndex, m.groupNo, "
            + "m.slotNo, m.atkKey, m.defKey, m.atkPlayerId, m.defPlayerId, m.featured, m.atkWin, m.hasReport) FROM OriginalChampionMatch m ";

    List<OriginalChampionMatch> findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(Long tournamentId, int roundIndex);

    @Query(HEAD + "WHERE m.tournamentId = :t ORDER BY m.roundIndex, m.groupNo, m.slotNo")
    List<OriginalChampionMatchHead> heads(@Param("t") Long tournamentId);

    @Query(HEAD + "WHERE m.tournamentId = :t AND m.roundIndex >= :r ORDER BY m.roundIndex, m.groupNo, m.slotNo")
    List<OriginalChampionMatchHead> headsFrom(@Param("t") Long tournamentId, @Param("r") int roundIndex);

    @Query(HEAD + "WHERE m.tournamentId = :t AND (m.atkPlayerId = :p OR m.defPlayerId = :p) ORDER BY m.roundIndex DESC")
    List<OriginalChampionMatchHead> headsOfPlayer(@Param("t") Long tournamentId, @Param("p") Long playerId);

    @Query(HEAD + "WHERE m.tournamentId = :t AND m.roundIndex = :r AND m.featured = true")
    Optional<OriginalChampionMatchHead> featured(@Param("t") Long tournamentId, @Param("r") int roundIndex);

    @Modifying
    @Query("DELETE FROM OriginalChampionMatch m WHERE m.tournamentId = :t")
    void deleteOfTournament(@Param("t") Long tournamentId);
}
