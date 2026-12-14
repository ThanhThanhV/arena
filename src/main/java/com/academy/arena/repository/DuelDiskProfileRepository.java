package com.academy.arena.repository;

import com.academy.arena.domain.entity.DuelDiskProfile;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface DuelDiskProfileRepository extends JpaRepository<DuelDiskProfile, Long> {
    Optional<DuelDiskProfile> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
