package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface OriginalHeroInstanceRepository extends JpaRepository<OriginalHeroInstance, Long> {
    List<OriginalHeroInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<OriginalHeroInstance> findByIdAndPlayerId(Long id, Long playerId);
    Optional<OriginalHeroInstance> findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(Long playerId, Long originalHeroId);
    boolean existsByPlayerIdAndOriginalHeroId(Long playerId, Long originalHeroId);
    long countByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);

    /** PERF-2: danh sách người chơi có ít nhất 1 tướng gốc (không nạp hàng nghìn entity như findAll()). */
    @Query("select distinct h.playerId from OriginalHeroInstance h where h.playerId is not null")
    List<Long> findDistinctOwnerPlayerIds();

    /**
     * Revision fingerprint for the player's canonical collection.
     * @Version changes on every managed entity update; count/max id also detect inserts/deletes.
     */
    @Query("select count(h), coalesce(sum(h.version), 0), coalesce(max(h.id), 0) "
            + "from OriginalHeroInstance h where h.playerId = :playerId")
    List<Object[]> getCollectionRevision(@Param("playerId") Long playerId);
}
