package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.OriginalArtifactCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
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

    // QUY ƯỚC Q15: Thần Khí #1 mở khóa sẵn; 4 Thần Khí còn lại mở bằng 500 KC (thay chuỗi nhiệm vụ server gốc).
    public static final long UNLOCK_GEM_COST = 500L;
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

    private OriginalMissionService missionService;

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

    @Transactional
    public OverviewDto overview() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalArtifactState st = ensureInitialized(p);
        return buildOverview(p, st);
    }

    @Transactional
    public ActionResultDto unlock(int artifactId) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalArtifactState st = ensureInitialized(p);
        Map<Integer, ArtEntry> map = parseEntries(st);
        ArtEntry e = map.computeIfAbsent(artifactId, k -> new ArtEntry());
        if (e.unlocked) {
            throw new IllegalStateException("Thần Khí [" + def.name() + "] đã được mở khóa rồi.");
        }
        if (p.getGems() < UNLOCK_GEM_COST) {
            throw new IllegalStateException("Cần " + UNLOCK_GEM_COST + " Kim Cương để mở khóa [" + def.name() + "].");
        }
        p.setGems(p.getGems() - UNLOCK_GEM_COST);
        e.unlocked = true;
        e.lv = 1;
        e.skillLv = 1;
        saveEntries(st, map);
        playerRepo.save(p);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_ARTIFACT_UNLOCK, 1);
        }
        return new ActionResultDto("Đã mở khóa Thần Khí [" + def.name() + "]!", false, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto equip(int artifactId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        return new ActionResultDto("Đã trang bị Thần Khí [" + def.name() + "] xuất chiến!", false, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto levelUp(int artifactId, boolean oneKey) {
        OriginalArtifactCatalog.ArtifactDef def = requireDef(artifactId);
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        return computeAllTeamAttrs(map);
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

        int slv = Math.max(1, Math.min(MAX_SKILL_LV, e.skillLv));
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
        ArtifactDefinition ad = switch (id) {
            case 1 -> new ArtifactDefinition("ORIG_ART_1", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.BURN, 1.0, 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 2 -> new ArtifactDefinition("ORIG_ART_2", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.ATK_DOWN, Math.min(0.60, 0.30 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 3 -> new ArtifactDefinition("ORIG_ART_3", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.DEF_DOWN, Math.min(0.60, 0.30 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            case 4 -> new ArtifactDefinition("ORIG_ART_4", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.05 + (slv - 1) * 0.005, 0.0,
                    null, 0.0, 2, 0, 0.0, 0.0, 0, 0L, colorHex);
            default -> new ArtifactDefinition("ORIG_ART_5", def.name(), skName, skDesc, 3,
                    SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                    StatusEffectType.STUN, Math.min(0.40, 0.10 + (slv - 1) * 0.02), 2, 0, 0.0, 0.0, 0, 0L, colorHex);
        };
        return new CombatEngineService.ArtifactCombatSpec(ad.code(), def.name(), colorHex, slv, ad);
    }

    // ------------------------------------------------------------------ nội bộ
    private OriginalArtifactState ensureInitialized(PlayerProfile p) {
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

            views.add(new ArtifactViewDto(
                    def.id(), def.name(), def.quality(), def.icon(),
                    e.unlocked, e.unlocked && st.getEquippedArtifactId() == def.id(), UNLOCK_GEM_COST,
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
        return new OverviewDto(st.getEquippedArtifactId(), views, toAttrDtos(computeAllTeamAttrs(map)));
    }

    private Map<Integer, Long> computeAllTeamAttrs(Map<Integer, ArtEntry> map) {
        Map<Integer, Long> totals = new LinkedHashMap<>();
        for (OriginalArtifactCatalog.ArtifactDef def : catalog.artifacts()) {
            ArtEntry e = map.get(def.id());
            if (e == null || !e.unlocked) continue;
            OriginalArtifactCatalog.UpgradeDef u = catalog.upgrade(e.lv);
            if (u != null) {
                for (OriginalArtifactCatalog.Pair pr : u.attrs()) totals.merge(pr.id(), pr.val(), Long::sum);
            }
            for (int lv = 1; lv <= e.skillLv; lv++) {
                OriginalArtifactCatalog.SkillUpDef su = catalog.skillUp(def.skillGroup(), lv);
                if (su != null) {
                    for (OriginalArtifactCatalog.Pair pr : su.attrs()) totals.merge(pr.id(), pr.val(), Long::sum);
                }
            }
            sumRefineAttrs(e.refineLv).forEach((k, v) -> totals.merge(k, v, Long::sum));
            if (e.sealCount > 0) {
                totals.merge(6, e.sealCount * catalog.holySealHpPerStone(), Long::sum);
                totals.merge(7, e.sealCount * catalog.holySealAtkPerStone(), Long::sum);
            }
        }
        return totals;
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
        OriginalArtifactCatalog.AttrMeta m = catalog.attrMeta(attrId);
        return new AttrDto(attrId, m.name(), m.icon(), m.percent(), val);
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
}
