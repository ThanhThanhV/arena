package com.academy.arena;

import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalArenaOpponentFactory;
import com.academy.arena.service.OriginalArenaOpponentFactory.BotSeed;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Stream;

import static org.junit.jupiter.api.Assertions.*;

/** Songoku, Asta, Orochi, Asuka trong đội máy (Đấu Trường, Giải Vô Địch) phải biến hình như của người chơi. */
@SpringBootTest
class BotHeroTransformTest {

    private static final Set<String> TRANSFORM_HEROES =
            Set.of("ORIGINAL_51502", "ORIGINAL_51519", "ORIGINAL_52513", "ORIGINAL_43517");
    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);

    @Autowired private OriginalArenaOpponentFactory opponents;
    private final CombatEngineService engine = new CombatEngineService();

    @Test
    void botHeroesTransformOnBothSides() {
        Set<String> transformed = new TreeSet<>();
        for (BotSeed bot : opponents.botRoster()) {
            for (long seed = 1; seed <= 8; seed++) {
                List<CombatUnit> left = opponents.buildBotOpponent(bot, 1, true).enemyUnits();
                List<CombatUnit> right = opponents.buildBotOpponent(bot, 1, false).enemyUnits();
                List<CombatUnit> all = Stream.concat(left.stream(), right.stream()).toList();
                for (CombatUnit u : all) {
                    assertEquals(TRANSFORM_HEROES.contains(u.getTemplate().code()), u.getTransformKit() != null, u.getTemplate().name());
                }
                List<BattleEventDto> events = engine.simulate(1, "T", "T", "bg_1", left, right, NONE, NONE, seed).events();
                for (CombatUnit u : all) {
                    if (events.stream().anyMatch(e -> e.type() == BattleEventType.TRANSFORM && u.getUnitId().equals(e.actorUnitId()))) {
                        transformed.add(u.getUnitId().charAt(0) + " " + u.getTemplate().name());
                    }
                }
            }
        }
        assertEquals(8, transformed.size(), "Cả 4 tướng phải biến hình ở cả hai phía: " + transformed);
    }
}
