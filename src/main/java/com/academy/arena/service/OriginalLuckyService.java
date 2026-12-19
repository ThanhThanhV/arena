package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog.MilestoneDef;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog.SlotDef;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog.SpinOption;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog.TurnboxDef;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalLuckyState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalLuckyDtos.ClaimMilestoneResultDto;
import com.academy.arena.dto.OriginalLuckyDtos.HistoryItemDto;
import com.academy.arena.dto.OriginalLuckyDtos.LuckyOverviewDto;
import com.academy.arena.dto.OriginalLuckyDtos.MilestoneDto;
import com.academy.arena.dto.OriginalLuckyDtos.MilestoneRewardDto;
import com.academy.arena.dto.OriginalLuckyDtos.SpinResultDto;
import com.academy.arena.dto.OriginalLuckyDtos.WheelModeDto;
import com.academy.arena.dto.OriginalLuckyDtos.WheelSlotDto;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalLuckyStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * C7 — Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox + TAB_Drop).
 * <p>QUY ƯỚC Q17:
 * <ul>
 *   <li>Dùng trực tiếp vật phẩm gốc {@code 1004} (Vé Tầm Bảo Thường: 1 vé = 1 lần, 12 vé = 15 lần) và
 *       {@code 1005} (Vé Tầm Bảo Cao Cấp: 1 vé = 1 lần, 10 vé = 10 lần) trong {@code original_item_stacks}.</li>
 *   <li>Nếu thiếu vé, cho phép bù phần vé thiếu bằng Kim Cương ({@value #NORMAL_FALLBACK_GEM} KC/vé thường,
 *       {@value #PREMIUM_FALLBACK_GEM} KC/vé cao cấp).</li>
 *   <li>Mỗi vòng gồm 8 ô tung từ {@code TAB_Turntable} theo khung cấp người chơi; 5 mốc rương
 *       {@code 100/300/500/700/1000} tung từ {@code TAB_Turnbox} ({@code 13001..13005} / {@code 13101..13105}).
 *       Nhận xong cả 5 rương mốc 1000 sẽ tự xoay vòng tiếp (trừ 1000 điểm, mở lại 5 rương).</li>
 *   <li>Người chơi mới được cấp sẵn 10 Vé Thường (1004) + 2 Vé Cao Cấp (1005); chế độ dev/test giữ tối thiểu 50/30 vé.</li>
 * </ul>
 */
@Service
public class OriginalLuckyService {

    public static final int TICKET_NORMAL = 1004;
    public static final int TICKET_PREMIUM = 1005;
    public static final int LUCKY_SHOP_POINT = 8017;
    public static final int NORMAL_FALLBACK_GEM = 30;
    public static final int PREMIUM_FALLBACK_GEM = 200;
    private static final int MAX_HISTORY = 25;

    private static final TypeReference<List<StoredSlot>> SLOT_LIST_TYPE = new TypeReference<>() { };
    private static final TypeReference<List<HistoryItemDto>> HISTORY_LIST_TYPE = new TypeReference<>() { };

    public static class StoredSlot {
        public int slotIndex;
        public int itemId;
        public long count;
        public boolean rare;
        public int weight;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalLuckyStateRepository stateRepo;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalLuckyCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final ObjectMapper mapper;
    private final boolean devKeepResources;
    private final boolean starterTestMode;
    private final Random rng = new SecureRandom();
    private OriginalMissionService missionService;

    public OriginalLuckyService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalLuckyStateRepository stateRepo,
            OriginalItemStackRepository stackRepo,
            OriginalLuckyCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            ObjectMapper mapper,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources,
            @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.stackRepo = stackRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.mapper = mapper;
        this.devKeepResources = devKeepResources;
        this.starterTestMode = starterTestMode;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Transactional
    public LuckyOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        OriginalLuckyState st = loadOrInit(me);
        return buildOverview(me, st);
    }

    @Transactional
    public SpinResultDto spin(int rawType, boolean multi) {
        int type = normalizeType(rawType);
        PlayerProfile me = lockMe();
        OriginalLuckyState st = loadOrInit(me);
        TurnboxDef box = catalog.getBox(type);
        List<StoredSlot> wheel = parseWheel(type == OriginalLuckyCatalog.TYPE_NORMAL ? st.getNormalWheelJson() : st.getPremiumWheelJson());
        if (wheel.size() < 8) {
            wheel = rollWheel(type, me.getPlayerLevel());
        }

        SpinOption opt = (multi && box.spins().size() > 1) ? box.spins().get(1) : box.spins().get(0);
        int ticketId = opt.itemId();
        int needTickets = opt.cost();
        int spinTimes = opt.times();

        long haveTickets = getStackCount(me.getId(), ticketId);
        long useTickets = Math.min(haveTickets, needTickets);
        long missingTickets = needTickets - useTickets;
        int gemPerMissing = type == OriginalLuckyCatalog.TYPE_NORMAL ? NORMAL_FALLBACK_GEM : PREMIUM_FALLBACK_GEM;
        long gemCost = missingTickets * gemPerMissing;
        if (gemCost > 0 && me.getGems() < gemCost) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(ticketId) + " (cần " + needTickets
                    + " vé hoặc " + gemCost + " KC bù).");
        }
        if (useTickets > 0) {
            consumeStack(me.getId(), ticketId, useTickets);
        }
        if (gemCost > 0) {
            me.setGems(me.getGems() - gemCost);
        }

        List<Integer> hitIndexes = new ArrayList<>(spinTimes);
        Map<Integer, Long> rewardAcc = new LinkedHashMap<>();
        List<HistoryItemDto> history = parseHistory(st.getHistoryJson());
        long now = System.currentTimeMillis();

        int totalWeight = 0;
        for (StoredSlot s : wheel) totalWeight += Math.max(1, s.weight);

        for (int i = 0; i < spinTimes; i++) {
            int pick = rng.nextInt(Math.max(1, totalWeight));
            int acc = 0;
            StoredSlot hit = wheel.get(0);
            for (StoredSlot s : wheel) {
                acc += Math.max(1, s.weight);
                if (pick < acc) { hit = s; break; }
            }
            hitIndexes.add(hit.slotIndex);
            rewardAcc.merge(hit.itemId, hit.count, Long::sum);
            String itName = itemCatalog.name(hit.itemId);
            history.add(0, new HistoryItemDto(type, hit.itemId, itName, hit.count, hit.rare, now));
        }

        if (history.size() > MAX_HISTORY) {
            history = new ArrayList<>(history.subList(0, MAX_HISTORY));
        }
        st.setHistoryJson(writeJson(history));

        // Cộng Điểm Tầm Bảo (8017) & Điểm May Mắn
        int shopBonus = box.luckyShopCount() * spinTimes;
        if (shopBonus > 0) {
            addStack(me.getId(), box.luckyShopItemId(), shopBonus);
        }
        int luckGain = box.pointPerSpin() * spinTimes;
        if (type == OriginalLuckyCatalog.TYPE_NORMAL) {
            st.setNormalLuck(st.getNormalLuck() + luckGain);
        } else {
            st.setPremiumLuck(st.getPremiumLuck() + luckGain);
        }

        List<ItemStack> stacks = new ArrayList<>(rewardAcc.size());
        rewardAcc.forEach((iid, cnt) -> stacks.add(new ItemStack(iid, cnt)));
        GrantResult grant = rewardService.grant(me, stacks);

        playerRepo.save(me);
        stateRepo.save(st);
        if (missionService != null) {
            try {
                missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_TREASURE_SPIN, spinTimes);
            } catch (RuntimeException ignored) { }
        }

        List<MilestoneRewardDto> grantedDtos = toRewardDtos(grant.items());
        String msg = "Tầm Bảo ×" + spinTimes + " thành công!" + (gemCost > 0 ? " (Bù " + gemCost + " KC)" : "");
        return new SpinResultDto(msg, type, spinTimes, hitIndexes, grantedDtos, buildOverview(me, st));
    }

    @Transactional
    public LuckyOverviewDto refresh(int rawType) {
        int type = normalizeType(rawType);
        PlayerProfile me = lockMe();
        OriginalLuckyState st = loadOrInit(me);
        TurnboxDef box = catalog.getBox(type);
        long now = System.currentTimeMillis();

        long freeAt = type == OriginalLuckyCatalog.TYPE_NORMAL ? st.getNormalFreeRefreshAt() : st.getPremiumFreeRefreshAt();
        boolean isFree = now >= freeAt;
        if (!isFree) {
            int cost = box.paidRefreshGemCost();
            if (me.getGems() < cost) {
                throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + " KC để làm mới vòng quay).");
            }
            me.setGems(me.getGems() - cost);
            playerRepo.save(me);
        } else {
            long nextFreeAt = now + box.refreshCooldownSeconds() * 1000L;
            if (type == OriginalLuckyCatalog.TYPE_NORMAL) st.setNormalFreeRefreshAt(nextFreeAt);
            else st.setPremiumFreeRefreshAt(nextFreeAt);
        }

        List<StoredSlot> freshWheel = rollWheel(type, me.getPlayerLevel());
        if (type == OriginalLuckyCatalog.TYPE_NORMAL) st.setNormalWheelJson(writeJson(freshWheel));
        else st.setPremiumWheelJson(writeJson(freshWheel));
        stateRepo.save(st);

        return buildOverview(me, st);
    }

    @Transactional
    public ClaimMilestoneResultDto claimMilestone(int rawType, int index) {
        int type = normalizeType(rawType);
        PlayerProfile me = lockMe();
        OriginalLuckyState st = loadOrInit(me);
        TurnboxDef box = catalog.getBox(type);
        if (index < 0 || index >= box.milestones().size()) {
            throw new IllegalArgumentException("Mốc rương không hợp lệ.");
        }
        MilestoneDef def = box.milestones().get(index);
        int curLuck = type == OriginalLuckyCatalog.TYPE_NORMAL ? st.getNormalLuck() : st.getPremiumLuck();
        int mask = type == OriginalLuckyCatalog.TYPE_NORMAL ? st.getNormalClaimedMask() : st.getPremiumClaimedMask();
        int bit = 1 << index;
        if ((mask & bit) != 0) {
            throw new IllegalStateException("Bạn đã nhận rương mốc " + def.points() + " điểm rồi.");
        }
        if (curLuck < def.points()) {
            throw new IllegalStateException("Chưa đủ " + def.points() + " điểm May Mắn (hiện có " + curLuck + ").");
        }

        List<ItemStack> rolled = dropService.roll(def.dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(def.dropId());
        GrantResult grant = rewardService.grant(me, rolled);

        int nextMask = mask | bit;
        int fullMask = (1 << box.milestones().size()) - 1;
        int maxPoints = box.milestones().get(box.milestones().size() - 1).points();
        int nextLuck = curLuck;
        if (nextMask == fullMask && nextLuck >= maxPoints) {
            nextLuck -= maxPoints;
            nextMask = 0;
        }
        if (type == OriginalLuckyCatalog.TYPE_NORMAL) {
            st.setNormalClaimedMask(nextMask);
            st.setNormalLuck(nextLuck);
        } else {
            st.setPremiumClaimedMask(nextMask);
            st.setPremiumLuck(nextLuck);
        }

        playerRepo.save(me);
        stateRepo.save(st);

        return new ClaimMilestoneResultDto(
                "Đã mở rương mốc " + def.points() + " điểm May Mắn!",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    // ------------------------------------------------------------------ Helpers

    private PlayerProfile lockMe() {
        PlayerProfile cur = bootstrapService.getOrCreateDefaultPlayer();
        return playerRepo.findByIdForUpdate(cur.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private OriginalLuckyState loadOrInit(PlayerProfile me) {
        OriginalLuckyState st = stateRepo.findByPlayerId(me.getId()).orElse(null);
        java.time.LocalDate today = com.academy.arena.util.GameTime.today();
        boolean dirty = false;
        if (st == null) {
            st = new OriginalLuckyState(me.getId());
            st.setNormalWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_NORMAL, me.getPlayerLevel())));
            st.setPremiumWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_PREMIUM, me.getPlayerLevel())));
            st.setHistoryJson("[]");
            st.setResetDate(today);
            ensureMinStack(me.getId(), TICKET_NORMAL, 10);
            ensureMinStack(me.getId(), TICKET_PREMIUM, 2);
            dirty = true;
        } else if (!today.equals(st.getResetDate())) {
            // I7: Reset vòng quay Tầm Bảo lúc 0h mỗi ngày (làm mới 8 ô theo cấp hiện tại + mở lại lượt làm mới miễn phí)
            st.setNormalFreeRefreshAt(0L);
            st.setPremiumFreeRefreshAt(0L);
            st.setNormalWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_NORMAL, me.getPlayerLevel())));
            st.setPremiumWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_PREMIUM, me.getPlayerLevel())));
            st.setResetDate(today);
            dirty = true;
        }
        if (devKeepResources || starterTestMode) {
            ensureMinStack(me.getId(), TICKET_NORMAL, 50);
            ensureMinStack(me.getId(), TICKET_PREMIUM, 30);
        }
        if (parseWheel(st.getNormalWheelJson()).size() < 8) {
            st.setNormalWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_NORMAL, me.getPlayerLevel())));
            dirty = true;
        }
        if (parseWheel(st.getPremiumWheelJson()).size() < 8) {
            st.setPremiumWheelJson(writeJson(rollWheel(OriginalLuckyCatalog.TYPE_PREMIUM, me.getPlayerLevel())));
            dirty = true;
        }
        return dirty ? stateRepo.save(st) : st;
    }

    private List<StoredSlot> rollWheel(int type, int playerLevel) {
        List<SlotDef> defs = catalog.getSlots(type);
        List<StoredSlot> out = new ArrayList<>(defs.size());
        for (int i = 0; i < defs.size(); i++) {
            SlotDef def = defs.get(i);
            int dropId = def.dropIdForLevel(playerLevel);
            List<ItemStack> rolled = dropService.roll(dropId, rng);
            if (rolled.isEmpty()) rolled = dropService.preview(dropId);
            ItemStack chosen = rolled.isEmpty() ? new ItemStack(OriginalRewardService.GOLD, 10000) : rolled.get(0);
            StoredSlot slot = new StoredSlot();
            slot.slotIndex = i;
            slot.itemId = chosen.itemId();
            slot.count = Math.max(1L, chosen.count());
            slot.rare = def.rewardType() == 1;
            slot.weight = def.weight();
            out.add(slot);
        }
        return out;
    }

    private LuckyOverviewDto buildOverview(PlayerProfile me, OriginalLuckyState st) {
        long now = System.currentTimeMillis();
        WheelModeDto normal = buildMode(me, OriginalLuckyCatalog.TYPE_NORMAL, st.getNormalLuck(),
                st.getNormalClaimedMask(), st.getNormalFreeRefreshAt(), parseWheel(st.getNormalWheelJson()), now);
        WheelModeDto premium = buildMode(me, OriginalLuckyCatalog.TYPE_PREMIUM, st.getPremiumLuck(),
                st.getPremiumClaimedMask(), st.getPremiumFreeRefreshAt(), parseWheel(st.getPremiumWheelJson()), now);
        return new LuckyOverviewDto(
                me.getGems(),
                getStackCount(me.getId(), LUCKY_SHOP_POINT),
                normal,
                premium,
                parseHistory(st.getHistoryJson())
        );
    }

    private WheelModeDto buildMode(PlayerProfile me, int type, int luck, int claimedMask,
                                   long freeRefreshAt, List<StoredSlot> storedSlots, long now) {
        TurnboxDef box = catalog.getBox(type);
        SpinOption single = box.spins().get(0);
        SpinOption multi = box.spins().size() > 1 ? box.spins().get(1) : single;
        int ticketId = single.itemId();
        long owned = getStackCount(me.getId(), ticketId);
        int luckMax = box.milestones().isEmpty() ? 1000 : box.milestones().get(box.milestones().size() - 1).points();

        List<WheelSlotDto> slotDtos = new ArrayList<>(storedSlots.size());
        for (StoredSlot s : storedSlots) {
            OriginalItemCatalog.Item it = itemCatalog.get(s.itemId);
            slotDtos.add(new WheelSlotDto(
                    s.slotIndex,
                    s.itemId,
                    it == null ? ("#" + s.itemId) : it.name(),
                    it == null ? (s.rare ? 5 : 3) : it.quality(),
                    it == null ? s.itemId : it.icon(),
                    it == null ? 0 : it.itemType(),
                    s.count,
                    s.rare,
                    s.weight
            ));
        }

        List<MilestoneDto> msDtos = new ArrayList<>(box.milestones().size());
        for (MilestoneDef m : box.milestones()) {
            boolean claimed = (claimedMask & (1 << m.index())) != 0;
            boolean claimable = !claimed && luck >= m.points();
            List<MilestoneRewardDto> prev = new ArrayList<>();
            for (ItemStack st : dropService.preview(m.dropId())) {
                OriginalItemCatalog.Item it = itemCatalog.get(st.itemId());
                prev.add(new MilestoneRewardDto(
                        st.itemId(),
                        it == null ? ("#" + st.itemId()) : it.name(),
                        it == null ? 3 : it.quality(),
                        it == null ? st.itemId() : it.icon(),
                        st.count()
                ));
            }
            msDtos.add(new MilestoneDto(m.index(), m.points(), claimed, claimable, prev));
        }

        long remSec = Math.max(0L, (freeRefreshAt - now + 999L) / 1000L);
        return new WheelModeDto(
                type,
                ticketId,
                owned,
                single.times(),
                single.cost(),
                multi.times(),
                multi.cost(),
                type == OriginalLuckyCatalog.TYPE_NORMAL ? NORMAL_FALLBACK_GEM : PREMIUM_FALLBACK_GEM,
                luck,
                luckMax,
                remSec == 0,
                remSec,
                box.paidRefreshGemCost(),
                box.probabilityText(),
                slotDtos,
                msDtos
        );
    }

    private long getStackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    private void ensureMinStack(Long playerId, int itemId, long minCount) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        if (s == null) {
            stackRepo.save(new OriginalItemStack(playerId, itemId, minCount));
        } else if (s.getCount() < minCount) {
            s.setCount(minCount);
            stackRepo.save(s);
        }
    }

    private void addStack(Long playerId, int itemId, long delta) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        if (s == null) {
            stackRepo.save(new OriginalItemStack(playerId, itemId, delta));
        } else {
            s.setCount(s.getCount() + delta);
            stackRepo.save(s);
        }
    }

    private void consumeStack(Long playerId, int itemId, long amount) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseThrow(() -> new IllegalStateException("Không đủ vật phẩm #" + itemId));
        if (s.getCount() < amount) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(itemId));
        }
        s.setCount(s.getCount() - amount);
        stackRepo.save(s);
    }

    private static int normalizeType(int raw) {
        return raw == OriginalLuckyCatalog.TYPE_PREMIUM ? OriginalLuckyCatalog.TYPE_PREMIUM : OriginalLuckyCatalog.TYPE_NORMAL;
    }

    private static List<MilestoneRewardDto> toRewardDtos(List<GrantedItem> items) {
        List<MilestoneRewardDto> out = new ArrayList<>(items.size());
        for (GrantedItem g : items) {
            out.add(new MilestoneRewardDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()));
        }
        return out;
    }

    private List<StoredSlot> parseWheel(String json) {
        if (json == null || json.isBlank()) return List.of();
        try {
            List<StoredSlot> list = mapper.readValue(json, SLOT_LIST_TYPE);
            return list == null ? List.of() : list;
        } catch (Exception ex) {
            return List.of();
        }
    }

    private List<HistoryItemDto> parseHistory(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try {
            List<HistoryItemDto> list = mapper.readValue(json, HISTORY_LIST_TYPE);
            return list == null ? new ArrayList<>() : new ArrayList<>(list);
        } catch (Exception ex) {
            return new ArrayList<>();
        }
    }

    private String writeJson(Object obj) {
        try {
            return mapper.writeValueAsString(obj);
        } catch (Exception ex) {
            throw new IllegalStateException("Không thể lưu trạng thái Tầm Bảo.", ex);
        }
    }
}
