package com.academy.arena.repository;

import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.TalentCode;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface TalentItemRepository extends JpaRepository<TalentItemInstance, Long> {
    List<TalentItemInstance> findByPlayerIdOrderByIdAsc(Long playerId);

    List<TalentItemInstance> findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(Long playerId, Long equippedHeroId);

    List<TalentItemInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(Long playerId, Long equippedOriginalHeroInstanceId);

    Optional<TalentItemInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(Long playerId, Long equippedOriginalHeroInstanceId, Integer equippedSlotIndex);

    Optional<TalentItemInstance> findByIdAndPlayerId(Long id, Long playerId);

    Optional<TalentItemInstance> findByPlayerIdAndEquippedHeroIdAndEquippedSlotIndex(Long playerId, Long equippedHeroId, Integer equippedSlotIndex);

    List<TalentItemInstance> findByPlayerIdAndTalentCodeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
            Long playerId, TalentCode talentCode, int grade);

    long countByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
