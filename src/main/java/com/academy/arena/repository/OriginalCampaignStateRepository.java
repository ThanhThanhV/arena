package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalCampaignState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalCampaignStateRepository extends JpaRepository<OriginalCampaignState, Long> {
    Optional<OriginalCampaignState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
