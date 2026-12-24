package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.OriginalArtifactCatalog;
import com.academy.arena.domain.catalog.OriginalArtifactSkinCatalog;
import com.academy.arena.domain.catalog.OriginalArtifactWishCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog;
import com.academy.arena.domain.catalog.OriginalPveCatalog;
import com.academy.arena.domain.entity.OriginalArtifactState;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.OriginalArtifactDtos.*;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Hệ thống Thần Khí gốc (artifact_pb / TAB_Artifact*):
 * - 5 Thần Khí gốc: Kiếm Thạch Trung (60001), Trảm Nguyệt (60002), Cung Xạ Thủ (60003), Chén Thánh (60004), Thương Thánh (60005).
 * - Nâng cấp Lv 1..70 (EXP + 1012 Mảnh Thần Khí + Vàng), Kỹ năng Lv 1..16 (1010 + Vàng + mốc Lv 4/8/12/16),
 *   Tinh Luyện Lv 0..210 (1011 + 1013), Thánh Ấn (1024: +500 HP & +50 Công/viên), Cài lại (Recast) & Trang bị.
 * - TOÀN BỘ Thần Khí đã mở khóa đều cộng dồn thuộc tính cho cả đội; trang bị chỉ chọn kỹ năng kích hoạt trong trận!
 */
@Service
public class OriginalArtifactService {

    // QUY ƯỚC Q15: Thần Khí #1 mở khóa sẵn; 4 Thần Khí còn lại mở lần lượt bằng nhiệm vụ TAB_ArtifactOpen.
    public static final long RECAST_GEM_COST = 200L;
    private static final int MAX_SKILL_LV = 16;

    private static class ArtEntry {
        public boolean unlocked;
        public int lv = 1;
        public int exp = 0;
        public int skillLv = 1;
        public int refineLv = 0;
        public int sealCount = 0;
        public long spent1012 = 0L;
        public long spent1010 = 0L;
        public long spent1011 = 0L;
        public long spent1013 = 0L;
        public long spentGold = 0L;
        public Set<Integer> claimedTasks = new LinkedHashSet<>();
    }

    private final OriginalArtifactCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalArtifactStateRepository stateRepo;
    private final OriginalItemStackRepository stackRepo;
    private final PlayerProfileRepository playerRepo;
    private final PlayerBootstrapService bootstrapService;
    private final ObjectMapper om;
    private final boolean devKeepResources;
    private final boolean starterTestMode;

    private static class WishState {
        public int reopenLv = 0;
        public int blessingLv = 0;
        public int ainFloor = 1;
        public int ainHighestClearedFloor = 0;
        public int ainStageCleared = 0;
        public Set<Integer> ainFirstClearedFloors = new LinkedHashSet<>();
        public Set<Integer> ainClaimedBoxesInFloor = new LinkedHashSet<>();
    }

    private OriginalMissionService missionService;
    private OriginalArtifactSkinService skinService;
    private OriginalArtifactSkinCatalog skinCatalog;
    private OriginalArtifactWishCatalog wishCatalog;
    private OriginalRewardService rewardService;
    private OriginalDropService dropService;
    private org.springframework.beans.factory.ObjectProvider<OriginalMonsterBattleService> monsterBattlesProvider;
    private OriginalPveCatalog pveCatalog;
    private org.springframework.beans.factory.ObjectProvider<CombatTeamBuilderService> teamBuilderProvider;

    public OriginalArtifactService(OriginalArtifactCatalog catalog,
                                   OriginalItemCatalog itemCatalog,
                                   OriginalArtifactStateRepository stateRepo,
                                   OriginalItemStackRepository stackRepo,
                                   PlayerProfileRepository playerRepo,
                                   PlayerBootstrapService bootstrapService,
                                   ObjectMapper om,
                                   @Value("${academy.dev.keep-resources:false}") boolean devKeepResources,
                                   @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.stateRepo = stateRepo;
        this.stackRepo = stackRepo;
        this.playerRepo = playerRepo;
        this.bootstrapService = bootstrapService;
        this.om = om;
        this.devKeepResources = devKeepResources;
        this.starterTestMode = starterTestMode;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired
    public void setSkinDeps(OriginalArtifactSkinService skinService, OriginalArtifactSkinCatalog skinCatalog) {
        this.skinService = skinService;
        this.skinCatalog = skinCatalog;
    }

    @Autowired(required = false)
    public void setWishAndBattleDeps(
            OriginalArtifactWishCatalog wishCatalog,
            OriginalRewardService rewardService,
            OriginalDropService dropService,
            org.springframework.beans.factory.ObjectProvider<OriginalMonsterBattleService> monsterBattlesProvider,
            OriginalPveCatalog pveCatalog,
            org.springframework.beans.factory.ObjectProvider<CombatTeamBuilderService> teamBuilderProvider) {
        this.wishCatalog = wishCatalog;
        this.rewardService = rewardService;
        this.dropService = dropService;
        this.monsterBattlesProvider = monsterBattlesProvider;
        this.pveCatalog = pveCatalog;
        this.teamBuilderProvider = teamBuilderProvider;
    }

    @Transactional
    public OverviewDto overview() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        return buildOverview(p, st);
    }

    @Transactional
    public ActionResultDto unlock(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = map.computeIfAbsent(artifactId, k -> new ArtEntry());
        if (e.unlocked) {
            throw new IllegalStateException("Thần Khí [" + def.name() + "] đã được mở khóa rồi.");
        }
        requirePreviousUnlocked(map, artifactId);
        List<OpenTaskDto> tasks = openTasks(p, def, e);
        tasks.stream().filter(t -> !t.claimed() && !t.claimable()).findFirst().ifPresent(t -> {
            throw new IllegalStateException("Chưa xong nhiệm vụ mở khóa: " + t.desc() + " (" + t.progress() + "/" + t.target() + ")");
        });
        for (OpenTaskDto t : tasks) {
            if (t.claimable()) claimTask(p, e, t);
        }
        openArtifact(p, st, map, e);
        return new ActionResultDto("Đã mở khóa Thần Khí [" + def.name() + "]!", false, buildOverview(p, st));
    }

    /** Nhận thưởng một nhiệm vụ mở khóa (TAB_ArtifactOpen); nhận đủ 4 nhiệm vụ thì Thần Khí tự mở (AutoOpen = 1). */
    @Transactional
    public ActionResultDto claimOpenTask(int artifactId, int taskId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = map.computeIfAbsent(artifactId, k -> new ArtEntry());
        requirePreviousUnlocked(map, artifactId);
        OpenTaskDto task = openTasks(p, def, e).stream().filter(t -> t.id() == taskId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy nhiệm vụ #" + taskId));
        if (task.claimed()) throw new IllegalStateException("Phần thưởng này đã nhận.");
        if (!task.claimable()) throw new IllegalStateException("Chưa xong nhiệm vụ: " + task.desc());
        claimTask(p, e, task);
        boolean opened = !e.unlocked && e.claimedTasks.size() >= def.tasks().size();
        if (opened) openArtifact(p, st, map, e);
        else saveEntries(st, map);
        return new ActionResultDto(opened ? "Đã mở khóa Thần Khí [" + def.name() + "]!" : "Đã nhận thưởng nhiệm vụ.", opened, buildOverview(p, st));
    }

    private void claimTask(PlayerProfile p, ArtEntry e, OpenTaskDto task) {
        e.claimedTasks.add(task.id());
        if (rewardService != null && task.rewardItemId() > 0) {
            rewardService.grant(p, List.of(new OriginalDropService.ItemStack(task.rewardItemId(), task.rewardCount())));
        }
    }

    private void openArtifact(PlayerProfile p, OriginalArtifactState st, Map<Integer, ArtEntry> map, ArtEntry e) {
        e.unlocked = true;
        e.lv = 1;
        e.skillLv = 1;
        saveEntries(st, map);
        playerRepo.save(p);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_ARTIFACT_UNLOCK, 1);
        }
    }

    /** UIMagicShow.lua: chỉ mở được Thần Khí liền sau Thần Khí đã có. */
    private void requirePreviousUnlocked(Map<Integer, ArtEntry> map, int artifactId) {
        ArtEntry prev = map.get(artifactId - 1);
        if (artifactId > 1 && (prev == null || !prev.unlocked)) {
            throw new IllegalStateException("Cần mở khóa Thần Khí " + requireDef(artifactId - 1).name() + " trước.");
        }
    }

    private List<OpenTaskDto> openTasks(PlayerProfile p, OriginalArtifactCatalog.ArtifactDef def, ArtEntry e) {
        if (e.unlocked || missionService == null) return List.of();
        List<OriginalMissionCatalog.MainTask> tasks = def.tasks().stream().map(t -> new OriginalMissionCatalog.MainTask(
                t.id(), t.type(), skinCatalog.openTask(t.id()).params(), t.progress(), t.dropId(), t.desc(), 0)).toList();
        List<int[]> progress = missionService.taskProgress(p, tasks);
        List<OpenTaskDto> out = new ArrayList<>();
        for (int i = 0; i < tasks.size(); i++) {
            OriginalMissionCatalog.MainTask t = tasks.get(i);
            int have = progress.get(i)[0];
            int need = Math.max(1, progress.get(i)[1]);
            boolean claimed = e.claimedTasks.contains(t.id());
            OriginalDropService.ItemStack reward = dropService == null ? null : dropService.preview(t.dropId()).stream().findFirst().orElse(null);
            out.add(new OpenTaskDto(t.id(), t.type(), t.description(), Math.min(have, need), need, claimed, !claimed && have >= need,
                    reward == null ? 0 : reward.itemId(), reward == null ? 0L : reward.count()));
        }
        return out;
    }

    boolean isUnlocked(OriginalArtifactState st, int artifactId) {
        ArtEntry e = parseEntries(st).get(artifactId);
        return e != null && e.unlocked;
    }

    @Transactional
    public ActionResultDto equip(int artifactId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        if (artifactId == 0) {
            st.setEquippedArtifactId(0);
            stateRepo.save(st);
            return new ActionResultDto("Đã tháo Thần Khí xuất chiến.", false, buildOverview(p, st));
        }
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = map.get(artifactId);
        if (e == null || !e.unlocked) {
            throw new IllegalStateException("Cần mở khóa Thần Khí [" + def.name() + "] trước khi trang bị.");
        }
        st.setEquippedArtifactId(artifactId);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_ARTIFACT_EQUIP, 1);
        }
        return new ActionResultDto("Đã trang bị Thần Khí [" + def.name() + "] xuất chiến!", false, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto levelUp(int artifactId, boolean oneKey) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = requireUnlocked(map, artifactId, def);
        if (e.lv >= catalog.maxLv()) {
            throw new IllegalStateException("Thần Khí [" + def.name() + "] đã đạt cấp tối đa Lv." + catalog.maxLv() + "!");
        }
        int startLv = e.lv;
        int steps = 0;
        int maxSteps = oneKey ? 30 : 1;
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        while (steps < maxSteps && e.lv < catalog.maxLv()) {
            OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(e.lv);
            if (u == null || u.exp() <= 0) break;
            if (!hasCosts(p, u.cost())) {
                if (steps == 0) {
                    throw new IllegalStateException("Không đủ nguyên liệu (Mảnh Thần Khí / Vàng) để nâng cấp [" + def.name() + "].");
                }
                break;
            }
            consumeCosts(p, u.cost(), e);
            int gain = u.growMin() >= u.growMax() ? u.growMin() : rng.nextInt(u.growMin(), u.growMax() + 1);
            e.exp += gain;
            steps++;
            if (e.exp >= u.exp()) {
                e.exp -= u.exp();
                e.lv += 1;
                if (oneKey && e.lv > startLv) break; // Dừng ngay sau khi lên 1 cấp trong Hẹn/Nâng nhanh
            }
        }
        saveEntries(st, map);
        playerRepo.save(p);
        boolean up = e.lv > startLv;
        String msg = up
                ? "Nâng cấp thành công [" + def.name() + "] lên Lv." + e.lv + "!"
                : "Rèn luyện [" + def.name() + "] thành công (EXP: " + e.exp + "/" + Optional.ofNullable(catalog.upgrade(e.lv)).map(OriginalArtifactCatalog.UpgradeDef::exp).orElse(0) + ").";
        return new ActionResultDto(msg, up, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto skillUp(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = requireUnlocked(map, artifactId, def);
        OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(e.lv);
        int cap = u != null ? u.maxSkillLv() : 1;
        if (e.skillLv >= MAX_SKILL_LV) {
            throw new IllegalStateException("Kỹ năng Thần Khí [" + def.name() + "] đã đạt tối đa Lv." + MAX_SKILL_LV + "!");
        }
        if (e.skillLv >= cap) {
            throw new IllegalStateException("Cần tăng cấp Thần Khí cao hơn để mở giới hạn Kỹ năng (hiện tối đa Lv." + cap + ").");
        }
        OriginalArtifactCatalog.SkillUpDef su = catalog.skillUp(def.skillGroup(), e.skillLv);
        if (su == null) {
            throw new IllegalStateException("Không có dữ liệu nâng kỹ năng kế tiếp.");
        }
        if (!hasCosts(p, su.cost())) {
            throw new IllegalStateException("Không đủ Nguồn Cội Thần Kỹ (1010) hoặc Vàng để nâng kỹ năng.");
        }
        consumeCosts(p, su.cost(), e);
        e.skillLv += 1;
        saveEntries(st, map);
        playerRepo.save(p);
        return new ActionResultDto("Đã nâng Kỹ năng [" + def.name() + "] lên Lv." + e.skillLv + "!", true, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto refine(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = requireUnlocked(map, artifactId, def);
        OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(e.lv);
        int cap = u != null ? u.maxRefineLv() : 12;
        if (e.refineLv >= catalog.maxRefineLv()) {
            throw new IllegalStateException("Tinh Luyện [" + def.name() + "] đã đạt tối đa Lv." + catalog.maxRefineLv() + "!");
        }
        if (e.refineLv >= cap) {
            throw new IllegalStateException("Cần tăng cấp Thần Khí để nâng tiếp Tinh Luyện (hiện tối đa Lv." + cap + ").");
        }
        OriginalArtifactCatalog.RefineDef ref = catalog.refine(e.refineLv);
        if (ref == null || !hasCosts(p, ref.cost())) {
            throw new IllegalStateException("Không đủ Linh Hồn Thần Khí (1011) hoặc Đá Tinh Luyện (1013).");
        }
        consumeCosts(p, ref.cost(), e);
        e.refineLv += 1;
        saveEntries(st, map);
        playerRepo.save(p);
        return new ActionResultDto("Tinh Luyện [" + def.name() + "] đạt Lv." + e.refineLv + "!", true, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto seal(int artifactId, int count) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = requireUnlocked(map, artifactId, def);
        OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(e.lv);
        int cap = u != null ? u.maxSealNumber() : 40;
        int remain = Math.max(0, cap - e.sealCount);
        if (remain <= 0) {
            throw new IllegalStateException("Đã đạt giới hạn Thánh Ấn cho cấp hiện tại (" + cap + " viên).");
        }
        int qty = Math.max(1, Math.min(remain, count));
        int itemId = def.holySealItemId();
        long owned = getItemOwned(p, itemId);
        if (owned < qty) {
            throw new IllegalStateException("Không đủ Đá Thần Ấn (cần " + qty + ", hiện có " + owned + ").");
        }
        addItemDelta(p, itemId, -qty);
        e.sealCount += qty;
        saveEntries(st, map);
        playerRepo.save(p);
        return new ActionResultDto("Đã khảm " + qty + "× Đá Thần Ấn vào [" + def.name() + "] (+" + (qty * catalog.holySealHpPerStone()) + " HP, +" + (qty * catalog.holySealAtkPerStone()) + " Công)!", false, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto recast(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = requireUnlocked(map, artifactId, def);
        if (e.lv <= 1 && e.exp == 0 && e.skillLv <= 1 && e.refineLv == 0 && e.sealCount == 0) {
            throw new IllegalStateException("Thần Khí [" + def.name() + "] chưa bồi dưỡng, không cần cài lại.");
        }
        if (p.getGems() < RECAST_GEM_COST) {
            throw new IllegalStateException("Cần " + RECAST_GEM_COST + " Kim Cương để cài lại Thần Khí.");
        }
        p.setGems(p.getGems() - RECAST_GEM_COST);
        if (e.spent1012 > 0) addItemDelta(p, 1012, e.spent1012);
        if (e.spent1010 > 0) addItemDelta(p, 1010, e.spent1010);
        if (e.spent1011 > 0) addItemDelta(p, 1011, e.spent1011);
        if (e.spent1013 > 0) addItemDelta(p, 1013, e.spent1013);
        if (e.sealCount > 0) addItemDelta(p, def.holySealItemId(), e.sealCount);
        if (e.spentGold > 0) p.setGold(p.getGold() + e.spentGold);

        e.lv = 1;
        e.exp = 0;
        e.skillLv = 1;
        e.refineLv = 0;
        e.sealCount = 0;
        e.spent1012 = 0;
        e.spent1010 = 0;
        e.spent1011 = 0;
        e.spent1013 = 0;
        e.spentGold = 0;
        saveEntries(st, map);
        playerRepo.save(p);
        return new ActionResultDto("Đã cài lại [" + def.name() + "] và hoàn trả 100% nguyên liệu!", false, buildOverview(p, st));
    }

    /** Toàn bộ thuộc tính (phẳng + % + phụ) cộng dồn từ TOÀN BỘ Thần Khí đã mở khóa theo đúng TAB_Attribute. */
    public Map<Integer, Long> computeTeamAttrMap(Long playerId) {
        if (playerId == null) return Map.of();
        OriginalArtifactState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return Map.of();
        Map<Integer, ArtEntry> map = parseEntries(st);
        return computeAllTeamAttrs(map, parseWish(st), st);
    }

    /** Hào quang phẳng tương thích ngược từ Thần Khí đã mở khóa (chỉ gồm thuộc tính phẳng 2/6, 3/7, 4/8, 5/9). */
    public DuelDiskService.DuelDiskFlatAura computeTeamAura(Long playerId) {
        Map<Integer, Long> totals = computeTeamAttrMap(playerId);
        if (totals.isEmpty()) return null;
        long hp = totals.getOrDefault(2, 0L) + totals.getOrDefault(6, 0L);
        long atk = totals.getOrDefault(3, 0L) + totals.getOrDefault(7, 0L);
        long def = totals.getOrDefault(4, 0L) + totals.getOrDefault(8, 0L);
        int spd = (int) Math.min(Integer.MAX_VALUE, totals.getOrDefault(5, 0L) + totals.getOrDefault(9, 0L));
        long power = hp / 8L + atk * 3L + def * 2L + spd * 25L;
        if (hp == 0 && atk == 0 && def == 0 && spd == 0) return null;
        return new DuelDiskService.DuelDiskFlatAura(hp, atk, def, spd, power);
    }

    /** Thần Khí đang trang bị để người khác xem (UIChatAdd:drawMagic); null nếu chưa trang bị. */
    public com.academy.arena.dto.OriginalPlayerViewDtos.ArtifactDto publicView(Long playerId) {
        OriginalArtifactState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || st.getEquippedArtifactId() <= 0) return null;
        int id = st.getEquippedArtifactId();
        ArtEntry e = parseEntries(st).get(id);
        OriginalArtifactCatalog.ArtifactDef def = catalog.artifact(id);
        if (e == null || !e.unlocked || def == null) return null;
        OriginalArtifactCatalog.SkillDef sk = def.skillsByLv().getOrDefault(e.skillLv, def.skillsByLv().get(1));
        OriginalArtifactSkinCatalog.Skin skin = skinService.wornBy(st, id);
        return new com.academy.arena.dto.OriginalPlayerViewDtos.ArtifactDto(id, skin != null ? skin.name() : def.name(),
                skin != null ? skin.shape() : def.icon(), def.quality(),
                e.lv, e.skillLv, sk == null ? def.name() : sk.name(), sk == null ? def.icon() : sk.icon(),
                sk == null ? "" : sk.desc());
    }

    private static int skillLevel(int lv) { return Math.max(1, Math.min(MAX_SKILL_LV, lv)); }

    /** Kỹ năng Thần Khí ở một cấp cố định, không cần sở hữu (Đấu Trường Toàn Dân). */
    public CombatEngineService.ArtifactCombatSpec fixedSpec(int id, int skillLv, int refineLv) {
        OriginalArtifactCatalog.ArtifactDef def = catalog.artifact(id);
        ArtifactDefinition ad = definitionOf(def, skillLv);
        return new CombatEngineService.ArtifactCombatSpec(ad.code(), def.name(), ad.colorHex(), skillLevel(skillLv), ad, Math.max(0, refineLv) * 0.02, 0, 0, def.icon());
    }

    /** Thuộc tính cả đội nhận từ một Thần Khí ở cấp cố định. */
    public Map<Integer, Long> fixedAttrs(int id, int lv, int skillLv, int refineLv) {
        Map<Integer, Long> totals = new LinkedHashMap<>();
        addArtifactAttrs(totals, catalog.artifact(id), lv, skillLv, refineLv);
        return totals;
    }

    private ArtifactDefinition definitionOf(OriginalArtifactCatalog.ArtifactDef def, int skillLv) {
        int id = def.id();
        int slv = skillLevel(skillLv);
        OriginalArtifactCatalog.SkillDef sk = def.skillsByLv().getOrDefault(slv, def.skillsByLv().get(1));
        String skName = sk != null ? sk.name() : def.name();
        String skDesc = sk != null ? sk.desc() : "";

        // 5 Thần Khí gốc kích hoạt mỗi 3 hiệp (hiệp 3, 6, 9, 12, 15 — khớp Weapon.lua LoadingBar_artifact 1/3..3/3)
        // Số liệu ST thực & hiệu ứng bám sát TAB_Skill 600001..600005 (original-artifacts.json).
        String colorHex = switch (id) {
            case 1 -> "#ff7043";
            case 2 -> "#60a5fa";
            case 3 -> "#34d399";
            case 4 -> "#fbbf24";
            default -> "#c084fc";
        };
        return switch (id) {
            case 1 -> new ArtifactDefinition("ORIG_ART_1", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.BURN, 1.0, 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 2 -> new ArtifactDefinition("ORIG_ART_2", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.ATK_DOWN, Math.min(0.60, 0.30 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 3 -> new ArtifactDefinition("ORIG_ART_3", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.BLIND, Math.min(0.60, 0.30 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 4 -> new ArtifactDefinition("ORIG_ART_4", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.05 + (slv - 1) * 0.005, 0.0,
                    null, 0.0, 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            default -> new ArtifactDefinition("ORIG_ART_5", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.STUN, Math.min(0.40, 0.10 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
        };
    }

    /** Dựng ArtifactCombatSpec cho Thần Khí đang trang bị (kỹ năng chuẩn 5 Thần Khí gốc 60001..60005). */
    public CombatEngineService.ArtifactCombatSpec getEquippedCombatSpec(Long playerId) {
        if (playerId == null) return null;
        OriginalArtifactState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || st.getEquippedArtifactId() <= 0) return null;
        Map<Integer, ArtEntry> map = parseEntries(st);
        int id = st.getEquippedArtifactId();
        ArtEntry e = map.get(id);
        OriginalArtifactCatalog.ArtifactDef def = catalog.artifact(id);
        if (e == null || !e.unlocked || def == null) return null;

        ArtifactDefinition ad = definitionOf(def, e.skillLv);
        // F22 (I3): Luật 6 #4 (Tinh Luyện tăng ST kỹ năng) + Luật 116 #2 (Chúc Phúc % Công tướng yếu nhất) + Luật 116 #3 (Giải Phong Ấn +1 mục tiêu)
        WishState wish = parseWish(st);
        double refineDmgBonusPct = Math.max(0, e.refineLv) * 0.02;
        double blessingAtkPct = 0.0;
        double extraTargetChance = 0.0;
        if (wishCatalog != null) {
            if (wish.blessingLv > 0) {
                OriginalArtifactWishCatalog.BlessingDef bDef = wishCatalog.blessingByLv(wish.blessingLv);
                if (bDef != null) blessingAtkPct = bDef.attGetBps() / 10000.0;
            }
            if (wish.reopenLv > 0) {
                extraTargetChance = wishCatalog.extraTargetBpsForMagic(wish.reopenLv, id) / 10000.0;
            }
        }
        OriginalArtifactSkinCatalog.Skin skin = skinService.wornBy(st, id);
        return new CombatEngineService.ArtifactCombatSpec(
                ad.code(), skin != null ? skin.name() : def.name(), ad.colorHex(), skillLevel(e.skillLv), ad,
                refineDmgBonusPct, blessingAtkPct, extraTargetChance, skin != null ? skin.shape() : def.icon());
    }

    // ------------------------------------------------------------------ F22: Giải Phong Ấn / Chúc Phúc / Luyện Hóa / Ain Grande (Luật 116 & 117)

    @Transactional
    public WishOverviewDto getWishOverview() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        return buildWishOverview(p, st, null);
    }

    /** Luật 116: Giải Phong Ấn Thần Khí (TAB_ArtifactReopen, tiêu 1193 Thủy Tinh Hồng Ngọc, mở giới hạn Chúc Phúc & +1 mục tiêu). */
    @Transactional
    public WishOverviewDto reopenArtifact() {
        if (wishCatalog == null) throw new IllegalStateException("Chưa nạp dữ liệu Giải Phong Ấn Thần Khí.");
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        WishState w = parseWish(st);
        if (w.reopenLv >= wishCatalog.maxReopenLv()) {
            throw new IllegalStateException("Đã đạt bậc Giải Phong Ấn tối đa (" + wishCatalog.maxReopenLv() + ").");
        }
        OriginalArtifactWishCatalog.ReopenDef cur = wishCatalog.reopenByLv(w.reopenLv);
        if (cur == null) throw new IllegalStateException("Không tìm thấy cấu hình Giải Phong Ấn bậc " + w.reopenLv);
        if (p.getPlayerLevel() < cur.needRoleLv()) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Cần cấp nhân vật Lv." + cur.needRoleLv() + " để Giải Phong Ấn (hiện Lv." + p.getPlayerLevel() + ").");
        }
        for (OriginalArtifactWishCatalog.Pair c : cur.consume()) {
            if (getItemOwned(p, c.id()) < c.val()) {
                throw new org.springframework.web.server.ResponseStatusException(
                        org.springframework.http.HttpStatus.CONFLICT,
                        "Không đủ Thủy Tinh Hồng Ngọc (1193) để Giải Phong Ấn (cần " + c.val() + ").");
            }
        }
        for (OriginalArtifactWishCatalog.Pair c : cur.consume()) {
            addItemDelta(p, c.id(), -c.val());
        }
        w.reopenLv += 1;
        saveWish(st, w);
        playerRepo.save(p);
        OriginalArtifactWishCatalog.ReopenDef reached = wishCatalog.reopenByLv(w.reopenLv);
        String extra = reached != null && !reached.desc().isBlank() ? (" — " + reached.desc()) : "";
        return buildWishOverview(p, st, "Giải Phong Ấn thành công bậc " + w.reopenLv + extra);
    }

    /** Luật 116: Chúc Phúc Thần Khí (TAB_ArtifactBlessing, yêu cầu đã giải phong ấn lần đầu & chưa vượt BlessingMax, tiêu 1192 + Vàng). */
    @Transactional
    public WishOverviewDto blessArtifact() {
        if (wishCatalog == null) throw new IllegalStateException("Chưa nạp dữ liệu Chúc Phúc Thần Khí.");
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        WishState w = parseWish(st);
        if (p.getPlayerLevel() < wishCatalog.unlockRoleLv()) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Cần cấp nhân vật Lv." + wishCatalog.unlockRoleLv() + " để mở Chúc Phúc Thần Khí (Luật 116).");
        }
        if (w.reopenLv <= 0) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Cần Giải Phong Ấn Thần Khí lần đầu trước khi tiến hành Chúc Phúc (Luật 116 #4).");
        }
        OriginalArtifactWishCatalog.ReopenDef rDef = wishCatalog.reopenByLv(w.reopenLv);
        int cap = rDef != null ? Math.min(wishCatalog.maxBlessingLv(), rDef.blessingMax()) : 0;
        if (w.blessingLv >= wishCatalog.maxBlessingLv()) {
            throw new IllegalStateException("Chúc Phúc Thần Khí đã đạt cấp tối đa (" + wishCatalog.maxBlessingLv() + ").");
        }
        if (w.blessingLv >= cap) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Đã đạt giới hạn Chúc Phúc hiện tại (Lv." + cap + "). Hãy Giải Phong Ấn thêm để mở giới hạn (Luật 116 #4).");
        }
        OriginalArtifactWishCatalog.BlessingDef cur = wishCatalog.blessingByLv(w.blessingLv);
        if (cur == null || cur.consume().isEmpty()) {
            throw new IllegalStateException("Không có cấu hình nâng Chúc Phúc kế tiếp.");
        }
        for (OriginalArtifactWishCatalog.Pair c : cur.consume()) {
            if (getItemOwned(p, c.id()) < c.val()) {
                throw new org.springframework.web.server.ResponseStatusException(
                        org.springframework.http.HttpStatus.CONFLICT,
                        "Không đủ nguyên liệu (Thạch Anh Thủy Tinh 1192 / Vàng) để Chúc Phúc.");
            }
        }
        for (OriginalArtifactWishCatalog.Pair c : cur.consume()) {
            addItemDelta(p, c.id(), -c.val());
        }
        w.blessingLv += 1;
        saveWish(st, w);
        playerRepo.save(p);
        return buildWishOverview(p, st, "Chúc Phúc Thần Khí đạt Lv." + w.blessingLv + "!");
    }

    /** TAB_ArtifactSmelt: Luyện hóa vật liệu Thần Khí → 30× Huyễn Hồn Thần (1054) qua OriginalRewardService (I1). */
    @Transactional
    public WishOverviewDto smeltMaterial(int smeltItemId, int count) {
        if (wishCatalog == null) throw new IllegalStateException("Chưa nạp dữ liệu Luyện Hóa Thần Khí.");
        OriginalArtifactWishCatalog.SmeltDef def = wishCatalog.smeltByItemId(smeltItemId);
        if (def == null) {
            throw new IllegalArgumentException("Vật phẩm #" + smeltItemId + " không nằm trong bảng Luyện Hóa Thần Khí.");
        }
        int qty = Math.max(1, Math.min(999, count));
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        long owned = getItemOwned(p, smeltItemId);
        if (owned < qty) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Không đủ nguyên liệu luyện hóa (cần " + qty + ", hiện có " + owned + ").");
        }
        addItemDelta(p, smeltItemId, -qty);
        long gained = (long) qty * def.targetCount();
        if (rewardService != null) {
            rewardService.grant(p, List.of(new OriginalDropService.ItemStack(def.targetItemId(), gained)));
        } else {
            addItemDelta(p, def.targetItemId(), gained);
        }
        playerRepo.save(p);
        return buildWishOverview(p, st, "Đã luyện hóa " + qty + " vật phẩm → +" + gained + " Huyễn Hồn Thần!");
    }

    /** Luật 117: Tổng quan Ain Grande / Aincrad (100 tầng × 10 ải, mở ở Lv.90). */
    @Transactional
    public AincradOverviewDto getAincradOverview() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        return buildAincradOverview(p, st, null);
    }

    /**
     * Luật 117: Khiêu chiến ải kế tiếp trong Ain Grande (Aincrad).
     * Yêu cầu: cấp ≥ 90, đội hình ra trận ≥ 5 tướng; thắng VÀ số tướng sống sót cuối trận ≥ 5 mới vượt ải.
     */
    @Transactional
    public AincradChallengeResultDto challengeAincrad() {
        OriginalMonsterBattleService monsterBattles = monsterBattlesProvider != null ? monsterBattlesProvider.getIfAvailable() : null;
        CombatTeamBuilderService teamBuilder = teamBuilderProvider != null ? teamBuilderProvider.getIfAvailable() : null;
        if (wishCatalog == null || monsterBattles == null || teamBuilder == null) {
            throw new IllegalStateException("Chưa nạp đủ cấu hình chiến đấu Ain Grande.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        if (p.getPlayerLevel() < wishCatalog.unlockRoleLv()) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Ain Grande mở khóa ở cấp nhân vật Lv." + wishCatalog.unlockRoleLv() + " (Luật 117).");
        }
        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildActiveFormationTeam(p);
        if (team.units().size() < 5) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Ain Grande yêu cầu đội hình ra trận tối thiểu 5 anh hùng (Luật 117 #2, hiện có " + team.units().size() + ").");
        }

        WishState w = parseWish(st);
        int floor = Math.max(1, Math.min(wishCatalog.maxAinFloor(), w.ainFloor));
        int nextStageNum = w.ainStageCleared + 1;
        if (nextStageNum > 10) {
            // Đã vượt đủ 10 ải tầng này → sang tầng mới (nếu còn tầng kế) hoặc làm mới tầng hiện tại
            if (floor < wishCatalog.maxAinFloor()) {
                floor += 1;
                w.ainFloor = floor;
            }
            w.ainStageCleared = 0;
            w.ainClaimedBoxesInFloor.clear();
            nextStageNum = 1;
        }
        OriginalArtifactWishCatalog.AinStageDef stageDef = wishCatalog.ainStage(floor, nextStageNum);
        if (stageDef == null) {
            throw new IllegalStateException("Không tìm thấy ải " + floor + "-" + nextStageNum + " của Ain Grande.");
        }

        List<com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn> spawns = new ArrayList<>();
        for (OriginalArtifactWishCatalog.Pair mp : stageDef.monsters()) {
            spawns.add(new com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn(mp.id(), (int) mp.val()));
        }
        long seed = System.nanoTime() ^ ((long) stageDef.id() << 16);
        final int curFloor = floor;
        com.academy.arena.dto.BattleReportDto report = monsterBattles.fightWithTeam(
                team,
                "Đội hình phải có ít nhất 5 anh hùng.",
                spawns,
                mid -> resolveAinMonster(mid, curFloor, stageDef),
                pveCatalog != null ? pveCatalog::skill : id -> null,
                stageDef.id(),
                "AG-" + floor + "-" + nextStageNum,
                "Ain Grande Tầng " + floor + " • " + stageDef.name(),
                5006,
                nextStageNum == 10,
                seed
        );

        int aliveCount = countAliveAllies(report);
        boolean survivalMet = report.victory() && aliveCount >= 5;
        List<OriginalRewardService.GrantedItem> rewards = List.of();
        String msg;
        if (survivalMet) {
            w.ainStageCleared = nextStageNum;
            if (nextStageNum >= 10) {
                w.ainHighestClearedFloor = Math.max(w.ainHighestClearedFloor, floor);
            }
            List<OriginalDropService.ItemStack> stacks = dropService != null && stageDef.normalDropId() > 0
                    ? dropService.roll(stageDef.normalDropId(), new Random(seed))
                    : List.of();
            if (stacks.isEmpty()) {
                stacks = List.of(new OriginalDropService.ItemStack(1192, 10L + floor), new OriginalDropService.ItemStack(1193, 2L));
            }
            if (rewardService != null) {
                rewards = rewardService.grant(p, stacks).items();
            }
            saveWish(st, w);
            playerRepo.save(p);
            msg = "Vượt thành công Ain Grande Tầng " + floor + " - " + stageDef.name() + " (sống sót " + aliveCount + " tướng)!";
        } else if (report.victory()) {
            msg = "Đã hạ địch nhưng chỉ còn " + aliveCount + "/5 tướng sống sót — chưa đạt điều kiện vượt ải Ain Grande (Luật 117 #2).";
        } else {
            msg = "Khiêu chiến Ain Grande Tầng " + floor + " - " + stageDef.name() + " thất bại.";
        }
        return new AincradChallengeResultDto(report.victory(), survivalMet, aliveCount, msg, report, rewards, buildAincradOverview(p, st, null));
    }

    /** Luật 117 #6: Nhận 1 trong 3 rương tiến độ tầng Ain Grande (boxIndex 1=ải 3, 2=ải 6, 3=ải 10). */
    @Transactional
    public AincradOverviewDto claimAincradBox(int boxIndex) {
        if (wishCatalog == null) throw new IllegalStateException("Chưa nạp dữ liệu Ain Grande.");
        int reqStage = switch (boxIndex) {
            case 1 -> 3;
            case 2 -> 6;
            case 3 -> 10;
            default -> throw new IllegalArgumentException("Rương Ain Grande phải là 1, 2 hoặc 3.");
        };
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = ensureInitialized(p);
        WishState w = parseWish(st);
        if (w.ainStageCleared < reqStage) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Cần vượt ải " + reqStage + " tầng " + w.ainFloor + " để mở rương này.");
        }
        if (w.ainClaimedBoxesInFloor.contains(boxIndex)) {
            throw new org.springframework.web.server.ResponseStatusException(
                    org.springframework.http.HttpStatus.CONFLICT,
                    "Rương mốc " + reqStage + " tầng " + w.ainFloor + " đã nhận rồi.");
        }
        OriginalArtifactWishCatalog.AinStageDef stageDef = wishCatalog.ainStage(w.ainFloor, reqStage);
        boolean firstTime = !w.ainFirstClearedFloors.contains(w.ainFloor * 100 + boxIndex);
        int dropId = stageDef != null
                ? (firstTime && stageDef.firstProgressDropId() > 0 ? stageDef.firstProgressDropId() : stageDef.progressDropId())
                : 0;
        List<OriginalDropService.ItemStack> stacks = (dropService != null && dropId > 0)
                ? dropService.roll(dropId, new Random(System.nanoTime()))
                : List.of(new OriginalDropService.ItemStack(1192, firstTime ? 40L : 20L),
                          new OriginalDropService.ItemStack(1193, firstTime ? 10L : 5L));
        if (rewardService != null && !stacks.isEmpty()) {
            rewardService.grant(p, stacks);
        }
        w.ainClaimedBoxesInFloor.add(boxIndex);
        w.ainFirstClearedFloors.add(w.ainFloor * 100 + boxIndex);
        saveWish(st, w);
        playerRepo.save(p);
        return buildAincradOverview(p, st, "Đã nhận Rương Ain Grande mốc ải " + reqStage + (firstTime ? " (Lần đầu)!" : "!"));
    }

    // ------------------------------------------------------------------ nội bộ
    OriginalArtifactState ensureInitialized(PlayerProfile p) {
        OriginalArtifactState st = stateRepo.findByPlayerId(p.getId()).orElse(null);
        if (st == null) {
            st = new OriginalArtifactState();
            st.setPlayerId(p.getId());
            st.setEquippedArtifactId(1);
            Map<Integer, ArtEntry> map = new LinkedHashMap<>();
            ArtEntry first = new ArtEntry();
            first.unlocked = true;
            first.lv = 1;
            first.skillLv = 1;
            map.put(1, first);
            saveEntries(st, map);
        }
        if (devKeepResources || starterTestMode) {
            ensureMinStack(p.getId(), 1012, 2000L); // Mảnh Thần Khí
            ensureMinStack(p.getId(), 1010, 500L);  // Nguồn Cội Thần Kỹ
            ensureMinStack(p.getId(), 1011, 500L);  // Linh Hồn Thần Khí
            ensureMinStack(p.getId(), 1013, 1500L); // Đá Tinh Luyện Thần Khí
            ensureMinStack(p.getId(), 1024, 200L);  // Đá Thần Ấn
        }
        return st;
    }

    private void ensureMinStack(Long playerId, int itemId, long minQty) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        if (s == null) {
            s = new OriginalItemStack();
            s.setPlayerId(playerId);
            s.setItemId(itemId);
            s.setCount(minQty);
            stackRepo.save(s);
        } else if (s.getCount() < minQty) {
            s.setCount(minQty);
            stackRepo.save(s);
        }
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalArtifactState st) {
        Map<Integer, ArtEntry> map = parseEntries(st);
        List<ArtifactViewDto> views = new ArrayList<>();
        for (OriginalArtifactCatalog.ArtifactDef def : catalog.artifacts()) {
            ArtEntry e = map.getOrDefault(def.id(), new ArtEntry());
            OriginalArtifactCatalog.UpgradeDef curU = catalog.upgrade(e.lv);
            OriginalArtifactCatalog.UpgradeDef nxtU = catalog.upgrade(e.lv + 1);
            OriginalArtifactCatalog.SkillDef curSk = def.skillsByLv().getOrDefault(e.skillLv, def.skillsByLv().get(1));
            OriginalArtifactCatalog.SkillDef nxtSk = def.skillsByLv().get(e.skillLv + 1);
            OriginalArtifactCatalog.SkillUpDef skUp = catalog.skillUp(def.skillGroup(), e.skillLv);

            Map<Integer, Long> skMilestones = new LinkedHashMap<>();
            for (int lv = 1; lv <= e.skillLv; lv++) {
                OriginalArtifactCatalog.SkillUpDef su = catalog.skillUp(def.skillGroup(), lv);
                if (su != null) {
                    for (OriginalArtifactCatalog.Pair pr : su.attrs()) {
                        skMilestones.merge(pr.id(), pr.val(), Long::sum);
                    }
                }
            }
            Map<Integer, Long> curRefAttrs = sumRefineAttrs(e.refineLv);
            Map<Integer, Long> nxtRefAttrs = e.refineLv < catalog.maxRefineLv() ? sumRefineAttrs(e.refineLv + 1) : curRefAttrs;
            OriginalArtifactCatalog.RefineDef refCostDef = catalog.refine(e.refineLv);

            List<AttrDto> sealAttrs = List.of(
                    toAttrDto(6, e.sealCount * catalog.holySealHpPerStone()),
                    toAttrDto(7, e.sealCount * catalog.holySealAtkPerStone())
            );

            OriginalArtifactSkinCatalog.Skin skin = skinService.wornBy(st, def.id());
            views.add(new ArtifactViewDto(
                    def.id(), def.name(), def.quality(), def.icon(),
                    e.unlocked, e.unlocked && st.getEquippedArtifactId() == def.id(),
                    openTasks(p, def, e), skin != null ? skin.shape() : def.icon(), skin != null ? skin.name() : def.name(),
                    e.lv, catalog.maxLv(), e.exp, curU != null ? curU.exp() : 0,
                    e.skillLv, curU != null ? curU.maxSkillLv() : 1, MAX_SKILL_LV,
                    e.refineLv, curU != null ? curU.maxRefineLv() : 12, catalog.maxRefineLv(),
                    e.sealCount, curU != null ? curU.maxSealNumber() : 40,
                    def.holySealItemId(), getItemOwned(p, def.holySealItemId()),
                    curSk != null ? curSk.name() : def.name(),
                    curSk != null ? curSk.icon() : 0,
                    curSk != null ? curSk.desc() : "",
                    nxtSk != null ? nxtSk.desc() : null,
                    curU != null ? toAttrDtos(curU.attrs()) : List.of(),
                    nxtU != null ? toAttrDtos(nxtU.attrs()) : List.of(),
                    curU != null ? toCostDtos(p, curU.cost()) : List.of(),
                    toAttrDtos(skMilestones),
                    skUp != null ? toCostDtos(p, skUp.cost()) : List.of(),
                    toAttrDtos(curRefAttrs),
                    toAttrDtos(nxtRefAttrs),
                    refCostDef != null ? toCostDtos(p, refCostDef.cost()) : List.of(),
                    sealAttrs
            ));
        }
        return new OverviewDto(st.getEquippedArtifactId(), views, toAttrDtos(computeAllTeamAttrs(map, parseWish(st), st)));
    }

    private Map<Integer, Long> computeAllTeamAttrs(Map<Integer, ArtEntry> map, WishState wish, OriginalArtifactState st) {
        Map<Integer, Long> totals = new LinkedHashMap<>();
        for (OriginalArtifactCatalog.ArtifactDef def : catalog.artifacts()) {
            ArtEntry e = map.get(def.id());
            if (e == null || !e.unlocked) continue;
            addArtifactAttrs(totals, def, e.lv, e.skillLv, e.refineLv);
            if (e.sealCount > 0) {
                totals.merge(6, e.sealCount * catalog.holySealHpPerStone(), Long::sum);
                totals.merge(7, e.sealCount * catalog.holySealAtkPerStone(), Long::sum);
            }
        }
        // F22 (I2): cộng dồn thuộc tính Chúc Phúc Thần Khí (TAB_ArtifactBlessing.u_Attribute: HP=2, Công=3)
        if (wishCatalog != null && wish != null && wish.blessingLv > 0) {
            OriginalArtifactWishCatalog.BlessingDef bDef = wishCatalog.blessingByLv(wish.blessingLv);
            if (bDef != null) {
                for (OriginalArtifactWishCatalog.Pair pr : bDef.attrs()) {
                    totals.merge(pr.id(), pr.val(), Long::sum);
                }
            }
        }
        skinService.attrs(st).forEach((k, v) -> totals.merge(k, v, Long::sum)); // Ảo Hóa: đã mở là cộng, không cần đang mang
        return totals;
    }

    private void addArtifactAttrs(Map<Integer, Long> totals, OriginalArtifactCatalog.ArtifactDef def, int artLv, int skillLv, int refineLv) {
        OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(artLv);
        if (u != null) u.attrs().forEach(pr -> totals.merge(pr.id(), pr.val(), Long::sum));
        for (int lv = 1; lv <= skillLv; lv++) {
            OriginalArtifactCatalog.SkillUpDef su = catalog.skillUp(def.skillGroup(), lv);
            if (su != null) su.attrs().forEach(pr -> totals.merge(pr.id(), pr.val(), Long::sum));
        }
        sumRefineAttrs(refineLv).forEach((k, v) -> totals.merge(k, v, Long::sum));
    }

    private Map<Integer, Long> sumRefineAttrs(int refineLv) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        for (int lv = 1; lv <= refineLv; lv++) {
            OriginalArtifactCatalog.RefineDef r = catalog.refine(lv);
            if (r != null) {
                for (OriginalArtifactCatalog.Pair pr : r.attrs()) sum.merge(pr.id(), pr.val(), Long::sum);
            }
        }
        return sum;
    }

    private AttrDto toAttrDto(int attrId, long val) {
        return skinService.attrDto(attrId, val);
    }

    private List<AttrDto> toAttrDtos(List<OriginalArtifactCatalog.Pair> pairs) {
        return pairs.stream().map(pr -> toAttrDto(pr.id(), pr.val())).toList();
    }

    private List<AttrDto> toAttrDtos(Map<Integer, Long> map) {
        return map.entrySet().stream().filter(e -> e.getValue() > 0).map(e -> toAttrDto(e.getKey(), e.getValue())).toList();
    }

    private List<CostDto> toCostDtos(PlayerProfile p, List<OriginalArtifactCatalog.Pair> costs) {
        List<CostDto> out = new ArrayList<>();
        for (OriginalArtifactCatalog.Pair pr : costs) {
            var meta = itemCatalog.get(pr.id());
            String name = meta != null ? meta.name() : ("Vật phẩm #" + pr.id());
            int q = meta != null ? meta.quality() : 3;
            long icon = meta != null ? meta.icon() : pr.id();
            out.add(new CostDto(pr.id(), name, q, icon, pr.val(), getItemOwned(p, pr.id())));
        }
        return out;
    }

    private long getItemOwned(PlayerProfile p, int itemId) {
        if (itemId == 8001) return p.getGold();
        if (itemId == 8002) return p.getGems();
        return stackRepo.findByPlayerIdAndItemId(p.getId(), itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    private void addItemDelta(PlayerProfile p, int itemId, long delta) {
        if (itemId == 8001) { p.setGold(Math.max(0L, p.getGold() + delta)); return; }
        if (itemId == 8002) { p.setGems(Math.max(0L, p.getGems() + delta)); return; }
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(p.getId(), itemId).orElseGet(() -> {
            OriginalItemStack n = new OriginalItemStack();
            n.setPlayerId(p.getId());
            n.setItemId(itemId);
            n.setCount(0L);
            return n;
        });
        s.setCount(Math.max(0L, s.getCount() + delta));
        stackRepo.save(s);
    }

    private boolean hasCosts(PlayerProfile p, List<OriginalArtifactCatalog.Pair> costs) {
        for (OriginalArtifactCatalog.Pair pr : costs) {
            if (getItemOwned(p, pr.id()) < pr.val()) return false;
        }
        return true;
    }

    private void consumeCosts(PlayerProfile p, List<OriginalArtifactCatalog.Pair> costs, ArtEntry e) {
        for (OriginalArtifactCatalog.Pair pr : costs) {
            addItemDelta(p, pr.id(), -pr.val());
            if (pr.id() == 8001) e.spentGold += pr.val();
            else if (pr.id() == 1012) e.spent1012 += pr.val();
            else if (pr.id() == 1010) e.spent1010 += pr.val();
            else if (pr.id() == 1011) e.spent1011 += pr.val();
            else if (pr.id() == 1013) e.spent1013 += pr.val();
        }
    }

    private OriginalArtifactCatalog.ArtifactDef requireDef(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = catalog.artifact(artifactId);
        if (def == null) throw new IllegalArgumentException("Không tìm thấy Thần Khí #" + artifactId);
        return def;
    }

    private ArtEntry requireUnlocked(Map<Integer, ArtEntry> map, int artifactId, OriginalArtifactCatalog.ArtifactDef def) {
        ArtEntry e = map.get(artifactId);
        if (e == null || !e.unlocked) throw new IllegalStateException("Cần mở khóa Thần Khí [" + def.name() + "] trước.");
        return e;
    }

    private Map<Integer, ArtEntry> parseEntries(OriginalArtifactState st) {
        if (st.getArtifactsJson() == null || st.getArtifactsJson().isBlank()) return new LinkedHashMap<>();
        try {
            return om.readValue(st.getArtifactsJson(), new TypeReference<LinkedHashMap<Integer, ArtEntry>>() { });
        } catch (Exception ex) {
            return new LinkedHashMap<>();
        }
    }

    private void saveEntries(OriginalArtifactState st, Map<Integer, ArtEntry> map) {
        try {
            st.setArtifactsJson(om.writeValueAsString(map));
            stateRepo.save(st);
        } catch (Exception ex) {
            throw new IllegalStateException("Không lưu được trạng thái Thần Khí.", ex);
        }
    }

    private WishState parseWish(OriginalArtifactState st) {
        if (st == null || st.getWishJson() == null || st.getWishJson().isBlank()) return new WishState();
        try {
            WishState w = om.readValue(st.getWishJson(), WishState.class);
            if (w.ainFloor < 1) w.ainFloor = 1;
            if (w.ainFirstClearedFloors == null) w.ainFirstClearedFloors = new LinkedHashSet<>();
            if (w.ainClaimedBoxesInFloor == null) w.ainClaimedBoxesInFloor = new LinkedHashSet<>();
            return w;
        } catch (Exception ex) {
            return new WishState();
        }
    }

    private void saveWish(OriginalArtifactState st, WishState w) {
        try {
            st.setWishJson(om.writeValueAsString(w));
            stateRepo.save(st);
        } catch (Exception ex) {
            throw new IllegalStateException("Không lưu được trạng thái Chúc Phúc Thần Khí.", ex);
        }
    }

    private WishOverviewDto buildWishOverview(PlayerProfile p, OriginalArtifactState st, String msg) {
        WishState w = parseWish(st);
        int unlockLv = wishCatalog != null ? wishCatalog.unlockRoleLv() : 90;
        int maxReopen = wishCatalog != null ? wishCatalog.maxReopenLv() : 45;
        int maxBless = wishCatalog != null ? wishCatalog.maxBlessingLv() : 180;
        OriginalArtifactWishCatalog.ReopenDef curR = wishCatalog != null ? wishCatalog.reopenByLv(w.reopenLv) : null;
        OriginalArtifactWishCatalog.ReopenDef nxtR = wishCatalog != null && w.reopenLv < maxReopen
                ? wishCatalog.reopenByLv(w.reopenLv + 1) : null;
        int blessingCap = curR != null && w.reopenLv > 0 ? Math.min(maxBless, curR.blessingMax()) : 0;
        List<CostDto> reopenCost = curR != null && w.reopenLv < maxReopen ? toWishCostDtos(p, curR.consume()) : List.of();
        boolean canReopen = w.reopenLv < maxReopen && curR != null && p.getPlayerLevel() >= curR.needRoleLv()
                && reopenCost.stream().allMatch(c -> c.owned() >= c.required());

        OriginalArtifactWishCatalog.BlessingDef curB = wishCatalog != null ? wishCatalog.blessingByLv(w.blessingLv) : null;
        OriginalArtifactWishCatalog.BlessingDef nxtB = wishCatalog != null && w.blessingLv < maxBless
                ? wishCatalog.blessingByLv(w.blessingLv + 1) : null;
        List<CostDto> blessCost = curB != null && w.blessingLv < maxBless ? toWishCostDtos(p, curB.consume()) : List.of();
        boolean canBless = p.getPlayerLevel() >= unlockLv && w.reopenLv > 0 && w.blessingLv < blessingCap
                && !blessCost.isEmpty() && blessCost.stream().allMatch(c -> c.owned() >= c.required());

        List<MagicExtraTargetDto> extras = new ArrayList<>();
        for (OriginalArtifactCatalog.ArtifactDef ad : catalog.artifacts()) {
            int bps = wishCatalog != null ? wishCatalog.extraTargetBpsForMagic(w.reopenLv, ad.id()) : 0;
            extras.add(new MagicExtraTargetDto(ad.id(), ad.name(), ad.icon(), bps));
        }

        List<SmeltRecipeDto> smelts = new ArrayList<>();
        if (wishCatalog != null) {
            for (OriginalArtifactWishCatalog.SmeltDef sd : wishCatalog.smelts()) {
                var sm = itemCatalog.get(sd.smeltItemId());
                var tg = itemCatalog.get(sd.targetItemId());
                smelts.add(new SmeltRecipeDto(
                        sd.smeltItemId(),
                        sm != null ? sm.name() : ("Vật phẩm #" + sd.smeltItemId()),
                        getItemOwned(p, sd.smeltItemId()),
                        sd.targetItemId(),
                        tg != null ? tg.name() : "Huyễn Hồn Thần",
                        sd.targetCount()
                ));
            }
        }

        return new WishOverviewDto(
                p.getPlayerLevel(),
                unlockLv,
                p.getPlayerLevel() >= unlockLv,
                w.reopenLv,
                maxReopen,
                curR != null ? curR.needRoleLv() : unlockLv,
                nxtR != null ? nxtR.desc() : "Đã giải phong ấn tối đa toàn bộ 5 Thần Khí!",
                reopenCost,
                canReopen,
                w.blessingLv,
                blessingCap,
                maxBless,
                curB != null ? curB.attGetBps() : 0,
                nxtB != null ? nxtB.attGetBps() : (curB != null ? curB.attGetBps() : 0),
                curB != null ? toWishAttrDtos(curB.attrs()) : List.of(),
                nxtB != null ? toWishAttrDtos(nxtB.attrs()) : List.of(),
                blessCost,
                canBless,
                List.copyOf(extras),
                List.copyOf(smelts),
                getItemOwned(p, 1192),
                getItemOwned(p, 1193),
                getItemOwned(p, 1054),
                msg
        );
    }

    private AincradOverviewDto buildAincradOverview(PlayerProfile p, OriginalArtifactState st, String msg) {
        WishState w = parseWish(st);
        int unlockLv = wishCatalog != null ? wishCatalog.unlockRoleLv() : 90;
        int maxFloor = wishCatalog != null ? wishCatalog.maxAinFloor() : 100;
        int floor = Math.max(1, Math.min(maxFloor, w.ainFloor));
        int nextStageNum = Math.min(10, w.ainStageCleared + 1);
        OriginalArtifactWishCatalog.AinStageDef nextDef = wishCatalog != null ? wishCatalog.ainStage(floor, nextStageNum) : null;

        int[] reqs = {3, 6, 10};
        List<AincradBoxDto> boxes = new ArrayList<>(3);
        for (int i = 0; i < 3; i++) {
            int idx = i + 1;
            int req = reqs[i];
            boolean reached = w.ainStageCleared >= req;
            boolean claimed = w.ainClaimedBoxesInFloor.contains(idx);
            boolean first = !w.ainFirstClearedFloors.contains(floor * 100 + idx);
            boxes.add(new AincradBoxDto(idx, req, first, reached, claimed, reached && !claimed));
        }

        return new AincradOverviewDto(
                p.getPlayerLevel(),
                unlockLv,
                p.getPlayerLevel() >= unlockLv,
                floor,
                maxFloor,
                w.ainHighestClearedFloor,
                w.ainStageCleared,
                10,
                nextDef != null ? nextDef.fightLimit() : 750_000L,
                nextDef != null ? nextDef.name() : ("Ải " + nextStageNum),
                nextDef != null ? nextDef.waveCount() : 1,
                5,
                List.copyOf(boxes),
                getItemOwned(p, 1192),
                getItemOwned(p, 1193),
                msg
        );
    }

    private List<CostDto> toWishCostDtos(PlayerProfile p, List<OriginalArtifactWishCatalog.Pair> pairs) {
        List<CostDto> out = new ArrayList<>();
        for (OriginalArtifactWishCatalog.Pair pr : pairs) {
            var meta = itemCatalog.get(pr.id());
            String name = meta != null ? meta.name() : ("Vật phẩm #" + pr.id());
            int q = meta != null ? meta.quality() : 4;
            long icon = meta != null ? meta.icon() : pr.id();
            out.add(new CostDto(pr.id(), name, q, icon, pr.val(), getItemOwned(p, pr.id())));
        }
        return out;
    }

    private List<AttrDto> toWishAttrDtos(List<OriginalArtifactWishCatalog.Pair> pairs) {
        return pairs.stream().map(pr -> {
            int id = pr.id();
            return switch (id) {
                case 2 -> new AttrDto(2, "HP", 2, 0, pr.val());
                case 3 -> new AttrDto(3, "Công", 3, 0, pr.val());
                case 4 -> new AttrDto(4, "Thủ", 4, 0, pr.val());
                case 5 -> new AttrDto(5, "Tốc", 5, 0, pr.val());
                default -> toAttrDto(id, pr.val());
            };
        }).toList();
    }

    private com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster resolveAinMonster(
            long monsterId, int floor, OriginalArtifactWishCatalog.AinStageDef stageDef) {
        if (pveCatalog != null) {
            var existing = pveCatalog.monster(monsterId);
            if (existing != null) return existing;
        }
        long perUnitFight = Math.max(10_000L, stageDef.fightLimit() / 5L);
        long hp = Math.max(25_000L, perUnitFight * 3L);
        long atk = Math.max(2_500L, perUnitFight / 8L);
        long def = Math.max(600L, perUnitFight / 30L);
        long spd = 950L + floor * 5L;
        Map<Integer, Long> attrs = Map.of(2, hp, 3, atk, 4, def, 5, spd);
        return new com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster(
                monsterId,
                "Thủ Vệ Aincrad T" + floor,
                80 + floor * 2,
                1, 5, 10, 1 + (int) (Math.abs(monsterId) % 5),
                0L, List.of(), 11512L, stageDef.stage() == 10 ? 2 : 1, 100,
                perUnitFight, attrs
        );
    }

    private static int countAliveAllies(com.academy.arena.dto.BattleReportDto report) {
        if (report == null || report.initialUnits() == null) return 0;
        Map<String, Long> hpByUnit = new HashMap<>();
        for (var u : report.initialUnits()) {
            if (u.playerSide()) {
                hpByUnit.put(u.unitId(), u.maxHp());
            }
        }
        if (report.events() != null) {
            for (var ev : report.events()) {
                if (ev.targetUnitId() != null && hpByUnit.containsKey(ev.targetUnitId())) {
                    hpByUnit.put(ev.targetUnitId(), ev.targetHpAfter());
                }
            }
        }
        return (int) hpByUnit.values().stream().filter(hp -> hp != null && hp > 0L).count();
    }
}
