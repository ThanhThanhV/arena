package com.academy.arena;

import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.StatCalculatorService;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Bảng thuộc tính chi tiết phải hiện phần phòng thủ lấy từ thiên phú, cộng với phần có sẵn. */
class DisplayedGuardStatsTest {

    @Test
    void guardTalentsShowUpOnTopOfExistingAttributes() {
        HeroStatsDto base = new HeroStatsDto(1_000, 100, 50, 10, 0.1, 500);
        base = base.withExtra(base.extra().plus(id -> id == 16 ? 1_000 : id == 127 ? 280 : 0));
        HeroStatsDto.Extra shown = StatCalculatorService.withDisplayedGuards(base,
                Map.of(TalentCode.IRON_WALL, 4, TalentCode.MAGIC_WARD, 2, TalentCode.ODD_GUARD, 4)).extra();
        assertEquals(0.30, shown.physReduction(), 1e-9);
        assertEquals(0.10, shown.magicReduction(), 1e-9);
        assertEquals(1_080.0, shown.abnormalGuard(), 1e-9);
        assertEquals(base.extra(), StatCalculatorService.withDisplayedGuards(base, Map.of()).extra());
    }
}
