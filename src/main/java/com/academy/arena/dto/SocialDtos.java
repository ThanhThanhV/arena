package com.academy.arena.dto;

import java.util.List;

/** Nhóm 3 — DTO cho Bạn bè, Chat và danh sách thành viên Bang hội. */
public final class SocialDtos {

    private SocialDtos() {
    }

    /** Một người chơi thật (bạn bè / lời mời / gợi ý / thành viên bang). */
    public record PlayerBriefDto(
            Long playerId,
            String username,
            int level,
            long power,
            String titleName,
            String avatarKey,
            boolean online,
            String lastSeen,
            boolean giftSentToday,
            boolean giftWaiting,
            String relation
    ) {
    }

    public record FriendsOverviewDto(
            List<PlayerBriefDto> friends,
            List<PlayerBriefDto> incoming,
            List<PlayerBriefDto> outgoing,
            int maxFriends,
            int giftsWaiting,
            int giftPointsEach,
            int giftsClaimedToday,
            int dailyGiftClaimLimit,
            int friendshipPoints,
            boolean hasRedDot
    ) {
        public FriendsOverviewDto(List<PlayerBriefDto> friends, List<PlayerBriefDto> incoming,
                                  List<PlayerBriefDto> outgoing, int maxFriends, int giftsWaiting,
                                  int giftPointsEach, int giftsClaimedToday, int dailyGiftClaimLimit,
                                  int friendshipPoints) {
            this(friends, incoming, outgoing, maxFriends, giftsWaiting, giftPointsEach,
                    giftsClaimedToday, dailyGiftClaimLimit, friendshipPoints,
                    !incoming.isEmpty() || (giftsWaiting > 0 && giftsClaimedToday < dailyGiftClaimLimit));
        }
    }

    public record FriendSearchDto(List<PlayerBriefDto> results) {
    }

    public record ChatMessageDto(
            Long id,
            Long senderId,
            String senderName,
            int senderLevel,
            String senderTitle,
            String content,
            long epochMillis,
            boolean mine,
            String senderAvatar
    ) {
        public ChatMessageDto(Long id, Long senderId, String senderName, int senderLevel,
                              String senderTitle, String content, long epochMillis, boolean mine) {
            this(id, senderId, senderName, senderLevel, senderTitle, content, epochMillis, mine, null);
        }
    }

    public record ChatFeedDto(
            String channel,
            boolean guildAvailable,
            String guildName,
            List<ChatMessageDto> messages
    ) {
    }

    public record ChatSendRequest(String channel, String content) {
    }

    public record GuildMemberDto(
            PlayerBriefDto player,
            String roleTitle,
            long contribution,
            boolean me
    ) {
    }

    public record GuildMembersDto(
            boolean inGuild,
            String guildName,
            boolean npcGuild,
            List<GuildMemberDto> members
    ) {
    }
}
