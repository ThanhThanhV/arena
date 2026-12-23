package com.academy.arena.domain.enums;

import java.util.Arrays;
import java.util.List;

/**
 * 48 thiên phú đồng bộ theo 49 chip "Kỹ năng lĩnh hội" của Học Viện Bá Vương
 * (Vật Liên 1000902 + Pháp Liên 1000903 gộp thành Liên Phát). Tên / chỉ số 4 cấp / độc quyền /
 * Mảnh Ấn Ký phân giải / giá Tiệm Kỹ Năng lấy từ TAB_Item, TAB_Goods của bản gốc.
 * Thứ tự enum = thứ tự chip gốc (DB lưu theo tên nên đổi thứ tự không ảnh hưởng dữ liệu).
 */
public enum TalentCode {
    // Chip gốc 1000901
    SWIFT_WIND(
            "Nhanh Nhẹn", "💨", TalentCategory.UTILITY,
            "Tăng Tốc độ (theo % và cộng thẳng)",
            new double[]{0.03, 0.09, 0.15, 0.21},
            new double[]{10.0, 20.0, 30.0, 40.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000901, 2400L, 3000L,
            List.of(
                    "Tốc độ tăng thêm 3% +10",
                    "Tốc độ tăng thêm 9% +20",
                    "Tốc độ tăng thêm 15% +30",
                    "Tốc độ tăng thêm 21% +40"
            )
    ),
    // Chip gốc 1000902 + 1000903 (Pháp Liên)
    ULT_RECAST(
            "Liên Phát", "🔁", TalentCategory.OFFENSE,
            "Tỉ lệ thi triển lại đòn tấn công vừa dùng (đánh thường, kỹ năng), hiệu quả lần liên phát giảm 50% (gộp Vật Liên / Pháp Liên của bản gốc)",
            new double[]{0.2, 0.3, 0.4, 0.5},
            new double[]{0.5, 0.5, 0.5, 0.5},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000902, 2400L, 3000L,
            List.of(
                    "Vật Công / Pháp Công có 20% phát động liên phát, thi triển lại kỹ năng, hiệu quả sát thương, khống chế, hồi phục... giảm 50%",
                    "Vật Công / Pháp Công có 30% phát động liên phát, thi triển lại kỹ năng, hiệu quả sát thương, khống chế, hồi phục... giảm 50%",
                    "Vật Công / Pháp Công có 40% phát động liên phát, thi triển lại kỹ năng, hiệu quả sát thương, khống chế, hồi phục... giảm 50%",
                    "Vật Công / Pháp Công có 50% phát động liên phát, thi triển lại kỹ năng, hiệu quả sát thương, khống chế, hồi phục... giảm 50%"
            )
    ),
    // Chip gốc 1000904
    START_GUARD(
            "Miễn S.Thương", "🛡️", TalentCategory.DEFENSE,
            "Đầu trận tăng Miễn sát thương trong 4 lượt, không thể thanh tẩy",
            new double[]{0.1, 0.15, 0.2, 0.25},
            new double[]{4.0, 4.0, 4.0, 4.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000904, 2200L, 2750L,
            List.of(
                    "Bắt đầu chiến đấu, miễn S.Thương tăng 10%, duy trì 4 lượt, không thể thanh tẩy",
                    "Bắt đầu chiến đấu, miễn S.Thương tăng 15%, duy trì 4 lượt, không thể thanh tẩy",
                    "Bắt đầu chiến đấu, miễn S.Thương tăng 20%, duy trì 4 lượt, không thể thanh tẩy",
                    "Bắt đầu chiến đấu, miễn S.Thương tăng 25%, duy trì 4 lượt, không thể thanh tẩy"
            )
    ),
    // Chip gốc 1000905
    LIFE_STEAL(
            "Hấp Thu", "🩸", TalentCategory.OFFENSE,
            "Tướng Vật Công hút máu theo sát thương gây ra",
            new double[]{0.2, 0.25, 0.3, 0.35},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000905, 2200L, 2750L,
            List.of(
                    "Khi dùng Vật Công, hấp thu 20% sát thương hồi cho bản thân",
                    "Khi dùng Vật Công, hấp thu 25% sát thương hồi cho bản thân",
                    "Khi dùng Vật Công, hấp thu 30% sát thương hồi cho bản thân",
                    "Khi dùng Vật Công, hấp thu 35% sát thương hồi cho bản thân"
            )
    ),
    // Chip gốc 1000906
    DIVINE_BODY(
            "Thần Thể", "💪", TalentCategory.DEFENSE,
            "Giảm sát thương nhận từ đơn vị mang Cuồng Bạo / Liên Phát",
            new double[]{0.06, 0.11, 0.16, 0.21},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000906, 2200L, 2500L,
            List.of(
                    "Khi bị đơn vị mang Cuồng Bạo/Liên Phát tấn công, chịu S.Thương giảm 6%",
                    "Khi bị đơn vị mang Cuồng Bạo/Liên Phát tấn công, chịu S.Thương giảm 11%",
                    "Khi bị đơn vị mang Cuồng Bạo/Liên Phát tấn công, chịu S.Thương giảm 16%",
                    "Khi bị đơn vị mang Cuồng Bạo/Liên Phát tấn công, chịu S.Thương giảm 21%"
            )
    ),
    // Chip gốc 1000907
    PHANTOM_STEP(
            "Né", "🌫️", TalentCategory.DEFENSE,
            "Tăng Né tránh, giảm sát thương nhận từ đơn vị mang Thần Lực / Ma Lực",
            new double[]{0.06, 0.1, 0.14, 0.18},
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000907, 2200L, 2750L,
            List.of(
                    "Tỉ lệ né tăng 6%, khi bị đơn vị Thần Lực/Ma Lực tấn công, chịu S.Thương giảm 5%",
                    "Tỉ lệ né tăng 10%, khi bị đơn vị Thần Lực/Ma Lực tấn công, chịu S.Thương giảm 10%",
                    "Tỉ lệ né tăng 14%, khi bị đơn vị Thần Lực/Ma Lực tấn công, chịu S.Thương giảm 15%",
                    "Tỉ lệ né tăng 18%, khi bị đơn vị Thần Lực/Ma Lực tấn công, chịu S.Thương giảm 20%"
            )
    ),
    // Chip gốc 1000908
    CONTROL_HIT(
            "Khống Chế", "🌀", TalentCategory.UTILITY,
            "Tăng Khống chế (tỉ lệ gây hiệu ứng)",
            new double[]{0.03, 0.09, 0.15, 0.21},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000908, 2200L, 2750L,
            List.of(
                    "Khống chế tăng 3%",
                    "Khống chế tăng 9%",
                    "Khống chế tăng 15%",
                    "Khống chế tăng 21%"
            )
    ),
    // Chip gốc 1000909
    ARMOR_PIERCE(
            "Đâm Xuyên", "🗡️", TalentCategory.OFFENSE,
            "Bỏ qua một phần Phòng thủ của mục tiêu",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000909, 2200L, 2750L,
            List.of(
                    "Hiệu quả sát thương bỏ qua 10% phòng thủ của mục tiêu",
                    "Hiệu quả sát thương bỏ qua 20% phòng thủ của mục tiêu",
                    "Hiệu quả sát thương bỏ qua 30% phòng thủ của mục tiêu",
                    "Hiệu quả sát thương bỏ qua 40% phòng thủ của mục tiêu"
            )
    ),
    // Chip gốc 1000910
    PURIFY_MIND(
            "Tịnh Hóa", "💧", TalentCategory.UTILITY,
            "Đầu lượt có tỉ lệ tịnh hóa mọi trạng thái xấu của bản thân",
            new double[]{0.3, 0.45, 0.6, 0.75},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000910, 2200L, 2750L,
            List.of(
                    "Khi bắt đầu lượt, có 30% tỉ lệ tịnh hóa mọi trạng thái debuff của bản thân",
                    "Khi bắt đầu lượt, có 45% tỉ lệ tịnh hóa mọi trạng thái debuff của bản thân",
                    "Khi bắt đầu lượt, có 60% tỉ lệ tịnh hóa mọi trạng thái debuff của bản thân",
                    "Khi bắt đầu lượt, có 75% tỉ lệ tịnh hóa mọi trạng thái debuff của bản thân"
            )
    ),
    // Chip gốc 1000911
    RESURRECTION(
            "Thần Hộ", "🔥", TalentCategory.DEFENSE,
            "Khi tử vong có tỉ lệ hồi sinh với nhiều HP",
            new double[]{0.08, 0.12, 0.16, 0.2},
            new double[]{0.3, 0.4, 0.5, 0.6},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000911, 2200L, 2750L,
            List.of(
                    "Khi tử vong có 8% tỉ lệ hồi sinh, giữ lại 30% HP",
                    "Khi tử vong có 12% tỉ lệ hồi sinh, giữ lại 40% HP",
                    "Khi tử vong có 16% tỉ lệ hồi sinh, giữ lại 50% HP",
                    "Khi tử vong có 20% tỉ lệ hồi sinh, giữ lại 60% HP"
            )
    ),
    // Chip gốc 1000912 — ĐỘC QUYỀN
    AEGIS_WARD(
            "Khiên", "🔷", TalentCategory.DEFENSE,
            "Đầu trận dùng HP bản thân tạo Khiên cho toàn đội (Độc quyền: không xuất hiện trên Ấn Ký)",
            new double[]{0.04, 0.08, 0.12, 0.16},
            new double[]{2.0, 2.0, 2.0, 2.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            true, 1000912, 2200L, 2750L,
            List.of(
                    "Khi bắt đầu đấu, dùng 4% HP của bản thân thêm khiên cho toàn đội, duy trì 2 lượt, không thể cộng dồn",
                    "Khi bắt đầu đấu, dùng 8% HP của bản thân thêm khiên cho toàn đội, duy trì 2 lượt, không thể cộng dồn",
                    "Khi bắt đầu đấu, dùng 12% HP của bản thân thêm khiên cho toàn đội, duy trì 2 lượt, không thể cộng dồn",
                    "Khi bắt đầu đấu, dùng 16% HP của bản thân thêm khiên cho toàn đội, duy trì 2 lượt, không thể cộng dồn"
            )
    ),
    // Chip gốc 1000913
    GUARDIAN_LIFE(
            "Hộ Mệnh", "🕯️", TalentCategory.DEFENSE,
            "Khi tử vong có tỉ lệ cao hồi sinh với ít HP",
            new double[]{0.12, 0.36, 0.6, 0.84},
            new double[]{0.01, 0.01, 0.01, 0.01}, // TAB_Effect[1091310]: {1,1,18,100} = 1% HP tối đa
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000913, 2200L, 2750L,
            List.of(
                    "Khi tử vong có 12% tỉ lệ hồi sinh, giữ lại ít HP (1%)",
                    "Khi tử vong có 36% tỉ lệ hồi sinh, giữ lại ít HP (1%)",
                    "Khi tử vong có 60% tỉ lệ hồi sinh, giữ lại ít HP (1%)",
                    "Khi tử vong có 84% tỉ lệ hồi sinh, giữ lại ít HP (1%)"
            )
    ),
    // Chip gốc 1000914 — ĐỘC QUYỀN
    GREED(
            "Tham Lam", "🧛", TalentCategory.OFFENSE,
            "Tướng Pháp Công hút máu theo sát thương gây ra (Độc quyền: không xuất hiện trên Ấn Ký)",
            new double[]{0.1, 0.15, 0.2, 0.25},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            true, 1000914, 2200L, 2750L,
            List.of(
                    "Khi dùng Pháp Công, hấp thu 10% sát thương cho bản thân",
                    "Khi dùng Pháp Công, hấp thu 15% sát thương cho bản thân",
                    "Khi dùng Pháp Công, hấp thu 20% sát thương cho bản thân",
                    "Khi dùng Pháp Công, hấp thu 25% sát thương cho bản thân"
            )
    ),
    // Chip gốc 1000915
    MAGIC_WARD(
            "Ma Miễn", "🌌", TalentCategory.DEFENSE,
            "Giảm sát thương ma pháp phải chịu",
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000915, 2200L, 2500L,
            List.of(
                    "S.Thương ma pháp phải chịu giảm 5%",
                    "S.Thương ma pháp phải chịu giảm 10%",
                    "S.Thương ma pháp phải chịu giảm 15%",
                    "S.Thương ma pháp phải chịu giảm 20%"
            )
    ),
    // Chip gốc 1000916
    IRON_WALL(
            "Thiết Giáp", "🧱", TalentCategory.DEFENSE,
            "Giảm sát thương vật lý phải chịu",
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000916, 2200L, 2750L,
            List.of(
                    "S.Thương vật lý phải chịu giảm 5%",
                    "S.Thương vật lý phải chịu giảm 10%",
                    "S.Thương vật lý phải chịu giảm 15%",
                    "S.Thương vật lý phải chịu giảm 20%"
            )
    ),
    // Chip gốc 1000917
    VALOR(
            "Anh Dũng", "🦁", TalentCategory.OFFENSE,
            "Đầu trận tăng sát thương vật lý trong 2 lượt, không thể thanh tẩy",
            new double[]{0.1, 0.15, 0.2, 0.25},
            new double[]{2.0, 2.0, 2.0, 2.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000917, 2200L, 2750L,
            List.of(
                    "Khi bắt đầu đấu, S.Thương vật lý tăng 10%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, S.Thương vật lý tăng 15%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, S.Thương vật lý tăng 20%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, S.Thương vật lý tăng 25%, duy trì 2 lượt, không thể thanh tẩy"
            )
    ),
    // Chip gốc 1000918 — ĐỘC QUYỀN
    ARCANE_POWER(
            "Ma Lực", "✨", TalentCategory.OFFENSE,
            "Tăng sát thương ma pháp và Tấn công cơ bản (Độc quyền: không xuất hiện trên Ấn Ký)",
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{60.0, 180.0, 300.0, 420.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            true, 1000918, 2200L, 2750L,
            List.of(
                    "ST ma pháp tăng 5%, tấn công cơ bản tăng 60",
                    "ST ma pháp tăng 10%, tấn công cơ bản tăng 180",
                    "ST ma pháp tăng 15%, tấn công cơ bản tăng 300",
                    "ST ma pháp tăng 20%, tấn công cơ bản tăng 420"
            )
    ),
    // Chip gốc 1000919
    BRUTAL_CRIT(
            "Bạo Nộ", "⚡", TalentCategory.OFFENSE,
            "Tăng Bạo thương (sát thương bạo kích)",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000919, 2200L, 2750L,
            List.of(
                    "Bạo thương tăng 10%",
                    "Bạo thương tăng 20%",
                    "Bạo thương tăng 30%",
                    "Bạo thương tăng 40%"
            )
    ),
    // Chip gốc 1000920
    DIVINE_PARDON(
            "Thần Xá", "🙏", TalentCategory.DEFENSE,
            "Tăng Tấn công; đòn đánh quá 40% HP tối đa có tỉ lệ bị giảm sát thương",
            new double[]{0.01, 0.02, 0.03, 0.04},
            new double[]{0.2, 0.25, 0.3, 0.35},
            new double[]{0.3, 0.4, 0.5, 0.5},
            false, 1000920, 2200L, 2750L,
            List.of(
                    "Tấn công trong chiến đấu tăng 1%; một lần chịu sát thương quá 40%, 20% miễn giảm 30%",
                    "Tấn công trong chiến đấu tăng 2%; một lần chịu sát thương quá 40%, 25% miễn giảm 40%",
                    "Tấn công trong chiến đấu tăng 3%; một lần chịu sát thương quá 40%, 30% miễn giảm 50%",
                    "Tấn công trong chiến đấu tăng 4%; một lần chịu sát thương quá 40%, 35% miễn giảm 50%"
            )
    ),
    // Chip gốc 1000921
    FURY_CRIT(
            "Cuồng Bạo", "💥", TalentCategory.OFFENSE,
            "Tăng Tỉ lệ bạo kích",
            new double[]{0.05, 0.11, 0.17, 0.23},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000921, 2200L, 2750L,
            List.of(
                    "Tỉ lệ bạo kích tăng 5%",
                    "Tỉ lệ bạo kích tăng 11%",
                    "Tỉ lệ bạo kích tăng 17%",
                    "Tỉ lệ bạo kích tăng 23%"
            )
    ),
    // Chip gốc 1000922
    SOUL_FOCUS(
            "Chuyên Chú", "🎯", TalentCategory.OFFENSE,
            "Đầu trận tăng sát thương ma pháp trong 2 lượt, không thể thanh tẩy",
            new double[]{0.1, 0.15, 0.2, 0.25},
            new double[]{2.0, 2.0, 2.0, 2.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000922, 2000L, 2750L,
            List.of(
                    "Khi bắt đầu đấu, ST ma pháp tăng 10%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, ST ma pháp tăng 15%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, ST ma pháp tăng 20%, duy trì 2 lượt, không thể thanh tẩy",
                    "Khi bắt đầu đấu, ST ma pháp tăng 25%, duy trì 2 lượt, không thể thanh tẩy"
            )
    ),
    // Chip gốc 1000923
    SHOCKWAVE(
            "Chấn Động", "🌩️", TalentCategory.OFFENSE,
            "Sát thương ma pháp cuối dao động ngẫu nhiên đến 110% (gốc không bán ở tiệm)",
            new double[]{0.9, 0.95, 1.0, 1.1},
            new double[]{1.1, 1.1, 1.1, 1.1},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000923, 2000L, 0L,
            List.of(
                    "Khi gây ra ST ma pháp, ST cuối dao động ngẫu nhiên từ 90% đến 110%",
                    "Khi gây ra ST ma pháp, ST cuối dao động ngẫu nhiên từ 95% đến 110%",
                    "Khi gây ra ST ma pháp, ST cuối dao động ngẫu nhiên từ 100% đến 110%",
                    "Khi gây ra ST ma pháp, ST cuối luôn ở 110%"
            )
    ),
    // Chip gốc 1000924 — ĐỘC QUYỀN
    DAMAGE_AMP(
            "Thần Lực", "🔱", TalentCategory.OFFENSE,
            "Tăng sát thương vật lý và Tấn công cơ bản (Độc quyền: không xuất hiện trên Ấn Ký)",
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{60.0, 180.0, 300.0, 420.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            true, 1000924, 2000L, 2750L,
            List.of(
                    "ST vật lý tăng 5%, tấn công cơ bản tăng 60",
                    "ST vật lý tăng 10%, tấn công cơ bản tăng 180",
                    "ST vật lý tăng 15%, tấn công cơ bản tăng 300",
                    "ST vật lý tăng 20%, tấn công cơ bản tăng 420"
            )
    ),
    // Chip gốc 1000925
    SACRED_MEND(
            "Sức Sống", "🌿", TalentCategory.UTILITY,
            "Tăng lượng trị liệu gây ra và nhận được",
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000925, 2000L, 2500L,
            List.of(
                    "Trị liệu và được trị liệu tăng 5%",
                    "Trị liệu và được trị liệu tăng 10%",
                    "Trị liệu và được trị liệu tăng 15%",
                    "Trị liệu và được trị liệu tăng 20%"
            )
    ),
    // Chip gốc 1000926
    HOLY_SPIRIT(
            "Thánh Linh", "👼", TalentCategory.DEFENSE,
            "Sau khi tử vong hóa linh hồn, mỗi lượt có tỉ lệ hồi sinh, 5 lượt chắc chắn hồi sinh (gốc không bán ở tiệm)",
            new double[]{0.05, 0.1, 0.15, 0.18},
            new double[]{0.15, 0.2, 0.25, 0.3},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000926, 2000L, 0L,
            List.of(
                    "Sau khi tử vong hóa thành linh hồn, có 5% tỉ lệ hồi sinh với 15% HP ở lượt sau. Mỗi lượt thêm 5%, 5 lượt chắc chắn hồi sinh, hiệu quả 1 lần",
                    "Sau khi tử vong hóa thành linh hồn, có 10% tỉ lệ hồi sinh với 20% HP ở lượt sau. Mỗi lượt thêm 5%, 5 lượt chắc chắn hồi sinh, hiệu quả 1 lần",
                    "Sau khi tử vong hóa thành linh hồn, có 15% tỉ lệ hồi sinh với 25% HP ở lượt sau. Mỗi lượt thêm 5%, 5 lượt chắc chắn hồi sinh, hiệu quả 1 lần",
                    "Sau khi tử vong hóa thành linh hồn, có 18% tỉ lệ hồi sinh với 30% HP ở lượt sau. Mỗi lượt thêm 5%, 5 lượt chắc chắn hồi sinh, hiệu quả 1 lần"
            )
    ),
    // Chip gốc 1000927
    SOUL_BANISH(
            "Xua Hồn", "☠️", TalentCategory.OFFENSE,
            "Tăng sát thương lên đơn vị mang Thánh Linh, hạ gục sẽ cấm Thánh Linh (gốc không bán ở tiệm)",
            new double[]{0.1, 0.2, 0.3, 0.36},
            new double[]{0.0, 0.0, 0.0, 0.06},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000927, 2000L, 0L,
            List.of(
                    "Tăng 10% S.Thương lên đơn vị mang theo Thánh Linh, khi tiêu diệt sẽ cấm Thánh Linh",
                    "Tăng 20% S.Thương lên đơn vị mang theo Thánh Linh, khi tiêu diệt sẽ cấm Thánh Linh",
                    "Tăng 30% S.Thương lên đơn vị mang theo Thánh Linh, khi tiêu diệt sẽ cấm Thánh Linh",
                    "Tăng 36% S.Thương lên đơn vị mang theo Thánh Linh, khi tiêu diệt sẽ cấm Thánh Linh, tăng 6% Công"
            )
    ),
    // Chip gốc 1000928
    THORNS_REFLECT(
            "Phản Thương", "✴️", TalentCategory.DEFENSE,
            "Khi chịu sát thương có tỉ lệ phản lại một phần",
            new double[]{0.2, 0.3, 0.4, 0.5},
            new double[]{0.3, 0.35, 0.4, 0.5},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000928, 2000L, 2500L,
            List.of(
                    "Khi chịu S.Thương, có 20% tỉ lệ bắn lại 30% S.Thương",
                    "Khi chịu S.Thương, có 30% tỉ lệ bắn lại 35% S.Thương",
                    "Khi chịu S.Thương, có 40% tỉ lệ bắn lại 40% S.Thương",
                    "Khi chịu S.Thương, có 50% tỉ lệ bắn lại 50% S.Thương"
            )
    ),
    // Chip gốc 1000929
    CLEAR_HEART(
            "Thanh Tâm", "🕊️", TalentCategory.UTILITY,
            "Kỹ năng trị liệu có tỉ lệ xóa toàn bộ trạng thái xấu của 1 đồng đội",
            new double[]{0.2, 0.3, 0.4, 0.5},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000929, 2000L, 2500L,
            List.of(
                    "Khi dùng kỹ năng chủ động trị liệu/hồi sinh, có 20% tỉ lệ xóa toàn bộ trạng thái debuff cho 1 đồng đội",
                    "Khi dùng kỹ năng chủ động trị liệu/hồi sinh, có 30% tỉ lệ xóa toàn bộ trạng thái debuff cho 1 đồng đội",
                    "Khi dùng kỹ năng chủ động trị liệu/hồi sinh, có 40% tỉ lệ xóa toàn bộ trạng thái debuff cho 1 đồng đội",
                    "Khi dùng kỹ năng chủ động trị liệu/hồi sinh, có 50% tỉ lệ xóa toàn bộ trạng thái debuff cho 1 đồng đội"
            )
    ),
    // Chip gốc 1000930
    IRON_WILL(
            "Kháng Khống Chế", "🧘", TalentCategory.DEFENSE,
            "Tăng Kháng khống chế, giảm xác suất bị khống chế",
            new double[]{0.04, 0.12, 0.2, 0.28},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000930, 2000L, 2500L,
            List.of(
                    "Kháng khống tăng 4%, giảm xác suất bị khống chế",
                    "Kháng khống tăng 12%, giảm xác suất bị khống chế",
                    "Kháng khống tăng 20%, giảm xác suất bị khống chế",
                    "Kháng khống tăng 28%, giảm xác suất bị khống chế"
            )
    ),
    // Chip gốc 1000931
    REGENERATION(
            "Tái Sinh", "💚", TalentCategory.DEFENSE,
            "Đầu lượt hồi HP cho bản thân",
            new double[]{0.02, 0.04, 0.06, 0.08},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000931, 2000L, 2500L,
            List.of(
                    "Bắt đầu lượt hồi 2% HP cho bản thân",
                    "Bắt đầu lượt hồi 4% HP cho bản thân",
                    "Bắt đầu lượt hồi 6% HP cho bản thân",
                    "Bắt đầu lượt hồi 8% HP cho bản thân"
            )
    ),
    // Chip gốc 1000932
    BATTLE_WILL(
            "Chiến Ý", "😤", TalentCategory.OFFENSE,
            "HP càng thấp sát thương càng cao (gốc không bán ở tiệm)",
            new double[]{0.001, 0.002, 0.003, 0.0035},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000932, 2000L, 0L,
            List.of(
                    "HP cứ giảm 1%, sát thương tăng 0.1%",
                    "HP cứ giảm 1%, sát thương tăng 0.2%",
                    "HP cứ giảm 1%, sát thương tăng 0.3%",
                    "HP cứ giảm 1%, sát thương tăng 0.35%"
            )
    ),
    // Chip gốc 1000933
    COMBO_STRIKE(
            "Truy Kích", "⚔️", TalentCategory.OFFENSE,
            "Vật công hạ gục mục tiêu có tỉ lệ đánh thêm kẻ địch HP thấp nhất (tối đa 2 lần/lượt)",
            new double[]{0.6, 0.8, 1.0, 1.0},
            new double[]{1.0, 1.0, 1.0, 1.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000933, 2000L, 2500L,
            List.of(
                    "Khi vật công kích sát mục tiêu, 60% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công kích sát mục tiêu, 80% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công kích sát mục tiêu, 100% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công kích sát mục tiêu, 100% kèm công bằng 120% sát thương vật lý cho mục tiêu HP thấp nhất phe địch"
            )
    ),
    // Chip gốc 1000934
    CRIT_PURSUIT(
            "Bạo Truy", "🌪️", TalentCategory.OFFENSE,
            "Vật công bạo kích có tỉ lệ đánh thêm kẻ địch HP thấp nhất (tối đa 2 lần/lượt)",
            new double[]{0.4, 0.6, 0.8, 1.0},
            new double[]{1.0, 1.0, 1.0, 1.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000934, 2000L, 2500L,
            List.of(
                    "Khi vật công bạo kích, 40% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công bạo kích, 60% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công bạo kích, 80% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch",
                    "Khi vật công bạo kích, 100% kèm công bằng 100% sát thương vật lý cho mục tiêu HP thấp nhất phe địch"
            )
    ),
    // Chip gốc 1000935
    CRIT_WARD(
            "Kháng Bạo", "🛡", TalentCategory.DEFENSE,
            "Tăng Kháng bạo, giảm xác suất bị bạo kích",
            new double[]{0.06, 0.12, 0.18, 0.24},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000935, 2000L, 2500L,
            List.of(
                    "Kháng bạo tăng 6%, giảm xác suất bị bạo kích",
                    "Kháng bạo tăng 12%, giảm xác suất bị bạo kích",
                    "Kháng bạo tăng 18%, giảm xác suất bị bạo kích",
                    "Kháng bạo tăng 24%, giảm xác suất bị bạo kích"
            )
    ),
    // Chip gốc 1000936
    SUPPRESS(
            "Trấn Áp", "⛓️", TalentCategory.OFFENSE,
            "Tăng sát thương lên mục tiêu mang Sức Sống / Tái Sinh",
            new double[]{0.15, 0.2, 0.25, 0.3},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000936, 2000L, 2500L,
            List.of(
                    "Tăng 15% sát thương lên mục tiêu sự sống/tái sinh",
                    "Tăng 20% sát thương lên mục tiêu sự sống/tái sinh",
                    "Tăng 25% sát thương lên mục tiêu sự sống/tái sinh",
                    "Tăng 30% sát thương lên mục tiêu sự sống/tái sinh"
            )
    ),
    // Chip gốc 1000937
    EAGLE_EYE(
            "Tinh Chuẩn", "🦅", TalentCategory.OFFENSE,
            "Tăng Chính xác, tăng sát thương lên mục tiêu mang Né / Nhanh Nhẹn",
            new double[]{0.06, 0.1, 0.14, 0.18},
            new double[]{0.05, 0.1, 0.15, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000937, 2000L, 2500L,
            List.of(
                    "Chính xác tăng 6%, sát thương tăng 5% lên mục tiêu né/nhanh nhẹn",
                    "Chính xác tăng 10%, sát thương tăng 10% lên mục tiêu né/nhanh nhẹn",
                    "Chính xác tăng 14%, sát thương tăng 15% lên mục tiêu né/nhanh nhẹn",
                    "Chính xác tăng 18%, sát thương tăng 20% lên mục tiêu né/nhanh nhẹn"
            )
    ),
    // Chip gốc 1000938
    PROVOKE(
            "Khiêu Khích", "📢", TalentCategory.UTILITY,
            "Khi tấn công có tỉ lệ khiêu khích mục tiêu (buộc đánh vào bản thân)",
            new double[]{0.04, 0.08, 0.12, 0.16},
            new double[]{1.0, 1.0, 1.0, 1.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000938, 2000L, 2500L,
            List.of(
                    "Khi tấn công có 4% tỉ lệ khiêu khích mục tiêu (lượt kế tiếp buộc đánh vào bản thân)",
                    "Khi tấn công có 8% tỉ lệ khiêu khích mục tiêu (lượt kế tiếp buộc đánh vào bản thân)",
                    "Khi tấn công có 12% tỉ lệ khiêu khích mục tiêu (lượt kế tiếp buộc đánh vào bản thân)",
                    "Khi tấn công có 16% tỉ lệ khiêu khích mục tiêu (lượt kế tiếp buộc đánh vào bản thân)"
            )
    ),
    // Chip gốc 1000939
    TENACITY(
            "Kiên Cường", "🪨", TalentCategory.DEFENSE,
            "Tăng HP, giảm sát thương xấu duy trì (Thiêu Đốt/Chảy Máu/Trúng Độc) (gốc không bán ở tiệm)",
            new double[]{0.02, 0.04, 0.06, 0.08},
            new double[]{0.09, 0.13, 0.17, 0.2},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000939, 1800L, 0L,
            List.of(
                    "Tăng 2% HP, miễn giảm 9% S.Thương debuff",
                    "Tăng 4% HP, miễn giảm 13% S.Thương debuff",
                    "Tăng 6% HP, miễn giảm 17% S.Thương debuff",
                    "Tăng 8% HP, miễn giảm 20% S.Thương debuff"
            )
    ),
    // Chip gốc 1000940
    SLUGGISH(
            "Chậm Chạp", "🐢", TalentCategory.DEFENSE,
            "Tăng nhiều HP nhưng giảm 10% Tốc độ",
            new double[]{0.03, 0.07, 0.11, 0.15},
            new double[]{0.1, 0.1, 0.1, 0.1},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000940, 1800L, 2000L,
            List.of(
                    "HP trong chiến đấu tăng 3%, tốc độ giảm 10%",
                    "HP trong chiến đấu tăng 7%, tốc độ giảm 10%",
                    "HP trong chiến đấu tăng 11%, tốc độ giảm 10%",
                    "HP trong chiến đấu tăng 15%, tốc độ giảm 10%"
            )
    ),
    // Chip gốc 1000941
    ECHO_DODGE(
            "Hồi Âm", "🔔", TalentCategory.DEFENSE,
            "Sau khi hồi sinh tăng Né tránh trong 2 lượt",
            new double[]{0.05, 0.15, 0.25, 0.35},
            new double[]{2.0, 2.0, 2.0, 2.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000941, 1800L, 2000L,
            List.of(
                    "Sau khi hồi sinh né tăng 5%, duy trì 2 lượt",
                    "Sau khi hồi sinh né tăng 15%, duy trì 2 lượt",
                    "Sau khi hồi sinh né tăng 25%, duy trì 2 lượt",
                    "Sau khi hồi sinh né tăng 35%, duy trì 2 lượt"
            )
    ),
    // Chip gốc 1000942
    DESCEND(
            "Giáng Lâm", "🌟", TalentCategory.OFFENSE,
            "Sau khi hồi sinh tăng Tấn công trong 2 lượt",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{2.0, 2.0, 2.0, 2.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000942, 1800L, 2000L,
            List.of(
                    "Sau khi hồi sinh tấn công tăng 10%, duy trì 2 lượt",
                    "Sau khi hồi sinh tấn công tăng 20%, duy trì 2 lượt",
                    "Sau khi hồi sinh tấn công tăng 30%, duy trì 2 lượt",
                    "Sau khi hồi sinh tấn công tăng 40%, duy trì 2 lượt"
            )
    ),
    // Chip gốc 1000943
    HEAL_CURSE(
            "Giáng Trị", "🥀", TalentCategory.UTILITY,
            "Khi tấn công có tỉ lệ giảm trị liệu của mục tiêu trong 3 lượt",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{0.04, 0.12, 0.2, 0.28},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000943, 1800L, 2000L,
            List.of(
                    "Khi tấn công có 10% tỉ lệ giảm trị liệu 4%, duy trì 3 lượt",
                    "Khi tấn công có 20% tỉ lệ giảm trị liệu 12%, duy trì 3 lượt",
                    "Khi tấn công có 30% tỉ lệ giảm trị liệu 20%, duy trì 3 lượt",
                    "Khi tấn công có 40% tỉ lệ giảm trị liệu 28%, duy trì 3 lượt"
            )
    ),
    // Chip gốc 1000944
    DISPEL_STRIKE(
            "Thanh Tẩy", "🧹", TalentCategory.UTILITY,
            "Khi tấn công có tỉ lệ xóa hiệu ứng tốt của mục tiêu (tối đa 5)",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{5.0, 5.0, 5.0, 5.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000944, 1800L, 2000L,
            List.of(
                    "Khi tấn công, có 10% thanh tẩy hiệu quả buff của mục tiêu, tối đa thanh tẩy 5 cái",
                    "Khi tấn công, có 20% thanh tẩy hiệu quả buff của mục tiêu, tối đa thanh tẩy 5 cái",
                    "Khi tấn công, có 30% thanh tẩy hiệu quả buff của mục tiêu, tối đa thanh tẩy 5 cái",
                    "Khi tấn công, có 40% thanh tẩy hiệu quả buff của mục tiêu, tối đa thanh tẩy 5 cái"
            )
    ),
    // Chip gốc 1000945
    GLORY(
            "Vinh Quang", "👑", TalentCategory.UTILITY,
            "Khi tử vong có tỉ lệ tăng Tấn công cho toàn bộ đồng đội trong 3 lượt",
            new double[]{0.3, 0.4, 0.5, 0.6},
            new double[]{0.15, 0.2, 0.3, 0.3},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000945, 1800L, 2000L,
            List.of(
                    "Khi tử vong có 30% tỉ lệ tăng 15% tấn công cho toàn bộ đồng đội, duy trì 3 lượt",
                    "Khi tử vong có 40% tỉ lệ tăng 20% tấn công cho toàn bộ đồng đội, duy trì 3 lượt",
                    "Khi tử vong có 50% tỉ lệ tăng 30% tấn công cho toàn bộ đồng đội, duy trì 3 lượt",
                    "Khi tử vong có 60% tỉ lệ tăng 30% tấn công cho toàn bộ đồng đội, duy trì 3 lượt"
            )
    ),
    // Chip gốc 1000946
    SOUL_SEVER(
            "Diệt Hồn", "💀", TalentCategory.UTILITY,
            "Khi tấn công có tỉ lệ cấm hồi sinh mục tiêu 2 lượt; tăng sát thương lên đơn vị mang Thần Hộ / Hộ Mệnh",
            new double[]{0.1, 0.2, 0.3, 0.4},
            new double[]{0.05, 0.1, 0.15, 0.21},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000946, 1800L, 2000L,
            List.of(
                    "Khi tấn công có 10% tỉ lệ mục tiêu không thể hồi sinh trong 2 lượt, tăng thêm 5% S.Thương lên mục tiêu Thần Hộ/Hộ Mệnh",
                    "Khi tấn công có 20% tỉ lệ mục tiêu không thể hồi sinh trong 2 lượt, tăng thêm 10% S.Thương lên mục tiêu Thần Hộ/Hộ Mệnh",
                    "Khi tấn công có 30% tỉ lệ mục tiêu không thể hồi sinh trong 2 lượt, tăng thêm 15% S.Thương lên mục tiêu Thần Hộ/Hộ Mệnh",
                    "Khi tấn công có 40% tỉ lệ mục tiêu không thể hồi sinh trong 2 lượt, tăng thêm 21% S.Thương lên mục tiêu Thần Hộ/Hộ Mệnh"
            )
    ),
    // Chip gốc 1000947
    SHOCK_STUN(
            "Xung Kích", "💫", TalentCategory.UTILITY,
            "Đòn đánh vượt ngưỡng % HP của mục tiêu có tỉ lệ gây Choáng 2 lượt",
            new double[]{0.3, 0.28, 0.26, 0.24},
            new double[]{0.2, 0.3, 0.4, 0.5},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000947, 1800L, 2000L,
            List.of(
                    "Khi S.Thương vượt quá giới hạn 30% HP của mục tiêu, có 20% tỉ lệ gây choáng 2 lượt",
                    "Khi S.Thương vượt quá giới hạn 28% HP của mục tiêu, có 30% tỉ lệ gây choáng 2 lượt",
                    "Khi S.Thương vượt quá giới hạn 26% HP của mục tiêu, có 40% tỉ lệ gây choáng 2 lượt",
                    "Khi S.Thương vượt quá giới hạn 24% HP của mục tiêu, có 50% tỉ lệ gây choáng 2 lượt"
            )
    ),
    // Chip gốc 1000948
    SLOW_STRIKE(
            "Giảm Tốc", "🐌", TalentCategory.UTILITY,
            "Khi tấn công có tỉ lệ giảm 10% Tốc độ của mục tiêu trong 2 lượt",
            new double[]{0.2, 0.3, 0.4, 0.5},
            new double[]{0.1, 0.1, 0.1, 0.1},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000948, 1800L, 2000L,
            List.of(
                    "Khi tấn công, 20% khiến mục tiêu giảm tốc 10%, duy trì 2 lượt",
                    "Khi tấn công, 30% khiến mục tiêu giảm tốc 10%, duy trì 2 lượt",
                    "Khi tấn công, 40% khiến mục tiêu giảm tốc 10%, duy trì 2 lượt",
                    "Khi tấn công, 50% khiến mục tiêu giảm tốc 10%, duy trì 2 lượt"
            )
    ),
    // Chip gốc 1000949
    ODD_GUARD(
            "Dị Phòng", "🧿", TalentCategory.DEFENSE,
            "Tăng phòng sát thương khác thường (giảm thẳng sát thương duy trì mỗi lượt)",
            new double[]{200.0, 400.0, 600.0, 800.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            new double[]{0.0, 0.0, 0.0, 0.0},
            false, 1000949, 1800L, 2000L,
            List.of(
                    "Phòng ST khác thường tăng 200 (mỗi lượt giảm thẳng 200 sát thương Thiêu Đốt/Chảy Máu/Trúng Độc)",
                    "Phòng ST khác thường tăng 400 (mỗi lượt giảm thẳng 400 sát thương Thiêu Đốt/Chảy Máu/Trúng Độc)",
                    "Phòng ST khác thường tăng 600 (mỗi lượt giảm thẳng 600 sát thương Thiêu Đốt/Chảy Máu/Trúng Độc)",
                    "Phòng ST khác thường tăng 800 (mỗi lượt giảm thẳng 800 sát thương Thiêu Đốt/Chảy Máu/Trúng Độc)"
            )
    );

    public static final int MAX_GRADE = 4;

    private final String displayName;
    private final String icon;
    private final TalentCategory category;
    private final String summary;
    private final double[] primaryValues;
    private final double[] secondaryValues;
    private final double[] tertiaryValues;
    private final boolean exclusive;
    private final int originalChipId;
    private final long decomposeShards;
    private final long shopShardPrice;
    private final List<String> gradeDescriptions;

    TalentCode(String displayName, String icon, TalentCategory category, String summary,
               double[] primaryValues, double[] secondaryValues, double[] tertiaryValues,
               boolean exclusive, int originalChipId, long decomposeShards, long shopShardPrice,
               List<String> gradeDescriptions) {
        this.displayName = displayName;
        this.icon = icon;
        this.category = category;
        this.summary = summary;
        this.primaryValues = primaryValues;
        this.secondaryValues = secondaryValues;
        this.tertiaryValues = tertiaryValues;
        this.exclusive = exclusive;
        this.originalChipId = originalChipId;
        this.decomposeShards = decomposeShards;
        this.shopShardPrice = shopShardPrice;
        this.gradeDescriptions = gradeDescriptions;
    }

    private static final TalentCode[] SIGIL_POOL = Arrays.stream(values())
            .filter(c -> !c.exclusive)
            .toArray(TalentCode[]::new);

    /** Kỹ năng có thể xuất hiện trên Ấn Ký (bản gốc: 4 kỹ năng Độc quyền chỉ lĩnh hội bằng chip). */
    public static TalentCode[] sigilPool() {
        return SIGIL_POOL.clone();
    }

    /** Kỹ năng kế tiếp trong pool Ấn Ký (dùng khi cần một mã khác mã đang có). */
    public static TalentCode nextInSigilPool(TalentCode code) {
        for (int i = 0; i < SIGIL_POOL.length; i++) {
            if (SIGIL_POOL[i] == code) {
                return SIGIL_POOL[(i + 1) % SIGIL_POOL.length];
            }
        }
        return SIGIL_POOL[0];
    }

    /**
     * Kỹ năng 6109CCG trong TAB_Monster.u_SkillID → thiên phú (CC = chip 10009CC, G = cấp); null nếu không phải thiên phú.
     * Vật Liên chỉ cho đòn vật lý, Pháp Liên chỉ cho đòn ma pháp (TAB_Trigger {19,1} / {19,2}).
     */
    public static TalentCode ofMonsterSkill(long skillId, boolean magicDamage) {
        if (skillId / 1000L != 6109L) return null;
        int chip = 1000900 + (int) (skillId % 1000L / 10L);
        if (chip == 1000902 || chip == 1000903) return (chip == 1000903) == magicDamage ? ULT_RECAST : null;
        return Arrays.stream(values()).filter(c -> c.originalChipId == chip).findFirst().orElse(null);
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }

    public TalentCategory getCategory() {
        return category;
    }

    public String getSummary() {
        return summary;
    }

    public boolean isExclusive() {
        return exclusive;
    }

    public int getOriginalChipId() {
        return originalChipId;
    }

    /** Mảnh Ấn Ký khi phân giải 1 chip cấp I (bản gốc u_Decompose). */
    public long getDecomposeShards() {
        return decomposeShards;
    }

    /** Giá Mảnh Ấn Ký ở Tiệm Kỹ Năng; 0 = bản gốc không bán ở tiệm. */
    public long getShopShardPrice() {
        return shopShardPrice;
    }

    public boolean isSoldInShop() {
        return shopShardPrice > 0;
    }

    private static int idx(int grade) {
        return Math.max(0, Math.min(MAX_GRADE - 1, grade - 1));
    }

    public double getPrimaryValue(int grade) {
        return primaryValues[idx(grade)];
    }

    public double getSecondaryValue(int grade) {
        return secondaryValues[idx(grade)];
    }

    public double getTertiaryValue(int grade) {
        return tertiaryValues[idx(grade)];
    }

    public String getDescription(int grade) {
        return gradeDescriptions.get(idx(grade));
    }

    public List<String> getGradeDescriptions() {
        return gradeDescriptions;
    }

    public static String gradeLabel(int grade) {
        return switch (grade) {
            case 1 -> "Sơ cấp";
            case 2 -> "Trung cấp";
            case 3 -> "Cao cấp";
            case 4 -> "Siêu cấp";
            default -> "Sơ cấp";
        };
    }

    public static String gradeColor(int grade) {
        return switch (grade) {
            case 1 -> "#4ade80";
            case 2 -> "#38bdf8";
            case 3 -> "#c084fc";
            case 4 -> "#facc15";
            default -> "#94a3b8";
        };
    }
}
