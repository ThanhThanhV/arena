package com.academy.arena.controller;

import com.academy.arena.dto.ResonanceDtos.EquipInheritDetailDto;
import com.academy.arena.dto.ResonanceDtos.RemoveSlotPreviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceEquipOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceHistoryDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.service.ResonanceService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** F20 — API Tháp Cộng Hưởng chuẩn APK (UIResonance: Cấp Cộng Hưởng, Tăng Biên Độ, CD 24h & Kế Thừa Trang Bị). */
@RestController
@RequestMapping("/api/resonance")
public class ResonanceApiController {

    private final ResonanceService service;

    public ResonanceApiController(ResonanceService service) {
        this.service = service;
    }

    @GetMapping
    public ResonanceOverviewDto getOverview() {
        return service.getOverview();
    }

    @PostMapping("/slots/{slotIndex}/assign")
    public ResonanceOverviewDto assign(@PathVariable int slotIndex, @RequestParam long instanceId) {
        return service.assignSlot(slotIndex, instanceId);
    }

    @GetMapping("/slots/{slotIndex}/remove-preview")
    public RemoveSlotPreviewDto removePreview(@PathVariable int slotIndex) {
        return service.previewRemoveSlot(slotIndex);
    }

    @DeleteMapping("/slots/{slotIndex}")
    public ResonanceOverviewDto remove(@PathVariable int slotIndex) {
        return service.removeSlot(slotIndex);
    }

    @PostMapping("/slots/{slotIndex}/clean-cd")
    public ResonanceOverviewDto cleanCooldown(@PathVariable int slotIndex) {
        return service.cleanSlotCooldown(slotIndex);
    }

    @PostMapping("/slots/unlock")
    public ResonanceOverviewDto unlockSlot(@RequestParam(defaultValue = "false") boolean useGems) {
        return service.unlockNextSlot(useGems);
    }

    @PostMapping("/amplify")
    public ResonanceOverviewDto activateAmplification() {
        return service.activateAmplification();
    }

    @PostMapping("/level-up")
    public ResonanceOverviewDto levelUpAmplified() {
        return service.levelUpAmplified();
    }

    @GetMapping("/history")
    public ResonanceHistoryDto getHistory() {
        return service.getHistory();
    }

    // ======================== Tab 2: Kế Thừa Trang Bị (Luật 108) ========================

    @GetMapping("/equip")
    public ResonanceEquipOverviewDto getEquipOverview() {
        return service.getEquipOverview();
    }

    @PostMapping("/equip/groups/{position}/parent")
    public ResonanceEquipOverviewDto assignEquipParent(
            @PathVariable int position, @RequestParam long instanceId) {
        return service.assignEquipParent(position, instanceId);
    }

    @DeleteMapping("/equip/groups/{position}/parent")
    public ResonanceEquipOverviewDto removeEquipParent(@PathVariable int position) {
        return service.removeEquipParent(position);
    }

    @PostMapping("/equip/groups/{position}/children/{childIndex}/unlock")
    public ResonanceEquipOverviewDto unlockEquipChild(
            @PathVariable int position, @PathVariable int childIndex) {
        return service.unlockEquipChildSlot(position, childIndex);
    }

    @PostMapping("/equip/groups/{position}/children/{childIndex}")
    public ResonanceEquipOverviewDto assignEquipChild(
            @PathVariable int position, @PathVariable int childIndex, @RequestParam long instanceId) {
        return service.assignEquipChild(position, childIndex, instanceId);
    }

    @DeleteMapping("/equip/groups/{position}/children/{childIndex}")
    public ResonanceEquipOverviewDto removeEquipChild(
            @PathVariable int position, @PathVariable int childIndex) {
        return service.removeEquipChild(position, childIndex);
    }

    @GetMapping("/equip/groups/{position}/children/{childIndex}/detail")
    public EquipInheritDetailDto getEquipChildDetail(
            @PathVariable int position, @PathVariable int childIndex) {
        return service.getEquipChildDetail(position, childIndex);
    }

    @PutMapping("/equip/groups/{position}/children/{childIndex}/toggle")
    public ResonanceEquipOverviewDto toggleEquipChild(
            @PathVariable int position,
            @PathVariable int childIndex,
            @RequestParam(required = false) Boolean inheritRune,
            @RequestParam(required = false) Boolean inheritTalent,
            @RequestParam(required = false) Boolean inheritTreasure) {
        return service.toggleEquipChildInheritance(position, childIndex, inheritRune, inheritTalent, inheritTreasure);
    }
}
