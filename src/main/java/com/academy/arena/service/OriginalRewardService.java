package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

/**
 * Trao vật phẩm theo đúng TAB_Item.id gốc.
 * <p>Ánh xạ sang hồ sơ hiện có (quy ước minh bạch, không đổi số liệu gốc):
 * 8001 Vàng → gold, 8002 Kim Cương → gems, 8005 EXP Anh Hùng → heroExp, 8006 Điểm Triệu Hồi → summonPoints,
 * 1001 Đá Tiến Bậc → breakthroughStones, 1002 Vé Thường → normalSummonTickets, 1003 Vé Cao Cấp → summonTickets,
 * 8004 EXP nhân vật → túi gốc + lên cấp theo TAB_RoleExp; thẻ tướng (ItemType 5001) → bản thể tướng gốc;
 * trang bị có trong original-equipment-catalog → bản thể trang bị gốc; còn lại vào túi gốc (original_item_stacks).</p>
 */
@Service
public class OriginalRewardService {

    public static final int GOLD = 8001;
    public static final int DIAMOND = 8002;
    public static final int ADVENTURE_POINT = 8003;
    public static final int PLAYER_EXP = 8004;
    public static final int HERO_EXP = 8005;
    public static final int SUMMON_POINT = 8006;
    public static final int BREAK_STONE = 1001;
    public static final int NORMAL_TICKET = 1002;
    public static final int PREMIUM_TICKET = 1003;

    public record GrantedItem(int itemId, String name, int quality, long icon, long count, String target, Long instanceId) { }

    public record GrantResult(List<GrantedItem> items, int playerLevelBefore, int playerLevelAfter) { }

    private final OriginalItemCatalog items;
    private final OriginalCampaignCatalog campaign;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;

    public OriginalRewardService(OriginalItemCatalog items,
                                 OriginalCampaignCatalog campaign,
                                 OriginalHeroCatalog heroCatalog,
                                 OriginalEquipmentCatalog equipmentCatalog,
                                 OriginalItemStackRepository stackRepo,
                                 OriginalHeroInstanceRepository heroRepo,
                                 OriginalEquipmentInstanceRepository equipRepo) {
        this.items = items;
        this.campaign = campaign;
        this.heroCatalog = heroCatalog;
        this.equipmentCatalog = equipmentCatalog;
        this.stackRepo = stackRepo;
        this.heroRepo = heroRepo;
        this.equipRepo = equipRepo;
    }

    /** Trao danh sách vật phẩm cho {@code profile} (đã khoá ghi). Người gọi tự lưu profile. */
    @Transactional
    public GrantResult grant(PlayerProfile profile, List<ItemStack> stacks) {
        int lvBefore = profile.getPlayerLevel();
        List<GrantedItem> out = new ArrayList<>();
        for (ItemStack s : stacks) {
            if (s.count() <= 0) continue;
            out.addAll(grantOne(profile, s.itemId(), s.count()));
        }
        return new GrantResult(out, lvBefore, profile.getPlayerLevel());
    }

    private List<GrantedItem> grantOne(PlayerProfile p, int itemId, long count) {
        OriginalItemCatalog.Item it = items.get(itemId);
        String name = it == null ? ("#" + itemId) : it.name();
        int q = it == null ? 0 : it.quality();
        long icon = it == null ? itemId : it.icon();
        switch (itemId) {
            case GOLD -> { p.setGold(p.getGold() + count); return List.of(new GrantedItem(itemId, name, q, icon, count, "gold", null)); }
            case DIAMOND -> { p.setGems(p.getGems() + count); return List.of(new GrantedItem(itemId, name, q, icon, count, "gems", null)); }
            case HERO_EXP -> { p.setHeroExp(p.getHeroExp() + count); return List.of(new GrantedItem(itemId, name, q, icon, count, "heroExp", null)); }
            case BREAK_STONE -> { p.setBreakthroughStones(p.getBreakthroughStones() + count); return List.of(new GrantedItem(itemId, name, q, icon, count, "breakthroughStones", null)); }
            case NORMAL_TICKET -> { p.setNormalSummonTickets(clampInt((long) p.getNormalSummonTickets() + count)); return List.of(new GrantedItem(itemId, name, q, icon, count, "normalSummonTickets", null)); }
            case PREMIUM_TICKET -> { p.setSummonTickets(clampInt((long) p.getSummonTickets() + count)); return List.of(new GrantedItem(itemId, name, q, icon, count, "summonTickets", null)); }
            case SUMMON_POINT -> { p.setSummonPoints(clampInt((long) p.getSummonPoints() + count)); return List.of(new GrantedItem(itemId, name, q, icon, count, "summonPoints", null)); }
            case PLAYER_EXP -> { addPlayerExp(p, count); return List.of(new GrantedItem(itemId, name, q, icon, count, "playerExp", null)); }
            default -> { }
        }
        if (it != null && it.itemType() == OriginalItemCatalog.TYPE_HERO && it.heroId() > 0 && heroCatalog.contains(it.heroId())
                && heroCatalog.getHero(it.heroId()).path("playable").asBoolean(false)) {
            List<GrantedItem> heroes = new ArrayList<>();
            for (long i = 0; i < Math.min(count, 50); i++) {
                OriginalHeroInstance inst = new OriginalHeroInstance();
                inst.setPlayerId(p.getId());
                inst.setOriginalHeroId(it.heroId());
                inst.setLevel(1);
                inst.setBreakthrough(0);
                inst.setStars(heroCatalog.getHero(it.heroId()).path("initialStar").asInt(Math.max(1, it.star())));
                inst.setShards(0);
                inst = heroRepo.save(inst);
                heroes.add(new GrantedItem(itemId, name, q, icon, 1, "hero", inst.getId()));
            }
            return heroes;
        }
        if (it != null && it.itemType() >= 4001 && it.itemType() <= 4004 && equipmentCatalog.get(itemId) != null) {
            List<GrantedItem> eq = new ArrayList<>();
            for (long i = 0; i < Math.min(count, 200); i++) {
                OriginalEquipmentInstance e = new OriginalEquipmentInstance();
                e.setPlayerId(p.getId());
                e.setConfigId(itemId);
                e = equipRepo.save(e);
                eq.add(new GrantedItem(itemId, name, q, icon, 1, "equipment", e.getId()));
            }
            return eq;
        }
        addStack(p.getId(), itemId, count);
        return List.of(new GrantedItem(itemId, name, q, icon, count, "bag", null));
    }

    private static int clampInt(long v) {
        return (int) Math.max(0, Math.min(Integer.MAX_VALUE, v));
    }

    public long stackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    public void addStack(Long playerId, int itemId, long delta) {
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseGet(() -> new OriginalItemStack(playerId, itemId, 0));
        long next = st.getCount() + delta;
        if (next < 0) throw new IllegalStateException("Không đủ " + items.name(itemId) + ".");
        st.setCount(next);
        stackRepo.save(st);
    }

    /**
     * EXP nhân vật (8004): giữ phần EXP trong cấp hiện tại ở túi gốc, đủ TAB_RoleExp.Exp thì lên cấp
     * (giống player.exp/lv của client gốc). Đã cấp tối đa thì EXP vẫn cộng dồn.
     */
    public void addPlayerExp(PlayerProfile p, long exp) {
        long cur = stackCount(p.getId(), PLAYER_EXP) + exp;
        int level = Math.max(1, p.getPlayerLevel());
        Long need = campaign.expToNext(level);
        while (need != null && need > 0 && cur >= need && level < campaign.maxPlayerLevel()) {
            cur -= need;
            level++;
            need = campaign.expToNext(level);
        }
        p.setPlayerLevel(level);
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(p.getId(), PLAYER_EXP)
                .orElseGet(() -> new OriginalItemStack(p.getId(), PLAYER_EXP, 0));
        st.setCount(cur);
        stackRepo.save(st);
    }

    public List<OriginalItemStack> bag(Long playerId) {
        return stackRepo.findByPlayerIdOrderByItemIdAsc(playerId);
    }
}
