// battle/shared.js — Hằng số & hàm tiện ích dùng chung cho BattleCanvasRenderer (icon trạng thái, profile hoạt ảnh, easing)


const SMOOTH_MOTION_HEROES = new Set(['DIV_GILGAMESH', 'DIV_TOHKA', 'DIV_THOR']);
// Continuous high-continuity keyframe motion tracks for Gilgamesh & Tohka:
// - Idle: 20-phase continuous cycle (handled in idle-animator.js smooth20)
// - Basic Attack: 8 continuous interpolated frames
// - KN1: 24 continuous interpolated frames
// - KN3: 40 continuous interpolated frames
// - Move / Hit / Death: unchanged
const SMOOTH_ACTION_TRACKS = {
    DIV_GILGAMESH: {
        basic: {
            totalFrames: 8,
            keys: [
                { f: 0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 },
                { f: 1.4, pose:  5, lean: -0.04, sx: 1.02, sy: 0.98, glow: 0.50, wind: 1.25, dir: -1 },
                { f: 2.6, pose:  5, lean: -0.05, sx: 0.99, sy: 1.03, glow: 0.88, wind: 1.45, dir:  0 },
                { f: 3.6, pose:  6, lean:  0.06, sx: 1.04, sy: 0.97, glow: 1.00, wind: 1.75, dir:  1 },
                { f: 5.0, pose:  7, lean:  0.03, sx: 1.01, sy: 0.99, glow: 0.45, wind: 1.35, dir:  1 },
                { f: 6.4, pose: 10, lean:  0.01, sx: 1.00, sy: 1.00, glow: 0.14, wind: 1.00, dir:  0 },
                { f: 8.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        },
        kn1: {
            totalFrames: 24,
            keys: [
                { f:  0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.90, dir:  0 },
                { f:  3.0, pose:  5, lean: -0.03, sx: 1.02, sy: 0.98, glow: 0.55, wind: 1.35, dir: -1 },
                { f:  5.5, pose:  5, lean: -0.04, sx: 0.99, sy: 1.03, glow: 0.82, wind: 1.55, dir:  0 },
                { f:  7.5, pose:  6, lean:  0.04, sx: 1.04, sy: 1.03, glow: 0.96, wind: 1.85, dir:  1 },
                { f: 11.0, pose:  6, lean:  0.05, sx: 1.02, sy: 1.02, glow: 0.90, wind: 1.95, dir:  0 },
                { f: 14.5, pose:  6, lean:  0.04, sx: 1.03, sy: 1.02, glow: 0.86, wind: 1.80, dir:  0 },
                { f: 17.5, pose:  7, lean:  0.02, sx: 1.01, sy: 1.00, glow: 0.52, wind: 1.40, dir: -1 },
                { f: 20.5, pose: 10, lean:  0.01, sx: 1.00, sy: 1.00, glow: 0.18, wind: 1.05, dir:  0 },
                { f: 24.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        },
        kn3: {
            totalFrames: 40,
            keys: [
                { f:  0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.05, wind: 0.90, dir:  0 },
                { f:  3.0, pose:  4, lean:  0.03, sx: 0.98, sy: 1.03, glow: 0.52, wind: 1.50, dir:  1 },
                { f:  7.0, pose:  8, lean:  0.05, sx: 0.99, sy: 1.02, glow: 0.86, wind: 1.85, dir:  1 },
                { f: 10.0, pose:  9, lean:  0.06, sx: 1.02, sy: 1.02, glow: 1.00, wind: 2.10, dir:  1 },
                { f: 16.0, pose:  9, lean:  0.05, sx: 1.01, sy: 1.01, glow: 0.96, wind: 2.25, dir:  0 },
                { f: 22.0, pose:  9, lean:  0.06, sx: 1.02, sy: 1.01, glow: 0.98, wind: 2.20, dir:  0 },
                { f: 28.0, pose:  9, lean:  0.05, sx: 1.01, sy: 1.01, glow: 0.92, wind: 2.00, dir:  0 },
                { f: 31.5, pose:  7, lean:  0.02, sx: 1.00, sy: 1.01, glow: 0.55, wind: 1.55, dir: -1 },
                { f: 35.5, pose: 10, lean:  0.00, sx: 1.03, sy: 0.97, glow: 0.18, wind: 1.15, dir:  0 },
                { f: 40.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        }
    },
    DIV_TOHKA: {
        basic: {
            totalFrames: 8,
            keys: [
                { f: 0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 },
                { f: 1.1, pose:  2, lean: -0.05, sx: 1.04, sy: 0.95, glow: 0.28, wind: 1.15, dir: -1 },
                { f: 2.4, pose:  3, lean:  0.10, sx: 1.02, sy: 0.98, glow: 0.45, wind: 1.85, dir:  1 },
                { f: 3.3, pose:  5, lean: -0.04, sx: 0.98, sy: 1.03, glow: 0.72, wind: 1.55, dir:  1 },
                { f: 4.1, pose:  6, lean:  0.09, sx: 1.05, sy: 0.96, glow: 0.88, wind: 1.90, dir:  1 },
                { f: 5.2, pose:  7, lean:  0.04, sx: 1.01, sy: 0.99, glow: 0.35, wind: 1.45, dir:  1 },
                { f: 6.4, pose:  3, lean: -0.07, sx: 1.01, sy: 0.99, glow: 0.12, wind: 1.65, dir: -1 },
                { f: 7.3, pose: 10, lean:  0.00, sx: 1.03, sy: 0.97, glow: 0.04, wind: 1.05, dir:  0 },
                { f: 8.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        },
        kn1: {
            totalFrames: 24,
            keys: [
                { f:  0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.05, wind: 0.90, dir:  0 },
                { f:  2.2, pose:  2, lean: -0.05, sx: 1.04, sy: 0.95, glow: 0.48, wind: 1.35, dir: -1 },
                { f:  4.4, pose:  3, lean:  0.12, sx: 1.03, sy: 0.97, glow: 0.78, wind: 2.00, dir:  1 },
                { f:  6.0, pose:  4, lean:  0.08, sx: 0.98, sy: 1.03, glow: 0.92, wind: 2.10, dir:  1 },
                { f: 14.2, pose:  8, lean:  0.06, sx: 1.00, sy: 1.02, glow: 0.95, wind: 2.05, dir:  1 },
                { f: 16.4, pose:  9, lean:  0.03, sx: 1.05, sy: 0.94, glow: 0.75, wind: 1.70, dir:  0 },
                { f: 19.2, pose:  3, lean: -0.06, sx: 1.01, sy: 0.99, glow: 0.25, wind: 1.55, dir: -1 },
                { f: 21.8, pose: 10, lean:  0.00, sx: 1.03, sy: 0.97, glow: 0.08, wind: 1.05, dir:  0 },
                { f: 24.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        },
        kn3: {
            totalFrames: 40,
            keys: [
                { f:  0.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.08, wind: 0.90, dir:  0 },
                { f:  2.8, pose:  2, lean: -0.04, sx: 1.04, sy: 0.95, glow: 0.45, wind: 1.25, dir: -1 },
                { f:  6.5, pose:  4, lean: -0.07, sx: 0.99, sy: 1.02, glow: 0.72, wind: 1.85, dir:  1 },
                { f: 11.5, pose:  5, lean: -0.09, sx: 0.99, sy: 1.03, glow: 0.96, wind: 2.05, dir:  0 },
                { f: 17.5, pose:  5, lean: -0.10, sx: 1.00, sy: 1.02, glow: 1.00, wind: 2.15, dir:  0 },
                { f: 20.5, pose:  8, lean:  0.11, sx: 1.03, sy: 0.99, glow: 0.94, wind: 2.25, dir:  1 },
                { f: 29.0, pose:  8, lean:  0.06, sx: 1.00, sy: 1.00, glow: 0.42, wind: 1.85, dir: -1 },
                { f: 34.5, pose: 10, lean:  0.00, sx: 1.04, sy: 0.96, glow: 0.10, wind: 1.25, dir:  0 },
                { f: 40.0, pose: -1, lean:  0.00, sx: 1.00, sy: 1.00, glow: 0.00, wind: 0.85, dir:  0 }
            ]
        }
    }
};
const STATUS_ICONS = {
    ATK_UP: '⬆️',
    DEF_UP: '🛡️',
    SPD_UP: '💨',
    CRIT_UP: '💥',
    SHIELD: '🔰',
    TAUNT: '🎯',
    IMMUNITY: '✨',
    STUN: '⚡',
    FREEZE: '❄️',
    SILENCE: '🔇',
    BURN: '🔥',
    BLEED: '🩸',
    POISON: '☠️',
    DEF_DOWN: '💔',
    ATK_DOWN: '⬇️',
    SPD_DOWN: '🐌',
    HEAL_BLOCK: '🚫',
    PROVOKED: '📢',
    HEAL_REDUCE: '🥀'
};
const ROLE_ICONS = {
    TANK: '🛡️',
    DPS: '⚔️',
    CONTROL: '🌀',
    SUPPORT: '✨'
};
const FACTION_ICONS = {
    SCIENCE: '⚙️',
    MAGIC: '✦',
    COMBAT: '✊',
    DEMON: '👁️',
    DIVINE: '☀️',
    CHAOS: '🌀'
};
const BUFF_STATUS_SET = new Set(['ATK_UP', 'DEF_UP', 'SPD_UP', 'CRIT_UP', 'SHIELD', 'TAUNT', 'IMMUNITY']);
const HERO_ANIM_PROFILES = {
    SCI_KAEL:      { style: 'RANGED', basicAnim: 'railbolt',      ultVfx: 'LASER_BEAM',       color: '#38bdf8' },
    SCI_AEGIS:     { style: 'MELEE',  basicAnim: 'shield_bash',   ultVfx: 'FORTRESS_SLAM',    color: '#38bdf8' },
    SCI_NOVA:      { style: 'RANGED', basicAnim: 'nano_beam',     ultVfx: 'NANO_HEAL',        color: '#22d3ee' },
    MAG_LYRA:      { style: 'RANGED', basicAnim: 'shooting_star', ultVfx: 'METEOR_RAIN',      color: '#e879f9' },
    MAG_ORION:     { style: 'RANGED', basicAnim: 'rune_disc',     ultVfx: 'TIME_PRISON',      color: '#c084fc' },
    MAG_SYLVIE:    { style: 'RANGED', basicAnim: 'vine_whip',     ultVfx: 'FOREST_HEAL',      color: '#4ade80' },
    CMB_RENGO:     { style: 'MELEE',  basicAnim: 'flame_combo',   ultVfx: 'FIST_BARRAGE',     color: '#fb923c' },
    CMB_BRAM:      { style: 'MELEE',  basicAnim: 'hammer_smash',  ultVfx: 'FORTRESS_SLAM',    color: '#f97316' },
    CMB_KIRA:      { style: 'MELEE',  basicAnim: 'wind_slash',    ultVfx: 'BLADE_WAVE',       color: '#fde047' },
    DEM_VEX:       { style: 'MELEE',  basicAnim: 'blood_cleave',  ultVfx: 'HELLFIRE',         color: '#ef4444' },
    DEM_MORVUS:    { style: 'RANGED', basicAnim: 'shadow_chain',  ultVfx: 'NIGHTMARE_CHAINS', color: '#f87171' },
    DEM_NYX:       { style: 'BLINK',  basicAnim: 'venom_x',       ultVfx: 'SHADOW_BLINK',     color: '#f43f5e' },
    DIV_SERAPHINA: { style: 'RANGED', basicAnim: 'light_lance',        ultVfx: 'HOLY_BLESSING',            color: '#fef08a' },
    DIV_SOLARION:  { style: 'MELEE',  basicAnim: 'sun_spear',          ultVfx: 'FORTRESS_SLAM',            color: '#facc15' },
    DIV_AURORA:    { style: 'RANGED', basicAnim: 'mini_thunder',       ultVfx: 'LIGHTNING_STRIKE',         color: '#facc15' },
    DIV_TOHKA:     { style: 'MELEE',  basicAnim: 'astral_greatsword',  ultVfx: 'CELESTIAL_GREATSWORD_FALL', color: '#facc15' },
    DIV_GILGAMESH: { style: 'RANGED', basicAnim: 'gate_weapon',        ultVfx: 'GATE_OF_BABYLON',           color: '#f59e0b' },
    DIV_THOR:      { style: 'MELEE',  basicAnim: 'thor_hammer',        ultVfx: 'THOR_GEIRROD',              color: '#fde047' }
};
const FRAME_SCALE_OVERRIDES = {};
const FRAME_ANCHOR_X_OVERRIDES = {};
// Fine visual body-proportion normalization for bare-headed / compact-framing sprites
const HERO_BODY_SCALE_OVERRIDES = {
    cmb_rengo: 0.90,
    div_thor: 1.12
};
function clamp(v, min, max) {
    return Math.max(min, Math.min(max, v));
}
function lerp(a, b, t) {
    return a + (b - a) * t;
}
function smoothstep(t) {
    const p = clamp(t, 0, 1);
    return p * p * (3 - 2 * p);
}
function easeOutCubic(t) {
    const p = clamp(t, 0, 1);
    return 1 - Math.pow(1 - p, 3);
}
function easeInOutQuad(t) {
    const p = clamp(t, 0, 1);
    return p < 0.5 ? 2 * p * p : 1 - Math.pow(-2 * p + 2, 2) / 2;
}
function easeInQuad(t) {
    const p = clamp(t, 0, 1);
    return p * p;
}
function waveProgressCurve(t) {
    const p = clamp(t, 0, 1);
    return p * (1.32 - 0.32 * p);
}
function invWaveProgressCurve(frac) {
    const f = clamp(frac, 0, 1);
    return clamp((1.32 - Math.sqrt(Math.max(0, 1.32 * 1.32 - 1.28 * f))) / 0.64, 0, 1);
}

export {
    SMOOTH_MOTION_HEROES, SMOOTH_ACTION_TRACKS, STATUS_ICONS, ROLE_ICONS, FACTION_ICONS, BUFF_STATUS_SET, HERO_ANIM_PROFILES, FRAME_SCALE_OVERRIDES, FRAME_ANCHOR_X_OVERRIDES, HERO_BODY_SCALE_OVERRIDES, clamp, lerp, smoothstep, easeOutCubic, easeInOutQuad, easeInQuad, waveProgressCurve, invWaveProgressCurve
};
