package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalEquipmentItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.RelicService;
import com.academy.arena.service.SigilService;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@Transactional
class OriginalHeroLoadoutServiceTest {

    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private OriginalEquipmentCatalog equipmentCatalog;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private SigilRepository sigilRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private RelicRepository relicRepo;
    @Autowired private OriginalC10Catalog c10Catalog;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private SigilService sigilService;
    @Autowired private RelicService relicService;

    private PlayerProfile player;
    private OriginalHeroInstance tohka;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        equipRepo.deleteByPlayerId(player.getId());
        heroRepo.deleteByPlayerId(player.getId());
        player.setGold(5_000_000L);
        playerRepo.saveAndFlush(player);

        tohka = new OriginalHeroInstance();
        tohka.setPlayerId(player.getId());
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(100);
        tohka.setBreakthrough(5);
        tohka.setStars(9);
        tohka.setShards(0);
        tohka = heroRepo.saveAndFlush(tohka);
    }

    @Test
    void craftQuickEquipEnhanceAndRejectWrongSlotType() {
        int weaponId = equipmentCatalog.getByType(4001).get(0).configId();
        int helmId = equipmentCatalog.getByType(4002).get(0).configId();
        int armorId = equipmentCatalog.getByType(4003).get(0).configId();
        int bootsId = equipmentCatalog.getByType(4004).get(0).configId();

        OriginalEquipmentItemDto w = loadoutService.craftEquipment(weaponId);
        loadoutService.craftEquipment(helmId);
        loadoutService.craftEquipment(armorId);
        loadoutService.craftEquipment(bootsId);

        // Mặc vũ khí (4001) vào ô 1 (4002) phải báo lỗi
        assertThatThrownBy(() -> loadoutService.equipEquipment(tohka.getId(), 1, w.id()))
                .isInstanceOf(IllegalStateException.class);

        OriginalHeroLoadoutDto equipped = loadoutService.quickEquipEquipment(tohka.getId());
        assertThat(equipped.equipmentSlots()).hasSize(4);
        assertThat(equipped.equipmentSlots()).allSatisfy(s -> assertThat(s.equipped()).isNotNull());

        OriginalEquipmentItemDto enhanced = loadoutService.enhanceEquipment(w.id());
        assertThat(enhanced.enhanceLevel()).isEqualTo(1);

        OriginalHeroLoadoutDto stripped = loadoutService.unequipAllEquipment(tohka.getId());
        assertThat(stripped.equipmentSlots()).allSatisfy(s -> assertThat(s.equipped()).isNull());
    }

    @Test
    void runeTalentAndRelicSlotsEnforceRulesAndComputeSetBonus() {
        // 1. Rune / Ấn Ký
        SigilInstance sigil = new SigilInstance();
        sigil.setPlayerId(player.getId());
        sigil.setSigilType(SigilType.ATTACK);
        sigil.setGrade(SigilGrade.GOLD);
        sigil.setSkill1Code(TalentCode.values()[0]);
        sigil.setSkill1Grade(3);
        sigil = sigilRepo.saveAndFlush(sigil);

        OriginalHeroLoadoutDto withRune = loadoutService.equipRune(tohka.getId(), 0, sigil.getId());
        assertThat(withRune.runeSlots().get(0).equipped()).isNotNull();
        assertThat(withRune.runeSlots().get(0).equipped().id()).isEqualTo(sigil.getId());

        // 2. Thiên Phú + chống trùng loại trên cùng tướng
        TalentCode sampleTalent = TalentCode.values()[0];
        TalentItemInstance t1 = new TalentItemInstance();
        t1.setPlayerId(player.getId());
        t1.setTalentCode(sampleTalent);
        t1.setGrade(2);
        t1 = talentRepo.saveAndFlush(t1);

        TalentItemInstance t2 = new TalentItemInstance();
        t2.setPlayerId(player.getId());
        t2.setTalentCode(sampleTalent);
        t2.setGrade(3);
        t2 = talentRepo.saveAndFlush(t2);

        loadoutService.equipTalent(tohka.getId(), 0, t1.getId());
        long dupTalentId = t2.getId();
        assertThatThrownBy(() -> loadoutService.equipTalent(tohka.getId(), 1, dupTalentId))
                .isInstanceOf(IllegalStateException.class);

        // 3. Bảo Khí 2 món kích hoạt set bonus
        RelicSetType sampleSet = RelicSetType.values()[0];
        RelicGrade sampleGrade = RelicGrade.values()[RelicGrade.values().length - 1];
        RelicInstance r1 = new RelicInstance();
        r1.setPlayerId(player.getId());
        r1.setSlotType(RelicSlotType.CROWN);
        r1.setSetType(sampleSet);
        r1.setGrade(sampleGrade);
        r1 = relicRepo.saveAndFlush(r1);

        RelicInstance r2 = new RelicInstance();
        r2.setPlayerId(player.getId());
        r2.setSlotType(RelicSlotType.PENDANT);
        r2.setSetType(sampleSet);
        r2.setGrade(sampleGrade);
        r2 = relicRepo.saveAndFlush(r2);

        loadoutService.equipRelic(tohka.getId(), r1.getId());
        OriginalHeroLoadoutDto withRelics = loadoutService.equipRelic(tohka.getId(), r2.getId());
        assertThat(withRelics.equippedRelics()).hasSize(2);
        assertThat(withRelics.activeRelicSetBonuses()).isNotEmpty();
    }

    @Test
    void c10AuthenticRewardBridgeRefineWashAndEquippedRelicProtection() {
        var summary = loadoutService.getC10CatalogSummary();
        assertThat(summary.learnSkillCount()).isEqualTo(176);
        assertThat(summary.runeRefineTiers()).isEqualTo(3);
        assertThat(summary.treasureCount()).isEqualTo(576);
        assertThat(summary.treasureSetCount()).isEqualTo(12);

        player.setGems(10_000L);
        player.setSigilShards(0L);
        playerRepo.saveAndFlush(player);

        // 1. OriginalRewardService tự tạo bản thể thật cho 8028, 1401105 (Ấn Ký V), 1000901 (Chip), 102111 (Bảo Khí)
        var granted = rewardService.grant(player, List.of(
                new ItemStack(8028, 5000L),
                new ItemStack(1401105, 1L),
                new ItemStack(1000901, 1L),
                new ItemStack(102111, 1L)
        ));
        playerRepo.saveAndFlush(player);

        assertThat(player.getSigilShards()).isEqualTo(5000L);
        assertThat(rewardService.stackCount(player.getId(), 8028)).isEqualTo(5000L);

        var runeGrant = granted.items().stream().filter(g -> "sigil".equals(g.target())).findFirst().orElseThrow();
        var talentGrant = granted.items().stream().filter(g -> "talent".equals(g.target())).findFirst().orElseThrow();
        var relicGrant = granted.items().stream().filter(g -> "relic".equals(g.target())).findFirst().orElseThrow();

        // Trang bị cả 3 lên Tohka gốc và xác minh Lực Chiến tăng thật sau Tinh luyện + Tẩy luyện
        loadoutService.equipRune(tohka.getId(), 0, runeGrant.instanceId());
        loadoutService.equipTalent(tohka.getId(), 0, talentGrant.instanceId());
        var lo = loadoutService.equipRelic(tohka.getId(), relicGrant.instanceId());

        assertThat(lo.runeSlots().get(0).equipped().originalItemId()).isEqualTo(1401105);
        assertThat(lo.equippedRelics().get(0).originalConfigId()).isEqualTo(102111);
        assertThat(lo.equippedRelics().get(0).originalSetName()).isEqualTo("Hỏa Diệm");
        assertThat(lo.equippedRelics().get(0).originalSlotName()).isEqualTo("Chủ Thủ");

        long powerBefore = progressionService.getProgression(tohka.getId()).computedStats().combatPower();
        var ref1 = loadoutService.refineRune(runeGrant.instanceId());
        assertThat(ref1.rune().refineLevel()).isEqualTo(1);
        var ref2 = loadoutService.refineRune(runeGrant.instanceId());
        assertThat(ref2.rune().refineLevel()).isEqualTo(2);
        var ref3 = loadoutService.refineRune(runeGrant.instanceId());
        assertThat(ref3.rune().refineLevel()).isEqualTo(3);

        long powerAfterRefine = progressionService.getProgression(tohka.getId()).computedStats().combatPower();
        assertThat(powerAfterRefine).isGreaterThan(powerBefore);

        var washed = loadoutService.washRelic(relicGrant.instanceId(), true);
        assertThat(washed.relic().subStatType()).isNotNull();
        assertThat(washed.relic().subStatValue()).isPositive();
        assertThat(washed.relic().subStatText()).isNotBlank();

        // 2. Bảo vệ Bảo Khí đang mặc trên tướng gốc không bị tính làm phôi tăng sao
        var relicTarget = relicRepo.findById(relicGrant.instanceId()).orElseThrow();
        var bagCopy = new RelicInstance();
        bagCopy.setPlayerId(player.getId());
        bagCopy.setSlotType(relicTarget.getSlotType());
        bagCopy.setSetType(relicTarget.getSetType());
        bagCopy.setGrade(relicTarget.getGrade());
        bagCopy.setStars(1);
        bagCopy = relicRepo.saveAndFlush(bagCopy);
        // bagCopy chưa mặc không được ăn relicTarget đang mặc trên tohka
        long bagCopyId = bagCopy.getId();
        assertThatThrownBy(() -> relicService.starUpRelic(bagCopyId))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void equipSuiteBonusesMatchApkBottleneckRulesAndRecipesExposeFullNeedMetadata() {
        // Kiểm tra thuật toán bộ trang bị TAB_EquipSuite (UITipsEquip.lua:422-526):
        // Mặc 2 món Đỏ 5★ (1400116, 1400216) + 1 món Cam 4★ (1400311) + 1 món Cam 3★ (1400410)
        // -> Mốc 2 món: Đỏ 5★ (+15% HP = 1500), Mốc 3 món: Cam 4★ (+11% Công = 1100), Mốc 4 món: Cam 3★ (+4% HP = 400)
        var w = loadoutService.craftEquipment(1400116); // 4001 Đỏ 5★
        var h = loadoutService.craftEquipment(1400216); // 4002 Đỏ 5★
        var a = loadoutService.craftEquipment(1400311); // 4003 Cam 4★
        var b = loadoutService.craftEquipment(1400410); // 4004 Cam 3★

        long hpBefore = progressionService.getProgression(tohka.getId()).computedStats().hp();
        loadoutService.equipEquipment(tohka.getId(), 0, w.id());
        loadoutService.equipEquipment(tohka.getId(), 1, h.id());
        loadoutService.equipEquipment(tohka.getId(), 2, a.id());
        var lo = loadoutService.equipEquipment(tohka.getId(), 3, b.id());

        assertThat(lo.equipSuiteBonuses()).hasSize(3);
        assertThat(lo.equipSuiteBonuses().get(0).pieceCount()).isEqualTo(2);
        assertThat(lo.equipSuiteBonuses().get(0).attrId()).isEqualTo(10);
        assertThat(lo.equipSuiteBonuses().get(0).valueBps()).isEqualTo(1500);
        assertThat(lo.equipSuiteBonuses().get(1).pieceCount()).isEqualTo(3);
        assertThat(lo.equipSuiteBonuses().get(1).attrId()).isEqualTo(11);
        assertThat(lo.equipSuiteBonuses().get(1).valueBps()).isEqualTo(1100);
        assertThat(lo.equipSuiteBonuses().get(2).pieceCount()).isEqualTo(4);
        assertThat(lo.equipSuiteBonuses().get(2).attrId()).isEqualTo(10);
        assertThat(lo.equipSuiteBonuses().get(2).valueBps()).isEqualTo(400);

        long hpAfter = progressionService.getProgression(tohka.getId()).computedStats().hp();
        assertThat(hpAfter).isGreaterThan(hpBefore);

        // Kiểm tra công thức ghép TAB_EquipComp có đầy đủ Type=1 & Type=2 (Thần Trang 6★) + needQuality/needStar/needIcon
        var recipes = loadoutService.getEquipCompRecipes();
        assertThat(recipes).isNotEmpty();
        assertThat(recipes).anyMatch(r -> r.recipeType() == 2 && r.targetQuality() == 6 && r.needQuality() == 5 && r.needStar() == 5);
    }
}
