package com.academy.arena.dto;

import com.academy.arena.domain.enums.TalentCategory;
import com.academy.arena.domain.enums.TalentCode;

import java.util.List;

public record TalentCatalogEntryDto(
        TalentCode code,
        String name,
        String icon,
        TalentCategory category,
        String categoryName,
        String categoryColor,
        String summary,
        List<String> gradeDescriptions,
        long learnGoldCost,
        long learnEssenceCost,
        long learnShardCost,
        boolean exclusive,
        boolean soldInShop,
        long decomposeShards,
        int originalChipId
) {
}
