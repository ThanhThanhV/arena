package com.heroidle.server.service;

import com.heroidle.battle.BattleReport;
import com.heroidle.battle.BattleSimulator;
import com.heroidle.battle.BattleSlot;
import com.heroidle.battle.HeroRoster;
import com.heroidle.server.dto.BattleRequest;
import com.heroidle.server.dto.BattleResponse;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class BattleService {
    private static final int MAX_LEVEL = 200;

    private final BattleSimulator simulator;
    private final HeroRoster roster;

    public BattleService(BattleSimulator simulator, HeroRoster roster) {
        this.simulator = simulator;
        this.roster = roster;
    }

    public BattleResponse fight(BattleRequest request) {
        BattleReport report = simulator.simulate(team(request.attackers()), team(request.defenders()), request.seed());
        return new BattleResponse(report.toJson(), report.finalHp());
    }

    private List<BattleSlot> team(List<BattleRequest.Slot> slots) {
        return slots.stream().map(this::toBattleSlot).toList();
    }

    private BattleSlot toBattleSlot(BattleRequest.Slot slot) {
        if (slot.level() > MAX_LEVEL) {
            throw new IllegalArgumentException("Cấp tối đa " + MAX_LEVEL);
        }
        return new BattleSlot(roster.get(slot.hero()), slot.cell(), slot.level());
    }
}
