package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalTotemCard;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalTotemCardRepository extends JpaRepository<OriginalTotemCard, Long> {
    Optional<OriginalTotemCard> findByPlayerIdAndTotemId(Long playerId, int totemId);
    List<OriginalTotemCard> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
