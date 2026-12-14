package com.academy.arena.dto;

import java.util.List;

public record AwakeningRequest(
        List<Long> selfFodderHeroIds,
        Long partnerFodderHeroId,
        boolean usePartnerHeroAsFodder,
        List<Long> factionFodderHeroIds,
        List<Long> factionShardHeroIds
) {
    public AwakeningRequest(boolean usePartnerHeroAsFodder,
                            List<Long> factionFodderHeroIds,
                            List<Long> factionShardHeroIds) {
        this(List.of(), null, usePartnerHeroAsFodder, factionFodderHeroIds, factionShardHeroIds);
    }
}
