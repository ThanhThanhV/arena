package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroLoadoutDtos.C10CatalogSummaryDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipAutoComposePreviewDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipCompRecipeDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipComposeLogDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSmeltResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSynthesizeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalEquipmentItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicDetailDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicExchangeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicExchangeTargetDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSellResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSynthesizeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicWashResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefinePreviewDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefineResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentForgetResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentUpgradeResultDto;
import com.academy.arena.service.OriginalHeroLoadoutService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** API Trang bị canonical (TAB_Item 4001..4004), Ấn Ký (TAB_Hero.u_Rune), Thiên Phú & Bảo Khí cho tướng gốc. */
@RestController
@RequestMapping("/api/original-heroes/loadout")
public class OriginalHeroLoadoutApiController {

    private final OriginalHeroLoadoutService service;

    public OriginalHeroLoadoutApiController(OriginalHeroLoadoutService service) {
        this.service = service;
    }

    @GetMapping("/equipment")
    public List<OriginalEquipmentItemDto> equipmentInventory() {
        return service.getEquipmentInventory();
    }

    @PostMapping("/equipment/craft")
    public OriginalEquipmentItemDto craftEquipment(@RequestParam int configId) {
        return service.craftEquipment(configId);
    }

    @PostMapping("/equipment/{equipmentId}/enhance")
    public OriginalEquipmentItemDto enhanceEquipment(@PathVariable long equipmentId) {
        return service.enhanceEquipment(equipmentId);
    }

    @GetMapping("/{instanceId}")
    public OriginalHeroLoadoutDto loadout(@PathVariable long instanceId) {
        return service.getLoadout(instanceId);
    }

    @PostMapping("/{instanceId}/equipment/{slotIndex}/equip")
    public OriginalHeroLoadoutDto equipEquipment(
            @PathVariable long instanceId,
            @PathVariable int slotIndex,
            @RequestParam long equipmentId) {
        return service.equipEquipment(instanceId, slotIndex, equipmentId);
    }

    @PostMapping("/{instanceId}/equipment/{slotIndex}/unequip")
    public OriginalHeroLoadoutDto unequipEquipment(@PathVariable long instanceId, @PathVariable int slotIndex) {
        return service.unequipEquipment(instanceId, slotIndex);
    }

    @PostMapping("/{instanceId}/equipment/quick-equip")
    public OriginalHeroLoadoutDto quickEquipEquipment(@PathVariable long instanceId) {
        return service.quickEquipEquipment(instanceId);
    }

    @PostMapping("/{instanceId}/equipment/unequip-all")
    public OriginalHeroLoadoutDto unequipAllEquipment(@PathVariable long instanceId) {
        return service.unequipAllEquipment(instanceId);
    }

    @PostMapping("/{instanceId}/runes/{slotIndex}/equip")
    public OriginalHeroLoadoutDto equipRune(
            @PathVariable long instanceId,
            @PathVariable int slotIndex,
            @RequestParam long sigilId) {
        return service.equipRune(instanceId, slotIndex, sigilId);
    }

    @PostMapping("/{instanceId}/runes/{slotIndex}/unequip")
    public OriginalHeroLoadoutDto unequipRune(@PathVariable long instanceId, @PathVariable int slotIndex) {
        return service.unequipRune(instanceId, slotIndex);
    }

    @PostMapping("/{instanceId}/talents/{slotIndex}/equip")
    public OriginalHeroLoadoutDto equipTalent(
            @PathVariable long instanceId,
            @PathVariable int slotIndex,
            @RequestParam long talentItemId) {
        return service.equipTalent(instanceId, slotIndex, talentItemId);
    }

    @PostMapping("/{instanceId}/talents/{slotIndex}/unequip")
    public OriginalHeroLoadoutDto unequipTalent(@PathVariable long instanceId, @PathVariable int slotIndex) {
        return service.unequipTalent(instanceId, slotIndex);
    }

    @PostMapping("/{instanceId}/talents/{slotIndex}/upgrade")
    public TalentUpgradeResultDto upgradeTalent(@PathVariable long instanceId, @PathVariable int slotIndex) {
        return service.upgradeTalent(instanceId, slotIndex);
    }

    @PostMapping("/{instanceId}/talents/{slotIndex}/forget")
    public TalentForgetResultDto forgetTalent(@PathVariable long instanceId, @PathVariable int slotIndex) {
        return service.forgetTalent(instanceId, slotIndex);
    }

    @PostMapping("/{instanceId}/relics/equip")
    public OriginalHeroLoadoutDto equipRelic(@PathVariable long instanceId, @RequestParam long relicId) {
        return service.equipRelic(instanceId, relicId);
    }

    @PostMapping("/{instanceId}/relics/unequip")
    public OriginalHeroLoadoutDto unequipRelic(@PathVariable long instanceId, @RequestParam long relicId) {
        return service.unequipRelic(instanceId, relicId);
    }

    @PostMapping("/{instanceId}/relics/quick-equip")
    public OriginalHeroLoadoutDto quickEquipRelics(@PathVariable long instanceId) {
        return service.quickEquipRelics(instanceId);
    }

    @PostMapping("/{instanceId}/relics/unequip-all")
    public OriginalHeroLoadoutDto unequipAllRelics(@PathVariable long instanceId) {
        return service.unequipAllRelics(instanceId);
    }

    @GetMapping("/c10-catalog")
    public C10CatalogSummaryDto c10Catalog() {
        return service.getC10CatalogSummary();
    }

    @GetMapping("/runes/{sigilId}/refine-preview")
    public RuneRefinePreviewDto refineRunePreview(@PathVariable long sigilId) {
        return service.getRuneRefinePreview(sigilId);
    }

    @PostMapping("/runes/{sigilId}/refine")
    public RuneRefineResultDto refineRune(@PathVariable long sigilId) {
        return service.refineRune(sigilId);
    }

    @GetMapping("/relics/{relicId}")
    public RelicDetailDto relicDetail(@PathVariable long relicId, @RequestParam(required = false) Long inheritorId) {
        return service.getRelicDetail(relicId, inheritorId);
    }

    @GetMapping("/relics/{relicId}/exchange-targets")
    public List<RelicExchangeTargetDto> relicExchangeTargets(@PathVariable long relicId) {
        return service.getRelicExchangeTargets(relicId);
    }

    @PostMapping("/relics/{relicId}/wash")
    public RelicWashResultDto washRelic(
            @PathVariable long relicId,
            @RequestParam(required = false) List<Integer> lock) {
        return service.washRelic(relicId, lock);
    }

    @PostMapping("/relics/{relicId}/replace")
    public RelicWashResultDto replaceRelicWash(@PathVariable long relicId) {
        return service.replaceRelicWash(relicId);
    }

    @PostMapping("/relics/{relicId}/synthesize")
    public RelicSynthesizeResultDto synthesizeRelic(
            @PathVariable long relicId,
            @RequestParam(required = false) List<Long> fodders,
            @RequestParam(required = false) List<String> keep) {
        return service.synthesizeRelic(relicId, fodders, keep);
    }

    @PostMapping("/relics/{relicId}/exchange")
    public RelicExchangeResultDto exchangeRelic(
            @PathVariable long relicId,
            @RequestParam int targetConfigId) {
        return service.exchangeRelic(relicId, targetConfigId);
    }

    @PostMapping("/relics/{relicId}/sell")
    public RelicSellResultDto sellRelic(@PathVariable long relicId) {
        return service.sellRelic(relicId);
    }

    @GetMapping("/equipment/recipes")
    public List<EquipCompRecipeDto> equipmentRecipes() {
        return service.getEquipCompRecipes();
    }

    @PostMapping("/equipment/synthesize")
    public EquipSynthesizeResultDto synthesizeEquipment(
            @RequestParam int targetConfigId,
            @RequestParam(defaultValue = "1") int times) {
        return service.synthesizeEquipment(targetConfigId, times);
    }

    @GetMapping("/equipment/synthesize-all/preview")
    public EquipAutoComposePreviewDto previewSynthesizeAllEquipments(
            @RequestParam(defaultValue = "0") int itemType) {
        return service.previewSynthesizeAllEquipments(itemType);
    }

    @PostMapping("/equipment/synthesize-all")
    public EquipSynthesizeResultDto synthesizeAllEquipments(
            @RequestParam(defaultValue = "0") int itemType) {
        return service.synthesizeAllEquipments(itemType);
    }

    @PostMapping("/equipment/smelt")
    public EquipSmeltResultDto smeltEquipments(@RequestParam(defaultValue = "2") int maxQuality) {
        return service.smeltLowEquipments(maxQuality);
    }

    @GetMapping("/equipment/compose-log")
    public List<EquipComposeLogDto> equipmentComposeLog() {
        return service.getEquipComposeLogs();
    }
}
