package com.academy.arena.domain.enums;

public enum CombatPassiveType {
    BONUS_VS_DEBUFFED,       // +X% sát thương lên mục tiêu đang bị BURN / DEF_DOWN / STUN
    EXECUTE_FINISHER,        // +X% sát thương lên mục tiêu < 50% HP; hạ gục hồi 15% maxHp
    RAMPING_ATK_ON_CAST,     // Sau mỗi lần dùng KN chủ động, cộng dồn +X% Công đến hết trận (tối đa 5 tầng)
    START_ROUND_SELF_SHIELD, // Đầu mỗi lượt tự tạo Khiên = X% maxHp
    START_ROUND_TEAM_SHIELD, // Đầu mỗi lượt tạo Khiên = X% maxHp cho bản thân và đồng đội thấp HP nhất
    COUNTER_ATTACK,          // Khi bị đánh, 50% tỷ lệ phản công ngay lập tức gây X% Công
    POST_SKILL_HEAL_LOWEST,  // Sau khi dùng KN chủ động, hồi thêm X% Công HP cho đồng đội ít máu nhất
    START_ROUND_DAMAGE_GUARD // Đầu lượt bảo hộ 1-2 đồng đội hàng sau, hấp thu X% sát thương
}
