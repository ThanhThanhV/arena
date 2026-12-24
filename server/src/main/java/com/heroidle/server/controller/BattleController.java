package com.heroidle.server.controller;

import com.heroidle.server.dto.BattleRequest;
import com.heroidle.server.dto.BattleResponse;
import com.heroidle.server.dto.GameDataResponse;
import com.heroidle.server.service.BattleService;
import com.heroidle.server.service.GameDataService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API thử trận: hai đội do client tự chọn, chưa gắn với tài khoản nào. */
@RestController
@RequestMapping("/api")
public class BattleController {
    private final BattleService battleService;
    private final GameDataService gameDataService;

    public BattleController(BattleService battleService, GameDataService gameDataService) {
        this.battleService = battleService;
        this.gameDataService = gameDataService;
    }

    @GetMapping("/data")
    public GameDataResponse data() {
        return gameDataService.gameData();
    }

    @PostMapping("/battle")
    public BattleResponse battle(@RequestBody BattleRequest request) {
        return battleService.fight(request);
    }
}
