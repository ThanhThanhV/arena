package com.heroidle.server.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.heroidle.battle.HeroRoster;
import com.heroidle.battle.model.BattleData;
import com.heroidle.server.dto.GameDataResponse;
import org.springframework.stereotype.Service;

import java.util.List;

/** Đọc cấu hình một lần lúc khởi động rồi dùng lại. */
@Service
public class GameDataService {
    private final ObjectMapper mapper;
    private final GameDataResponse gameData;

    public GameDataService(ObjectMapper mapper) {
        this.mapper = mapper;
        List<JsonNode> heroes = HeroRoster.ids().stream().map(id -> read(HeroRoster.source(id))).toList();
        this.gameData = new GameDataResponse(heroes,
                read(BattleData.resource("/battle/statuses.json")).get("statuses"),
                read(BattleData.resource("/battle/elements.json")));
    }

    public GameDataResponse gameData() {
        return gameData;
    }

    private JsonNode read(String json) {
        try {
            return mapper.readTree(json);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("File cấu hình hỏng", e);
        }
    }
}
