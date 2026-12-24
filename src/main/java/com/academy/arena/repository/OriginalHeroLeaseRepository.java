package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHeroLease;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface OriginalHeroLeaseRepository extends JpaRepository<OriginalHeroLease, Long> {
    Optional<OriginalHeroLease> findByPlayerId(Long playerId);

    List<OriginalHeroLease> findByPlayerIdIn(Collection<Long> playerIds);

    void deleteByPlayerId(Long playerId);
}
