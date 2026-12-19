package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroLiberationCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalHeroLiberationService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F12 — Kiểm thử tích hợp Giải Phóng 13★→23★ chuẩn APK:
 * - TAB_ElevateStar 13..23★ (4 Hồn Hỏa + đột phá 18★ Linh Nguyệt MaxLv 360 & 23★ Thánh Nhật MaxLv 390)
 * - HERO_STAR_SHAPE (18 kỹ năng Tư Thế Vạn Giải / Quy Nhận / Thể Hoàn Hảo từ TAB_Skill_3.lua) + I2 stats
 * - Bảo vệ khóa phôi + tự gỡ đội hình & trang bị/Thiên Phú khi tiêu hao phôi (I13) + dùng Búp Bê 1023
 * - Mốc Cộng Hưởng tham chiếu (TAB_GlobleValue 10386/10387 = 360/390, F20) & HTTP API /next/**.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class F12OriginalLiberationIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private FormationSlotRepository formationRepo;
    @Autowired private ResonanceSlotRepository resonanceSlotRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroLiberationService liberationService;
    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private OriginalHeroFormationService formationService;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private OriginalHeroCombatProfileService combatProfileService;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        formationRepo.deleteByPlayerId(player.getId());
        resonanceSlotRepo.deleteByPlayerId(player.getId());
        equipRepo.deleteByPlayerId(player.getId());
        talentRepo.deleteByPlayerId(player.getId());
        heroRepo.deleteByPlayerId(player.getId());

        player.setGold(20_000_000L);
        player.setBreakthroughStones(500_000L);
        playerRepo.saveAndFlush(player);
        rewardService.addStack(player.getId(), 1032, 200);
    }

    @Test
    void full13To23StarLiberationWithFodderProtectionI13AndShapeSelectionI2() {
        OriginalHeroInstance main = spawnHero(11512L, 13, 300, 6);
        OriginalHeroInstance self6 = spawnHero(11512L, 6, 40, 2);
        OriginalHeroInstance any9a = spawnHero(24511L, 9, 1, 0);
        OriginalHeroInstance any9b = spawnHero(31514L, 9, 1, 0);
        OriginalHeroInstance race9 = spawnHero(11512L, 9, 1, 0);

        // 1. Bảo vệ phôi bị khóa (I13): khóa self6 -> phải chặn tiêu hao
        self6.setLocked(true);
        heroRepo.saveAndFlush(self6);
        assertThatThrownBy(() -> liberationService.advanceNextStarStep(main.getId(), List.of(self6.getId()), List.of()))
                .isInstanceOf(IllegalStateException.class);

        // Mở khóa self6, gắn trang bị + chip Thiên Phú + xếp ra trận -> tiêu hao ở 13→14★ phải tự gỡ sạch về túi (I13)
        self6.setLocked(false);
        heroRepo.saveAndFlush(self6);

        OriginalEquipmentInstance eq = new OriginalEquipmentInstance();
        eq.setPlayerId(player.getId());
        eq.setConfigId(1400116);
        eq = equipRepo.saveAndFlush(eq);
        loadoutService.equipEquipment(self6.getId(), 0, eq.getId());

        TalentItemInstance chip = new TalentItemInstance();
        chip.setPlayerId(player.getId());
        chip.setTalentCode(TalentCode.FURY_CRIT);
        chip.setGrade(1);
        chip = talentRepo.saveAndFlush(chip);
        loadoutService.equipTalent(self6.getId(), 0, chip.getId());
        formationService.ensureHeroDeployedIfEmpty(player.getId(), self6.getId());
        assertThat(formationRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId())).isNotEmpty();

        // 13→14★ (Hồn Hỏa 1/4)
        var r14 = liberationService.advanceNextStarStep(main.getId(), List.of(self6.getId()), List.of());
        assertThat(r14.afterStats().stars()).isEqualTo(14);
        assertThat(heroRepo.findById(self6.getId())).isEmpty();
        assertThat(equipRepo.findById(eq.getId()).orElseThrow().getEquippedOriginalHeroInstanceId()).isNull();
        assertThat(talentRepo.findById(chip.getId()).orElseThrow().getEquippedOriginalHeroInstanceId()).isNull();
        assertThat(formationRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId()))
                .noneMatch(s -> self6.getId().equals(s.getOriginalHeroInstanceId()));

        // Chặn chọn Tư Thế trước khi đạt 18★
        assertThatThrownBy(() -> liberationService.selectNextStarShape(main.getId(), 30111))
                .isInstanceOf(IllegalStateException.class);

        // 14→15→16→17★
        liberationService.advanceNextStarStep(main.getId(), List.of(any9a.getId()), List.of());
        liberationService.advanceNextStarStep(main.getId(), List.of(any9b.getId()), List.of());
        var r17 = liberationService.advanceNextStarStep(main.getId(), List.of(race9.getId()), List.of());
        assertThat(r17.status().readyToLiberate()).isTrue();

        // 17→18★ Linh Nguyệt (MaxLv 360, tự kích hoạt Tư Thế 30111 Vạn Giải: Linh Nguyệt)
        var bt18 = liberationService.breakthroughNextStar(main.getId());
        assertThat(bt18.isBreakthrough()).isTrue();
        assertThat(bt18.afterStats().stars()).isEqualTo(18);
        assertThat(bt18.afterStats().maxLevel()).isEqualTo(360);
        assertThat(bt18.status().selectedShapeId()).isEqualTo(30111);
        assertThat(bt18.status().availableShapes()).hasSize(2);
        assertThat(bt18.status().availableShapes().get(0).name()).contains("Vạn Giải");
        assertThat(bt18.status().availableShapes().get(1).name()).contains("Quy Nhận");

        var statsBankai18 = progressionService.getProgression(main.getId()).computedStats();

        // HERO_STAR_SHAPE: chuyển sang 30311 (Quy Nhận: Linh Nguyệt) -> đổi chỉ số I2 (tăng kháng khống, giảm bonus ST của Vạn Giải)
        var shapeSwitched = liberationService.selectNextStarShape(main.getId(), 30311);
        assertThat(shapeSwitched.selectedShapeId()).isEqualTo(30311);
        var statsResur18 = progressionService.getProgression(main.getId()).computedStats();
        assertThat(statsResur18.effectResist()).isGreaterThan(statsBankai18.effectResist());
        assertThat(statsBankai18.damageBonus()).isGreaterThan(statsResur18.damageBonus());

        // Chặn chọn shapeId ngoài danh sách hợp lệ
        assertThatThrownBy(() -> liberationService.selectNextStarShape(main.getId(), 99999))
                .isInstanceOf(IllegalArgumentException.class);

        // 22→23★ Thánh Nhật (MaxLv 390 + tự nâng cấp Tư Thế 30311 -> 30312 Quy Nhận: Linh Nhật)
        OriginalHeroInstance m22 = heroRepo.findById(main.getId()).orElseThrow();
        m22.setStars(22);
        heroRepo.saveAndFlush(m22);

        var bt23 = liberationService.breakthroughNextStar(main.getId());
        assertThat(bt23.afterStats().stars()).isEqualTo(23);
        assertThat(bt23.afterStats().maxLevel()).isEqualTo(390);
        assertThat(bt23.status().maxed()).isTrue();
        assertThat(bt23.status().selectedShapeId()).isEqualTo(30312);
        assertThat(OriginalHeroLiberationCatalog.getShape(30312).name()).isEqualTo("Quy Nhận: Linh Nhật");

        var cp23 = combatProfileService.getOwnedProfile(main.getId(), player.getId());
        assertThat(cp23.maxLevel()).isEqualTo(390);
        assertThat(cp23.selectedLiberationShapeId()).isEqualTo(30312);
    }

    @Test
    void resonanceLevelReflectsTop6HeroesAndMatchesGlobalValues10386And10387() {
        OriginalHeroInstance main = spawnHero(11512L, 13, 340, 6);
        spawnHero(24511L, 13, 340, 6);
        spawnHero(31514L, 13, 330, 6);
        spawnHero(41514L, 13, 320, 6);
        spawnHero(52501L, 13, 310, 6);
        spawnHero(11513L, 13, 285, 6); // top 6 = 285
        spawnHero(11513L, 5, 100, 2);

        var st13 = liberationService.getNextStarStatus(main.getId());
        assertThat(st13.resonanceLevel()).isEqualTo(285);
        assertThat(st13.requiredResonanceLevel()).isEqualTo(360);
        // Xác nhận nextStepPreview hoạt động đúng ở 13★+ (không bị ép cap 13★)
        assertThat(st13.nextStepPreview()).isNotNull();
        assertThat(st13.nextStepPreview().canAwakenFurther()).isTrue();
        assertThat(st13.nextStepPreview().nextStars()).isEqualTo(14);

        // Xác nhận tướng nằm trong ô Cộng Hưởng bị loại khỏi danh sách Trụ Cộng Hưởng
        OriginalHeroInstance syncedInSlot = spawnHero(11513L, 5, 340, 2);
        ResonanceSlot slot = new ResonanceSlot();
        slot.setPlayerId(player.getId());
        slot.setSlotIndex(0);
        slot.setOriginalHeroInstanceId(syncedInSlot.getId());
        slot.setSavedBaseLevel(1);
        slot.setSavedBaseBreakthrough(0);
        resonanceSlotRepo.saveAndFlush(slot);
        assertThat(liberationService.getNextStarStatus(main.getId()).resonanceLevel()).isEqualTo(285);

        main.setStars(18);
        heroRepo.saveAndFlush(main);
        var st18 = liberationService.getNextStarStatus(main.getId());
        assertThat(st18.requiredResonanceLevel()).isEqualTo(390);
        assertThat(st18.nextStepPreview()).isNotNull();
        assertThat(st18.nextStepPreview().canAwakenFurther()).isTrue();
        assertThat(st18.nextStepPreview().nextStars()).isEqualTo(19);
    }

    @Test
    void httpNextEndpointsConsumeAwakeningDollAndSwitchShape() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR, player.getId());

        OriginalHeroInstance main = spawnHero(11512L, 14, 300, 6); // 14→15★ cần 1× Bất kỳ 9★ -> dùng Búp Bê 9★ (10031)
        rewardService.addStack(player.getId(), 10031, 2L);

        // 1. GET /next kiểm tra nextStepPreview có Búp Bê 10031 & canAwaken=true
        String nextJson = mockMvc.perform(get("/api/original-heroes/liberation/" + main.getId() + "/next").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode nextNode = objectMapper.readTree(nextJson);
        assertThat(nextNode.path("nextStepPreview").path("canAwakenFurther").asBoolean()).isTrue();
        assertThat(nextNode.path("nextStepPreview").path("nextStars").asInt()).isEqualTo(15);

        // 2. POST /next/step tiêu hao Búp Bê 9★ (10031) lên 15★
        String stepJson = mockMvc.perform(post("/api/original-heroes/liberation/" + main.getId() + "/next/step")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"fodderIds\":[],\"fodderItemIds\":[10031]}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(objectMapper.readTree(stepJson).path("afterStats").path("stars").asInt()).isEqualTo(15);
        assertThat(rewardService.stackCount(player.getId(), 10031)).isEqualTo(1L);

        // 3. Đưa lên 17★ -> POST /next/breakthrough lên 18★ -> POST /next/shape chuyển sang 30311
        OriginalHeroInstance h17 = heroRepo.findById(main.getId()).orElseThrow();
        h17.setStars(17);
        heroRepo.saveAndFlush(h17);

        String btJson = mockMvc.perform(post("/api/original-heroes/liberation/" + main.getId() + "/next/breakthrough")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(objectMapper.readTree(btJson).path("afterStats").path("stars").asInt()).isEqualTo(18);

        String shapeJson = mockMvc.perform(post("/api/original-heroes/liberation/" + main.getId() + "/next/shape")
                        .param("shapeId", "30311")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(objectMapper.readTree(shapeJson).path("selectedShapeId").asInt()).isEqualTo(30311);
    }

    private OriginalHeroInstance spawnHero(long originalHeroId, int stars, int level, int brk) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player.getId());
        h.setOriginalHeroId(originalHeroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(brk);
        h.setShards(0);
        return heroRepo.saveAndFlush(h);
    }
}
