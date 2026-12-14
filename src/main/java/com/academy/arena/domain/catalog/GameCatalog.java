package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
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
                new SkillDefinition("Xung Điện Xuyên Giáp", "Bắn tia plasma xuyên suốt 1 hàng dọc địch (125% Công), 40% tỷ lệ Phá Giáp 2 lượt.",
                        SkillTargetType.LANE_PIERCE, 1.25, 0.0, StatusEffectType.DEF_DOWN, 0.40, 2, 0.18, 1, 2),
                new SkillDefinition("Pháo Hạt Lượng Tử", "Bắn pháo lượng tử quét hàng giữa & sau địch (200% Công), Giải 1 Buff và Phá Giáp 2 lượt.",
                        SkillTargetType.MID_AND_BACK, 2.00, 0.0, StatusEffectType.DEF_DOWN, 0.70, 2, 0.25, false, 0.0, 0.0, 2, 4, false, true).withHitCount(3),
                "Lõi Siêu Dẫn", "Đột phá Bậc 2 mở: +14% Công, +8% Bạo kích.",
                0.0, 0.14, 0.0, 0, 0.08,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Truy Kích Giáp Rỗng", "Đột phá Bậc 2 mở: +25% sát thương lên mục tiêu đang chịu hiệu ứng bất lợi.", 0.25,
                "sci_kael", "#0ea5e9", "#67e8f9"
        ));
        register(new HeroTemplate(
                "SCI_AEGIS", "Aegis-9", "Vệ Binh Cơ Giới",
                Faction.SCIENCE, HeroRole.TANK, Rarity.SR,
                2950, 240, 235, 96, 0.08,
                "Khiên Xung Kích",
                new SkillDefinition("Xung Chấn Khiên", "Húc khiên vào mục tiêu hàng trước (130% Công), tự tạo Khiên 14% HP và Khiêu Khích 2 lượt.",
                        SkillTargetType.FRONT_SINGLE, 1.30, 0.0, StatusEffectType.TAUNT, 1.0, 2, 0.0, false, 0.0, 0.14, 1, 2),
                new SkillDefinition("Pháo Đài Plasma", "Gây 150% Công lên hàng trước và tạo Khiên (160% Công) cho toàn đội trong 2 lượt.",
                        SkillTargetType.FRONT_ROW, 1.50, 0.0, StatusEffectType.SHIELD, 1.0, 2, 1.60, 2, 4),
                "Giáp Hợp Kim Titan", "Đột phá Bậc 2 mở: +16% HP, +15% Thủ.",
                0.16, 0.0, 0.15, 0, 0.0,
                CombatPassiveType.START_ROUND_SELF_SHIELD, "Lò Phản Ứng Giáp", "Đột phá Bậc 2 mở: Đầu mỗi lượt tự tạo Khiên bằng 12% HP tối đa.", 0.12,
                "sci_aegis", "#0284c7", "#38bdf8"
        ));
        register(new HeroTemplate(
                "SCI_NOVA", "Nova", "Bác Sĩ Nano",
                Faction.SCIENCE, HeroRole.SUPPORT, Rarity.R,
                2250, 255, 165, 108, 0.08,
                "Tia Tái Tạo",
                new SkillDefinition("Bơm Nano Cấp Tốc", "Thanh tẩy 1 hiệu ứng xấu, hồi máu (130% Công) cho 2 đồng đội ít máu nhất và Tăng Tốc +18% trong 2 lượt.",
                        SkillTargetType.LOWEST_HP_ALLIES_2, 0.0, 1.30, StatusEffectType.SPD_UP, 1.0, 2, 0.18, false, 0.0, 0.0, 1, 2, true, false),
                new SkillDefinition("Sóng Chữa Lành Nano", "Hồi máu (145% Công) cho toàn đội và Tăng Công +20% trong 2 lượt.",
                        SkillTargetType.ALL_ALLIES, 0.0, 1.45, StatusEffectType.ATK_UP, 1.0, 2, 0.20, 2, 4),
                "Mạch Dự Phòng", "Đột phá Bậc 2 mở: +12% HP, +10 Tốc độ.",
                0.12, 0.0, 0.0, 10, 0.0,
                CombatPassiveType.POST_SKILL_HEAL_LOWEST, "Mạch Hồi Phục Tự Động", "Đột phá Bậc 2 mở: Sau khi dùng kỹ năng chủ động, hồi thêm 75% Công cho đồng đội ít máu nhất.", 0.75,
                "sci_nova", "#06b6d4", "#a5f3fc"
        ));

        // === MA PHÁP (MAGIC) ===
        register(new HeroTemplate(
                "MAG_LYRA", "Lyra", "Học Giả Ánh Sao",
                Faction.MAGIC, HeroRole.DPS, Rarity.SSR,
                2050, 425, 138, 120, 0.16,
                "Sao Băng Nhỏ",
                new SkillDefinition("Hỏa Cầu Liên Hoàn", "Bắn hỏa cầu vào 3 kẻ địch ngẫu nhiên (120% Công), 50% gây Thiêu Đốt 2 lượt.",
                        SkillTargetType.RANDOM_3, 1.20, 0.0, StatusEffectType.BURN, 0.50, 2, 0.28, 1, 2).withHitCount(2),
                new SkillDefinition("Mưa Thiên Thạch", "Gọi mưa sao băng gây 175% Công lên toàn bộ địch, 45% gây Thiêu Đốt 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.75, 0.0, StatusEffectType.BURN, 0.45, 2, 0.35, 2, 4).withHitCount(3),
                "Dòng Chảy Tinh Tú", "Đột phá Bậc 2 mở: +15% Công, +10 Tốc độ.",
                0.0, 0.15, 0.0, 10, 0.0,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Bùng Nổ Hỏa Ấn", "Đột phá Bậc 2 mở: +25% sát thương lên kẻ địch đang bị Thiêu Đốt hoặc hiệu ứng bất lợi.", 0.25,
                "mag_lyra", "#9333ea", "#e879f9"
        ));
        register(new HeroTemplate(
                "MAG_ORION", "Orion", "Ảo Thuật Sư Thời Không",
                Faction.MAGIC, HeroRole.CONTROL, Rarity.SR,
                2320, 315, 162, 124, 0.12,
                "Ấn Chú Áp Chế",
                new SkillDefinition("Ấn Ký Giam Cầm", "Khóa chủ lực Công cao nhất phe địch (150% Công) với 65% tỷ lệ gây Câm Lặng 2 lượt.",
                        SkillTargetType.HIGHEST_ATK_ENEMY, 1.50, 0.0, StatusEffectType.SILENCE, 0.65, 2, 0.0, 1, 2),
                new SkillDefinition("Ngục Tù Thời Gian", "Tấn công hàng trước & giữa địch (175% Công) và 50% tỷ lệ Đóng Băng 1 lượt (+15% ST nhận).",
                        SkillTargetType.FRONT_AND_MID, 1.75, 0.0, StatusEffectType.FREEZE, 0.50, 1, 0.0, 2, 4),
                "Nhãn Quan Pháp Thuật", "Đột phá Bậc 2 mở: +14 Tốc độ, +10% HP.",
                0.10, 0.0, 0.0, 14, 0.0,
                CombatPassiveType.RAMPING_ATK_ON_CAST, "Cộng Hưởng Cổ Ngữ", "Đột phá Bậc 2 mở: Sau mỗi lần dùng kỹ năng chủ động, cộng dồn +12% Công đến hết trận (tối đa 5 tầng).", 0.12,
                "mag_orion", "#7e22ce", "#c084fc"
        ));
        register(new HeroTemplate(
                "MAG_SYLVIE", "Sylvie", "Phù Thủy Rừng Xanh",
                Faction.MAGIC, HeroRole.SUPPORT, Rarity.R,
                2200, 265, 160, 110, 0.08,
                "Dây Leo Sinh Lực",
                new SkillDefinition("Chồi Non Hồi Sinh", "Hồi máu (135% Công) cho 2 đồng đội ít máu nhất và Tăng Thủ +25% trong 2 lượt.",
                        SkillTargetType.LOWEST_HP_ALLIES_2, 0.0, 1.35, StatusEffectType.DEF_UP, 1.0, 2, 0.25, 1, 2),
                new SkillDefinition("Phước Lành Cổ Thụ", "Thanh tẩy 2 hiệu ứng xấu, hồi máu cực lớn (250% Công) cho đồng minh thấp máu nhất và tạo Khiên.",
                        SkillTargetType.LOWEST_HP_ALLY, 0.0, 2.50, StatusEffectType.SHIELD, 1.0, 2, 1.40, false, 0.0, 0.0, 2, 4, true, false),
                "Hương Thảo Dược", "Đột phá Bậc 2 mở: +14% HP, +8% Công.",
                0.14, 0.08, 0.0, 0, 0.0,
                CombatPassiveType.POST_SKILL_HEAL_LOWEST, "Dây Leo Sinh Mệnh", "Đột phá Bậc 2 mở: Sau khi dùng kỹ năng chủ động, hồi thêm 80% Công cho đồng đội ít máu nhất.", 0.80,
                "mag_sylvie", "#a855f7", "#86efac"
        ));

        // === CHIẾN ĐẤU (COMBAT) ===
        register(new HeroTemplate(
                "CMB_RENGO", "Rengo", "Quyền Sư Bão Táp",
                Faction.COMBAT, HeroRole.DPS, Rarity.SSR,
                2280, 415, 155, 116, 0.20,
                "Liên Hoàn Cước",
                new SkillDefinition("Hỏa Quyền Xung Kích", "Đấm bùng cháy vào hàng trước địch (140% Công), 50% gây Thiêu Đốt 2 lượt.",
                        SkillTargetType.FRONT_ROW, 1.40, 0.0, StatusEffectType.BURN, 0.50, 2, 0.30, 1, 2).withHitCount(3),
                new SkillDefinition("Bá Vương Phá Thiên Quyền", "Dồn toàn lực đấm mục tiêu ít máu nhất gây 300% Công, Bạo kích cực cao.",
                        SkillTargetType.LOWEST_HP_ENEMY, 3.00, 0.0, StatusEffectType.DEF_DOWN, 0.65, 2, 0.20, 2, 4).withHitCount(4),
                "Chiến Ý Bất Diệt", "Đột phá Bậc 2 mở: +12% Công, +12% Bạo kích.",
                0.0, 0.12, 0.0, 0, 0.12,
                CombatPassiveType.RAMPING_ATK_ON_CAST, "Nhiệt Huyết Chiến Đấu", "Đột phá Bậc 2 mở: Sau mỗi lần dùng kỹ năng chủ động, tăng +15% Công cộng dồn đến hết trận (tối đa 5 tầng).", 0.15,
                "cmb_rengo", "#ea580c", "#fdba74"
        ));
        register(new HeroTemplate(
                "CMB_BRAM", "Bram", "Thủ Lĩnh Thiết Giáp",
                Faction.COMBAT, HeroRole.TANK, Rarity.SR,
                3100, 235, 240, 94, 0.08,
                "Đại Chùy Chấn Động",
                new SkillDefinition("Địa Chấn Cương Quyền", "Nện búa xuống hàng trước địch (120% Công), 60% Giảm Công -20% (2 lượt) và tự tạo Khiên 15% HP.",
                        SkillTargetType.FRONT_ROW, 1.20, 0.0, StatusEffectType.ATK_DOWN, 0.60, 2, 0.20, false, 0.0, 0.15, 1, 2),
                new SkillDefinition("Bức Tường Bất Khả Xâm Phạm", "Đập xuống hàng trước & giữa địch (160% Công), 40% Choáng và tạo Khiên (135% Công) cho cả đội.",
                        SkillTargetType.FRONT_AND_MID, 1.60, 0.0, StatusEffectType.STUN, 0.40, 1, 0.0, true, 1.35, 2, 4),
                "Thể Phách Thép", "Đột phá Bậc 2 mở: +18% HP, +12% Thủ.",
                0.18, 0.0, 0.12, 0, 0.0,
                CombatPassiveType.COUNTER_ATTACK, "Phản Đòn Cương Thép", "Đột phá Bậc 2 mở: Khi bị tấn công, 50% tỷ lệ phản công ngay lập tức gây 85% Công.", 0.85,
                "cmb_bram", "#c2410c", "#fb923c"
        ));
        register(new HeroTemplate(
                "CMB_KIRA", "Kira", "Kiếm Sĩ Phong Vân",
                Faction.COMBAT, HeroRole.DPS, Rarity.R,
                2000, 345, 140, 115, 0.15,
                "Nhát Chém Chớp Nhoáng",
                new SkillDefinition("Ảnh Đao Đoạt Hồn", "Chém chớp nhoáng mục tiêu ít máu nhất (165% Công), tự Tăng Bạo +25% trong 2 lượt.",
                        SkillTargetType.LOWEST_HP_ENEMY, 1.65, 0.0, StatusEffectType.CRIT_UP, 1.0, 2, 0.25, 1, 2).withHitCount(2),
                new SkillDefinition("Bão Kiếm Xuyên Tâm", "Chém xuyên hàng trước địch (185% Công), 65% gây Chảy Máu 2 lượt (cộng dồn 3 tầng).",
                        SkillTargetType.FRONT_ROW, 1.85, 0.0, StatusEffectType.BLEED, 0.65, 2, 0.32, 2, 4).withHitCount(3),
                "Bước Chân Gió", "Đột phá Bậc 2 mở: +10% Công, +10 Tốc độ.",
                0.0, 0.10, 0.0, 10, 0.0,
                CombatPassiveType.EXECUTE_FINISHER, "Kết Liễu Trong Bóng Tối", "Đột phá Bậc 2 mở: +30% sát thương lên mục tiêu dưới 50% HP; hạ gục địch hồi 15% HP.", 0.30,
                "cmb_kira", "#f97316", "#fde047"
        ));

        // === ÁC MA (DEMON) ===
        register(new HeroTemplate(
                "DEM_VEX", "Vex", "Huyết Kiếm Ma Đế",
                Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                2180, 440, 142, 122, 0.18,
                "Trảm Huyết",
                new SkillDefinition("Huyết Trảm Đoạt Mệnh", "Chém huyết kiếm vào 2 kẻ địch ngẫu nhiên (140% Công), 65% gây Chảy Máu 2 lượt (cộng dồn 3 tầng).",
                        SkillTargetType.RANDOM_2, 1.40, 0.0, StatusEffectType.BLEED, 0.65, 2, 0.35, 1, 2).withHitCount(2),
                new SkillDefinition("Ngọn Lửa Địa Ngục", "Thiêu rụi toàn bộ địch (185% Công) và 70% gây Thiêu Đốt nặng 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.85, 0.0, StatusEffectType.BURN, 0.70, 2, 0.45, 2, 4).withHitCount(3),
                "Khế Ước Huyết Tộc", "Đột phá Bậc 2 mở: +16% Công, +8% Bạo kích.",
                0.0, 0.16, 0.0, 0, 0.08,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Khát Máu Hỏa Ngục", "Đột phá Bậc 2 mở: +30% sát thương lên kẻ địch đang chịu hiệu ứng bất lợi.", 0.30,
                "dem_vex", "#dc2626", "#fca5a5"
        ));
        register(new HeroTemplate(
                "DEM_MORVUS", "Morvus", "Ác Quỷ Bóng Tối",
                Faction.DEMON, HeroRole.CONTROL, Rarity.SR,
                2400, 320, 168, 121, 0.12,
                "Xích Hắc Ám",
                new SkillDefinition("Hắc Ấn Trói Hồn", "Công kích hàng giữa & sau địch (125% Công) và 65% gây Cấm Hồi 2 lượt.",
                        SkillTargetType.MID_AND_BACK, 1.25, 0.0, StatusEffectType.HEAL_BLOCK, 0.65, 2, 0.0, 1, 2),
                new SkillDefinition("Ám Ảnh Ác Mộng", "Tấn công hàng sau địch (205% Công), Giải 1 Buff và 65% gây Choáng 1 lượt.",
                        SkillTargetType.BACK_ROW, 2.05, 0.0, StatusEffectType.STUN, 0.65, 1, 0.0, false, 0.0, 0.0, 2, 4, false, true).withHitCount(3),
                "Bóng Đêm Bao Phủ", "Đột phá Bậc 2 mở: +12 Tốc độ, +12% HP.",
                0.12, 0.0, 0.0, 12, 0.0,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Ác Mộng Đeo Bám", "Đột phá Bậc 2 mở: +28% sát thương lên mục tiêu đang bị Phá Giáp hoặc Choáng.", 0.28,
                "dem_morvus", "#991b1b", "#f87171"
        ));
        register(new HeroTemplate(
                "DEM_NYX", "Nyx", "Sát Thủ Dạ Ảnh",
                Faction.DEMON, HeroRole.DPS, Rarity.R,
                1950, 355, 132, 125, 0.18,
                "Đoản Đao Độc",
                new SkillDefinition("Liềm Độc Dạ Ảnh", "Đột kích mục tiêu ít máu nhất (175% Công) và 70% gây Trúng Độc 2 lượt (cộng dồn 3 tầng).",
                        SkillTargetType.LOWEST_HP_ENEMY, 1.75, 0.0, StatusEffectType.POISON, 0.70, 2, 0.32, 1, 2).withHitCount(2),
                new SkillDefinition("Ám Sát Đoạt Mệnh", "Ám sát chủ lực Công cao nhất phe địch gây 270% Công và Giảm Tốc -25% trong 2 lượt.",
                        SkillTargetType.HIGHEST_ATK_ENEMY, 2.70, 0.0, StatusEffectType.SPD_DOWN, 0.80, 2, 0.25, 2, 4).withHitCount(3),
                "Ẩn Thân Dạ Hành", "Đột phá Bậc 2 mở: +12 Tốc độ, +8% Bạo kích.",
                0.0, 0.0, 0.0, 12, 0.08,
                CombatPassiveType.EXECUTE_FINISHER, "Thu Hoạch Linh Hồn", "Đột phá Bậc 2 mở: +32% sát thương lên mục tiêu dưới 50% HP; hạ gục địch hồi 15% HP.", 0.32,
                "dem_nyx", "#b91c1c", "#fb7185"
        ));

        // === THẦN MINH (DIVINE) ===
        register(new HeroTemplate(
                "DIV_SERAPHINA", "Seraphina", "Thánh Nữ Bình Minh",
                Faction.DIVINE, HeroRole.SUPPORT, Rarity.SSR,
                2680, 355, 195, 117, 0.12,
                "Thánh Quang Dẫn Lối",
                new SkillDefinition("Thánh Ca Cứu Rỗi", "Thanh tẩy 1 hiệu ứng xấu, hồi máu (140% Công) cho 2 đồng đội ít máu nhất và Tăng Công +20% trong 2 lượt.",
                        SkillTargetType.LOWEST_HP_ALLIES_2, 0.0, 1.40, StatusEffectType.ATK_UP, 1.0, 2, 0.20, false, 0.0, 0.0, 1, 2, true, false),
                new SkillDefinition("Khúc Ca Thánh Địa", "Thanh tẩy 2 hiệu ứng xấu, hồi máu toàn đội (185% Công), ban Miễn Nhiễm 2 lượt và tạo Khiên (125% Công).",
                        SkillTargetType.ALL_ALLIES, 0.0, 1.85, StatusEffectType.IMMUNITY, 1.0, 2, 0.0, true, 1.25, 0.0, 2, 4, true, false),
                "Hào Quang Thánh Thể", "Đột phá Bậc 2 mở: +16% HP, +12 Tốc độ.",
                0.16, 0.0, 0.0, 12, 0.0,
                CombatPassiveType.POST_SKILL_HEAL_LOWEST, "Cánh Thiên Thần", "Đột phá Bậc 2 mở: Sau khi dùng kỹ năng chủ động, hồi thêm 90% Công cho đồng đội ít máu nhất.", 0.90,
                "div_seraphina", "#eab308", "#fef08a"
        ));
        register(new HeroTemplate(
                "DIV_SOLARION", "Solarion", "Thần Chiến Thái Dương",
                Faction.DIVINE, HeroRole.TANK, Rarity.SR,
                3150, 260, 245, 98, 0.10,
                "Thương Nhật Quang",
                new SkillDefinition("Thánh Kiếm Phán Xét", "Chém hàng trước địch (145% Công) và 50% gây Phá Giáp 2 lượt.",
                        SkillTargetType.FRONT_ROW, 1.45, 0.0, StatusEffectType.DEF_DOWN, 0.50, 2, 0.20, 1, 2),
                new SkillDefinition("Thánh Giáp Thái Dương", "Tấn công hàng trước & giữa địch (170% Công) và ban Khiên dày (200% Công) cho cả đội.",
                        SkillTargetType.FRONT_AND_MID, 1.70, 0.0, StatusEffectType.SHIELD, 1.0, 2, 2.00, 2, 4),
                "Ý Chí Mặt Trời", "Đột phá Bậc 2 mở: +18% HP, +14% Thủ.",
                0.18, 0.0, 0.14, 0, 0.0,
                CombatPassiveType.EXECUTE_FINISHER, "Trừng Phạt Ánh Sáng", "Đột phá Bậc 2 mở: +28% sát thương lên mục tiêu dưới 50% HP; hạ gục địch hồi 15% HP.", 0.28,
                "div_solarion", "#ca8a04", "#fde047"
        ));
        register(new HeroTemplate(
                "DIV_AURORA", "Aurora", "Sứ Giả Thiên Giới",
                Faction.DIVINE, HeroRole.CONTROL, Rarity.R,
                2180, 290, 155, 119, 0.12,
                "Lôi Quang Phán Xét",
                new SkillDefinition("Thánh Thương Xung Phong", "Đâm thánh thương xuyên 1 hàng dọc địch (130% Công), 45% Phá Giáp và tự tạo Khiên 14% HP.",
                        SkillTargetType.LANE_PIERCE, 1.30, 0.0, StatusEffectType.DEF_DOWN, 0.45, 2, 0.18, false, 0.0, 0.14, 1, 2),
                new SkillDefinition("Thiên Lôi Giáng Thế", "Đánh vào địch ít máu nhất (255% Công), Giải 1 Buff và 65% gây Choáng 1 lượt.",
                        SkillTargetType.LOWEST_HP_ENEMY, 2.55, 0.0, StatusEffectType.STUN, 0.65, 1, 0.0, false, 0.0, 0.0, 2, 4, false, true).withHitCount(3),
                "Đôi Cánh Ánh Sáng", "Đột phá Bậc 2 mở: +12 Tốc độ, +8% Công.",
                0.0, 0.08, 0.0, 12, 0.0,
                CombatPassiveType.START_ROUND_TEAM_SHIELD, "Thần Quang Hộ Mệnh", "Đột phá Bậc 2 mở: Đầu mỗi lượt tạo Khiên 9% HP tối đa cho bản thân và đồng đội thấp HP nhất.", 0.09,
                "div_aurora", "#f59e0b", "#fef9c3"
        ));
        register(new HeroTemplate(
                "DIV_TOHKA", "Tohka", "Thánh Kiếm Hoàng Hôn",
                Faction.DIVINE, HeroRole.DPS, Rarity.SSR,
                2240, 448, 152, 123, 0.22,
                "Thánh Quang Trảm",
                new SkillDefinition("Kiếm Khí Tinh Không", "Vung đại kiếm phóng sóng thánh quang tấn công toàn bộ đội hình địch (115% Công) và buff +20% Tỉ lệ Bạo kích cho toàn phe đồng minh trong 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.15, 0.0, StatusEffectType.CRIT_UP, 1.0, 2, 0.20, false, 0.0, 0.0, 1, 2, false, false, true).withHitCount(5),
                new SkillDefinition("Thiên Kiếm Phá Không", "Triệu hồi đại kiếm thiên giới bổ xuống 1 hàng dọc địch ưu tiên trước mặt gây 245% Công, Giải 1 Buff và 65% Phá Giáp (-25% Thủ) trong 2 lượt.",
                        SkillTargetType.LANE_PIERCE, 2.45, 0.0, StatusEffectType.DEF_DOWN, 0.65, 2, 0.25, false, 0.0, 0.0, 2, 4, false, true, false).withHitCount(3),
                "Thánh Ấn Kiếm Tâm", "Đột phá Bậc 2 mở: +16% Công, +10% Bạo kích, +8 Tốc độ.",
                0.0, 0.16, 0.0, 8, 0.10,
                CombatPassiveType.RAMPING_ATK_ON_CAST, "Bất Khuất Thánh Kiếm", "Đột phá Bậc 2 mở: Sau mỗi lần dùng kỹ năng chủ động, cộng dồn +14% Công đến hết trận (tối đa 5 tầng).", 0.14,
                "div_tohka", "#f59e0b", "#c7d2fe"
        ));
        register(new HeroTemplate(
                "DIV_GILGAMESH", "Gilgamesh", "Vua Anh Hùng",
                Faction.DIVINE, HeroRole.DPS, Rarity.SSR,
                2310, 462, 148, 125, 0.24,
                "Vương Chi Bảo Khố",
                new SkillDefinition("Thiên Tỏa Enkidu", "Giơ tay nắm chặt triệu hồi Thiên Tỏa Enkidu khóa chặt 2 đơn vị có Công cao nhất phe địch gây 185% Công (3 hit), Giải 1 Buff và 65% gây Choáng 1 lượt.",
                        SkillTargetType.HIGHEST_ATK_ENEMIES_2, 1.85, 0.0, StatusEffectType.STUN, 0.65, 1, 0.0, false, 0.0, 0.0, 1, 2, false, true, false).withHitCount(3),
                new SkillDefinition("Vương Chi Bảo Khố • Ea", "Bay lên không trung chỉ xuống trung tâm phe địch mở đại vòng tròn ma pháp, giáng lôi điện xuống toàn bộ đội hình địch gây 175% Công (5 hit), 70% Phá Giáp (-25% Thủ) trong 2 lượt và tự tạo Khiên Hoàng Kim (15% HP).",
                        SkillTargetType.ALL_ENEMIES, 1.75, 0.0, StatusEffectType.DEF_DOWN, 0.70, 2, 0.25, false, 0.0, 0.15, 2, 4, false, false, false).withHitCount(5),
                "Thần Huyết Vương Giả", "Đột phá Bậc 2 mở: +18% Công, +10% Bạo kích, +10 Tốc độ.",
                0.0, 0.18, 0.0, 10, 0.10,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Vương Uy Tuyệt Đối", "Đột phá Bậc 2 mở: +35% sát thương lên mục tiêu đang chịu hiệu ứng xấu (Thiêu Đốt, Phá Giáp, Choáng).", 0.35,
                "div_gilgamesh", "#f59e0b", "#dc2626"
        ));
        register(new HeroTemplate(
                "DIV_THOR", "Thor", "Thần Sấm Bắc Âu",
                Faction.DIVINE, HeroRole.TANK, Rarity.SSR,
                3520, 368, 278, 104, 0.16,
                "Lôi Búa Mjölnir",
                new SkillDefinition("Lôi Đình Phá Giáp", "Vung búa Mjölnir bay boomerang quét qua rồi lướt tới giữa đội hình địch gõ xuống đất, làm nứt đất và phóng tia sét lan khắp đội hình, gây 145% Công cho toàn bộ địch và 65% gây Phá Giáp (-25% Thủ) trong 2 lượt.",
                        SkillTargetType.ALL_ENEMIES, 1.45, 0.0, StatusEffectType.DEF_DOWN, 0.65, 2, 0.25, false, 0.0, 0.0, 1, 2, false, false, false),
                new SkillDefinition("Lôi Quang Hộ Mệnh", "Đứng tại chỗ vận thần lực Mjölnir, hồi 50% HP tối đa và ban Giáp ảo (165% Công của Thor, 2 lượt) cho 2 đồng đội có HP thấp nhất phe ta.",
                        SkillTargetType.LOWEST_HP_ALLIES_2, 0.0, 0.0, StatusEffectType.SHIELD, 1.0, 2, 1.65, false, 0.0, 0.0, 2, 4, false, false, false).withMaxHpHealPct(0.50),
                "Tích Điện Mjölnir", "Đột phá Bậc 2 mở: +20% HP, +12% Công, +15% Thủ, +8% Bạo kích.",
                0.20, 0.12, 0.15, 0, 0.08,
                CombatPassiveType.COUNTER_ATTACK, "Lôi Giáp Phản Kích", "Đột phá Bậc 2 mở: Khi bị tấn công, 50% tỷ lệ vung Mjölnir phản kích sấm sét ngay lập tức gây 115% Công.", 1.15,
                "div_thor", "#ef4444", "#fde047"
        ));

        // === HỖN LOẠN (CHAOS) — tướng MẪU để thử cơ chế hệ 6. Chưa có ảnh (cha_kaos): UI dùng ô màu + chữ cái đầu.
        // Khi có dữ liệu thật: thêm ảnh assets/heroes|avatars/cha_*.jpg + khai báo trong assets-manifest.json.
        register(new HeroTemplate(
                "CHA_KAOS", "Kaos", "Kẻ Gieo Hỗn Mang (mẫu)",
                Faction.CHAOS, HeroRole.DPS, Rarity.SSR,
                2200, 420, 140, 120, 0.18,
                "Vết Nứt Hư Không",
                new SkillDefinition("Xé Rách Trật Tự", "Chém xuyên 1 hàng dọc địch (130% Công), 40% tỷ lệ Phá Giáp 2 lượt.",
                        SkillTargetType.LANE_PIERCE, 1.30, 0.0, StatusEffectType.DEF_DOWN, 0.40, 2, 0.18, 1, 2),
                new SkillDefinition("Đại Hỗn Mang", "Quét hàng giữa & sau địch (210% Công), Giải 1 Buff và Phá Giáp 2 lượt.",
                        SkillTargetType.MID_AND_BACK, 2.10, 0.0, StatusEffectType.DEF_DOWN, 0.70, 2, 0.25, false, 0.0, 0.0, 2, 4, false, true).withHitCount(3),
                "Lõi Hỗn Mang", "Đột phá Bậc 2 mở: +14% Công, +8% Bạo kích.",
                0.0, 0.14, 0.0, 0, 0.08,
                CombatPassiveType.BONUS_VS_DEBUFFED, "Không Theo Luật", "Đột phá Bậc 2 mở: +25% sát thương lên mục tiêu đang chịu hiệu ứng bất lợi.", 0.25,
                "cha_kaos", "#c2410c", "#fb923c"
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

            int enemyCount = Math.min(FormationPattern.MAX_TEAM_SIZE, 2 + (s + 1) / 3);
            int enemyLevel = 2 + (s - 1) * 3;
            int enemyTier = Math.min(5, 1 + (s - 1) / 4);
            FormationPattern enemyPattern = FormationPattern.values()[(s - 1) % FormationPattern.values().length];

            List<EnemySpawn> enemies = new ArrayList<>();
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
                        enemyPattern.getGridCellForSlot(i),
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

    /** Bể tướng thường (Triệu hồi, rương chọn 5★): chỉ 5 hệ chính — tướng Hỗn Loạn có nguồn riêng. */
    public List<HeroTemplate> getHeroesByRarity(Rarity rarity) {
        return heroes.values().stream().filter(h -> h.rarity() == rarity && h.faction().isCore()).toList();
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
                "Mỗi 3 hiệp đánh hàng sau địch (95% Công TB), 50% Choáng 1 lượt và giảm -1 lượt hồi chiêu toàn đội.",
                3, SkillTargetType.BACK_ROW, 0.95, 0.0, 0.0,
                StatusEffectType.STUN, 0.50, 1, 1,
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
