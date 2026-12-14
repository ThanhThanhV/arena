package com.academy.arena.dto;

import java.util.List;

public record SummonResultDto(
        List<SummonPullDto> pulls,
        int pityCounter,
        int remainingTickets,
        long remainingGems,
        String banner,
        boolean usedFreePull,
        SummonInfoDto info
) {
}
