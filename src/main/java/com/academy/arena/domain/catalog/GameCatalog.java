package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Component
public class GameCatalog {

    private final Map<String, HeroTemplate> heroes = new LinkedHashMap<>();
    private final List<StageDefinition> stages = new ArrayList<>();
    private final Map<String, ArtifactDefinition> artifacts = new LinkedHashMap<>();

    public GameCatalog() {
        initHeroes();
        initStages();
        initArtifacts();
    }

    private void initHeroes() {
        // === KHOA HỌC (SCIENCE) ===
        register(new HeroTemplate(
                "SCI_KAEL", "Kael", "Kỹ Sư Lượng Tử",
                Faction.SCIENCE, HeroRole.DPS, Rarity.SSR,
                2150, 410, 145, 118, 0.18,
                "Xung Điện Tử",
                new SkillDefinition("Pháo Hạt Lượng Tử", "Bắn tia năng lượng xuyên phá hàng sau địch (210% Công) và Phá Giáp 2 lượt.",
                        SkillTargetType.BACK_ROW, 2.10, 0.0, StatusEffectType.DEF_DOWN, 0.70, 2, 0.25),
                "Lõi Siêu Dẫn", "Đột phá Bậc 2 mở: +14% Công, +8% Bạo kích.",
                0.0, 0.14, 0.0, 0, 0.08,
                "sci_kael", "#0ea5e9", "#67e8f9"
        ));
        register(new HeroTemplate(
                "SCI_AEGIS", "Aegis-9", "Vệ Binh Cơ Giới",
                Faction.SCIENCE, HeroRole.TANK, Rarity.SR,
                2950, 240, 235, 96, 0.08,
                "Khiên Xung Kích",
                new SkillDefinition("Pháo Đài Plasma", "Gây 150% Công lên hàng trước và tạo Khiên (160% Công) cho toàn đội trong 2 lượt.",
                        SkillTargetType.FRONT_ROW, 1.50, 0.0, StatusEffectType.SHIELD, 1.0, 2, 1.60),
                "Giáp Hợp Kim Titan", "Đột phá Bậc 2 mở: +16% HP, +15% Thủ.",
                0.16, 0.0, 0.15, 0, 0.0,
                "sci_aegis", "#0284c7", "#38bdf8"
        ));
        register(new HeroTemplate(
                "SCI_NOVA", "Nova", "Bác Sĩ Nano",
                Faction.SCIENCE, HeroRole.SUPPORT, Rarity.R,
                2250, 255, 165, 108, 0.08,
                "Tia Tái Tạo",
                new SkillDefinition("Sóng Chữa Lành Nano", "Hồi máu (145% Công) cho toàn đội và Tăng Công +20% trong 2 lượt.",
                        SkillTargetType.ALL_ALLIES, 0.0, 1.45, StatusEffectType.ATK_UP, 1.0, 2, 0.20),
                "Mạch Dự Phòng", "Đột phá Bậc 2 mở: +12% HP, +10 Tốc độ.",
                0.12, 0.0, 0.0, 10, 0.0,
                "sci_nova", "#06b6d4", "#a5f3fc"
        ));

        // === MA PHÁP (MAGIC) ===
        register(new HeroTemplate(
                "MAG_LYRA", "Lyra", "Học Giả Ánh Sao",
                Faction.MAGIC, HeroRole.DPS, Rarity.SSR,
                2050, 425, 138, 120, 0.16,
                "Sao Băng Nhỏ",
                new SkillDefinition("Mưa Thiên Thạch", "Gọi mưa sao băng gây 175% Công lên toàn bộ địch, 45% gây Thiêu Đốt 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.75, 0.0, StatusEffectType.BURN, 0.45, 2, 0.35),
                "Dòng Chảy Tinh Tú", "Đột phá Bậc 2 mở: +15% Công, +10 Tốc độ.",
                0.0, 0.15, 0.0, 10, 0.0,
                "mag_lyra", "#9333ea", "#e879f9"
        ));
        register(new HeroTemplate(
                "MAG_ORION", "Orion", "Ảo Thuật Sư Thời Không",
                Faction.MAGIC, HeroRole.CONTROL, Rarity.SR,
                2320, 315, 162, 124, 0.12,
                "Ấn Chú Áp Chế",
                new SkillDefinition("Ngục Tù Thời Gian", "Tấn công hàng trước (185% Công) và có 55% tỷ lệ gây Choáng 1 lượt.",
                        SkillTargetType.FRONT_ROW, 1.85, 0.0, StatusEffectType.STUN, 0.55, 1, 0.0),
                "Nhãn Quan Pháp Thuật", "Đột phá Bậc 2 mở: +14 Tốc độ, +10% HP.",
                0.10, 0.0, 0.0, 14, 0.0,
                "mag_orion", "#7e22ce", "#c084fc"
        ));
        register(new HeroTemplate(
                "MAG_SYLVIE", "Sylvie", "Phù Thủy Rừng Xanh",
                Faction.MAGIC, HeroRole.SUPPORT, Rarity.R,
                2200, 265, 160, 110, 0.08,
                "Dây Leo Sinh Lực",
                new SkillDefinition("Phước Lành Cổ Thụ", "Hồi máu cực lớn (250% Công) cho đồng minh thấp máu nhất và tạo Khiên.",
                        SkillTargetType.LOWEST_HP_ALLY, 0.0, 2.50, StatusEffectType.SHIELD, 1.0, 2, 1.40),
                "Hương Thảo Dược", "Đột phá Bậc 2 mở: +14% HP, +8% Công.",
                0.14, 0.08, 0.0, 0, 0.0,
                "mag_sylvie", "#a855f7", "#86efac"
        ));

        // === CHIẾN ĐẤU (COMBAT) ===
        register(new HeroTemplate(
                "CMB_RENGO", "Rengo", "Quyền Sư Bão Táp",
                Faction.COMBAT, HeroRole.DPS, Rarity.SSR,
                2280, 415, 155, 116, 0.20,
                "Liên Hoàn Cước",
                new SkillDefinition("Bá Vương Phá Thiên Quyền", "Dồn toàn lực đấm mục tiêu ít máu nhất gây 300% Công, Bạo kích cực cao.",
                        SkillTargetType.LOWEST_HP_ENEMY, 3.00, 0.0, StatusEffectType.DEF_DOWN, 0.65, 2, 0.20),
                "Chiến Ý Bất Diệt", "Đột phá Bậc 2 mở: +12% Công, +12% Bạo kích.",
                0.0, 0.12, 0.0, 0, 0.12,
                "cmb_rengo", "#ea580c", "#fdba74"
        ));
        register(new HeroTemplate(
                "CMB_BRAM", "Bram", "Thủ Lĩnh Thiết Giáp",
                Faction.COMBAT, HeroRole.TANK, Rarity.SR,
                3100, 235, 240, 94, 0.08,
                "Đại Chùy Chấn Động",
                new SkillDefinition("Bức Tường Bất Khả Xâm Phạm", "Đập xuống hàng trước địch (165% Công), 40% Choáng và tạo Khiên (135% Công) cho cả đội.",
                        SkillTargetType.FRONT_ROW, 1.65, 0.0, StatusEffectType.STUN, 0.40, 1, 0.0, true, 1.35),
                "Thể Phách Thép", "Đột phá Bậc 2 mở: +18% HP, +12% Thủ.",
                0.18, 0.0, 0.12, 0, 0.0,
                "cmb_bram", "#c2410c", "#fb923c"
        ));
        register(new HeroTemplate(
                "CMB_KIRA", "Kira", "Kiếm Sĩ Phong Vân",
                Faction.COMBAT, HeroRole.DPS, Rarity.R,
                2000, 345, 140, 115, 0.15,
                "Nhát Chém Chớp Nhoáng",
                new SkillDefinition("Bão Kiếm Xuyên Tâm", "Chém xuyên hàng trước địch gây 185% Công.",
                        SkillTargetType.FRONT_ROW, 1.85, 0.0, null, 0.0, 0, 0.0),
                "Bước Chân Gió", "Đột phá Bậc 2 mở: +10% Công, +10 Tốc độ.",
                0.0, 0.10, 0.0, 10, 0.0,
                "cmb_kira", "#f97316", "#fde047"
        ));

        // === ÁC MA (DEMON) ===
        register(new HeroTemplate(
                "DEM_VEX", "Vex", "Huyết Kiếm Ma Đế",
                Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                2180, 440, 142, 122, 0.18,
                "Trảm Huyết",
                new SkillDefinition("Ngọn Lửa Địa Ngục", "Thiêu rụi toàn bộ địch (185% Công) và 70% gây Thiêu Đốt nặng 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.85, 0.0, StatusEffectType.BURN, 0.70, 2, 0.45),
                "Khế Ước Huyết Tộc", "Đột phá Bậc 2 mở: +16% Công, +8% Bạo kích.",
                0.0, 0.16, 0.0, 0, 0.08,
                "dem_vex", "#dc2626", "#fca5a5"
        ));
        register(new HeroTemplate(
                "DEM_MORVUS", "Morvus", "Ác Quỷ Bóng Tối",
                Faction.DEMON, HeroRole.CONTROL, Rarity.SR,
                2400, 320, 168, 121, 0.12,
                "Xích Hắc Ám",
                new SkillDefinition("Ám Ảnh Ác Mộng", "Tấn công hàng sau địch (205% Công) và 65% gây Choáng 1 lượt.",
                        SkillTargetType.BACK_ROW, 2.05, 0.0, StatusEffectType.STUN, 0.65, 1, 0.0),
                "Bóng Đêm Bao Phủ", "Đột phá Bậc 2 mở: +12 Tốc độ, +12% HP.",
                0.12, 0.0, 0.0, 12, 0.0,
                "dem_morvus", "#991b1b", "#f87171"
        ));
        register(new HeroTemplate(
                "DEM_NYX", "Nyx", "Sát Thủ Dạ Ảnh",
                Faction.DEMON, HeroRole.DPS, Rarity.R,
                1950, 355, 132, 125, 0.18,
                "Đoản Đao Độc",
                new SkillDefinition("Ám Sát Đoạt Mệnh", "Tấn công mục tiêu hàng sau gây 270% Công và Phá Giáp 2 lượt.",
                        SkillTargetType.BACK_SINGLE, 2.70, 0.0, StatusEffectType.DEF_DOWN, 0.80, 2, 0.25),
                "Ẩn Thân Dạ Hành", "Đột phá Bậc 2 mở: +12 Tốc độ, +8% Bạo kích.",
                0.0, 0.0, 0.0, 12, 0.08,
                "dem_nyx", "#b91c1c", "#fb7185"
        ));

        // === THẦN MINH (DIVINE) ===
        register(new HeroTemplate(
                "DIV_SERAPHINA", "Seraphina", "Thánh Nữ Bình Minh",
                Faction.DIVINE, HeroRole.SUPPORT, Rarity.SSR,
                2680, 355, 195, 117, 0.12,
                "Thánh Quang Dẫn Lối",
                new SkillDefinition("Khúc Ca Thánh Địa", "Hồi máu toàn đội (185% Công), Tăng Công +25% và tạo Khiên ánh sáng (125% Công).",
                        SkillTargetType.ALL_ALLIES, 0.0, 1.85, StatusEffectType.ATK_UP, 1.0, 2, 0.25, true, 1.25),
                "Hào Quang Thánh Thể", "Đột phá Bậc 2 mở: +16% HP, +12 Tốc độ.",
                0.16, 0.0, 0.0, 12, 0.0,
                "div_seraphina", "#eab308", "#fef08a"
        ));
        register(new HeroTemplate(
                "DIV_SOLARION", "Solarion", "Thần Chiến Thái Dương",
                Faction.DIVINE, HeroRole.TANK, Rarity.SR,
                3150, 260, 245, 98, 0.10,
                "Thương Nhật Quang",
                new SkillDefinition("Thánh Giáp Thái Dương", "Tấn công hàng trước (175% Công) và ban Khiên dày (200% Công) cho cả đội.",
                        SkillTargetType.FRONT_ROW, 1.75, 0.0, StatusEffectType.SHIELD, 1.0, 2, 2.00),
                "Ý Chí Mặt Trời", "Đột phá Bậc 2 mở: +18% HP, +14% Thủ.",
                0.18, 0.0, 0.14, 0, 0.0,
                "div_solarion", "#ca8a04", "#fde047"
        ));
        register(new HeroTemplate(
                "DIV_AURORA", "Aurora", "Sứ Giả Thiên Giới",
                Faction.DIVINE, HeroRole.CONTROL, Rarity.R,
                2180, 290, 155, 119, 0.12,
                "Lôi Quang Phán Xét",
                new SkillDefinition("Thiên Lôi Giáng Thế", "Đánh vào địch ít máu nhất (255% Công) với 65% gây Choáng 1 lượt.",
                        SkillTargetType.LOWEST_HP_ENEMY, 2.55, 0.0, StatusEffectType.STUN, 0.65, 1, 0.0),
                "Đôi Cánh Ánh Sáng", "Đột phá Bậc 2 mở: +12 Tốc độ, +8% Công.",
                0.0, 0.08, 0.0, 12, 0.0,
                "div_aurora", "#f59e0b", "#fef9c3"
        ));
    }

    private void register(HeroTemplate template) {
        heroes.put(template.code(), template);
    }

    private void initStages() {
        String[] chapterNames = {"Cổng Học Viện", "Tháp Ma Thuật", "Đỉnh Thần Ma"};
        String[] bgKeys = {"academy_courtyard", "arcane_spire", "celestial_ruins"};

        List<String> pool = new ArrayList<>(heroes.keySet());
        for (int s = 1; s <= 15; s++) {
            int chapter = ((s - 1) / 5) + 1;
            int sub = ((s - 1) % 5) + 1;
            boolean boss = (sub == 5);
            String stageCode = chapter + "-" + sub;
            String title = chapterNames[chapter - 1] + " - Ải " + stageCode + (boss ? " [BOSS]" : "");

            int enemyCount = Math.min(6, 2 + (s + 1) / 3);
            int enemyLevel = 2 + (s - 1) * 3;
            int enemyTier = Math.min(5, 1 + (s - 1) / 4);

            List<EnemySpawn> enemies = new ArrayList<>();
            int[] slotOrder = {0, 1, 3, 2, 4, 5};
            for (int i = 0; i < enemyCount; i++) {
                String code = pool.get((s * 3 + i * 2) % pool.size());
                boolean isBossSlot = boss && i == 0;
                if (isBossSlot) {
                    // Use an SSR boss for chapter finale
                    code = switch (chapter) {
                        case 1 -> "CMB_RENGO";
                        case 2 -> "MAG_LYRA";
                        default -> "DEM_VEX";
                    };
                }
                enemies.add(new EnemySpawn(
                        slotOrder[i],
                        code,
                        isBossSlot ? enemyLevel + 3 : enemyLevel,
                        isBossSlot ? Math.min(6, enemyTier + 1) : enemyTier,
                        isBossSlot
                ));
            }

            long firstGems = boss ? 450L : 180L + s * 15L;
            int firstTickets = boss ? 3 : (s % 2 == 0 ? 1 : 0);
            long firstGold = 2500L + s * 850L;
            long firstExp = 1800L + s * 600L;
            long firstStones = 40L + s * 18L;

            long repeatGold = 900L + s * 220L;
            long repeatExp = 650L + s * 170L;
            long repeatStones = 10L + s * 3L;

            long afkGoldPerMin = 120L + s * 45L;
            long afkExpPerMin = 95L + s * 35L;
            double afkStonesPerMin = 1.5 + s * 0.6;

            stages.add(new StageDefinition(
                    s, chapter, stageCode, title, bgKeys[chapter - 1], boss,
                    List.copyOf(enemies),
                    firstGems, firstTickets, firstGold, firstExp, firstStones,
                    repeatGold, repeatExp, repeatStones,
                    afkGoldPerMin, afkExpPerMin, afkStonesPerMin
            ));
        }
    }

    public HeroTemplate getHero(String code) {
        HeroTemplate t = heroes.get(code);
        if (t == null) {
            throw new IllegalArgumentException("Không tìm thấy mẫu tướng: " + code);
        }
        return t;
    }

    public Collection<HeroTemplate> getAllHeroes() {
        return Collections.unmodifiableCollection(heroes.values());
    }

    public List<HeroTemplate> getHeroesByRarity(Rarity rarity) {
        return heroes.values().stream().filter(h -> h.rarity() == rarity).toList();
    }

    public List<StageDefinition> getAllStages() {
        return Collections.unmodifiableList(stages);
    }

    public StageDefinition getStage(int stageNumber) {
        if (stageNumber < 1 || stageNumber > stages.size()) {
            throw new IllegalArgumentException("Ải không tồn tại: " + stageNumber);
        }
        return stages.get(stageNumber - 1);
    }

    private void initArtifacts() {
        artifacts.put("ART_SUN_BLADE", new ArtifactDefinition(
                "ART_SUN_BLADE", "Thánh Kiếm Thái Dương", "Thần Khí Hỏa Quang",
                "Mỗi 3 hiệp chém toàn bộ địch (115% Công TB) và 60% gây Thiêu Đốt 2 lượt.",
                3, SkillTargetType.ALL_ENEMIES, 1.15, 0.0, 0.0,
                StatusEffectType.BURN, 0.60, 2, 0,
                0.0, 0.06, 0, 0L, "#f97316"
        ));
        artifacts.put("ART_AEGIS_CORE", new ArtifactDefinition(
                "ART_AEGIS_CORE", "Lõi Khiên Vĩnh Hằng", "Thần Khí Thủ Hộ",
                "Mỗi 3 hiệp hồi 16% HP tối đa cho toàn đội và tạo Khiên (15% HP) trong 2 lượt.",
                3, SkillTargetType.ALL_ALLIES, 0.0, 0.16, 0.15,
                StatusEffectType.SHIELD, 1.0, 2, 0,
                0.08, 0.0, 0, 600L, "#38bdf8"
        ));
        artifacts.put("ART_CHRONO_ORB", new ArtifactDefinition(
                "ART_CHRONO_ORB", "Quả Cầu Thời Không", "Thần Khí Tốc Hành",
                "Mỗi 3 hiệp đánh hàng sau địch (95% Công TB), 50% Choáng 1 lượt và +20 Nộ toàn đội.",
                3, SkillTargetType.BACK_ROW, 0.95, 0.0, 0.0,
                StatusEffectType.STUN, 0.50, 1, 20,
                0.0, 0.0, 8, 600L, "#c084fc"
        ));
    }

    public ArtifactDefinition getArtifact(String code) {
        ArtifactDefinition a = artifacts.get(code);
        if (a == null) {
            throw new IllegalArgumentException("Không tìm thấy Thần Khí: " + code);
        }
        return a;
    }

    public Collection<ArtifactDefinition> getAllArtifacts() {
        return Collections.unmodifiableCollection(artifacts.values());
    }
}
