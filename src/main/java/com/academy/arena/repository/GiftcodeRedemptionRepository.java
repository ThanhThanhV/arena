package com.academy.arena.repository;

import com.academy.arena.domain.entity.GiftcodeRedemption;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface GiftcodeRedemptionRepository extends JpaRepository<GiftcodeRedemption, Long> {
    boolean existsByPlayerIdAndCodeIgnoreCase(Long playerId, String code);

    List<GiftcodeRedemption> findByPlayerIdOrderByRedeemedAtDesc(Long playerId);

    void deleteByPlayerId(Long playerId);
}
