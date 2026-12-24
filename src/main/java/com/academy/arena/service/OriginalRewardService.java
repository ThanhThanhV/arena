package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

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
    public static final int MAGIC_CRYSTAL = 1008;
    public static final int TRANSMUTE_ORDER = 1009;
    public static final int SOUL_COIN = 8015;
    public static final int HERO_CARD = 8020;
    public static final int FRIENDSHIP_GIFT = 8027;
    public static final int SIGIL_SHARD = 8028;

    public static final int TYPE_RUNE = 7001;
    public static final int TYPE_TALENT_CHIP = 9001;
    public static final int TYPE_TREASURE = 10001;

    public record GrantedItem(int itemId, String name, int quality, long icon, long count, String target, Long instanceId) { }

    public record GrantResult(List<GrantedItem> items, int playerLevelBefore, int playerLevelAfter) { }

    private final OriginalItemCatalog items;
    private final OriginalCampaignCatalog campaign;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;

    private SigilRepository sigilRepo;
    private TalentItemRepository talentRepo;
    private RelicRepository relicRepo;
    private OriginalC10Catalog c10Catalog;

    @Autowired(required = false)
    public void setSigilRepo(SigilRepository sigilRepo) { this.sigilRepo = sigilRepo; }

    @Autowired(required = false)
    public void setTalentRepo(TalentItemRepository talentRepo) { this.talentRepo = talentRepo; }

    @Autowired(required = false)
    public void setRelicRepo(RelicRepository relicRepo) { this.relicRepo = relicRepo; }

    @Autowired(required = false)
    public void setC10Catalog(OriginalC10Catalog c10Catalog) { this.c10Catalog = c10Catalog; }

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

    /** Tài nguyên lưu ở cột riêng của hồ sơ, phải đi qua grantOne. */
    private static final java.util.Set<Integer> PROFILE_ITEMS = java.util.Set.of(GOLD, DIAMOND, HERO_EXP, BREAK_STONE, NORMAL_TICKET,
            PREMIUM_TICKET, SUMMON_POINT, FRIENDSHIP_GIFT, SIGIL_SHARD, SOUL_COIN, MAGIC_CRYSTAL, TRANSMUTE_ORDER, HERO_CARD);

    /** Cộng {@code amount} cho mọi tài nguyên trong bảng gốc, nạp và ghi túi một lượt. Trả về số loại đã cộng. */
    @Transactional
    public int grantAllResources(PlayerProfile profile, long amount) {
        List<OriginalItemCatalog.Item> all = items.resources();
        Map<Integer, OriginalItemStack> bag = new HashMap<>();
        stackRepo.findByPlayerIdOrderByItemIdAsc(profile.getId()).forEach(s -> bag.put(s.getItemId(), s));
        List<OriginalItemStack> changed = new ArrayList<>();
        for (OriginalItemCatalog.Item it : all) {
            if (PROFILE_ITEMS.contains(it.id())) continue;
            OriginalItemStack st = bag.getOrDefault(it.id(), new OriginalItemStack(profile.getId(), it.id(), 0));
            st.setCount(st.getCount() + amount);
            changed.add(st);
        }
        stackRepo.saveAll(changed);
        all.stream().filter(it -> PROFILE_ITEMS.contains(it.id())).forEach(it -> grantOne(profile, it.id(), amount));
        return all.size();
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
            case FRIENDSHIP_GIFT -> { p.setFriendshipPoints(clampInt((long) p.getFriendshipPoints() + count)); return List.of(new GrantedItem(itemId, name, q, icon, count, "friendshipPoints", null)); }
            case PLAYER_EXP -> { addPlayerExp(p, count); return List.of(new GrantedItem(itemId, name, q, icon, count, "playerExp", null)); }
            case SIGIL_SHARD -> {
                p.setSigilShards(p.getSigilShards() + count);
                syncSigilShardsStack(p.getId(), p.getSigilShards());
                return List.of(new GrantedItem(itemId, name, q, icon, count, "sigilShards", null));
            }
            case SOUL_COIN -> {
                p.setSoulCoins(p.getSoulCoins() + count);
                syncProfileItemStack(p.getId(), SOUL_COIN, p.getSoulCoins());
                return List.of(new GrantedItem(itemId, name, q, icon, count, "soulCoins", null));
            }
            case MAGIC_CRYSTAL -> {
                p.setMagicCrystals(clampInt((long) p.getMagicCrystals() + count));
                syncProfileItemStack(p.getId(), MAGIC_CRYSTAL, p.getMagicCrystals());
                return List.of(new GrantedItem(itemId, name, q, icon, count, "magicCrystals", null));
            }
            case TRANSMUTE_ORDER -> {
                p.setTransmuteOrders(clampInt((long) p.getTransmuteOrders() + count));
                syncProfileItemStack(p.getId(), TRANSMUTE_ORDER, p.getTransmuteOrders());
                return List.of(new GrantedItem(itemId, name, q, icon, count, "transmuteOrders", null));
            }
            case HERO_CARD -> {
                p.setHeroCards(clampInt((long) p.getHeroCards() + count));
                syncProfileItemStack(p.getId(), HERO_CARD, p.getHeroCards());
                return List.of(new GrantedItem(itemId, name, q, icon, count, "heroCards", null));
            }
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
        // C10: Ấn Ký gốc (ItemType 7001: 1401101..1401106) -> bản thể SigilInstance thật
        if (it != null && it.itemType() == TYPE_RUNE && sigilRepo != null) {
            List<GrantedItem> runes = new ArrayList<>();
            SigilGrade grade = OriginalC10Catalog.sigilGradeForItemId(itemId);
            SigilType[] types = SigilType.values();
            TalentCode[] pool = TalentCode.sigilPool();
            ThreadLocalRandom rng = ThreadLocalRandom.current();
            for (long i = 0; i < Math.min(count, 50); i++) {
                SigilInstance sg = new SigilInstance();
                sg.setPlayerId(p.getId());
                sg.setSigilType(types[rng.nextInt(types.length)]);
                sg.setGrade(grade);
                sg.setOriginalItemId(itemId);
                sg.setRefineLevel(0);
                TalentCode sk1 = pool[rng.nextInt(pool.length)];
                sg.setSkill1Code(sk1);
                sg.setSkill1Grade(rng.nextInt(grade.getMinSkillGrade(), grade.getMaxSkillGrade() + 1));
                if (grade.getSkillSlots() >= 2) {
                    TalentCode sk2 = pool[rng.nextInt(pool.length)];
                    if (sk2 == sk1) sk2 = TalentCode.nextInSigilPool(sk1);
                    sg.setSkill2Code(sk2);
                    sg.setSkill2Grade(rng.nextInt(grade.getMinSkillGrade(), grade.getMaxSkillGrade() + 1));
                }
                sg = sigilRepo.save(sg);
                runes.add(new GrantedItem(itemId, name, q, icon, 1, "sigil", sg.getId()));
            }
            return runes;
        }
        // C10: Chip Kỹ Năng gốc (ItemType 9001: 1000901..1000949) -> bản thể TalentItemInstance thật
        if (it != null && it.itemType() == TYPE_TALENT_CHIP && talentRepo != null) {
            TalentCode code = resolveTalentCodeByChipId(itemId);
            if (code != null) {
                List<GrantedItem> talents = new ArrayList<>();
                for (long i = 0; i < Math.min(count, 50); i++) {
                    TalentItemInstance ti = new TalentItemInstance();
                    ti.setPlayerId(p.getId());
                    ti.setTalentCode(code);
                    ti.setGrade(1);
                    ti = talentRepo.save(ti);
                    talents.add(new GrantedItem(itemId, name, q, icon, 1, "talent", ti.getId()));
                }
                return talents;
            }
        }
        // C10: Bảo Khí gốc (ItemType 10001: 101111..112xxx) -> bản thể RelicInstance thật mang originalConfigId
        if (it != null && it.itemType() == TYPE_TREASURE && relicRepo != null && c10Catalog != null) {
            OriginalC10Catalog.TreasureDef td = c10Catalog.getTreasure(itemId);
            if (td != null) {
                List<GrantedItem> relics = new ArrayList<>();
                ThreadLocalRandom rng = ThreadLocalRandom.current();
                for (long i = 0; i < Math.min(count, 1_000); i++) {
                    RelicInstance rl = new RelicInstance();
                    rl.setPlayerId(p.getId());
                    rl.setOriginalConfigId(td.configId());
                    rl.setSlotType(OriginalC10Catalog.mapApkPositionToSlotType(td.position()));
                    rl.setSetType(OriginalC10Catalog.mapApkSetToRelicSet(td.setType()));
                    rl.setGrade(OriginalC10Catalog.mapApkGradeToRelicGrade(td.grade(), td.quality()));
                    rl.setStars(Math.max(1, Math.min(rl.getGrade().getMaxStars(), td.star())));
                    rl.setEnhanceLevel(0);
                    rl.setProps(OriginalC10Catalog.formatProps(c10Catalog.rollTreasureProps(td, rng)));
                    rl = relicRepo.save(rl);
                    relics.add(new GrantedItem(itemId, name, q, icon, 1, "relic", rl.getId()));
                }
                return relics;
            }
        }
        addStack(p.getId(), itemId, count);
        return List.of(new GrantedItem(itemId, name, q, icon, count, "bag", null));
    }

    private static TalentCode resolveTalentCodeByChipId(int chipId) {
        if (chipId == 1000903) return TalentCode.ULT_RECAST; // Pháp Liên gộp vào Liên Phát
        for (TalentCode c : TalentCode.values()) {
            if (c.getOriginalChipId() == chipId) return c;
        }
        return null;
    }

    /** Đồng bộ số dư Mảnh Ấn Ký (8028) giữa PlayerProfile.sigilShards và túi gốc original_item_stacks. */
    public void syncSigilShardsStack(Long playerId, long totalShards) {
        syncProfileItemStack(playerId, SIGIL_SHARD, totalShards);
    }

    /** Đồng bộ 2 chiều vật phẩm lưu cột PlayerProfile (8015, 8028, 1008, 1009, 8020) xuống túi gốc original_item_stacks. */
    public void syncProfileItemStack(Long playerId, int itemId, long totalAmount) {
        if (playerId == null) return;
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseGet(() -> new OriginalItemStack(playerId, itemId, 0));
        st.setCount(Math.max(0L, totalAmount));
        stackRepo.save(st);
    }

    private static int clampInt(long v) {
        return (int) Math.max(0, Math.min(Integer.MAX_VALUE, v));
    }

    public long stackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    /** Nạp toàn bộ vật phẩm dạng stack của người chơi bằng 1 truy vấn SQL duy nhất (tránh N+1). */
    public Map<Integer, Long> stackMap(Long playerId) {
        Map<Integer, Long> map = new HashMap<>();
        for (OriginalItemStack st : stackRepo.findByPlayerIdOrderByItemIdAsc(playerId)) {
            if (st.getCount() > 0) {
                map.put(st.getItemId(), st.getCount());
            }
        }
        return map;
    }

    public void addStack(Long playerId, int itemId, long delta) {
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseGet(() -> new OriginalItemStack(playerId, itemId, 0));
        long next = st.getCount() + delta;
        if (next < 0) throw new IllegalStateException("Không đủ " + items.name(itemId) + ".");
        st.setCount(next);
        stackRepo.save(st);
    }

    private com.academy.arena.domain.catalog.OriginalGrowthCatalog growth;
    private OriginalDropService drops;

    /** Thưởng lên cấp TAB_RoleExp.HeroLvDrop. */
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setLevelRewards(com.academy.arena.domain.catalog.OriginalGrowthCatalog growth, OriginalDropService drops) {
        this.growth = growth;
        this.drops = drops;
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
        int from = p.getPlayerLevel();
        p.setPlayerLevel(level);
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(p.getId(), PLAYER_EXP)
                .orElseGet(() -> new OriginalItemStack(p.getId(), PLAYER_EXP, 0));
        st.setCount(cur);
        stackRepo.save(st);
        for (int lv = Math.max(1, from) + 1; growth != null && lv <= level; lv++) grant(p, drops.roll(growth.levelDrop(lv), new java.util.Random()));
    }

    public List<OriginalItemStack> bag(Long playerId) {
        return stackRepo.findByPlayerIdOrderByItemIdAsc(playerId);
    }
}
