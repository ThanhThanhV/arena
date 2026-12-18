package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalDropCatalog;
import com.academy.arena.domain.catalog.OriginalFavorCatalog;
import com.academy.arena.domain.catalog.OriginalFavorCatalog.FavorGiftItemDef;
import com.academy.arena.domain.catalog.OriginalFavorCatalog.HeroFavorLevelDef;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import org.springframework.beans.factory.annotation.Autowired;
import com.academy.arena.domain.entity.OriginalFavorState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalFavorDtos.*;
import com.academy.arena.repository.OriginalFavorStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.concurrent.ThreadLocalRandom;

/**
 * G11 — Hệ thống Hảo Cảm Anh Hùng gốc (favour_pb: UIMyHeroFavor / UIMyHeroFavorGift).
 * - 11 bậc Hảo Cảm riêng mỗi anh hùng (TAB_HeroFavorLv + DropID 6202..6211).
 * - 15 món quà gốc 1201..1215 (TAB_HeroFavorItem), vừa tăng Hảo Cảm + Mị Lực vừa cộng chỉ số vĩnh viễn.
 * - 100 bậc Mị Lực toàn đội (TAB_PlayerFavorLv), cộng thẳng HP/ATK vào CombatTeamBuilderService.
 */
@Service
public class OriginalFavorService {

    public static class HeroFavorRecord {
        public int favorExp = 0;
        public int favorLevel = 1;
        public int claimedMask = 0;
        public long bonusHp = 0;
        public long bonusAtk = 0;
        public long bonusHpPctBps = 0;
        public long bonusAtkPctBps = 0;
        public int giftsGiven = 0;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalFavorCatalog favorCatalog;
    private final OriginalFavorStateRepository stateRepo;
    private final OriginalRewardService rewardService;
    private final OriginalDropService dropService;
    private final ObjectMapper mapper;
    private OriginalDropCatalog dropCatalog;
    private OriginalItemCatalog itemCatalog;

    @Autowired(required = false)
    public void setDropCatalog(OriginalDropCatalog dropCatalog) {
        this.dropCatalog = dropCatalog;
    }

    @Autowired(required = false)
    public void setItemCatalog(OriginalItemCatalog itemCatalog) {
        this.itemCatalog = itemCatalog;
    }

    public OriginalFavorService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalFavorCatalog favorCatalog,
            OriginalFavorStateRepository stateRepo,
            OriginalRewardService rewardService,
            OriginalDropService dropService,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.favorCatalog = favorCatalog;
        this.stateRepo = stateRepo;
        this.rewardService = rewardService;
        this.dropService = dropService;
        this.mapper = mapper;
    }

    @Transactional
    public FavorOverviewDto getOverview() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalFavorState st = getOrCreateState(p);
        return buildOverview(p, st);
    }

    @Transactional
    public FavorActionResultDto giveGift(long originalHeroId, int itemId, int requestedCount, boolean buyIfMissing) {
        int count = Math.max(1, Math.min(20, requestedCount));
        FavorGiftItemDef gift = favorCatalog.getGiftItem(itemId);
        if (gift == null) {
            throw new IllegalArgumentException("Không tìm thấy quà Hảo Cảm #" + itemId);
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        if (!heroCatalog.contains(originalHeroId)) {
            throw new IllegalArgumentException("Không tìm thấy anh hùng #" + originalHeroId);
        }
        OriginalFavorState st = getOrCreateState(p);

        long owned = rewardService.stackCount(p.getId(), itemId);
        long needBuy = Math.max(0L, count - owned);
        if (needBuy > 0) {
            if (!buyIfMissing) {
                throw new IllegalStateException("Không đủ " + gift.name() + " (có " + owned + ", cần " + count + ").");
            }
            long goldCost = buyGoldCost(gift) * needBuy;
            long gemCost = buyGemCost(gift) * needBuy;
            if (p.getGold() < goldCost || p.getGems() < gemCost) {
                throw new IllegalStateException("Không đủ " + (gemCost > 0 ? gemCost + " Kim Cương" : goldCost + " Vàng") + " để mua " + gift.name() + ".");
            }
            p.setGold(p.getGold() - goldCost);
            p.setGems(p.getGems() - gemCost);
            rewardService.addStack(p.getId(), itemId, needBuy);
        }
        rewardService.addStack(p.getId(), itemId, -count);

        Map<String, HeroFavorRecord> map = parseHeroMap(st.getHeroFavorJson());
        HeroFavorRecord rec = map.computeIfAbsent(String.valueOf(originalHeroId), k -> new HeroFavorRecord());
        rec.favorExp += gift.favour() * count;
        rec.favorLevel = favorCatalog.resolveHeroFavorLevel(rec.favorExp);
        rec.giftsGiven += count;
        for (int[] a : gift.attributes()) {
            if (a.length >= 2) {
                if (a[0] == 6 || a[0] == 2) rec.bonusHp += (long) a[1] * count;
                else if (a[0] == 7 || a[0] == 3) rec.bonusAtk += (long) a[1] * count;
                else if (a[0] == 10) rec.bonusHpPctBps += (long) a[1] * count;
                else if (a[0] == 11) rec.bonusAtkPctBps += (long) a[1] * count;
            }
        }

        st.setTotalCharm(st.getTotalCharm() + (long) gift.charm() * count);
        st.setPlayerFavorLevel(favorCatalog.resolvePlayerCharmLevel(st.getTotalCharm()));
        st.setHeroFavorJson(writeHeroMap(map));
        stateRepo.save(st);
        playerRepo.save(p);

        List<String> lines = favorCatalog.getDialogues(originalHeroId);
        String reaction = lines.isEmpty()
                ? "Cảm ơn món quà của bạn! Hảo cảm tăng thêm +" + (gift.favour() * count) + "!"
                : lines.get(ThreadLocalRandom.current().nextInt(lines.size()));

        return new FavorActionResultDto(
                "Đã tặng " + count + "× " + gift.name() + " (+" + (gift.favour() * count) + " Hảo Cảm, +" + (gift.charm() * count) + " Mị Lực)!",
                reaction,
                rec.favorLevel,
                st.getPlayerFavorLevel(),
                List.of(),
                buildOverview(p, st)
        );
    }

    @Transactional
    public FavorActionResultDto claimMilestone(long originalHeroId, int level) {
        HeroFavorLevelDef def = favorCatalog.getHeroLevel(level);
        if (def == null || def.dropId() <= 0) {
            throw new IllegalArgumentException("Mốc Hảo Cảm cấp " + level + " không có quà.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalFavorState st = getOrCreateState(p);
        Map<String, HeroFavorRecord> map = parseHeroMap(st.getHeroFavorJson());
        HeroFavorRecord rec = map.get(String.valueOf(originalHeroId));
        if (rec == null || rec.favorLevel < level) {
            throw new IllegalStateException("Cần đạt Hảo Cảm cấp " + level + " mới nhận được quà mốc này.");
        }
        int bit = 1 << level;
        if ((rec.claimedMask & bit) != 0) {
            throw new IllegalStateException("Bạn đã nhận quà mốc Hảo Cảm cấp " + level + " rồi.");
        }
        rec.claimedMask |= bit;
        st.setHeroFavorJson(writeHeroMap(map));

        var stacks = dropService.roll(def.dropId(), new Random());
        var granted = rewardService.grant(p, stacks);
        stateRepo.save(st);
        playerRepo.save(p);

        List<OriginalRewardServiceGrantedDto> rw = granted.items().stream()
                .map(g -> new OriginalRewardServiceGrantedDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()))
                .toList();
        return new FavorActionResultDto(
                "Đã nhận quà Hảo Cảm cấp " + level + " (" + def.title() + ")!",
                "",
                rec.favorLevel,
                st.getPlayerFavorLevel(),
                rw,
                buildOverview(p, st)
        );
    }

    @Transactional
    public FavorActionResultDto buyGift(int itemId, int requestedCount) {
        int count = Math.max(1, Math.min(50, requestedCount));
        FavorGiftItemDef gift = favorCatalog.getGiftItem(itemId);
        if (gift == null) {
            throw new IllegalArgumentException("Không tìm thấy quà Hảo Cảm #" + itemId);
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalFavorState st = getOrCreateState(p);
        long goldCost = buyGoldCost(gift) * count;
        long gemCost = buyGemCost(gift) * count;
        if (p.getGold() < goldCost || p.getGems() < gemCost) {
            throw new IllegalStateException("Không đủ " + (gemCost > 0 ? gemCost + " Kim Cương" : goldCost + " Vàng") + ".");
        }
        p.setGold(p.getGold() - goldCost);
        p.setGems(p.getGems() - gemCost);
        rewardService.addStack(p.getId(), itemId, count);
        playerRepo.save(p);
        return new FavorActionResultDto(
                "Đã mua " + count + "× " + gift.name() + "!",
                "",
                0,
                st.getPlayerFavorLevel(),
                List.of(),
                buildOverview(p, st)
        );
    }

    /** Trả trọn bộ thuộc tính chuẩn TAB_Attribute (6 HP, 7 ATK, 10 HP%, 11 ATK%) từ Mị Lực + Quà Hảo Cảm. */
    @Transactional(readOnly = true)
    public Map<Integer, Long> computeFavorAttrMap(Long playerId) {
        if (playerId == null) return Map.of();
        OriginalFavorState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return Map.of();
        long[] team = favorCatalog.computePlayerCharmAura(st.getPlayerFavorLevel());
        long hp = team[0];
        long atk = team[1];
        long hpPctBps = 0L;
        long atkPctBps = 0L;
        for (HeroFavorRecord r : parseHeroMap(st.getHeroFavorJson()).values()) {
            hp += r.bonusHp;
            atk += r.bonusAtk;
            hpPctBps += r.bonusHpPctBps;
            atkPctBps += r.bonusAtkPctBps;
        }
        Map<Integer, Long> out = new LinkedHashMap<>();
        if (hp > 0) out.put(6, hp);
        if (atk > 0) out.put(7, atk);
        if (hpPctBps > 0) out.put(10, hpPctBps);
        if (atkPctBps > 0) out.put(11, atkPctBps);
        return out;
    }

    /** Trả hào quang cộng thẳng [HP, ATK] tương thích ngược từ Mị Lực toàn đội + Hảo Cảm các tướng. */
    @Transactional(readOnly = true)
    public DuelDiskService.DuelDiskFlatAura computeFavorAura(Long playerId) {
        Map<Integer, Long> attrs = computeFavorAttrMap(playerId);
        if (attrs.isEmpty()) return null;
        long hp = attrs.getOrDefault(6, 0L);
        long atk = attrs.getOrDefault(7, 0L);
        if (hp <= 0 && atk <= 0) return null;
        long extraPower = Math.round(hp * 0.18 + atk * 2.2);
        return new DuelDiskService.DuelDiskFlatAura(hp, atk, 0L, 0, extraPower);
    }

    private OriginalFavorState getOrCreateState(PlayerProfile p) {
        OriginalFavorState st = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> stateRepo.save(new OriginalFavorState(p.getId())));
        if (!st.isStarterGiftsGranted()) {
            // Quà tân thủ Hảo Cảm (QUY ƯỚC Q24): cấp sẵn 5× Bánh Mousse (1201), 3× Kính Râm (1202), 2× Gấu Bông (1203)
            rewardService.addStack(p.getId(), 1201, 5);
            rewardService.addStack(p.getId(), 1202, 3);
            rewardService.addStack(p.getId(), 1203, 2);
            st.setStarterGiftsGranted(true);
            st = stateRepo.save(st);
        }
        return st;
    }

    private FavorOverviewDto buildOverview(PlayerProfile p, OriginalFavorState st) {
        long[] teamAura = favorCatalog.computePlayerCharmAura(st.getPlayerFavorLevel());
        Map<String, HeroFavorRecord> map = parseHeroMap(st.getHeroFavorJson());

        List<GiftStockDto> gifts = new ArrayList<>();
        for (FavorGiftItemDef g : favorCatalog.getGiftItems()) {
            StringBuilder attrSb = new StringBuilder();
            for (int[] a : g.attributes()) {
                if (a.length >= 2) {
                    if (!attrSb.isEmpty()) attrSb.append(" • ");
                    attrSb.append(OriginalC10Catalog.formatAttribute(a[0], a[1]));
                }
            }
            gifts.add(new GiftStockDto(
                    g.itemId(), g.name(), g.icon(), g.quality(), g.favour(), g.charm(), g.showType(), g.tierLabel(),
                    rewardService.stackCount(p.getId(), g.itemId()),
                    buyGoldCost(g), buyGemCost(g), attrSb.toString()
            ));
        }

        // Liệt kê mọi tướng gốc người chơi đang sở hữu (mỗi originalHeroId 1 thẻ đại diện — lấy bản sao cao nhất)
        Map<Long, OriginalHeroInstance> distinctOwned = new LinkedHashMap<>();
        for (OriginalHeroInstance inst : heroRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            distinctOwned.merge(inst.getOriginalHeroId(), inst, (a, b) -> b.getStars() > a.getStars() ? b : a);
        }
        List<HeroFavorSummaryDto> heroes = new ArrayList<>();
        for (var entry : distinctOwned.entrySet()) {
            long hid = entry.getKey();
            OriginalHeroInstance repInst = entry.getValue();
            JsonNode hNode = heroCatalog.contains(hid) ? heroCatalog.getHero(hid) : null;
            String name = hNode != null
                    ? (!hNode.path("originalName").asText("").isBlank() ? hNode.path("originalName").asText() : hNode.path("name").asText("#" + hid))
                    : "#" + hid;
            String modelId = hNode != null ? hNode.path("modelId").asText("") : "";
            int race = hNode != null ? hNode.path("race").asInt(1) : 1;
            int stars = repInst != null && repInst.getStars() > 0
                    ? repInst.getStars()
                    : (hNode != null ? hNode.path("initialStar").asInt(5) : 5);

            HeroFavorRecord rec = map.getOrDefault(String.valueOf(hid), new HeroFavorRecord());
            HeroFavorLevelDef curDef = favorCatalog.getHeroLevel(rec.favorLevel);
            String title = curDef != null ? curDef.title() : "Lần Đầu Quen Biết";
            int nextNeed = curDef != null ? curDef.needFavour() : 0;

            List<FavorMilestoneDto> milestones = new ArrayList<>();
            boolean hasClaimable = false;
            for (HeroFavorLevelDef ld : favorCatalog.getHeroLevels()) {
                if (ld.dropId() <= 0) continue;
                boolean unlocked = rec.favorLevel >= ld.level();
                boolean claimed = (rec.claimedMask & (1 << ld.level())) != 0;
                if (unlocked && !claimed) hasClaimable = true;
                int rwItemId = 8002;
                long rwCount = 50L;
                int rwIcon = 8002;
                int rwQuality = 4;
                String rwName = "Kim Cương";
                if (dropCatalog != null) {
                    var rows = dropCatalog.get(ld.dropId());
                    if (rows != null && !rows.isEmpty()) {
                        var first = rows.get(0);
                        rwItemId = first.itemId();
                        rwCount = Math.max(1L, first.min());
                        if (itemCatalog != null) {
                            var it = itemCatalog.get(rwItemId);
                            if (it != null) {
                                rwName = it.name();
                                rwIcon = (int) it.icon();
                                rwQuality = it.quality();
                            } else {
                                rwName = itemCatalog.name(rwItemId);
                                rwIcon = rwItemId;
                            }
                        } else {
                            rwIcon = rwItemId;
                        }
                    }
                }
                milestones.add(new FavorMilestoneDto(
                        ld.level(), ld.title(), ld.needFavour(), ld.dropId(), unlocked, claimed,
                        rwItemId, rwName, rwIcon, rwQuality, rwCount
                ));
            }
            heroes.add(new HeroFavorSummaryDto(
                    hid, name, modelId, race, stars, rec.favorLevel, title, rec.favorExp, nextNeed,
                    rec.bonusHp, rec.bonusAtk, rec.bonusHpPctBps, rec.bonusAtkPctBps,
                    rec.giftsGiven, hasClaimable,
                    favorCatalog.getDialogues(hid), milestones
            ));
        }
        heroes.sort(Comparator.comparingInt(HeroFavorSummaryDto::favorExp).reversed().thenComparing(HeroFavorSummaryDto::heroName));

        return new FavorOverviewDto(
                st.getTotalCharm(),
                st.getPlayerFavorLevel(),
                favorCatalog.getPlayerLevels().size(),
                teamAura[0],
                teamAura[1],
                p.getGold(),
                p.getGems(),
                gifts,
                heroes
        );
    }

    private static long buyGoldCost(FavorGiftItemDef g) {
        return g.showType() == 1 ? (long) g.favour() * 1_000L : 0L;
    }

    private static long buyGemCost(FavorGiftItemDef g) {
        return switch (g.showType()) {
            case 2 -> 40L;
            case 3 -> 80L;
            case 4 -> 250L;
            default -> 0L;
        };
    }

    private Map<String, HeroFavorRecord> parseHeroMap(String json) {
        if (json == null || json.isBlank()) return new LinkedHashMap<>();
        try {
            return mapper.readValue(json, new TypeReference<LinkedHashMap<String, HeroFavorRecord>>() { });
        } catch (Exception ex) {
            return new LinkedHashMap<>();
        }
    }

    private String writeHeroMap(Map<String, HeroFavorRecord> map) {
        try {
            return mapper.writeValueAsString(map);
        } catch (Exception ex) {
            return "{}";
        }
    }
}
