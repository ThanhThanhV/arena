package com.academy.arena.repository;

import com.academy.arena.domain.entity.QuestProgress;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface QuestProgressRepository extends JpaRepository<QuestProgress, Long> {
    Optional<QuestProgress> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
