package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalRebornBossState;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface OriginalRebornBossRepository extends JpaRepository<OriginalRebornBossState, Integer> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT b FROM OriginalRebornBossState b WHERE b.slot = :slot")
    Optional<OriginalRebornBossState> findForUpdate(@Param("slot") int slot);
}
