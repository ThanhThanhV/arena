package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;

import java.util.Set;

/**
 * Loại sát thương của tướng (bản gốc chia Vật Công / Pháp Công) — dùng cho các thiên phú
 * Hấp Thu / Tham Lam, Thiết Giáp / Ma Miễn, Anh Dũng / Chuyên Chú, Thần Lực / Ma Lực, Chấn Động,
 * Truy Kích / Bạo Truy.
 */
public final class HeroDamageType {

    /*
     * Đánh giá theo bộ kỹ năng của từng tướng:
     *  - Pháp Công: năng lượng / phép thuật / hồi phục.
     *    Kael (tia plasma, pháo lượng tử), Nova (nano trị liệu), Lyra (hỏa cầu, mưa thiên thạch),
     *    Orion (ấn chú thời không), Sylvie (phép rừng trị liệu), Morvus (xích hắc ám, ác mộng),
     *    Seraphina (thánh ca trị liệu), Aurora (lôi quang, thiên lôi), Kaos (vết nứt hư không).
     *  - Vật Công: vũ khí / cận chiến.
     *    Aegis-9 (húc khiên), Rengo (quyền cước), Bram (đại chùy), Kira (kiếm), Vex (huyết kiếm),
     *    Nyx (đoản đao ám sát), Solarion (thương, kiếm), Tohka (đại thánh kiếm),
     *    Gilgamesh (bảo khố vũ khí, xích Enkidu), Thor (búa Mjölnir).
     */
    /** Tướng gây sát thương ma pháp (Pháp Công). Tướng không có trong danh sách: theo hệ / vai trò. */
    private static final Set<String> MAGIC_HEROES = Set.of(
            "SCI_KAEL", "SCI_NOVA",
            "MAG_LYRA", "MAG_ORION", "MAG_SYLVIE",
            "DEM_MORVUS",
            "DIV_SERAPHINA", "DIV_AURORA",
            "CHA_KAOS"
    );

    /** Tướng gây sát thương vật lý (Vật Công). */
    private static final Set<String> PHYSICAL_HEROES = Set.of(
            "SCI_AEGIS",
            "CMB_RENGO", "CMB_BRAM", "CMB_KIRA",
            "DEM_VEX", "DEM_NYX",
            "DIV_SOLARION", "DIV_TOHKA", "DIV_GILGAMESH", "DIV_THOR"
    );

    private HeroDamageType() {
    }

    public static boolean isMagic(HeroTemplate t) {
        if (t == null) {
            return false;
        }
        if (MAGIC_HEROES.contains(t.code())) {
            return true;
        }
        if (PHYSICAL_HEROES.contains(t.code())) {
            return false;
        }
        return t.faction() == Faction.MAGIC || t.role() == HeroRole.SUPPORT || t.role() == HeroRole.CONTROL;
    }

    public static String label(HeroTemplate t) {
        return isMagic(t) ? "Pháp Công" : "Vật Công";
    }

    /** Mã cho frontend: "MAGIC" / "PHYSICAL". */
    public static String code(HeroTemplate t) {
        return isMagic(t) ? "MAGIC" : "PHYSICAL";
    }
}
