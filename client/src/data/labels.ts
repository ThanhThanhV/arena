/** Màu và chữ hiển thị cho hệ, vai trò, buff, debuff. */
export const ELEMENTS: Record<string, { name: string; color: number }> = {
  FIRE: { name: 'Lửa', color: 0xff7a45 },
  WATER: { name: 'Nước', color: 0x4fb4ff },
  WOOD: { name: 'Cây', color: 0x6fd66b },
  LIGHT: { name: 'Ánh Sáng', color: 0xffd75e },
  DARK: { name: 'Bóng Tối', color: 0xc07bff },
};
export const hex = (color: number) => '#' + color.toString(16).padStart(6, '0');
export const ROLES: Record<string, string> = { TANK: 'Đỡ đòn', DAMAGE: 'Sát thương', SUPPORT: 'Hỗ trợ', CONTROL: 'Khống chế' };

export const BUFF_COLOR = 0x2f9e6b;
export const DEBUFF_COLOR = 0xc2455c;
/** Chữ trên ô buff nhỏ trên đầu tướng, tối đa 4 ký tự. Loại chưa khai báo thì lấy 2 chữ đầu của tên. */
export const STATUS_ICONS: Record<string, string> = {
  ATK_UP: 'C+', DEF_UP: 'T+', SPD_UP: 'N+', CRIT_UP: 'B+', CRIT_DMG_UP: 'S+', HIT_UP: 'X+', RES_UP: 'K+',
  MIGHT: 'M+', GUARD: 'G+', MEND_UP: 'H+', DRAIN: 'Hút', THORNS: 'Gai', MOMENTUM: 'Đà', KINSHIP: 'Kề',
  REGEN: 'Hồi', BRACE: 'Cọc', IMMUNITY: 'Miễ', STEALTH: 'Ẩn', UNDYING: 'Bất',
  ATK_DOWN: 'C-', DEF_DOWN: 'T-', SPD_DOWN: 'N-', CRIT_DOWN: 'B-', HIT_DOWN: 'X-', RES_DOWN: 'K-',
  WEAKEN: 'M-', VULNERABLE: 'G-', HEAL_BLOCK: 'H-', ISOLATED: 'Cô',
  BURN: 'Lửa', POISON: 'Độc', BLEED: 'Máu', TIME_BOMB: 'Bom',
  STUN: 'Cho', FREEZE: 'Băng', SILENCE: 'Câm', TAUNT: 'Khi', SEAL: 'Ấn', DOOM: 'Tuy',
};
export const MOVES: Record<string, string> = {
  PUSH: 'Đẩy lùi', PULL: 'Kéo lên', SWAP: 'Đổi chỗ', GATHER: 'Gom lại', FLIP_ROWS: 'Đảo hàng', SHUFFLE: 'Xáo trộn',
};
/** Loại đủ quan trọng để hiện chữ to khi vừa dính; các loại khác chỉ hiện ô nhỏ. */
export const LOUD_STATUSES = new Set(['STUN', 'FREEZE', 'SILENCE', 'TAUNT', 'SEAL', 'DOOM', 'TIME_BOMB', 'UNDYING', 'IMMUNITY', 'STEALTH']);
