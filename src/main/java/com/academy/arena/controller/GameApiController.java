package com.academy.arena.controller;

import com.academy.arena.dto.AfkClaimResultDto;
import com.academy.arena.dto.ArtifactDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.CodexClaimResultDto;
import com.academy.arena.dto.DismantleResultDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FormationUpdateRequest;
import com.academy.arena.dto.GameStateDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.SummonResultDto;
import com.academy.arena.service.AfkService;
import com.academy.arena.service.ArtifactService;
import com.academy.arena.service.CampaignService;
import com.academy.arena.service.CodexService;
import com.academy.arena.service.EquipmentService;
import com.academy.arena.service.FormationService;
import com.academy.arena.service.GameStateService;
import com.academy.arena.service.HeroService;
import com.academy.arena.service.SummonService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
public class GameApiController {

    private final GameStateService gameStateService;
    private final AfkService afkService;
    private final HeroService heroService;
    private final EquipmentService equipmentService;
    private final ArtifactService artifactService;
    private final FormationService formationService;
    private final SummonService summonService;
    private final CampaignService campaignService;
    private final CodexService codexService;

    public GameApiController(GameStateService gameStateService,
                             AfkService afkService,
                             HeroService heroService,
                             EquipmentService equipmentService,
                             ArtifactService artifactService,
                             FormationService formationService,
                             SummonService summonService,
                             CampaignService campaignService,
                             CodexService codexService) {
        this.gameStateService = gameStateService;
        this.afkService = afkService;
        this.heroService = heroService;
        this.equipmentService = equipmentService;
        this.artifactService = artifactService;
        this.formationService = formationService;
        this.summonService = summonService;
        this.campaignService = campaignService;
        this.codexService = codexService;
    }

    @GetMapping("/state")
    public GameStateDto getState() {
        return gameStateService.getFullState();
    }

    @PostMapping("/afk/claim")
    public AfkClaimResultDto claimAfk() {
        return afkService.claimAfkRewards();
    }

    @PostMapping("/afk/quick-battle")
    public AfkClaimResultDto quickBattle() {
        return afkService.quickBattle();
    }

    @PostMapping("/heroes/{id}/level-up")
    public HeroDto levelUp(@PathVariable Long id, @RequestParam(defaultValue = "1") int times) {
        return heroService.levelUp(id, times);
    }

    @PostMapping("/heroes/{id}/breakthrough")
    public HeroDto breakthrough(@PathVariable Long id) {
        return heroService.breakthrough(id);
    }

    @PostMapping("/heroes/{id}/reset")
    public HeroDto resetHero(@PathVariable Long id) {
        return heroService.resetHero(id);
    }

    @PostMapping("/heroes/{id}/star-up")
    public HeroDto starUp(@PathVariable Long id, @RequestParam(required = false) Long fodderHeroId) {
        return heroService.starUp(id, fodderHeroId);
    }

    @PostMapping("/heroes/{id}/dismantle")
    public DismantleResultDto dismantle(@PathVariable Long id) {
        return heroService.dismantle(id);
    }

    @PostMapping("/heroes/{id}/buy-shards")
    public HeroDto buyShards(@PathVariable Long id) {
        return heroService.buyShards(id);
    }

    @PostMapping("/equipment/{id}/equip")
    public EquipmentDto equipGear(@PathVariable Long id, @RequestParam Long heroId) {
        return equipmentService.equip(id, heroId);
    }

    @PostMapping("/equipment/{id}/unequip")
    public EquipmentDto unequipGear(@PathVariable Long id) {
        return equipmentService.unequip(id);
    }

    @PostMapping("/equipment/{id}/enhance")
    public EquipmentDto enhanceGear(@PathVariable Long id, @RequestParam(defaultValue = "1") int times) {
        return equipmentService.enhance(id, times);
    }

    @PostMapping("/equipment/{id}/forge")
    public EquipmentDto forgeGear(@PathVariable Long id) {
        return equipmentService.forgeUpgrade(id);
    }

    @PostMapping("/artifacts/{code}/unlock")
    public ArtifactDto unlockArtifact(@PathVariable String code) {
        return artifactService.unlock(code);
    }

    @PostMapping("/artifacts/{code}/equip")
    public ArtifactDto equipArtifact(@PathVariable String code) {
        return artifactService.equip(code);
    }

    @PostMapping("/artifacts/{code}/upgrade")
    public ArtifactDto upgradeArtifact(@PathVariable String code) {
        return artifactService.upgrade(code);
    }

    @PutMapping("/formation")
    public GameStateDto updateFormation(@RequestBody FormationUpdateRequest request) {
        formationService.updateFormation(request);
        return gameStateService.getFullState();
    }

    @PostMapping("/summon")
    public SummonResultDto summon(@RequestParam(defaultValue = "1") int count) {
        return summonService.summon(count);
    }

    @PostMapping("/campaign/battle/{stageNumber}")
    public BattleReportDto battleStage(@PathVariable int stageNumber) {
        return campaignService.battleStage(stageNumber);
    }

    @PostMapping("/codex/claim/{templateCode}")
    public CodexClaimResultDto claimCodexReward(@PathVariable String templateCode) {
        return codexService.claimReward(templateCode);
    }
}
