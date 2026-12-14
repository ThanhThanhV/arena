package com.academy.arena.repository;

import com.academy.arena.domain.entity.HeroShardStash;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface HeroShardStashRepository extends JpaRepository<HeroShardStash, Long> {
    List<HeroShardStash> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<HeroShardStash> findByPlayerIdAndTemplateCode(Long playerId, String templateCode);
    void deleteByPlayerId(Long playerId);
}
