package com.academy.arena.repository;

import com.academy.arena.domain.entity.PlayerProfile;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

public interface PlayerProfileRepository extends JpaRepository<PlayerProfile, Long> {
    Optional<PlayerProfile> findFirstByOrderByIdAsc();

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT p FROM PlayerProfile p WHERE p.id = (SELECT MIN(p2.id) FROM PlayerProfile p2)")
    Optional<PlayerProfile> findLowestIdForUpdate();

    /** Nhóm 3 — tìm bạn theo tên. */
    List<PlayerProfile> findTop10ByUsernameContainingIgnoreCaseOrderByIdAsc(String keyword);

    /** Nhóm 3 — gợi ý kết bạn: người chơi hoạt động gần đây. */
    List<PlayerProfile> findTop20ByLastActiveAtAfterOrderByLastActiveAtDesc(Instant since);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT p FROM PlayerProfile p WHERE p.id = :id")
    Optional<PlayerProfile> findByIdForUpdate(@Param("id") Long id);

    @Query("SELECT p FROM PlayerProfile p WHERE p.id NOT IN (SELECT u.playerId FROM UserAccount u) ORDER BY p.id ASC")
    List<PlayerProfile> findGuestProfilesOrderByIdAsc();

    @Query("SELECT p.id FROM PlayerProfile p WHERE p.id NOT IN (SELECT u.playerId FROM UserAccount u) ORDER BY p.id ASC")
    List<Long> findGuestProfileIdsOrderByIdAsc();

    @Query("SELECT p FROM PlayerProfile p WHERE p.id NOT IN (SELECT u.playerId FROM UserAccount u) AND COALESCE(p.lastActiveAt, p.lastAfkClaimAt) < :cutoff")
    List<PlayerProfile> findStaleGuestProfiles(@Param("cutoff") Instant cutoff);

    @Modifying(clearAutomatically = false, flushAutomatically = false)
    @Query("UPDATE PlayerProfile p SET p.lastActiveAt = :now WHERE p.id = :id AND (p.lastActiveAt IS NULL OR p.lastActiveAt < :cutoff)")
    int touchLastActiveAt(@Param("id") Long id, @Param("now") Instant now, @Param("cutoff") Instant cutoff);
}
