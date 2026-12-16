package com.academy.arena.repository;

import com.academy.arena.domain.entity.HeroInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface HeroInstanceRepository extends JpaRepository<HeroInstance, Long> {
    List<HeroInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    /** Canonical APK roster queries. */
    List<HeroInstance> findByPlayerIdAndOriginalHeroIdOrderByIdAsc(Long playerId, Long originalHeroId);
    boolean existsByPlayerIdAndOriginalHeroId(Long playerId, Long originalHeroId);
    List<HeroInstance> findByOriginalHeroIdIsNotNullOrderByOriginalHeroIdAsc();

    /** @deprecated Prototype queries; remove after the identity cutover. */
    @Deprecated
    List<HeroInstance> findByPlayerIdAndTemplateCodeOrderByIdAsc(Long playerId, String templateCode);
    @Deprecated
    boolean existsByPlayerIdAndTemplateCode(Long playerId, String templateCode);
    long countByPlayerId(Long playerId);
    Optional<HeroInstance> findByIdAndPlayerId(Long id, Long playerId);
    void deleteByPlayerId(Long playerId);
}
