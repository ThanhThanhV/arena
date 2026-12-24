package com.heroidle.server.dto;

import java.util.List;

public record BattleRequest(long seed, List<Slot> attackers, List<Slot> defenders) {

    public BattleRequest {
        attackers = attackers == null ? List.of() : attackers;
        defenders = defenders == null ? List.of() : defenders;
    }

    /** cell từ 0 đến 8: hàng × 3 + làn, hàng 0 là hàng trước. */
    public record Slot(String hero, int cell, int level) { }
}
