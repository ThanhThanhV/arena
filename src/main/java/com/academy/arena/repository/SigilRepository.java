package com.academy.arena.repository;

import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface SigilRepository extends JpaRepository<SigilInstance, Long> {
    long countByPlayerId(Long playerId);

    List<SigilInstance> findByPlayerIdOrderByIdAsc(Long playerId);

    Optional<SigilInstance> findByIdAndPlayerId(Long id, Long playerId);

    List<SigilInstance> findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(Long playerId, Long equippedHeroId);

    List<SigilInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(Long playerId, Long equippedOriginalHeroInstanceId);

    Optional<SigilInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(Long playerId, Long equippedOriginalHeroInstanceId, Integer equippedSlotIndex);

    Optional<SigilInstance> findByPlayerIdAndEquippedHeroIdAndEquippedSlotIndex(Long playerId, Long equippedHeroId, Integer equippedSlotIndex);

    List<SigilInstance> findByPlayerIdAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(Long playerId, SigilGrade grade);

    List<SigilInstance> findByPlayerIdAndSigilTypeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
            Long playerId, SigilType sigilType, SigilGrade grade);

    void deleteByPlayerId(Long playerId);
}
