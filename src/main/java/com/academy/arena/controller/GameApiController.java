package com.academy.arena.controller;

import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.domain.enums.TalentCategory;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.AfkClaimResultDto;
import com.academy.arena.dto.ArtifactDto;
import com.academy.arena.dto.AwakeningRequest;
import com.academy.arena.dto.BatchHeroReturnRequest;
import com.academy.arena.dto.BatchHeroReturnResultDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.CodexClaimResultDto;
import com.academy.arena.dto.DismantleResultDto;
import com.academy.arena.dto.DuelDiskDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FormationUpdateRequest;
import com.academy.arena.dto.GameStateDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.RelicActionResultDto;
import com.academy.arena.dto.RelicExploreResultDto;
import com.academy.arena.dto.SigilActionResultDto;
import com.academy.arena.dto.SplitToShardsResultDto;
import com.academy.arena.dto.SummonInfoDto;
import com.academy.arena.dto.SummonResultDto;
import com.academy.arena.dto.TalentItemDto;
import com.academy.arena.dto.SigilShardDecomposeResultDto;
import com.academy.arena.dto.TalentMergeResultDto;
import com.academy.arena.service.AfkService;
import com.academy.arena.service.ArtifactService;
import com.academy.arena.service.CampaignService;
import com.academy.arena.service.CodexService;
import com.academy.arena.service.DuelDiskService;
import com.academy.arena.service.EquipmentService;
import com.academy.arena.service.FormationService;
import com.academy.arena.service.GameStateService;
import com.academy.arena.service.HeroService;
import com.academy.arena.service.RelicService;
import com.academy.arena.service.SigilService;
import com.academy.arena.service.SummonService;
import com.academy.arena.service.TalentService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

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
    private final TalentService talentService;
    private final SigilService sigilService;
    private final RelicService relicService;
    private final DuelDiskService duelDiskService;

    public GameApiController(GameStateService gameStateService,
                             AfkService afkService,
                             HeroService heroService,
                             EquipmentService equipmentService,
                             ArtifactService artifactService,
                             FormationService formationService,
                             SummonService summonService,
                             CampaignService campaignService,
                             CodexService codexService,
                             TalentService talentService,
                             SigilService sigilService,
                             RelicService relicService,
                             DuelDiskService duelDiskService) {
        this.gameStateService = gameStateService;
        this.afkService = afkService;
        this.heroService = heroService;
        this.equipmentService = equipmentService;
        this.artifactService = artifactService;
        this.formationService = formationService;
        this.summonService = summonService;
        this.campaignService = campaignService;
        this.codexService = codexService;
        this.talentService = talentService;
        this.sigilService = sigilService;
        this.relicService = relicService;
        this.duelDiskService = duelDiskService;
    }

    @GetMapping("/state")
    public GameStateDto getState() {
        return gameStateService.getFullState();
    }

    /** Bản nhẹ chỉ trả thông tin tài nguyên & cấp độ cho thanh tiêu đề (tránh quét 15 bảng của /api/state). */
    @GetMapping("/state/summary")
    public com.academy.arena.dto.PlayerProfileDto getStateSummary() {
        return gameStateService.getSummaryProfile();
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

    @PostMapping("/heroes/{id}/awaken")
    public HeroDto awaken(@PathVariable Long id, @RequestBody(required = false) AwakeningRequest request) {
        return heroService.awaken(id, request);
    }

    @PostMapping("/heroes/{id}/dismantle")
    public DismantleResultDto dismantle(@PathVariable Long id) {
        return heroService.dismantle(id);
    }

    @PostMapping("/heroes/{id}/split-to-shards")
    public SplitToShardsResultDto splitToShards(@PathVariable Long id) {
        return heroService.splitHeroToShards(id);
    }

    @PostMapping("/heroes/batch-return")
    public BatchHeroReturnResultDto batchReturnHeroes(@RequestBody BatchHeroReturnRequest request) {
        return heroService.batchReturnHeroes(request);
    }

    @PostMapping("/heroes/{id}/buy-shards")
    public HeroDto buyShards(@PathVariable Long id) {
        return heroService.buyShards(id);
    }

    @PostMapping("/heroes/{id}/talents/{slotIndex}/equip")
    public HeroDto equipTalent(@PathVariable Long id,
                               @PathVariable int slotIndex,
                               @RequestParam Long talentItemId) {
        return talentService.equipTalentItem(id, slotIndex, talentItemId);
    }

    @PostMapping("/heroes/{id}/talents/{slotIndex}/unequip")
    public HeroDto unequipTalent(@PathVariable Long id, @PathVariable int slotIndex) {
        return talentService.unequipTalentSlot(id, slotIndex);
    }

    @PostMapping("/talents/{itemId}/merge")
    public TalentMergeResultDto mergeTalent(@PathVariable Long itemId) {
        return talentService.mergeTalentItem(itemId);
    }

    @PostMapping("/talents/{itemId}/quick-merge")
    public TalentMergeResultDto quickMergeTalent(@PathVariable Long itemId) {
        return talentService.quickMergeTalentItem(itemId);
    }

    @PostMapping("/talents/{itemId}/decompose")
    public SigilShardDecomposeResultDto decomposeTalent(@PathVariable Long itemId,
                                                    @RequestParam(defaultValue = "1") int count) {
        return talentService.decomposeTalentItems(itemId, count);
    }

    @PostMapping("/talents/merge-all")
    public TalentMergeResultDto mergeAllTalents(
            @RequestParam(required = false) TalentCategory category,
            @RequestParam(required = false) TalentCode talentCode,
            @RequestParam(required = false) Integer maxTargetGrade) {
        return talentService.mergeAllUnequipped(category, talentCode, maxTargetGrade);
    }

    @PostMapping("/talents/craft")
    public List<TalentItemDto> craftTalents(@RequestParam TalentCode talentCode,
                                            @RequestParam(defaultValue = "1") int count,
                                            @RequestParam(defaultValue = "ESSENCE") TalentService.CraftCurrency currency) {
        return talentService.craftTalentItems(talentCode, count, currency);
    }

    @PostMapping("/heroes/{id}/sigils/{slotIndex}/equip")
    public HeroDto equipSigil(@PathVariable Long id,
                              @PathVariable int slotIndex,
                              @RequestParam Long sigilId) {
        return sigilService.equipSigil(id, slotIndex, sigilId);
    }

    @PostMapping("/heroes/{id}/sigils/{slotIndex}/unequip")
    public HeroDto unequipSigil(@PathVariable Long id, @PathVariable int slotIndex) {
        return sigilService.unequipSigil(id, slotIndex);
    }

    @PostMapping("/sigils/{sigilId}/reforge")
    public SigilActionResultDto reforgeSigil(@PathVariable Long sigilId,
                                             @RequestParam(defaultValue = "false") boolean lucky,
                                             @RequestParam(defaultValue = "false") boolean lockBase,
                                             @RequestParam(defaultValue = "false") boolean lockSkill1,
                                             @RequestParam(defaultValue = "false") boolean lockSkill2) {
        return sigilService.reforgeSigil(sigilId, lucky, lockBase, lockSkill1, lockSkill2);
    }

    @PostMapping("/sigils/{sigilId}/save-reforge")
    public SigilActionResultDto saveSigilReforge(@PathVariable Long sigilId) {
        return sigilService.savePendingReforge(sigilId);
    }

    @PostMapping("/sigils/{sigilId}/synthesize")
    public SigilActionResultDto synthesizeSigil(@PathVariable Long sigilId) {
        return sigilService.synthesizeSigil(sigilId);
    }

    @PostMapping("/sigils/{sigilId}/decompose")
    public SigilShardDecomposeResultDto decomposeSigil(@PathVariable Long sigilId) {
        return sigilService.decomposeSigil(sigilId);
    }

    @PostMapping("/sigils/craft")
    public SigilActionResultDto craftSigil(@RequestParam SigilType sigilType,
                                           @RequestParam(defaultValue = "BLUE") SigilGrade grade) {
        return sigilService.craftSigil(sigilType, grade);
    }

    // ==================== Bảo Khí (Relic System) ====================

    @PostMapping("/heroes/{id}/relics/equip")
    public HeroDto equipRelic(@PathVariable Long id, @RequestParam Long relicId) {
        return relicService.equipRelic(id, relicId);
    }

    @PostMapping("/relics/{relicId}/unequip")
    public HeroDto unequipRelic(@PathVariable Long relicId) {
        return relicService.unequipRelic(relicId);
    }

    @PostMapping("/heroes/{id}/relics/quick-equip")
    public HeroDto quickEquipRelics(@PathVariable Long id) {
        return relicService.quickEquipBestSet(id);
    }

    @PostMapping("/heroes/{id}/relics/unequip-all")
    public HeroDto unequipAllRelics(@PathVariable Long id) {
        return relicService.unequipAllForHero(id);
    }

    @PostMapping("/relics/{relicId}/enhance")
    public RelicActionResultDto enhanceRelic(@PathVariable Long relicId) {
        return relicService.enhanceRelic(relicId);
    }

    @PostMapping("/relics/{relicId}/star-up")
    public RelicActionResultDto starUpRelic(@PathVariable Long relicId) {
        return relicService.starUpRelic(relicId);
    }

    @PostMapping("/relics/explore")
    public RelicExploreResultDto exploreRelics(@RequestParam(defaultValue = "RUINS") String zone,
                                               @RequestParam(defaultValue = "1") int count) {
        return relicService.exploreRelics(zone, count);
    }

    @PostMapping("/relics/shop/buy")
    public RelicActionResultDto buyRelicFromShop(@RequestParam RelicSetType setType,
                                                 @RequestParam RelicSlotType slotType,
                                                 @RequestParam(defaultValue = "EPIC") RelicGrade grade) {
        return relicService.buyRelicFromShop(setType, slotType, grade);
    }

    // ==================== Duel Disk (Học Viện Bá Vương) ====================

    @PostMapping("/duel-disk/level-up")
    public DuelDiskDto.DuelActionResultDto duelDiskLevelUp(@RequestParam(defaultValue = "1") int times) {
        return duelDiskService.levelUp(times);
    }

    @PostMapping("/duel-disk/breakthrough")
    public DuelDiskDto.DuelActionResultDto duelDiskBreakthrough() {
        return duelDiskService.breakthrough();
    }

    @PostMapping("/duel-disk/slots/{slotIndex}")
    public DuelDiskDto.DuelActionResultDto deployDuelSlot(@PathVariable int slotIndex,
                                                          @RequestParam(required = false) DuelMonsterCode monsterCode) {
        return duelDiskService.deploySlot(slotIndex, monsterCode);
    }

    @PostMapping("/duel-disk/rotate-skills")
    public DuelDiskDto.DuelActionResultDto rotateDuelSkills() {
        return duelDiskService.rotateSkillOrder();
    }

    @PostMapping("/duel-disk/appraise")
    public DuelDiskDto.DuelAppraiseResultDto appraiseDuelMonsters(@RequestParam(defaultValue = "1") int count) {
        return duelDiskService.appraise(count);
    }

    @PostMapping("/duel-disk/monsters/{monsterCode}/upgrade")
    public DuelDiskDto.DuelActionResultDto upgradeDuelMonster(@PathVariable DuelMonsterCode monsterCode) {
        return duelDiskService.upgradeMonster(monsterCode);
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
    public SummonResultDto summon(@RequestParam(defaultValue = "1") int count,
                                  @RequestParam(defaultValue = "PREMIUM") SummonBanner banner) {
        return summonService.summon(count, banner);
    }

    @GetMapping("/summon/info")
    public SummonInfoDto summonInfo() {
        return summonService.getInfo();
    }

    @PostMapping("/summon/points/redeem")
    public SummonResultDto redeemSummonPoints() {
        return summonService.redeemSummonPoints();
    }

    /** Epic 12 / BL-54: trận treo máy để màn Ra Trận diễn hoạt liên tục (không thưởng, không đổi tiến độ). */
    @GetMapping("/campaign/idle-battle")
    public BattleReportDto idleBattle() {
        return campaignService.previewIdleBattle();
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
