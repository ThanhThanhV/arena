package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.List;

/** Thưởng lên cấp (TAB_RoleExp.HeroLvDrop). */
@Component
public class OriginalGrowthCatalog {

    private final List<Integer> levelDrops;

    public OriginalGrowthCatalog(ObjectMapper mapper) {
        levelDrops = OriginalMonsterBook.ints(OriginalMonsterBook.read(mapper, "original-growth.json").path("levelDrops"));
    }

    /** Mã thưởng khi đạt tới {@code level}; 0 nếu bảng không có. */
    public int levelDrop(int level) { return level < 1 || level > levelDrops.size() ? 0 : levelDrops.get(level - 1); }
}
