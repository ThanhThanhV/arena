package com.academy.arena.repository;

import com.academy.arena.domain.entity.ChatBlock;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ChatBlockRepository extends JpaRepository<ChatBlock, Long> {
    List<ChatBlock> findByPlayerIdOrderByIdDesc(Long playerId);

    boolean existsByPlayerIdAndBlockedId(Long playerId, Long blockedId);

    void deleteByPlayerIdAndBlockedId(Long playerId, Long blockedId);

    void deleteByPlayerIdOrBlockedId(Long playerId, Long blockedId);
}
