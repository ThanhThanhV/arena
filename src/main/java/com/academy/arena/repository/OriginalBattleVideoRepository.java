package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalBattleVideo;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface OriginalBattleVideoRepository extends JpaRepository<OriginalBattleVideo, Long> {
    List<OriginalBattleVideo> findTop40ByOrderByLikesCountDescIdDesc();
    List<OriginalBattleVideo> findTop40ByCategoryInOrderByIdDesc(Collection<String> categories);
    List<OriginalBattleVideo> findTop30ByOwnerPlayerIdOrderByIdDesc(Long ownerPlayerId);
    List<OriginalBattleVideo> findByIdIn(Collection<Long> ids);
    void deleteByOwnerPlayerId(Long ownerPlayerId);
}
