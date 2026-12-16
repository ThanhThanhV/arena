package com.academy.arena.domain.catalog;

import java.util.Map;

/** Exact source values from one TAB_StarModel row; attributes retain original APK IDs. */
public record OriginalHeroStarModel(
        long originalHeroId,
        long sourceStarId,
        int star,
        int quality,
        long iconId,
        long roleShapesId,
        long pictureId,
        int maxLevel,
        Map<Integer, Long> attributes
) {
    public OriginalHeroStarModel {
        attributes = Map.copyOf(attributes);
    }
}
