package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalMailMessage;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalMailMessageRepository extends JpaRepository<OriginalMailMessage, Long> {

    List<OriginalMailMessage> findByPlayerIdAndDeletedFalseOrderByCreatedAtDescIdDesc(Long playerId);

    Optional<OriginalMailMessage> findByIdAndPlayerIdAndDeletedFalse(Long id, Long playerId);

    boolean existsByPlayerIdAndSeedKey(Long playerId, String seedKey);

    void deleteByPlayerId(Long playerId);
}
