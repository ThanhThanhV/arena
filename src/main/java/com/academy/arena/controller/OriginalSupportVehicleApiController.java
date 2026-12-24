package com.academy.arena.controller;

import com.academy.arena.dto.OriginalSupportVehicleDtos.ReliefClaimDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.ReliefUnlockDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.VehicleActionResultDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.VehicleOverviewDto;
import com.academy.arena.service.OriginalReliefUnlockService;
import com.academy.arena.service.OriginalSupportVehicleService;
import org.springframework.web.bind.annotation.*;

/** F30 — REST API Chiến Xa / Thần Giáp Cơ (SUPPORTVEHICLE_INFO / STRENG / REFORM, Luật 100). */
@RestController
@RequestMapping("/api/original/support-vehicle")
public class OriginalSupportVehicleApiController {

    private final OriginalSupportVehicleService service;
    private final OriginalReliefUnlockService unlock;

    public OriginalSupportVehicleApiController(OriginalSupportVehicleService service, OriginalReliefUnlockService unlock) {
        this.service = service;
        this.unlock = unlock;
    }

    @GetMapping
    public VehicleOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/strengthen")
    public VehicleActionResultDto strengthen(@RequestParam(defaultValue = "1") int times) {
        return service.strengthen(times);
    }

    /** Nhiệm vụ mở khóa Viện Quân (UIHelpTask). */
    @GetMapping("/relief-unlock")
    public ReliefUnlockDto reliefUnlock() {
        return unlock.view();
    }

    @PostMapping("/relief-unlock/{taskId}/claim")
    public ReliefClaimDto claimReliefTask(@PathVariable int taskId) {
        return unlock.claim(taskId);
    }

    @PostMapping("/reform")
    public VehicleActionResultDto reform() {
        return service.reform();
    }
}
