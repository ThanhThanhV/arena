package com.academy.arena.controller;

import com.academy.arena.dto.OriginalSupportVehicleDtos.VehicleActionResultDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.VehicleOverviewDto;
import com.academy.arena.service.OriginalSupportVehicleService;
import org.springframework.web.bind.annotation.*;

/** F30 — REST API Chiến Xa / Thần Giáp Cơ (SUPPORTVEHICLE_INFO / STRENG / REFORM, Luật 100). */
@RestController
@RequestMapping("/api/original/support-vehicle")
public class OriginalSupportVehicleApiController {

    private final OriginalSupportVehicleService service;

    public OriginalSupportVehicleApiController(OriginalSupportVehicleService service) {
        this.service = service;
    }

    @GetMapping
    public VehicleOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/strengthen")
    public VehicleActionResultDto strengthen(@RequestParam(defaultValue = "1") int times) {
        return service.strengthen(times);
    }

    @PostMapping("/reform")
    public VehicleActionResultDto reform() {
        return service.reform();
    }
}
