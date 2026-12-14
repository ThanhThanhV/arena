package com.academy.arena.repository;

import com.academy.arena.domain.entity.DuelMonsterInstance;
import com.academy.arena.domain.enums.DuelMonsterCode;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface DuelMonsterRepository extends JpaRepository<DuelMonsterInstance, Long> {
    List<DuelMonsterInstance> findByPlayerIdOrderByIdAsc(Long playerId);

    Optional<DuelMonsterInstance> findByPlayerIdAndMonsterCode(Long playerId, DuelMonsterCode monsterCode);

    long countByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
