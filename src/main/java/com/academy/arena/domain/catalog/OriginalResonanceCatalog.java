package com.academy.arena.domain.catalog;

import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * F20 — Catalog dữ liệu gốc APK cho Tháp Cộng Hưởng (UIResonance):
 * <ul>
 *   <li>{@code TAB_Resonance_1.lua}: 35 ô cộng hưởng, chi phí Đá Cộng Hưởng (1014), CD 1440 phút (24h), xóa CD 100 Kim Cương (8002).</li>
 *   <li>{@code TAB_ResonanceLevel_1.lua}: 101 mốc nâng cấp biên độ (Lv.340..440), chi phí Đá Tiến Bậc (1001) + EXP Anh Hùng (8005) + Vàng (8001).</li>
 *   <li>{@code TAB_ResonanceStar_1.lua}: điểm tăng cực hạn cấp theo sao anh hùng 12★..23★ (+2/+4/+5/+7).</li>
 *   <li>{@code TAB_ResonanceEquipopen_1.lua}: 6 vị trí Cha (mở ở cấp 142..152) × 3 vị trí Con (ô 1 miễn phí; ô 2 tốn 50×1171 ở cấp 156..166; ô 3 tốn 100×1171 ở cấp 170..180).</li>
 *   <li>{@code TAB_ResonanceEquip_1.lua}: điều kiện phẩm chất tối thiểu để kế thừa (Trang bị Đỏ 3★+, Bảo Khí Hoàn Mỹ 3★+, Ấn Ký V+, Thiên Phú Cao Cấp+).</li>
 *   <li>{@code TAB_GlobleValue}: 10355=140 (cấp mở Tăng Biên Độ), 10364=13 (sao Cha), 10365=11 (sao Con).</li>
 * </ul>
 */
@Component
public class OriginalResonanceCatalog {

    public static final int PILLAR_COUNT = 6;
    public static final int FREE_SLOTS = 1;         // TAB_Resonance[1].u_ClearKey = {}
    public static final int LEGACY_BASE_SLOTS = 6;  // tài khoản có trước khi mở ô theo đúng bảng gốc
    public static final int MAX_BASE_SLOTS = 35;       // TAB_Resonance[1..35]
    public static final int AMPLIFIED_BONUS_SLOTS = 6; // addConfigid = {36..41} trong UIResonance.lua
    public static final int SLOT_COOLDOWN_MINUTES = 1440; // TAB_Resonance.ColdDown = 1440 phút (24h)
    public static final long SLOT_COOLDOWN_SECONDS = SLOT_COOLDOWN_MINUTES * 60L;
    public static final int ITEM_RESONANCE_STONE = 1014;  // Đá Cộng Hưởng
    public static final int ITEM_INHERIT_CRYSTAL = 1171;  // Thủy Tinh Kế Thừa
    public static final long CLEAN_CD_GEM_COST = 100L;    // TAB_Resonance.u_CdClear = {8002, 100}

    public static final int AMPLIFY_REQUIRED_PLAYER_LEVEL = 140; // TAB_GlobleValue[10355]
    public static final int AMPLIFY_REQUIRED_PILLAR_STAR = 13;
    public static final int AMPLIFY_REQUIRED_PILLAR_LEVEL = 340;
    public static final int AMPLIFY_BASE_LEVEL = 340;
    public static final int AMPLIFY_ABSOLUTE_MAX_LEVEL = 440;    // TAB_ResonanceLevel[440]

    public static final int EQUIP_GROUP_COUNT = 6;
    public static final int EQUIP_CHILDREN_PER_GROUP = 3;
    public static final int EQUIP_PARENT_MIN_STAR = 13; // TAB_GlobleValue[10364]
    public static final int EQUIP_CHILD_MIN_STAR = 11;  // TAB_GlobleValue[10365]

    // TAB_Resonance[1..35].u_ClearKey (1014 Đá Cộng Hưởng) — nguyên bản từ TAB_Resonance_1.lua
    private static final int[] SLOT_STONE_COSTS = {
            0,    // [1]
            40,   // [2]
            70,   // [3]
            115,  // [4]
            175,  // [5]
            250,  // [6]
            340,  // [7]
            445,  // [8]
            565,  // [9]
            700,  // [10]
            850,  // [11]
            1015, // [12]
            1195, // [13]
            1390, // [14]
            1600, // [15]
            1825, // [16]
            2065, // [17]
            2320, // [18]
            2590, // [19]
            2875, // [20]
            3175, // [21]
            3490, // [22]
            3820, // [23]
            4165, // [24]
            4525, // [25]
            4900, // [26]
            5290, // [27]
            5695, // [28]
            6115, // [29]
            6550, // [30]
            7000, // [31]
            7000, // [32]
            7000, // [33]
            7000, // [34]
            7000  // [35]
    };

    // TAB_ResonanceStar[1..23].ReLevelup — nguyên bản từ TAB_ResonanceStar_1.lua
    private static final int[] STAR_CAP_BONUS = {
            0, // 0★
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, // 1★..11★
            2, // 12★
            4, 4, 4, 4, 4, // 13★..17★
            5, 5, 5, 5, 5, // 18★..22★
            7  // 23★
    };

    public record LevelUpCost(int level, long breakthroughStones, long heroExp, long gold) { }

    public record EquipOpenRule(int originPost, int position, int openLv, int costItemId, int costAmount) { }

    private final Map<Integer, LevelUpCost> levelCosts;
    private final List<EquipOpenRule> equipOpenRules;

    public OriginalResonanceCatalog() {
        this.levelCosts = buildLevelCosts();
        this.equipOpenRules = buildEquipOpenRules();
    }

    /** Chi phí Đá Cộng Hưởng (1014) cho ô thứ {@code oneBasedSlot} (1..35) theo TAB_Resonance_1.lua. */
    public int getSlotStoneCost(int oneBasedSlot) {
        if (oneBasedSlot < 1 || oneBasedSlot > SLOT_STONE_COSTS.length) {
            return 0;
        }
        return SLOT_STONE_COSTS[oneBasedSlot - 1];
    }

    /** TAB_ResonanceSkill: {nhóm kỹ năng của tướng Vật Công, nhóm tương ứng của tướng Pháp Công}. */
    private static final int[][] SKILL_PAIRS = {{10902, 10903}, {10905, 10914}, {10917, 10922}, {10924, 10918}};

    /** HeroType 1, 3 = Vật Công; 2, 4 = Pháp Công (u_HeroTypeA / u_HeroTypeB). */
    private static boolean isMagic(int heroType) {
        return heroType == 2 || heroType == 4;
    }

    /** Nhóm kỹ năng Ấn Ký / Thiên Phú sau khi kế thừa từ tướng nghề {@code from} sang tướng nghề {@code to}. */
    public int convertSkillGroup(int from, int to, int group) {
        if (isMagic(from) == isMagic(to)) return group;
        for (int[] pair : SKILL_PAIRS) {
            if (group == pair[isMagic(from) ? 1 : 0]) return pair[isMagic(to) ? 1 : 0];
        }
        return group;
    }

    /** TAB_ResonanceAtt: ST vật lý (14) ↔ ST ma pháp (15). */
    public int convertAttribute(int from, int to, int attribute) {
        if (isMagic(from) == isMagic(to)) return attribute;
        return attribute == (isMagic(from) ? 15 : 14) ? (isMagic(to) ? 15 : 14) : attribute;
    }

    /** TAB_Arrang.IsResonance = 1: chế độ cho các tướng cùng chuỗi kế thừa ra trận chung. */
    private static final java.util.Set<Integer> CHAIN_FREE_LINEUPS =
            java.util.Set.of(18, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 36, 37);

    public static boolean lineupAllowsChain(int lineupType) {
        return CHAIN_FREE_LINEUPS.contains(lineupType);
    }

    /** Mức tăng cực hạn cấp Cộng Hưởng theo sao anh hùng (TAB_ResonanceStar_1.lua). */
    public int getStarMaxLevelBonus(int stars) {
        if (stars < 0) return 0;
        if (stars >= STAR_CAP_BONUS.length) return STAR_CAP_BONUS[STAR_CAP_BONUS.length - 1];
        return STAR_CAP_BONUS[stars];
    }

    /** Chi phí nâng cấp biên độ từ {@code currentLevel} lên {@code currentLevel + 1} (340..439), null nếu đạt 440. */
    public LevelUpCost getLevelUpCost(int currentLevel) {
        return levelCosts.get(currentLevel);
    }

    /** Cấp người chơi yêu cầu để mở vị trí Cha {@code position} (1..6) trong Kế Thừa Trang Bị (142..152). */
    public int getParentOpenLevel(int position) {
        if (position < 1 || position > EQUIP_GROUP_COUNT) {
            throw new IllegalArgumentException("Vị trí kế thừa Cha hợp lệ từ 1 đến 6.");
        }
        return 140 + position * 2;
    }

    /** Quy tắc mở vị trí Con {@code childIndex} (1..3) thuộc nhóm Cha {@code parentPosition} (1..6). */
    public EquipOpenRule getChildOpenRule(int parentPosition, int childIndex) {
        for (EquipOpenRule r : equipOpenRules) {
            if (r.originPost() == parentPosition && r.position() == childIndex) {
                return r;
            }
        }
        throw new IllegalArgumentException("Không tìm thấy ô kế thừa Con (" + parentPosition + ", " + childIndex + ").");
    }

    public List<EquipOpenRule> getAllEquipOpenRules() {
        return equipOpenRules;
    }

    /**
     * Xây dựng chính xác 100 mốc từ TAB_ResonanceLevel_1.lua (Lv.340..439; Lv.440 = tối đa):
     * <ul>
     *   <li>340..362: đá = 1080 + 360*(lv-340), exp = 13.2M + 4.4M*(lv-340), vàng = 7.2M + 2.4M*(lv-340)</li>
     *   <li>363..399: đá = 9000 + 180*(lv-362), exp = 110M + 2.2M*(lv-362), vàng = 60M + 1.2M*(lv-362)</li>
     *   <li>400..430: đá = 15660 + 160*(lv-399), exp = 191.4M + 2.2M*(lv-399), vàng = 104.4M + 1.2M*(lv-399)</li>
     *   <li>431..439: đá = 20620 + 140*(lv-430), exp = 259.6M + 2.2M*(lv-430), vàng = 141.6M + 1.2M*(lv-430)</li>
     * </ul>
     */
    private static Map<Integer, LevelUpCost> buildLevelCosts() {
        Map<Integer, LevelUpCost> map = new LinkedHashMap<>();
        for (int lv = 340; lv <= 439; lv++) {
            long stones;
            long exp;
            long gold;
            if (lv <= 362) {
                int d = lv - 340;
                stones = 1080L + 360L * d;
                exp = 13_200_000L + 4_400_000L * d;
                gold = 7_200_000L + 2_400_000L * d;
            } else if (lv <= 399) {
                int d = lv - 362;
                stones = 9000L + 180L * d;
                exp = 110_000_000L + 2_200_000L * d;
                gold = 60_000_000L + 1_200_000L * d;
            } else if (lv <= 430) {
                int d = lv - 399;
                stones = 15660L + 160L * d;
                exp = 191_400_000L + 2_200_000L * d;
                gold = 104_400_000L + 1_200_000L * d;
            } else {
                int d = lv - 430;
                stones = 20620L + 140L * d;
                exp = 259_600_000L + 2_200_000L * d;
                gold = 141_600_000L + 1_200_000L * d;
            }
            map.put(lv, new LevelUpCost(lv, stones, exp, gold));
        }
        return Collections.unmodifiableMap(map);
    }

    private static List<EquipOpenRule> buildEquipOpenRules() {
        java.util.ArrayList<EquipOpenRule> list = new java.util.ArrayList<>(24);
        // 6 vị trí Cha (OriginPost = 0, Position = 1..6, OpenLv = 142..152)
        for (int pos = 1; pos <= EQUIP_GROUP_COUNT; pos++) {
            list.add(new EquipOpenRule(0, pos, 140 + pos * 2, 0, 0));
        }
        // Ô Con 1 của mỗi nhóm (OriginPost = 1..6, Position = 1, OpenLv = 142..152, miễn phí)
        for (int origin = 1; origin <= EQUIP_GROUP_COUNT; origin++) {
            list.add(new EquipOpenRule(origin, 1, 140 + origin * 2, 0, 0));
        }
        // Ô Con 2 của mỗi nhóm (OriginPost = 1..6, Position = 2, OpenLv = 156..166, 50 × 1171)
        for (int origin = 1; origin <= EQUIP_GROUP_COUNT; origin++) {
            list.add(new EquipOpenRule(origin, 2, 154 + origin * 2, ITEM_INHERIT_CRYSTAL, 50));
        }
        // Ô Con 3 của mỗi nhóm (OriginPost = 1..6, Position = 3, OpenLv = 170..180, 100 × 1171)
        for (int origin = 1; origin <= EQUIP_GROUP_COUNT; origin++) {
            list.add(new EquipOpenRule(origin, 3, 168 + origin * 2, ITEM_INHERIT_CRYSTAL, 100));
        }
        return List.copyOf(list);
    }
}
