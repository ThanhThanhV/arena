package com.academy.arena.repository;

import com.academy.arena.domain.entity.HeroInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface HeroInstanceRepository extends JpaRepository<HeroInstance, Long> {
    List<HeroInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<HeroInstance> findByPlayerIdAndTemplateCode(Long playerId, String templateCode);
    Optional<HeroInstance> findByIdAndPlayerId(Long id, Long playerId);
    void deleteByPlayerId(Long playerId);
}
