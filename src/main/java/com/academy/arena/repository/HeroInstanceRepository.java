package com.academy.arena.repository;

import com.academy.arena.domain.entity.HeroInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface HeroInstanceRepository extends JpaRepository<HeroInstance, Long> {
    List<HeroInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    List<HeroInstance> findByPlayerIdAndTemplateCodeOrderByIdAsc(Long playerId, String templateCode);
    boolean existsByPlayerIdAndTemplateCode(Long playerId, String templateCode);
    long countByPlayerId(Long playerId);
    Optional<HeroInstance> findByIdAndPlayerId(Long id, Long playerId);
    void deleteByPlayerId(Long playerId);
}
