package com.academy.arena;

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
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.PlayerBootstrapService;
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
}
