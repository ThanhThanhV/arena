package com.heroidle.server.config;

import com.heroidle.battle.BattleSimulator;
import com.heroidle.battle.HeroRoster;
import com.heroidle.battle.model.BattleData;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** Đưa battle-core vào Spring. Core là Java thuần, không biết gì về Spring. */
@Configuration
public class BattleConfig {

    @Bean
    public BattleData battleData() {
        return BattleData.standard();
    }

    @Bean
    public HeroRoster heroRoster(BattleData data) {
        return HeroRoster.standard(data);
    }

    @Bean
    public BattleSimulator battleSimulator(BattleData data) {
        return new BattleSimulator(data);
    }
}
