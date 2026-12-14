package com.academy.arena.repository;

import com.academy.arena.domain.entity.Friendship;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface FriendshipRepository extends JpaRepository<Friendship, Long> {
    List<Friendship> findByPlayerId(Long playerId);

    List<Friendship> findByFriendIdAndStatus(Long friendId, String status);

    List<Friendship> findByFriendIdAndGiftUnclaimedTrue(Long friendId);

    Optional<Friendship> findByPlayerIdAndFriendId(Long playerId, Long friendId);

    long countByPlayerIdAndStatus(Long playerId, String status);
}
