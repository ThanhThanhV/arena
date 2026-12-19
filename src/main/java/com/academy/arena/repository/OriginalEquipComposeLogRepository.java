package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalEquipComposeLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface OriginalEquipComposeLogRepository extends JpaRepository<OriginalEquipComposeLog, Long> {
    List<OriginalEquipComposeLog> findTop50ByPlayerIdOrderByCreatedAtDescIdDesc(Long playerId);

    void deleteByPlayerId(Long playerId);
}
