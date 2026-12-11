package com.academy.arena.repository;

import com.academy.arena.domain.entity.ArenaProfile;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface ArenaProfileRepository extends JpaRepository<ArenaProfile, Long> {
    Optional<ArenaProfile> findByPlayerId(Long playerId);

    List<ArenaProfile> findByPlayerIdIn(Collection<Long> playerIds);

    void deleteByPlayerId(Long playerId);
}
