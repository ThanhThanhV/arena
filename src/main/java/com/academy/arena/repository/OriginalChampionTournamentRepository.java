package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalChampionTournament;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface OriginalChampionTournamentRepository extends JpaRepository<OriginalChampionTournament, Long> {
    Optional<OriginalChampionTournament> findByPlayDay(LocalDate playDay);

    Optional<OriginalChampionTournament> findFirstByOrderByPlayDayDesc();

    Optional<OriginalChampionTournament> findFirstByFinishedTrueOrderByPlayDayDesc();

    List<OriginalChampionTournament> findByFinishedFalseOrderByPlayDayAsc();

    List<OriginalChampionTournament> findByPlayDayBefore(LocalDate day);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT t FROM OriginalChampionTournament t WHERE t.id = :id")
    Optional<OriginalChampionTournament> findByIdForUpdate(@Param("id") Long id);
}
