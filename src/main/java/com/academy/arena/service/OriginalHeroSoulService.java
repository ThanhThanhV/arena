package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalForgeCatalog;
import com.academy.arena.domain.catalog.OriginalForgeCatalog.ForgeLevelRule;
import com.academy.arena.domain.catalog.OriginalForgeCatalog.ForgeOpenRule;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.dto.OriginalHeroSoulDtos.AttrPairDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.CostEntryDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.EquippedBriefDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.FodderDollDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.FodderHeroDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.SkillPreviewRowDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.SoulHoleDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.SoulOverviewDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

/**
 * A13 — Hệ thống Phụ Linh / Đúc Hồn gốc (UIEquipSoul, MSG_HERO_OPEN_SOUL / UPLEVEL_SOUL / RESET_SOUL).
 * Bám sát 100% TAB_ForgeOpen_1.lua & TAB_ForgeLevel_1.lua:
 *  - Chỉ mở cho tướng đạt ≥10★ và có đủ 4 kỹ năng cố định.
 *  - Tướng nhận Kế Thừa Trang Bị (sunData) xem Phụ Linh của tướng Cha và bị khóa thao tác theo UIEquipSoul.lua.
 *  - Mở ô: yêu cầu trang bị tại vị trí đạt Phẩm Đỏ trở lên (Quality ≥ 5) + 1 tướng cùng hệ 5★ (hoặc Búp Bê 5★ ItemType 1023).
 *  - Tăng cấp (0→5): tiêu hao 1018 (Ma Tinh Phụ Linh) & 1019 (Đá Phụ Linh) theo hàng cấp hiện tại;
 *    điều kiện EffQuality/EffStar của trang bị lấy từ hàng cấp kế tiếp.
 *  - Trùng phụ / Tái đúc: tiêu hao 50 Kim Cương (u_Recast), hoàn trả 100% Búp Bê 5★ (u_Restitution) + toàn bộ 1018/1019 đã dùng.
 */
@Service
public class OriginalHeroSoulService {

    private static final int MIN_STARS = 10;
    private static final int ITEM_TYPE_DOLL = 1023;
    private static final int ITEM_GOLD = 8001;
    private static final int ITEM_BREAK_STONE = 1001;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final ResonanceSlotRepository resonanceRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalForgeCatalog forgeCatalog;
    private final OriginalRewardService rewardService;
    private final OriginalHeroLoadoutService loadoutService;

    public OriginalHeroSoulService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            FormationSlotRepository slotRepo,
            ResonanceSlotRepository resonanceRepo,
            OriginalEquipmentInstanceRepository equipRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalEquipmentCatalog equipmentCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalForgeCatalog forgeCatalog,
            OriginalRewardService rewardService,
            OriginalHeroLoadoutService loadoutService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.resonanceRepo = resonanceRepo;
        this.equipRepo = equipRepo;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.progressionCatalog = progressionCatalog;
        this.equipmentCatalog = equipmentCatalog;
        this.itemCatalog = itemCatalog;
        this.forgeCatalog = forgeCatalog;
        this.rewardService = rewardService;
        this.loadoutService = loadoutService;
    }

    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

    @Transactional(readOnly = true)
    public SoulOverviewDto getOverview(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        return buildOverview(p, hero, null);
    }

    /** MSG_HERO_OPEN_SOUL_REQ: Mở khóa ô Phụ Linh (1..4) bằng 1 tướng 5★ đúng hệ hoặc 1 Búp Bê 5★ (ItemType 1023). */
    @Transactional
    public SoulOverviewDto openHole(long instanceId, int position, Long fodderHeroId, Integer fodderItemId) {
        validatePosition(position);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        assertMutableEligible(p.getId(), hero, base);

        int[] holes = hero.parseSoulHoles();
        if (holes[position - 1] >= 0) {
            throw new IllegalStateException("Ô Phụ Linh vị trí " + position + " đã được mở khóa.");
        }

        OriginalEquipmentCatalog.EquipmentItem eq = equippedAtPosition(p.getId(), hero.getId(), position);
        if (eq == null || eq.quality() < 5) {
            throw new IllegalStateException("Cần mặc trang bị phẩm Đỏ (5★) trở lên tại vị trí này mới mở được Phụ Linh.");
        }

        ForgeOpenRule openRule = forgeCatalog.getOpenRule(base.race(), position);
        if (fodderHeroId != null && fodderItemId != null) {
            throw new IllegalArgumentException("Chỉ chọn 1 tướng phôi hoặc 1 Búp Bê để mở khóa.");
        }
        if (fodderHeroId == null && fodderItemId == null) {
            throw new IllegalArgumentException("Vui lòng chọn tướng phôi hoặc Búp Bê 5★ đúng hệ.");
        }

        if (fodderItemId != null) {
            OriginalItemCatalog.Item doll = itemCatalog.get(fodderItemId);
            if (doll == null || doll.itemType() != ITEM_TYPE_DOLL
                    || doll.star() != openRule.requiredStars() || doll.race() != openRule.requiredRace()) {
                throw new IllegalArgumentException("Búp Bê không đúng hệ/sao yêu cầu của ô Phụ Linh.");
            }
            rewardService.addStack(p.getId(), fodderItemId, -1L);
        } else {
            if (Objects.equals(fodderHeroId, hero.getId())) {
                throw new IllegalArgumentException("Không thể dùng chính tướng đang Phụ Linh làm phôi.");
            }
            OriginalHeroInstance fodder = ownHeroOr404(p.getId(), fodderHeroId);
            if (fodder.isLocked()) {
                throw new IllegalStateException("Tướng phôi đang bị khóa, không thể tiêu hao.");
            }
            OriginalHeroBaseProfile fodderBase = sourceCatalog.getBaseProfile(fodder.getOriginalHeroId());
            if (fodder.getStars() != openRule.requiredStars() || fodderBase.race() != openRule.requiredRace()) {
                throw new IllegalArgumentException("Tướng phôi cần đạt đúng " + openRule.requiredStars() + "★ cùng hệ yêu cầu.");
            }
            consumeFodderHeroWithRefund(p, fodder);
        }

        holes[position - 1] = 0;
        hero.writeSoulHoles(holes);
        heroRepo.save(hero);
        playerRepo.save(p);
        return buildOverview(p, hero, "Đã mở khóa Phụ Linh vị trí " + position + "!");
    }

    /** MSG_HERO_UPLEVEL_SOUL_REQ: Tăng cấp Phụ Linh (0 → 1..5). */
    @Transactional
    public SoulOverviewDto upgradeHole(long instanceId, int position) {
        validatePosition(position);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        assertMutableEligible(p.getId(), hero, base);

        int[] holes = hero.parseSoulHoles();
        int curLv = holes[position - 1];
        if (curLv < 0) {
            throw new IllegalStateException("Ô Phụ Linh vị trí " + position + " chưa mở khóa.");
        }

        ForgeLevelRule curRule = forgeCatalog.getLevelRule(position, curLv);
        ForgeLevelRule nextRule = forgeCatalog.findLevelRule(position, curLv + 1);
        if (nextRule == null || curRule.costs().isEmpty()) {
            throw new IllegalStateException("Ô Phụ Linh đã đạt cấp tối đa.");
        }

        long groupId = base.skillGroupIds().get(position - 1);
        int baseSkillLv = baseSkillLevel(hero, base, position);
        List<OriginalHeroSkillLevel> allSkillLevels = sourceCatalog.getSkillLevels(hero.getOriginalHeroId(), groupId);
        int maxSkillLv = allSkillLevels.isEmpty() ? baseSkillLv : allSkillLevels.get(allSkillLevels.size() - 1).level();
        if (baseSkillLv + curLv >= maxSkillLv) {
            throw new IllegalStateException("Kỹ năng tại vị trí này đã đạt cấp tối đa.");
        }

        OriginalEquipmentCatalog.EquipmentItem eq = equippedAtPosition(p.getId(), hero.getId(), position);
        if (eq == null || eq.quality() < nextRule.effQuality()
                || (eq.quality() == nextRule.effQuality() && eq.star() < nextRule.effStar())) {
            throw new IllegalStateException(
                    "Cần mặc trang bị phẩm Đỏ " + nextRule.effStar() + "★ trở lên để Phụ Linh lên cấp " + (curLv + 1) + ".");
        }

        // Trừ vật phẩm theo u_Cost của hàng cấp hiện tại (UIEquipSoul.lua:238)
        for (int[] cost : curRule.costs()) {
            deductItem(p, cost[0], cost[1]);
        }

        holes[position - 1] = curLv + 1;
        hero.writeSoulHoles(holes);
        heroRepo.save(hero);
        playerRepo.save(p);
        return buildOverview(p, hero, "Phụ Linh vị trí " + position + " tăng lên cấp " + (curLv + 1) + "!");
    }

    /** MSG_HERO_RESET_SOUL_REQ: Trùng phụ / Tái đúc — tốn 50 KC, hoàn 100% Búp Bê 5★ + vật liệu Phụ Linh. */
    @Transactional
    public SoulOverviewDto recastHole(long instanceId, int position) {
        validatePosition(position);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        if (inheritLink(p.getId(), hero.getId()) != null) {
            throw new IllegalStateException("Tướng đang kế thừa Cộng Hưởng, không thể thao tác Phụ Linh.");
        }

        int[] holes = hero.parseSoulHoles();
        int curLv = holes[position - 1];
        if (curLv < 0) {
            throw new IllegalStateException("Ô Phụ Linh chưa mở khóa, không thể Trùng phụ.");
        }

        ForgeLevelRule curRule = forgeCatalog.getLevelRule(position, curLv);
        deductItem(p, curRule.recastItemId(), curRule.recastCount());

        List<ItemStack> refunds = collectSoulRefundsForHole(base.race(), position, curLv);
        rewardService.grant(p, refunds);

        holes[position - 1] = -1;
        hero.writeSoulHoles(holes);
        heroRepo.save(hero);
        playerRepo.save(p);
        return buildOverview(p, hero, "Đã Trùng phụ vị trí " + position + " và hoàn trả 100% nguyên liệu!");
    }

    /** Gom toàn bộ Búp Bê & vật liệu Phụ Linh để hoàn trả khi Trùng phụ / Tái sinh / Điều trả tướng. */
    public List<ItemStack> collectSoulRefundsForHole(int heroRace, int position, int curLv) {
        List<ItemStack> refunds = new ArrayList<>();
        if (curLv < 0) return refunds;
        ForgeOpenRule openRule = forgeCatalog.getOpenRule(heroRace, position);
        refunds.add(new ItemStack(openRule.restitutionItemId(), openRule.restitutionCount()));
        Map<Integer, Long> matSums = new LinkedHashMap<>();
        for (int lv = 0; lv < curLv; lv++) {
            ForgeLevelRule r = forgeCatalog.findLevelRule(position, lv);
            if (r == null) continue;
            for (int[] c : r.costs()) {
                matSums.merge(c[0], (long) c[1], Long::sum);
            }
        }
        matSums.forEach((id, qty) -> refunds.add(new ItemStack(id, qty)));
        return refunds;
    }

    // ------------------------------------------------------------------ Builders & Helpers

    private SoulOverviewDto buildOverview(PlayerProfile p, OriginalHeroInstance hero, String message) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        JsonNode heroJson = heroCatalog.getHero(hero.getOriginalHeroId());
        String modelId = hero.getSelectedModelId() != null && !hero.getSelectedModelId().isBlank()
                ? hero.getSelectedModelId() : heroJson.path("modelId").asText("");
        boolean eligible = hero.getStars() >= MIN_STARS && base.skillGroupIds().size() >= 4;
        ResonanceService.InheritLink link = inheritLink(p.getId(), hero.getId());
        boolean resonating = link != null;
        OriginalHeroInstance owner = link == null ? hero
                : heroRepo.findByIdAndPlayerId(link.parentHeroId(), p.getId()).orElse(hero);
        int[] holes = owner.parseSoulHoles();

        Map<Integer, OriginalEquipmentInstance> equipByPos = new LinkedHashMap<>();
        for (OriginalEquipmentInstance eq : equipRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(p.getId(), owner.getId())) {
            OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
            if (link != null && !ResonanceService.isQualifyingEquipment(def)) continue;
            int pos = def.itemType() - 4000;
            if (pos >= 1 && pos <= 4) equipByPos.put(pos, eq);
        }

        List<SoulHoleDto> holeDtos = new ArrayList<>(4);
        Set<Integer> neededRaces = new HashSet<>();
        for (int pos = 1; pos <= 4; pos++) {
            int soulLv = holes[pos - 1];
            ForgeOpenRule openRule = forgeCatalog.getOpenRule(base.race(), pos);
            neededRaces.add(openRule.requiredRace());

            OriginalEquipmentInstance eqInst = equipByPos.get(pos);
            OriginalEquipmentCatalog.EquipmentItem eqDef = eqInst != null ? equipmentCatalog.get(eqInst.getConfigId()) : null;
            EquippedBriefDto eqBrief = eqDef == null ? null : new EquippedBriefDto(
                    eqInst.getId(), eqDef.configId(), eqDef.name(), eqDef.quality(), eqDef.star(),
                    eqDef.icon(), eqInst.getEnhanceLevel());
            boolean meetsOpen = eqDef != null && eqDef.quality() >= 5;

            ForgeLevelRule curRule = forgeCatalog.getLevelRule(pos, Math.max(0, soulLv));
            ForgeLevelRule nextRule = soulLv >= 0 ? forgeCatalog.findLevelRule(pos, soulLv + 1) : forgeCatalog.findLevelRule(pos, 1);

            boolean meetsActive = soulLv <= 0 || (eqDef != null && (eqDef.quality() > curRule.effQuality()
                    || (eqDef.quality() == curRule.effQuality() && eqDef.star() >= curRule.effStar())));
            boolean meetsNext = nextRule != null && eqDef != null && (eqDef.quality() > nextRule.effQuality()
                    || (eqDef.quality() == nextRule.effQuality() && eqDef.star() >= nextRule.effStar()));

            long groupId = pos <= base.skillGroupIds().size() ? base.skillGroupIds().get(pos - 1) : 0L;
            List<OriginalHeroSkillLevel> allLevels = groupId > 0
                    ? sourceCatalog.getSkillLevels(hero.getOriginalHeroId(), groupId) : List.of();
            int baseLv = baseSkillLevel(hero, base, pos);
            int maxLv = allLevels.isEmpty() ? baseLv : allLevels.get(allLevels.size() - 1).level();
            int effectiveLv = (soulLv > 0 && meetsActive) ? Math.min(maxLv, baseLv + soulLv) : baseLv;
            boolean maxed = soulLv >= 0 && (nextRule == null || curRule.costs().isEmpty() || (baseLv + soulLv) >= maxLv);

            String skillName = "Kỹ năng " + pos;
            String skillIcon = resolveSkillIcon(heroJson, groupId, pos);
            for (OriginalHeroSkillLevel lvRow : allLevels) {
                if (lvRow.level() == effectiveLv || lvRow.level() == baseLv) {
                    skillName = lvRow.name();
                    break;
                }
            }
            List<SkillPreviewRowDto> previewRows = new ArrayList<>();
            for (OriginalHeroSkillLevel lvRow : allLevels) {
                if (lvRow.level() > 3) {
                    previewRows.add(new SkillPreviewRowDto(
                            lvRow.level(), lvRow.level() - 3, lvRow.name(), lvRow.description(), skillIcon));
                }
            }

            List<CostEntryDto> nextCosts = new ArrayList<>();
            if (soulLv >= 0 && !maxed) {
                for (int[] c : curRule.costs()) {
                    nextCosts.add(toCostEntry(p, c[0], c[1]));
                }
            }
            CostEntryDto recastCost = toCostEntry(p, curRule.recastItemId(), curRule.recastCount());
            List<AttrPairDto> clearAttrs = openRule.clearAttrs().stream()
                    .map(a -> new AttrPairDto(a[0], a[1])).toList();

            holeDtos.add(new SoulHoleDto(
                    pos, soulLv, soulLv >= 0, maxed,
                    eqBrief, meetsOpen, meetsActive, meetsNext,
                    openRule.requiredRace(), openRule.requiredStars(), openRule.requiredCount(),
                    clearAttrs, openRule.restitutionItemId(), openRule.restitutionCount(),
                    nextCosts,
                    nextRule != null ? nextRule.effQuality() : curRule.effQuality(),
                    nextRule != null ? nextRule.effStar() : curRule.effStar(),
                    recastCost,
                    groupId, skillName, skillIcon,
                    baseLv, effectiveLv, maxLv, previewRows
            ));
        }

        // Phôi tướng 5★ phù hợp (loại trừ chính tướng này; đánh dấu locked/deployed)
        Set<Long> deployed = new HashSet<>();
        for (FormationSlot fs : slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
            if (fs.getOriginalHeroInstanceId() != null) deployed.add(fs.getOriginalHeroInstanceId());
        }
        List<FodderHeroDto> fodderHeroes = new ArrayList<>();
        for (OriginalHeroInstance cand : heroRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (Objects.equals(cand.getId(), hero.getId())) continue;
            if (cand.getStars() != 5) continue;
            OriginalHeroBaseProfile cb = sourceCatalog.getBaseProfile(cand.getOriginalHeroId());
            if (!neededRaces.contains(cb.race())) continue;
            JsonNode cj = heroCatalog.getHero(cand.getOriginalHeroId());
            String cm = cand.getSelectedModelId() != null && !cand.getSelectedModelId().isBlank()
                    ? cand.getSelectedModelId() : cj.path("modelId").asText("");
            fodderHeroes.add(new FodderHeroDto(
                    cand.getId(), cand.getOriginalHeroId(), cb.name(), cb.race(),
                    cand.getStars(), cand.getLevel(), cm, cand.isLocked(), deployed.contains(cand.getId())
            ));
        }

        // Búp Bê 5★ (ItemType 1023) trong túi gốc
        List<FodderDollDto> fodderDolls = new ArrayList<>();
        for (OriginalItemStack st : rewardService.bag(p.getId())) {
            if (st.getCount() <= 0 || !itemCatalog.contains(st.getItemId())) continue;
            OriginalItemCatalog.Item it = itemCatalog.get(st.getItemId());
            if (it.itemType() == ITEM_TYPE_DOLL && it.star() == 5 && neededRaces.contains(it.race())) {
                fodderDolls.add(new FodderDollDto(it.id(), it.name(), it.race(), it.star(), it.icon(), st.getCount()));
            }
        }

        return new SoulOverviewDto(
                hero.getId(), hero.getOriginalHeroId(), base.name(), base.race(), modelId,
                hero.getStars(), eligible, resonating,
                List.of(holes[0], holes[1], holes[2], holes[3]),
                holeDtos, fodderHeroes, fodderDolls, message
        );
    }

    private String resolveSkillIcon(JsonNode heroJson, long groupId, int pos) {
        for (JsonNode sk : heroJson.path("skills")) {
            if (sk.path("groupId").asLong(-1) == groupId) {
                return sk.path("icon").asText("");
            }
        }
        JsonNode arr = heroJson.path("skills");
        if (arr.isArray() && pos - 1 < arr.size()) {
            return arr.get(pos - 1).path("icon").asText("");
        }
        return "";
    }

    private int baseSkillLevel(OriginalHeroInstance hero, OriginalHeroBaseProfile base, int position) {
        OriginalHeroStarProgression sp = progressionCatalog.getStarProgression(hero.getOriginalHeroId(), hero.getStars());
        JsonNode unlocks = sp.unlock();
        if (unlocks != null && unlocks.isArray()) {
            for (JsonNode u : unlocks) {
                if (u.isArray() && u.size() >= 2 && u.get(0).asInt(0) == position) {
                    return Math.max(1, u.get(1).asInt(1));
                }
            }
        }
        return 1;
    }

    private CostEntryDto toCostEntry(PlayerProfile p, int itemId, long required) {
        OriginalItemCatalog.Item it = itemCatalog.get(itemId);
        String name = it != null ? it.name() : ("#" + itemId);
        long icon = it != null ? it.icon() : itemId;
        long owned = ownedCount(p, itemId);
        return new CostEntryDto(itemId, name, icon, required, owned);
    }

    private long ownedCount(PlayerProfile p, int itemId) {
        return switch (itemId) {
            case OriginalRewardService.GOLD -> p.getGold();
            case OriginalRewardService.DIAMOND -> p.getGems();
            case OriginalRewardService.HERO_EXP -> p.getHeroExp();
            case OriginalRewardService.BREAK_STONE -> p.getBreakthroughStones();
            default -> rewardService.stackCount(p.getId(), itemId);
        };
    }

    private void deductItem(PlayerProfile p, int itemId, long qty) {
        if (qty <= 0) return;
        switch (itemId) {
            case OriginalRewardService.GOLD -> {
                if (p.getGold() < qty) throw new IllegalStateException("Không đủ Vàng.");
                p.setGold(p.getGold() - qty);
            }
            case OriginalRewardService.DIAMOND -> {
                if (p.getGems() < qty) throw new IllegalStateException("Không đủ Kim Cương.");
                p.setGems(p.getGems() - qty);
            }
            case OriginalRewardService.BREAK_STONE -> {
                if (p.getBreakthroughStones() < qty) throw new IllegalStateException("Không đủ Đá Tiến Bậc.");
                p.setBreakthroughStones(p.getBreakthroughStones() - qty);
            }
            default -> rewardService.addStack(p.getId(), itemId, -qty);
        }
    }

    private OriginalEquipmentCatalog.EquipmentItem equippedAtPosition(Long playerId, Long heroInstanceId, int position) {
        int wantType = 4000 + position;
        for (OriginalEquipmentInstance eq : equipRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, heroInstanceId)) {
            OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
            if (def.itemType() == wantType) {
                return def;
            }
        }
        return null;
    }

    private void consumeFodderHeroWithRefund(PlayerProfile p, OriginalHeroInstance fodder) {
        // Gỡ đội hình, cộng hưởng & trang bị; hoàn 100% Vàng / EXP / Đá Tiến Bậc của phôi
        for (FormationSlot fs : slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
            if (Objects.equals(fs.getOriginalHeroInstanceId(), fodder.getId())) {
                fs.setOriginalHeroInstanceId(null);
                slotRepo.save(fs);
            }
        }
        if (resonanceRepo != null) {
            resonanceRepo.findByPlayerIdAndOriginalHeroInstanceId(p.getId(), fodder.getId())
                    .ifPresent(rs -> {
                        rs.setOriginalHeroInstanceId(null);
                        resonanceRepo.save(rs);
                    });
        }
        loadoutService.unequipEverythingFromHero(p.getId(), fodder.getId());

        long gold = 0L;
        long exp = 0L;
        long stones = 0L;
        for (int lv = 1; lv < fodder.getLevel(); lv++) {
            try {
                var c = progressionCatalog.getHeroLevelCost(lv);
                gold += c.gold();
                exp += c.heroExp();
            } catch (IllegalArgumentException ignored) { }
        }
        for (int brk = 0; brk < fodder.getBreakthrough(); brk++) {
            try {
                OriginalHeroBreakthrough row = progressionCatalog.getBreakthrough(fodder.getOriginalHeroId(), brk);
                JsonNode reqs = row.requiredItems();
                if (reqs != null && reqs.isArray()) {
                    for (JsonNode entry : reqs) {
                        if (entry.isArray() && entry.size() >= 2) {
                            int id = entry.get(0).asInt();
                            long cnt = entry.get(1).asLong(0L);
                            if (id == ITEM_GOLD) gold += cnt;
                            else if (id == ITEM_BREAK_STONE) stones += cnt;
                        }
                    }
                }
            } catch (IllegalArgumentException ignored) { }
        }
        p.setGold(p.getGold() + gold);
        p.setHeroExp(p.getHeroExp() + exp);
        p.setBreakthroughStones(p.getBreakthroughStones() + stones);
        heroRepo.delete(fodder);
    }

    private void assertMutableEligible(Long playerId, OriginalHeroInstance hero, OriginalHeroBaseProfile base) {
        if (inheritLink(playerId, hero.getId()) != null) {
            throw new IllegalStateException("Đang kế thừa Cộng Hưởng, không thể thao tác Phụ Linh.");
        }
        if (hero.getStars() < MIN_STARS || base.skillGroupIds().size() < 4) {
            throw new IllegalStateException("Tướng cần đạt tối thiểu 10★ và đủ 4 kỹ năng mới mở Phụ Linh.");
        }
    }

    private ResonanceService.InheritLink inheritLink(long playerId, long heroInstanceId) {
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        return rs == null ? null : rs.findInheritLink(playerId, heroInstanceId);
    }

    private OriginalHeroInstance ownHeroOr404(Long playerId, long instanceId) {
        return heroRepo.findByIdAndPlayerId(instanceId, playerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                        "Không tìm thấy tướng gốc #" + instanceId + "."));
    }

    private static void validatePosition(int position) {
        if (position < 1 || position > 4) {
            throw new IllegalArgumentException("Vị trí Phụ Linh hợp lệ là 1..4.");
        }
    }
}
