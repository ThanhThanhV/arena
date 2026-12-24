/**
 * Phần nhìn của tướng: ảnh, cách ra đòn, tên chiêu. Chỉ số và hiệu ứng nằm ở battle-core.
 * Thêm tướng: thêm một mục ở đây, id trùng với file trong battle-core.
 */
export interface HeroLook {
  title: string;
  /** Tên file trong assets/sprites, không có đuôi. */
  sprite: string;
  /** Áp sát rồi đánh, bắn đạn, hay làm phép tại chỗ. */
  attack: 'melee' | 'shoot' | 'spell';
  hit: 'slash' | 'burst' | 'nova';
  skills: Record<string, string>;
}

export const HERO_LOOKS: Record<string, HeroLook> = {
  rengo: { title: 'Võ sĩ nắm đấm lửa', sprite: 'cmb_rengo', attack: 'melee', hit: 'burst', skills: { fire_combo: 'Ba Đấm Lửa', quake_punch: 'Đấm Rung Đất', warming_up: 'Càng Đánh Càng Nóng' } },
  bram: { title: 'Đội trưởng búa sắt', sprite: 'cmb_bram', attack: 'melee', hit: 'burst', skills: { war_hammer: 'Búa Gọi Đòn', iron_wall: 'Hàng Rào Sắt', hit_back: 'Đánh Trả' } },
  aegis: { title: 'Robot khiên kính', sprite: 'sci_aegis', attack: 'melee', hit: 'nova', skills: { tow_hook: 'Móc Kéo', glass_dome: 'Vòm Kính', last_core: 'Lõi Dự Phòng' } },
  orion: { title: 'Người giữ đồng hồ cát', sprite: 'mag_orion', attack: 'spell', hit: 'nova', skills: { frozen_second: 'Giây Đóng Băng', hourglass_flip: 'Lật Đồng Hồ', head_start: 'Đi Trước Một Bước' } },
  sylvie: { title: 'Cô thuốc rừng', sprite: 'mag_sylvie', attack: 'spell', hit: 'nova', skills: { herb_wrap: 'Băng Lá Thuốc', forest_circle: 'Vòng Tay Rừng', second_bloom: 'Nở Lần Hai' } },
  nyx: { title: 'Sát thủ nọc độc', sprite: 'dem_nyx', attack: 'melee', hit: 'slash', skills: { venom_dash: 'Lướt Nọc', body_switch: 'Tráo Người', next_target: 'Người Tiếp Theo' } },
  seraphina: { title: 'Ca sĩ bình minh', sprite: 'div_seraphina', attack: 'spell', hit: 'nova', skills: { dawn_blessing: 'Nắng Sớm', morning_choir: 'Đồng Ca Sáng', warm_light: 'Ánh Ấm' } },
  kael: { title: 'Xạ thủ súng ray', sprite: 'sci_kael', attack: 'shoot', hit: 'nova', skills: { rail_shot: 'Đạn Xuyên Hàng', gravity_mine: 'Mìn Hút', overclock: 'Ép Xung' } },
  vex: { title: 'Kiếm sĩ sừng đỏ', sprite: 'dem_vex', attack: 'melee', hit: 'slash', skills: { blood_cross: 'Chém Chữ Thập', crimson_pool: 'Vũng Đỏ', second_cut: 'Nhát Thứ Hai' } },
  morvus: { title: 'Bóng ma xích sắt', sprite: 'dem_morvus', attack: 'spell', hit: 'burst', skills: { soul_chain: 'Xích Trói', nightmare: 'Ác Mộng', last_curse: 'Lời Nguyền Cuối' } },
};

export const skillName = (heroId: string, skill: string) => (skill === 'basic' ? 'Đánh thường' : HERO_LOOKS[heroId]?.skills[skill] ?? skill);
