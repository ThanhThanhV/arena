package com.academy.arena.repository;

import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface RelicRepository extends JpaRepository<RelicInstance, Long> {

    List<RelicInstance> findByPlayerIdOrderByIdAsc(Long playerId);

    List<RelicInstance> findByPlayerIdAndEquippedHeroId(Long playerId, Long equippedHeroId);

    List<RelicInstance> findByPlayerIdAndEquippedOriginalHeroInstanceId(Long playerId, Long equippedOriginalHeroInstanceId);

    Optional<RelicInstance> findByIdAndPlayerId(Long id, Long playerId);

    List<RelicInstance> findByPlayerIdAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(Long playerId, RelicGrade grade);

    List<RelicInstance> findByPlayerIdAndSlotTypeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
            Long playerId, RelicSlotType slotType, RelicGrade grade);

    List<RelicInstance> findByPlayerIdAndSlotTypeAndSetTypeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
            Long playerId, RelicSlotType slotType, RelicSetType setType, RelicGrade grade);

    long countByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
