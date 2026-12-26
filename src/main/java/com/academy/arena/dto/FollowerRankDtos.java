package com.academy.arena.dto;

import java.util.List;

/** Xếp hạng Grand (MSGID_WORLDRANK_ATTENDANT_LIST_RESP → UIMyHeroFollowerRank). */
public final class FollowerRankDtos {

    private FollowerRankDtos() {
    }

    /** entries đã sắp theo lực chiến giảm dần. */
    public record FollowerRankDto(List<FollowerRankEntryDto> entries) {
    }

    /** rank = thứ hạng trong nhóm cùng originalHeroId (RankCache.getFollowerRankbyHeroid). */
    public record FollowerRankEntryDto(int rank, long heroInstanceId, long originalHeroId, String heroName,
                                       String modelId, int race, int quality, int level, int stars,
                                       long playerId, String playerName, long power, boolean mine) {
    }
}
