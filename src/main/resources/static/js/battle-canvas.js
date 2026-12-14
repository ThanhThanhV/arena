import { drawSilkyIdle, drawSmoothInterpolatedPose } from './idle-animator.js?v=hvbv123';

const SMOOTH_MOTION_HEROES = new Set(['DIV_GILGAMESH', 'DIV_TOHKA']);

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
    HEAL_BLOCK: '🚫'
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
    DIVINE: '☀️'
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
    DIV_GILGAMESH: { style: 'RANGED', basicAnim: 'gate_weapon',        ultVfx: 'GATE_OF_BABYLON',           color: '#f59e0b' }
};

const FRAME_SCALE_OVERRIDES = {};

const FRAME_ANCHOR_X_OVERRIDES = {};

// Fine visual body-proportion normalization for bare-headed / compact-framing sprites
const HERO_BODY_SCALE_OVERRIDES = {
    cmb_rengo: 0.90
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

export class BattleCanvasRenderer {
    constructor(canvas, assetLoader, callbacks = {}) {
        this.canvas = canvas;
        this.ctx = canvas.getContext('2d');
        this.assetLoader = assetLoader;
        this.callbacks = callbacks;

        this.logicalWidth = callbacks.logicalWidth || 480;
        this.logicalHeight = callbacks.logicalHeight || 700;
        this.currentRound = 1;
        this.playerArtifactInfo = null;
        this.playerDuelDiskInfo = null;
        this.totalSummary = null;
        this.previewMode = !!callbacks.previewMode;
        this.suppressHudRelics = !!callbacks.suppressHudRelics;
        this._setupHiDpi();

        this.speedMultiplier = 1;
        this.basePlaybackScale = 0.58;
        this.units = new Map();
        this.events = [];
        this.eventIndex = 0;
        this.appliedEventIndices = new Set();
        this.loggedEventIndices = new Set();

        this.running = false;
        this.finished = false;
        this.completeDispatched = false;
        this.report = null;

        this.activeAction = null;
        this.activeWait = 0;
        this.introTimer = 0;
        this.introDuration = 0.54;
        this.hitstopTime = 0;
        this.dimAlpha = 0;
        this.targetDimAlpha = 0;
        this.victoryMode = null;
        this.impactFlash = null;
        this.lastFrameTime = 0;
        this.rafId = null;
        this.completeTimerId = null;

        this.cam = {
            x: this.logicalWidth / 2,
            y: this.logicalHeight / 2,
            zoom: 1,
            targetX: this.logicalWidth / 2,
            targetY: this.logicalHeight / 2,
            targetZoom: 1,
            shakeX: 0,
            shakeY: 0,
            shakeVx: 0,
            shakeVy: 0
        };

        this._tintCanvas = document.createElement('canvas');
        this._tintCanvas.width = 256;
        this._tintCanvas.height = 256;
        this._tintCtx = this._tintCanvas.getContext('2d');
        this._measureCanvas = document.createElement('canvas');
        this._measureCanvas.width = 256;
        this._measureCanvas.height = 256;
        this._measureCtx = this._measureCanvas.getContext('2d', { willReadFrequently: true });
        this._glowCache = new Map();
        this._frameMetricsCache = new Map();
        this._silhouetteCache = new Map();

        // VFX & Decal Pools
        this.particles = [];
        this.floatingTexts = [];
        this.projectiles = [];
        this.shockwaves = [];
        this.slashes = [];
        this.slashLines = [];
        this.plantedSwords = [];
        this.afterimages = [];
        this.beams = [];
        this.meteors = [];
        this.lightnings = [];
        this.pillars = [];
        this.rings = [];
        this.skyRunes = [];
        this.vfxStamps = [];
        this.groundDecals = [];
        this.ultimateBanner = null;
        this.skillShowcase = null;
        this.roundBanner = null;

        this.ambientMotes = Array.from({ length: 18 }, (_, i) => ({
            x: (i * 53 + 17) % this.logicalWidth,
            y: (i * 79 + 31) % this.logicalHeight,
            vx: ((i % 3) - 1) * 6 + 3,
            vy: -7 - (i % 4) * 3,
            r: 1.2 + (i % 3) * 0.7,
            alpha: 0.16 + (i % 4) * 0.07
        }));
    }

    _getColoredGlow(color) {
        const key = color || '#ffffff';
        if (this._glowCache.has(key)) return this._glowCache.get(key);
        const c = document.createElement('canvas');
        c.width = 64;
        c.height = 64;
        const gctx = c.getContext('2d');
        const grad = gctx.createRadialGradient(32, 32, 0, 32, 32, 32);
        grad.addColorStop(0, '#ffffff');
        grad.addColorStop(0.28, key);
        grad.addColorStop(0.65, key + '66');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        gctx.fillStyle = grad;
        gctx.fillRect(0, 0, 64, 64);
        this._glowCache.set(key, c);
        return c;
    }

    _drawGlow(ctx, x, y, radius, color, alpha = 1) {
        if (alpha <= 0.01 || radius <= 0.5) return;
        let tex;
        try {
            tex = this._getColoredGlow(color);
        } catch {
            return;
        }
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        ctx.globalAlpha = clamp(alpha, 0, 1);
        ctx.drawImage(tex, x - radius, y - radius, radius * 2, radius * 2);
        ctx.restore();
    }

    _getSheetFrameCount(assetKey) {
        const sheet = this.assetLoader.getHeroSheet(assetKey);
        if (!sheet) return 0;
        const totalW = sheet.naturalWidth || sheet.width || 0;
        const totalH = sheet.naturalHeight || sheet.height || 0;
        if (!totalW || !totalH) return 4;
        return Math.max(4, Math.round(totalW / totalH));
    }

    _is12FrameUnit(u) {
        return !!(u && this._getSheetFrameCount(u.assetKey) >= 12);
    }

    _getHurtFrame(u) {
        return this._is12FrameUnit(u) ? 11 : 3;
    }

    _getPoseFrameRect(assetKey, frameIdx) {
        if (frameIdx < 0) {
            const idleSheet = this.assetLoader.getHeroIdleSheet?.(assetKey);
            if (idleSheet) {
                const tw = idleSheet.naturalWidth || idleSheet.width || 0;
                const th = idleSheet.naturalHeight || idleSheet.height || 0;
                const cnt = th > 0 ? Math.max(1, Math.round(tw / th)) : 1;
                return { img: idleSheet, sx: 0, sy: 0, sw: tw / cnt, sh: th };
            }
            const base = this.assetLoader.getHeroSprite(assetKey);
            if (base) {
                return { img: base, sx: 0, sy: 0, sw: base.naturalWidth || base.width || 256, sh: base.naturalHeight || base.height || 256 };
            }
            return null;
        }
        const sheet = this.assetLoader.getHeroSheet(assetKey);
        const frameCount = sheet ? this._getSheetFrameCount(assetKey) : 0;
        if (sheet && frameCount > 0) {
            const clamped = clamp(Math.round(frameIdx), 0, frameCount - 1);
            const tw = sheet.naturalWidth || sheet.width || (frameCount * 256);
            const th = sheet.naturalHeight || sheet.height || 256;
            const fw = tw / frameCount;
            return { img: sheet, sx: clamped * fw, sy: 0, sw: fw, sh: th };
        }
        return this._getPoseFrameRect(assetKey, -1);
    }

    _applySmoothTrack(actor, actionType, t, dur, dir) {
        const heroTracks = SMOOTH_ACTION_TRACKS[actor.templateCode];
        const track = heroTracks ? heroTracks[actionType] : null;
        if (!track || !track.keys || track.keys.length < 2) {
            actor.smoothPose = null;
            return false;
        }
        const prog = clamp(t / Math.max(0.01, dur), 0, 1);
        const f = prog * track.totalFrames;
        const keys = track.keys;
        let k0 = keys[0];
        let k1 = keys[keys.length - 1];
        for (let i = 0; i < keys.length - 1; i++) {
            if (f >= keys[i].f && f <= keys[i + 1].f) {
                k0 = keys[i];
                k1 = keys[i + 1];
                break;
            }
        }
        const span = Math.max(0.0001, k1.f - k0.f);
        const localT = smoothstep(clamp((f - k0.f) / span, 0, 1));
        actor.sheetFrame = localT < 0.5 ? k0.pose : k1.pose;
        actor.lean = dir * lerp(k0.lean, k1.lean, localT);
        actor.scaleX = lerp(k0.sx, k1.sx, localT);
        actor.scaleY = lerp(k0.sy, k1.sy, localT);
        actor.castGlow = lerp(k0.glow, k1.glow, localT);
        actor.smoothPose = {
            frameA: k0.pose,
            frameB: k1.pose,
            blend: localT,
            windAmp: lerp(k0.wind, k1.wind, localT),
            motionDir: dir * (k1.dir || 0)
        };
        actor.actionClip = { type: actionType, tNorm: prog };
        return true;
    }

    _getUnitFrameDrawSpec(u, timeSec = null) {
        const idleSheet = this.assetLoader.getHeroIdleSheet?.(u.assetKey);
        const isTrueIdle = u.currentHp > 0 && u.animState === 'IDLE' && (u.sheetFrame ?? -1) < 0 && (u.hurtTimer || 0) <= 0;
        if (isTrueIdle && idleSheet) {
            const totalW = idleSheet.naturalWidth || idleSheet.width || 0;
            const totalH = idleSheet.naturalHeight || idleSheet.height || 0;
            const idleCount = totalH > 0 ? Math.max(1, Math.round(totalW / totalH)) : 0;
            if (idleCount >= 6) {
                const fw = totalW / idleCount;
                return {
                    img: idleSheet,
                    sx: 0,
                    sy: 0,
                    sw: fw,
                    sh: totalH,
                    frameIndex: 0,
                    frameCount: idleCount,
                    isIdleSheet: true
                };
            }
        }

        const sheet = this.assetLoader.getHeroSheet(u.assetKey);
        const frameCount = sheet ? this._getSheetFrameCount(u.assetKey) : 0;
        if (sheet && frameCount >= 4) {
            let frameIdx = u.sheetFrame ?? -1;
            if (frameCount >= 12 && frameIdx < 0) {
                if (u.currentHp <= 0) {
                    frameIdx = 11;
                } else {
                    // Use rock-solid Frame 0 anchored at boots, animated continuously at 60 FPS in _drawSpriteUnit
                    frameIdx = 0;
                }
            }
            if (frameIdx >= 0 && frameIdx < frameCount) {
                const totalW = sheet.naturalWidth || sheet.width || (frameCount * 256);
                const totalH = sheet.naturalHeight || sheet.height || 256;
                const fw = totalW / frameCount;
                return {
                    img: sheet,
                    sx: frameIdx * fw,
                    sy: 0,
                    sw: fw,
                    sh: totalH,
                    frameIndex: frameIdx,
                    frameCount
                };
            }
        }
        const base = this.assetLoader.getHeroSprite(u.assetKey);
        if (!base) return null;
        return {
            img: base,
            sx: 0,
            sy: 0,
            sw: base.naturalWidth || base.width || 256,
            sh: base.naturalHeight || base.height || 256,
            frameIndex: -1,
            frameCount: 0
        };
    }

    _getTintedFrameSilhouette(frameSpec, color, cacheKey = null) {
        if (cacheKey && this._silhouetteCache.has(cacheKey)) {
            return this._silhouetteCache.get(cacheKey);
        }
        const rawW = Math.max(1, Math.round(frameSpec.sw));
        const rawH = Math.max(1, Math.round(frameSpec.sh));
        if (cacheKey) {
            const w = Math.min(160, rawW);
            const h = Math.min(160, rawH);
            const c = document.createElement('canvas');
            c.width = w;
            c.height = h;
            const cctx = c.getContext('2d');
            cctx.clearRect(0, 0, w, h);
            cctx.globalCompositeOperation = 'source-over';
            cctx.drawImage(frameSpec.img, frameSpec.sx, frameSpec.sy, frameSpec.sw, frameSpec.sh, 0, 0, w, h);
            cctx.globalCompositeOperation = 'source-in';
            cctx.fillStyle = color || '#ffffff';
            cctx.fillRect(0, 0, w, h);
            cctx.globalCompositeOperation = 'source-over';
            const baked = { img: c, sx: 0, sy: 0, sw: w, sh: h };
            if (this._silhouetteCache.size > 240) {
                this._silhouetteCache.clear();
            }
            this._silhouetteCache.set(cacheKey, baked);
            return baked;
        }
        if (this._tintCanvas.width !== rawW || this._tintCanvas.height !== rawH) {
            this._tintCanvas.width = rawW;
            this._tintCanvas.height = rawH;
        }
        const tctx = this._tintCtx;
        tctx.clearRect(0, 0, rawW, rawH);
        tctx.globalCompositeOperation = 'source-over';
        tctx.drawImage(frameSpec.img, frameSpec.sx, frameSpec.sy, frameSpec.sw, frameSpec.sh, 0, 0, rawW, rawH);
        tctx.globalCompositeOperation = 'source-in';
        tctx.fillStyle = color || '#ffffff';
        tctx.fillRect(0, 0, rawW, rawH);
        tctx.globalCompositeOperation = 'source-over';
        return { img: this._tintCanvas, sx: 0, sy: 0, sw: rawW, sh: rawH };
    }

    _measureFrameMetrics(frameSpec) {
        const w = Math.max(1, Math.round(frameSpec.sw));
        const h = Math.max(1, Math.round(frameSpec.sh));
        if (this._measureCanvas.width !== w || this._measureCanvas.height !== h) {
            this._measureCanvas.width = w;
            this._measureCanvas.height = h;
        }
        const mctx = this._measureCtx;
        mctx.clearRect(0, 0, w, h);
        mctx.globalCompositeOperation = 'source-over';
        mctx.drawImage(frameSpec.img, frameSpec.sx, frameSpec.sy, frameSpec.sw, frameSpec.sh, 0, 0, w, h);
        const data = mctx.getImageData(0, 0, w, h).data;
        let minY = h;
        let maxY = -1;
        for (let y = 0; y < h; y++) {
            const rowOffset = y * w * 4 + 3;
            for (let x = 0; x < w; x++) {
                if (data[rowOffset + x * 4] > 20) {
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }
        if (maxY < minY) {
            return { contentH: h, bottomPadRatio: 0 };
        }
        return {
            contentH: Math.max(1, maxY - minY + 1),
            bottomPadRatio: (h - 1 - maxY) / Math.max(1, h)
        };
    }

    _getFrameVisualSpec(assetKey, sheetFrame, frameSpec) {
        const frameCount = frameSpec?.frameCount || this._getSheetFrameCount(assetKey) || 4;
        const safeFrame = (sheetFrame >= 0 && sheetFrame < frameCount) ? sheetFrame : -1;
        if (frameSpec?.isIdleSheet) {
            return {
                scale: 1.32,
                bottomPadRatio: 12 / 256,
                contentH: 178,
                anchorXRatio: 0.5
            };
        }
        if (frameSpec?.isActionSheet && assetKey === 'div_gilgamesh') {
            return {
                scale: 1.44,
                bottomPadRatio: 12 / 256,
                contentH: 178,
                anchorXRatio: 0.5
            };
        }
        if (frameSpec?.isActionSheet && assetKey === 'div_tohka') {
            return {
                scale: 1.32,
                bottomPadRatio: 12 / 256,
                contentH: 178,
                anchorXRatio: 0.5
            };
        }
        // Pre-normalized 12-frame high-precision sheets already share identical body height, foot baseline & center X
        if (frameCount >= 12 && safeFrame >= 0) {
            return {
                scale: 1.32,
                bottomPadRatio: safeFrame === 8 ? 0.02 : (12 / 256),
                contentH: 178,
                anchorXRatio: 0.5
            };
        }
        const key = `${assetKey || 'unknown'}:${safeFrame}`;
        const anchorXRatio = Object.prototype.hasOwnProperty.call(FRAME_ANCHOR_X_OVERRIDES, key)
            ? FRAME_ANCHOR_X_OVERRIDES[key]
            : 0.5;
        if (this._frameMetricsCache.has(key)) {
            return this._frameMetricsCache.get(key);
        }
        const imgReady = frameSpec?.img && (frameSpec.img.naturalWidth || frameSpec.img.width) > 0;
        if (!imgReady) {
            return { scale: 1, bottomPadRatio: 0, contentH: 240, anchorXRatio };
        }
        try {
            const idleKey = `${assetKey || 'unknown'}:-1`;
            let idleSpec = this._frameMetricsCache.get(idleKey);
            if (!idleSpec) {
                const base = this.assetLoader.getHeroSprite(assetKey);
                if (base && (base.naturalWidth || base.width) > 0) {
                    const baseM = this._measureFrameMetrics({
                        img: base,
                        sx: 0,
                        sy: 0,
                        sw: base.naturalWidth || base.width,
                        sh: base.naturalHeight || base.height
                    });
                    const idleAnchor = Object.prototype.hasOwnProperty.call(FRAME_ANCHOR_X_OVERRIDES, idleKey)
                        ? FRAME_ANCHOR_X_OVERRIDES[idleKey]
                        : 0.5;
                    idleSpec = { scale: 1, bottomPadRatio: baseM.bottomPadRatio, contentH: baseM.contentH, anchorXRatio: idleAnchor };
                    this._frameMetricsCache.set(idleKey, idleSpec);
                }
            }
            if (safeFrame === -1) {
                if (idleSpec) return idleSpec;
                const selfM = this._measureFrameMetrics(frameSpec);
                const res = { scale: 1, bottomPadRatio: selfM.bottomPadRatio, contentH: selfM.contentH, anchorXRatio };
                this._frameMetricsCache.set(key, res);
                return res;
            }
            const m = this._measureFrameMetrics(frameSpec);
            const scale = Object.prototype.hasOwnProperty.call(FRAME_SCALE_OVERRIDES, key)
                ? FRAME_SCALE_OVERRIDES[key]
                : (idleSpec ? clamp(idleSpec.contentH / Math.max(1, m.contentH), 0.96, 1.35) : 1);
            const res = { scale, bottomPadRatio: m.bottomPadRatio, contentH: m.contentH, anchorXRatio };
            this._frameMetricsCache.set(key, res);
            return res;
        } catch {
            return { scale: 1, bottomPadRatio: 0, contentH: 240, anchorXRatio };
        }
    }

    _addCameraImpulse(ix, iy) {
        this.cam.shakeVx += ix;
        this.cam.shakeVy += iy;
    }

    _resetCamera() {
        this.cam.x = this.logicalWidth / 2;
        this.cam.y = this.logicalHeight / 2;
        this.cam.targetX = this.logicalWidth / 2;
        this.cam.targetY = this.logicalHeight / 2;
        this.cam.zoom = 1;
        this.cam.targetZoom = 1;
        this.cam.shakeX = 0;
        this.cam.shakeY = 0;
        this.cam.shakeVx = 0;
        this.cam.shakeVy = 0;
    }

    _focusCameraOn(x, y, zoom) {
        const w = this.logicalWidth;
        const h = this.logicalHeight;
        const z = clamp(zoom, 1, 1.18);
        const minX = w / (2 * z);
        const maxX = w - w / (2 * z);
        const minY = h / (2 * z);
        const maxY = h - h / (2 * z);
        this.cam.targetZoom = z;
        this.cam.targetX = clamp(lerp(w / 2, x, 0.40), minX, maxX);
        this.cam.targetY = clamp(lerp(h / 2, y, 0.40), minY, maxY);
    }

    _getHeroProfile(u) {
        if (u && u.templateCode && HERO_ANIM_PROFILES[u.templateCode]) {
            return HERO_ANIM_PROFILES[u.templateCode];
        }
        if (u?.role === 'TANK') {
            return { style: 'MELEE', basicAnim: 'shield_bash', ultVfx: 'FORTRESS_SLAM', color: u.accentColor || u.factionColor || '#38bdf8' };
        }
        if (u?.role === 'SUPPORT') {
            return { style: 'RANGED', basicAnim: 'light_lance', ultVfx: 'HOLY_BLESSING', color: u.accentColor || u.factionColor || '#4ade80' };
        }
        if (u?.faction === 'MAGIC' || u?.faction === 'SCIENCE' || u?.faction === 'DIVINE') {
            return { style: 'RANGED', basicAnim: 'railbolt', ultVfx: 'LASER_BEAM', color: u.accentColor || u.factionColor || '#38bdf8' };
        }
        return { style: 'MELEE', basicAnim: 'wind_slash', ultVfx: 'BLADE_WAVE', color: u?.accentColor || u?.factionColor || '#fb923c' };
    }

    _fmtCompact(n) {
        const val = Number(n || 0);
        const abs = Math.abs(val);
        if (abs >= 1e9) return `${(val / 1e9).toFixed(2).replace(/\.?0+$/, '')}B`;
        if (abs >= 1e6) return `${(val / 1e6).toFixed(2).replace(/\.?0+$/, '')}M`;
        if (abs >= 10_000) return `${(val / 1e3).toFixed(1).replace(/\.0$/, '')}K`;
        return Math.round(val).toLocaleString('vi-VN');
    }

    _splitPreviewHits(total, hitCount = 1) {
        const totalInt = Math.max(1, Math.round(total || 1));
        const n = Math.min(Math.max(1, Math.round(hitCount || 1)), totalInt);
        if (n <= 1) return [totalInt];
        const weights = Array.from({ length: n }, (_, i) => (i === n - 1 ? 1.38 : 0.96 + (i % 2) * 0.08));
        const wSum = weights.reduce((a, b) => a + b, 0);
        const parts = [];
        let assigned = 0;
        for (let i = 0; i < n - 1; i++) {
            const p = Math.max(1, Math.round(totalInt * (weights[i] / wSum)));
            parts.push(p);
            assigned += p;
        }
        parts.push(Math.max(1, totalInt - assigned));
        return parts;
    }

    _drawImageCover(ctx, img, x, y, w, h) {
        const iw = img.naturalWidth || img.width;
        const ih = img.naturalHeight || img.height;
        if (!iw || !ih) {
            ctx.drawImage(img, x, y, w, h);
            return;
        }
        const srcRatio = iw / ih;
        const dstRatio = w / h;
        let sx = 0, sy = 0, sw = iw, sh = ih;
        if (srcRatio > dstRatio) {
            sw = ih * dstRatio;
            sx = (iw - sw) / 2;
        } else if (srcRatio < dstRatio) {
            sh = iw / dstRatio;
            sy = (ih - sh) / 2;
        }
        ctx.drawImage(img, sx, sy, sw, sh, x, y, w, h);
    }

    _setupHiDpi() {
        const dpr = Math.max(1.5, Math.min(window.devicePixelRatio || 1, 2));
        this.canvas.width = this.logicalWidth * dpr;
        this.canvas.height = this.logicalHeight * dpr;
        this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }

    setSpeed(mult) {
        this.speedMultiplier = mult;
    }

    _getEffectiveSpeed() {
        const m = this.speedMultiplier || 1;
        if (m <= 1) return 1;
        if (m === 2) return 1.55;
        if (m >= 3) return 2.25;
        return m;
    }

    stop() {
        this.running = false;
        if (this.rafId) {
            cancelAnimationFrame(this.rafId);
            this.rafId = null;
        }
        if (this.completeTimerId) {
            clearTimeout(this.completeTimerId);
            this.completeTimerId = null;
        }
    }

    _clearVfxPools() {
        this.particles = [];
        this.floatingTexts = [];
        this.projectiles = [];
        this.shockwaves = [];
        this.slashes = [];
        this.slashLines = [];
        this.plantedSwords = [];
        this.afterimages = [];
        this.beams = [];
        this.meteors = [];
        this.lightnings = [];
        this.pillars = [];
        this.rings = [];
        this.skyRunes = [];
        this.vfxStamps = [];
        this.groundDecals = [];
        this.impactFlash = null;
        this.ultimateBanner = null;
        this.skillShowcase = null;
        this.roundBanner = null;
        this.totalSummary = null;
        this.dimAlpha = 0;
        this.targetDimAlpha = 0;
        this.hitstopTime = 0;
    }

    _createUnitState(u, startInIntro) {
        const pos = this._slotToPosition(u.playerSide, u.slotIndex);
        const col = clamp(Math.floor((u.slotIndex || 0) / 3), 0, 2);
        const enterFromX = pos.x + (u.playerSide ? -105 : 105);
        return {
            ...u,
            baseX: pos.x,
            baseY: pos.y,
            x: startInIntro ? enterFromX : pos.x,
            y: pos.y,
            enterFromX,
            enterDelay: col * 0.065,
            enterLanded: !startInIntro,
            animState: startInIntro ? 'ENTER' : (u.currentHp <= 0 ? 'DEATH' : 'IDLE'),
            sheetFrame: -1, // -1 = base Idle sprite, 0=Windup, 1=Strike/Cast, 2=Follow-through, 3=Hurt
            jumpY: 0,
            hurtHopY: 0,
            hurtTimer: 0,
            passivePoseTimer: 0,
            scaleX: 1,
            scaleY: 1,
            lean: 0,
            ghostAlpha: 1,
            recoilX: 0,
            hitFlash: 0,
            hitFlashColor: '#ffffff',
            shieldFlash: 0,
            castGlow: 0,
            muzzleFlare: 0,
            isActiveActor: false,
            deathProgress: u.currentHp <= 0 ? 1 : 0,
            alpha: startInIntro ? 0 : (u.currentHp > 0 ? 1 : 0),
            hudAlpha: startInIntro ? 0 : (u.currentHp > 0 ? 1 : 0),
            displayHp: u.currentHp,
            trailHp: u.currentHp,
            statuses: Array.isArray(u.statuses) ? [...u.statuses] : []
        };
    }

    _startLoop() {
        if (this.rafId) cancelAnimationFrame(this.rafId);
        this.running = true;
        this.lastFrameTime = performance.now();
        const loop = (now) => {
            if (!this.running) return;
            const rawDt = Math.min(0.05, Math.max(0.001, (now - this.lastFrameTime) / 1000));
            this.lastFrameTime = now;

            if (this.hitstopTime > 0) {
                this.hitstopTime = Math.max(0, this.hitstopTime - rawDt);
                if (this.impactFlash) {
                    this.impactFlash.life -= rawDt;
                    if (this.impactFlash.life <= 0) this.impactFlash = null;
                }
                this._updateCamera(rawDt);
                this._render(now / 1000);
            } else {
                const dt = rawDt * this._getEffectiveSpeed() * this.basePlaybackScale;
                this._update(dt, rawDt, now / 1000);
                this._render(now / 1000);
            }

            if (this.running) {
                this.rafId = requestAnimationFrame(loop);
            }
        };
        this.rafId = requestAnimationFrame(loop);
    }

    playReport(report, options = {}) {
        this.stop();
        if (!this.previewMode) {
            this._syncViewportSize();
        }
        this.report = report;
        this.playerArtifactInfo = options.artifact || null;
        this.playerDuelDiskInfo = options.duelDisk || null;
        this.currentRound = 1;
        this.events = report.events || [];
        this.eventIndex = 0;
        this.appliedEventIndices.clear();
        this.loggedEventIndices.clear();
        this.finished = false;
        this.completeDispatched = false;
        this.activeAction = null;
        this.victoryMode = null;
        this._clearVfxPools();
        this._resetCamera();

        const runIntro = !this.previewMode;
        this.introDuration = 0.54;
        this.introTimer = runIntro ? this.introDuration : 0;
        this.activeWait = runIntro ? 0.08 : 0.15;

        this.units.clear();
        for (const u of report.initialUnits) {
            this.units.set(u.unitId, this._createUnitState(u, runIntro));
        }

        if (runIntro) {
            this.roundBanner = { text: '⚔️ XUẤT TRẬN!', life: 0.58, maxLife: 0.58 };
        }

        this._startLoop();
    }

    _pickPreviewTargets(skillDef, heroState, enemyStates) {
        const t = skillDef?.targetType || 'ALL_ENEMIES';
        const bySlot = (idx) => enemyStates.find(e => e.slotIndex === idx);
        const byAtkDesc = enemyStates.slice().sort((a, b) => (b.atk || 0) - (a.atk || 0));
        switch (t) {
            case 'FRONT_SINGLE':
                return [bySlot(1) || enemyStates[0]].filter(Boolean);
            case 'BACK_SINGLE':
                return [bySlot(6) || enemyStates[enemyStates.length - 1]].filter(Boolean);
            case 'FRONT_ROW':
                return enemyStates.filter(e => Math.floor(e.slotIndex / 3) === 0);
            case 'BACK_ROW':
                return enemyStates.filter(e => Math.floor(e.slotIndex / 3) === 2);
            case 'FRONT_AND_MID':
                return enemyStates.filter(e => Math.floor(e.slotIndex / 3) <= 1);
            case 'MID_AND_BACK':
                return enemyStates.filter(e => Math.floor(e.slotIndex / 3) >= 1);
            case 'LANE_PIERCE':
                return enemyStates.filter(e => (e.slotIndex % 3) === 1);
            case 'HIGHEST_ATK_ENEMY':
                return byAtkDesc.slice(0, 1);
            case 'HIGHEST_ATK_ENEMIES_2':
                return byAtkDesc.slice(0, 2);
            case 'LOWEST_HP_ENEMY':
                return enemyStates.slice().sort((a, b) => (a.currentHp / a.maxHp) - (b.currentHp / b.maxHp)).slice(0, 1);
            case 'RANDOM_2':
                return [bySlot(1), bySlot(6)].filter(Boolean);
            case 'RANDOM_3':
                return [bySlot(0), bySlot(4), bySlot(8)].filter(Boolean);
            case 'ALL_ENEMIES':
                return enemyStates.slice();
            case 'LOWEST_HP_ALLY':
            case 'LOWEST_HP_ALLIES_2':
            case 'HIGHEST_ATK_ALLY':
            case 'ALL_ALLIES':
                return [heroState];
            default:
                return enemyStates.slice(0, 1);
        }
    }

    playHeroPreview(hero, mode = 'IDLE') {
        this.stop();
        this.previewMode = false;
        this.suppressHudRelics = true;
        const bgKey = (hero?.faction === 'DIVINE' || hero?.faction === 'DEMON')
            ? 'celestial_ruins'
            : (hero?.faction === 'MAGIC' ? 'arcane_spire' : 'academy_courtyard');
        this.report = {
            stageNumber: 0,
            stageCode: 'PREVIEW_1V5',
            stageTitle: `${hero?.name || 'Xem Thử'} • 1v5`,
            backgroundKey: bgKey,
            victory: true,
            events: []
        };
        this.events = [];
        this.eventIndex = 0;
        this.appliedEventIndices.clear();
        this.loggedEventIndices.clear();
        this.finished = false;
        this.completeDispatched = false;
        this.activeAction = null;
        this.victoryMode = null;
        this.introTimer = 0;
        this.totalSummary = null;
        this.roundBanner = null;
        this._clearVfxPools();
        this._resetCamera();

        const s1Def = hero?.activeSkill1 || {};
        const ultDef = hero?.ultimateSkill || {};
        const isAllyTarget = (tt) => tt === 'ALL_ALLIES' || tt === 'LOWEST_HP_ALLY' || tt === 'LOWEST_HP_ALLIES_2' || tt === 'HIGHEST_ATK_ALLY';
        const isHealerSkill1 = mode === 'SKILL1' && isAllyTarget(s1Def.targetType);
        const isHealerUlt = mode === 'ULTIMATE' && isAllyTarget(ultDef.targetType);

        const maxHeroHp = Math.max(2000, hero.stats?.hp || 3200);
        const actorUnit = {
            unitId: 'preview_hero',
            playerSide: true,
            slotIndex: 4, // Center of allied 3x3 grid for balanced 1v5 showcase
            templateCode: hero.templateCode,
            name: hero.name,
            faction: hero.faction,
            factionColor: hero.factionColor || '#38bdf8',
            role: hero.role,
            rarity: hero.rarity,
            level: hero.level || 20,
            boss: false,
            maxHp: maxHeroHp,
            currentHp: (isHealerUlt || isHealerSkill1) ? Math.round(maxHeroHp * 0.65) : maxHeroHp,
            atk: hero.stats?.atk || 450,
            def: hero.stats?.def || 160,
            spd: hero.stats?.spd || 120,
            skill1Cd: 0,
            skill2Cd: 0,
            shield: mode === 'HURT' ? Math.round(maxHeroHp * 0.18) : 0,
            assetKey: hero.assetKey,
            primaryColor: hero.primaryColor || '#38bdf8',
            accentColor: hero.accentColor || '#67e8f9',
            statuses: mode === 'HURT' ? ['SHIELD'] : []
        };

        // 5 realistic enemies filling ALL 3 columns (Front/Mid/Back) & ALL 3 lanes (Top/Mid/Bot)
        const baseRoster = [
            { slotIndex: 0, templateCode: 'SCI_AEGIS', name: 'Aegis-9', faction: 'SCIENCE', factionColor: '#00d2ff', role: 'TANK', rarity: 'SR', assetKey: 'sci_aegis', atk: 280, hpRatio: 1.0 },
            { slotIndex: 1, templateCode: 'CMB_BRAM', name: 'Bram', faction: 'COMBAT', factionColor: '#f97316', role: 'TANK', rarity: 'R', assetKey: 'cmb_bram', atk: 310, hpRatio: 1.0 },
            { slotIndex: 4, templateCode: 'MAG_LYRA', name: 'Lyra', faction: 'MAGIC', factionColor: '#a855f7', role: 'DPS', rarity: 'SSR', assetKey: 'mag_lyra', atk: 460, hpRatio: 0.56 },
            { slotIndex: 6, templateCode: 'CMB_KIRA', name: 'Kira', faction: 'COMBAT', factionColor: '#f97316', role: 'DPS', rarity: 'SR', assetKey: 'cmb_kira', atk: 640, hpRatio: 1.0 },
            { slotIndex: 8, templateCode: 'MAG_ORION', name: 'Orion', faction: 'MAGIC', factionColor: '#a855f7', role: 'CONTROL', rarity: 'SR', assetKey: 'mag_orion', atk: 560, hpRatio: 1.0 }
        ];
        const backups = [
            { templateCode: 'DEM_VEX', name: 'Vex', faction: 'DEMON', factionColor: '#ef4444', role: 'DPS', rarity: 'SSR', assetKey: 'dem_vex' },
            { templateCode: 'DIV_SOLARION', name: 'Solarion', faction: 'DIVINE', factionColor: '#facc15', role: 'TANK', rarity: 'SR', assetKey: 'div_solarion' },
            { templateCode: 'DEM_MORVUS', name: 'Morvus', faction: 'DEMON', factionColor: '#ef4444', role: 'CONTROL', rarity: 'SR', assetKey: 'dem_morvus' }
        ];
        let backupPtr = 0;
        const dummyMaxHp = Math.max(25000, Math.round((hero.stats?.atk || 450) * 18));
        const enemyUnits = baseRoster.map((tpl, idx) => {
            const pick = tpl.templateCode === hero.templateCode ? { ...tpl, ...backups[backupPtr++ % backups.length] } : tpl;
            return {
                unitId: `preview_e_${idx}`,
                playerSide: false,
                slotIndex: pick.slotIndex,
                templateCode: pick.templateCode,
                name: pick.name,
                faction: pick.faction,
                factionColor: pick.factionColor,
                role: pick.role,
                rarity: pick.rarity,
                level: Math.max(10, hero.level || 20),
                boss: false,
                maxHp: dummyMaxHp,
                currentHp: Math.round(dummyMaxHp * pick.hpRatio),
                atk: pick.atk,
                def: 140,
                spd: 100,
                skill1Cd: 0,
                skill2Cd: 0,
                shield: 0,
                assetKey: pick.assetKey,
                primaryColor: pick.factionColor,
                accentColor: '#e2e8f0',
                statuses: []
            };
        });

        this.units.clear();

        if (mode === 'ENTER') {
            this.introDuration = 0.56;
            this.introTimer = this.introDuration;
            this.units.set(actorUnit.unitId, this._createUnitState(actorUnit, true));
            enemyUnits.forEach(eu => this.units.set(eu.unitId, this._createUnitState(eu, true)));
            this.roundBanner = { text: '⚔️ XUẤT TRẬN 1v5!', life: 0.62, maxLife: 0.62 };
            this._startLoop();
            return;
        }

        const heroState = this._createUnitState(actorUnit, false);
        this.units.set(heroState.unitId, heroState);
        const enemyStates = enemyUnits.map(eu => {
            const st = this._createUnitState(eu, false);
            this.units.set(st.unitId, st);
            return st;
        });

        if (mode === 'IDLE') {
            this.finished = true;
            this._startLoop();
            return;
        }

        if (mode === 'VICTORY') {
            this.finished = true;
            this.victoryMode = 'WIN';
            heroState.animState = 'VICTORY';
            enemyStates.forEach(e => { e.currentHp = 0; e.deathProgress = 1; });
            this._startLoop();
            return;
        }

        if (mode === 'DEATH') {
            this.finished = true;
            heroState.currentHp = 0;
            this._spawnDeathEffect(heroState);
            this._startLoop();
            return;
        }

        if (mode === 'HURT') {
            const attacker = enemyStates[1] || enemyStates[0];
            const dmg = Math.max(320, Math.round(heroState.maxHp * 0.22));
            const hurtEv = {
                round: 1,
                type: 'BASIC_ATTACK',
                actorUnitId: attacker.unitId,
                targetUnitId: 'preview_hero',
                skillName: 'Công Kích Thử',
                amount: dmg,
                shieldAfter: Math.max(0, Math.round(heroState.shield * 0.35)),
                targetHpAfter: Math.round(heroState.maxHp * 0.78),
                actorSkill1Cd: 0,
                actorSkill2Cd: 0,
                crit: false,
                factionCounter: false,
                appliedStatus: null,
                targetStatuses: ['SHIELD'],
                actorStatuses: [],
                message: 'Xem thử trúng đòn'
            };
            this.events = [hurtEv];
            this._startBatch({ kind: 'BASIC_ATTACK', indices: [0] });
            this._startLoop();
            return;
        }

        if (mode === 'BASIC') {
            const frontTarget = enemyStates[1] || enemyStates[0];
            const dmg = Math.max(350, Math.round((hero.stats?.atk || 450) * 1.15));
            const atkEv = {
                round: 1,
                type: 'BASIC_ATTACK',
                actorUnitId: 'preview_hero',
                targetUnitId: frontTarget.unitId,
                skillName: hero.normalSkillName || 'Đánh Thường',
                amount: dmg,
                shieldAfter: 0,
                targetHpAfter: Math.max(1000, frontTarget.currentHp - dmg),
                actorSkill1Cd: 1,
                actorSkill2Cd: 2,
                crit: true,
                factionCounter: false,
                appliedStatus: null,
                targetStatuses: [],
                actorStatuses: [],
                message: 'Xem thử đánh thường'
            };
            this.events = [atkEv];
            this._startBatch({ kind: 'BASIC_ATTACK', indices: [0] });
            this._startLoop();
            return;
        }

        if (mode === 'SKILL1' || mode === 'ULTIMATE') {
            const isUlt = mode === 'ULTIMATE';
            const def = isUlt ? ultDef : s1Def;
            const skName = def.name || (isUlt ? 'Tuyệt Kỹ' : 'Kỹ Năng 1');
            const isHealMode = isUlt ? isHealerUlt : isHealerSkill1;
            const targets = this._pickPreviewTargets(def, heroState, enemyStates);
            const events = [];

            if (isHealMode) {
                const healAmt = Math.round(heroState.maxHp * (isUlt ? 0.34 : 0.24));
                const shieldAmt = isUlt ? Math.round(heroState.maxHp * 0.22) : 0;
                events.push({
                    round: isUlt ? 2 : 1,
                    type: 'HEAL',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_hero',
                    skillName: skName,
                    amount: healAmt,
                    shieldAfter: shieldAmt,
                    targetHpAfter: heroState.maxHp,
                    actorSkill1Cd: isUlt ? 1 : 2,
                    actorSkill2Cd: isUlt ? 4 : 0,
                    crit: false,
                    factionCounter: false,
                    appliedStatus: isUlt ? 'SHIELD' : 'ATK_UP',
                    targetStatuses: isUlt ? ['SHIELD', 'ATK_UP'] : ['ATK_UP'],
                    actorStatuses: isUlt ? ['SHIELD', 'ATK_UP'] : ['ATK_UP'],
                    message: `Xem thử ${skName}`
                });
            } else {
                const mult = isUlt ? 2.15 : 1.55;
                const hitCnt = Math.max(1, def.hitCount || 1);
                const statusFromDesc = (desc) => {
                    const d = String(desc || '').toLowerCase();
                    if (d.includes('choáng')) return 'STUN';
                    if (d.includes('đóng băng')) return 'FREEZE';
                    if (d.includes('câm lặng')) return 'SILENCE';
                    if (d.includes('thiêu đốt')) return 'BURN';
                    if (d.includes('chảy máu')) return 'BLEED';
                    if (d.includes('trúng độc') || d.includes('độc')) return 'POISON';
                    if (d.includes('phá giáp')) return 'DEF_DOWN';
                    return null;
                };
                const appliedSt = statusFromDesc(def.description);
                targets.forEach((tgt, i) => {
                    const dmg = Math.max(480, Math.round((hero.stats?.atk || 450) * mult * (0.94 + (i % 3) * 0.06)));
                    events.push({
                        round: isUlt ? 2 : 1,
                        type: isUlt ? 'ULTIMATE' : 'ACTIVE_SKILL',
                        actorUnitId: 'preview_hero',
                        targetUnitId: tgt.unitId,
                        skillName: skName,
                        amount: dmg,
                        shieldAfter: 0,
                        targetHpAfter: Math.max(1200, tgt.currentHp - dmg),
                        actorSkill1Cd: isUlt ? 1 : 2,
                        actorSkill2Cd: isUlt ? 4 : 0,
                        crit: i % 2 === 0,
                        factionCounter: isUlt && i === 0,
                        appliedStatus: appliedSt,
                        targetStatuses: appliedSt ? [appliedSt] : [],
                        actorStatuses: [],
                        message: `Xem thử ${skName}`,
                        hitDamages: this._splitPreviewHits(dmg, hitCnt)
                    });
                });

                const descLower = String(def.description || '').toLowerCase();
                if (descLower.includes('khiên')) {
                    const sh = Math.round(heroState.maxHp * 0.16);
                    events.push({
                        round: isUlt ? 2 : 1,
                        type: 'BUFF',
                        actorUnitId: 'preview_hero',
                        targetUnitId: 'preview_hero',
                        skillName: skName,
                        amount: sh,
                        shieldAfter: sh,
                        targetHpAfter: heroState.currentHp,
                        actorSkill1Cd: isUlt ? 1 : 2,
                        actorSkill2Cd: isUlt ? 4 : 0,
                        crit: false,
                        factionCounter: false,
                        appliedStatus: 'SHIELD',
                        targetStatuses: ['SHIELD'],
                        actorStatuses: ['SHIELD'],
                        message: `${hero.name} tự tạo Khiên (${sh})`
                    });
                } else if (hero?.templateCode === 'DIV_TOHKA' && !isUlt) {
                    events.push({
                        round: 1,
                        type: 'BUFF',
                        actorUnitId: 'preview_hero',
                        targetUnitId: 'preview_hero',
                        skillName: skName,
                        amount: 0,
                        shieldAfter: 0,
                        targetHpAfter: heroState.currentHp,
                        actorSkill1Cd: 2,
                        actorSkill2Cd: 0,
                        crit: false,
                        factionCounter: false,
                        appliedStatus: 'CRIT_UP',
                        targetStatuses: ['CRIT_UP'],
                        actorStatuses: ['CRIT_UP'],
                        message: `${hero.name} tăng Bạo kích`
                    });
                }
            }

            this.events = events;
            this._startBatch({
                kind: isUlt ? 'ULTIMATE_BATCH' : 'SKILL1_BATCH',
                indices: events.map((_, idx) => idx)
            });
            this._startLoop();
        }
    }

    skipToEnd() {
        if (!this.report || this.completeDispatched) return;

        this.introTimer = 0;

        let finalRound = this.currentRound || 1;
        if (this.activeAction && Array.isArray(this.activeAction.rawIndices)) {
            for (const idx of this.activeAction.rawIndices) {
                const ev = this.events[idx];
                if (!ev) continue;
                if (ev.round && ev.round > finalRound) finalRound = ev.round;
                this._logEventOnce(idx, ev);
                this._applyEventOnce(idx, ev);
            }
        }
        this.activeAction = null;

        while (this.eventIndex < this.events.length) {
            const idx = this.eventIndex++;
            const ev = this.events[idx];
            if (ev && ev.round && ev.round > finalRound) finalRound = ev.round;
            this._logEventOnce(idx, ev);
            this._applyEventOnce(idx, ev);
        }
        this.currentRound = finalRound;
        this.callbacks.onRoundChange?.(this.currentRound);

        this.finished = true;
        this.running = false;
        if (this.rafId) {
            cancelAnimationFrame(this.rafId);
            this.rafId = null;
        }
        if (this.completeTimerId) {
            clearTimeout(this.completeTimerId);
            this.completeTimerId = null;
        }

        for (const u of this.units.values()) {
            this._resetUnitPose(u);
            u.displayHp = u.currentHp;
            u.trailHp = u.currentHp;
            u.deathProgress = u.currentHp <= 0 ? 1 : 0;
            u.animState = u.currentHp <= 0 ? 'DEATH' : 'IDLE';
            u.alpha = u.currentHp <= 0 ? 0 : 1;
        }

        this._clearVfxPools();
        this._resetCamera();
        this._render(performance.now() / 1000);
        this.completeDispatched = true;
        this.callbacks.onComplete?.(this.report);
    }

    _resetUnitPose(u) {
        if (!u) return;
        u.x = u.baseX;
        u.y = u.baseY;
        u.jumpY = 0;
        u.hurtHopY = 0;
        u.hurtTimer = 0;
        u.passivePoseTimer = 0;
        u.scaleX = 1;
        u.scaleY = 1;
        u.lean = 0;
        u.ghostAlpha = 1;
        u.recoilX = 0;
        u.hitFlash = 0;
        u.shieldFlash = 0;
        u.smoothPose = null;
        u.actionClip = null;
        u.castGlow = 0;
        u.muzzleFlare = 0;
        u.sheetFrame = u.currentHp <= 0 ? this._getHurtFrame(u) : -1;
        u.isActiveActor = false;
        u.animState = u.currentHp <= 0
            ? 'DEATH'
            : (this.victoryMode && ((this.victoryMode === 'WIN' && u.playerSide) || (this.victoryMode === 'LOSE' && !u.playerSide)) ? 'VICTORY' : 'IDLE');
    }

    _syncViewportSize() {
        const parent = this.canvas?.parentElement;
        if (!parent) return;
        const rect = parent.getBoundingClientRect();
        if (rect.width > 120 && rect.height > 200) {
            const nextH = clamp(Math.round(this.logicalWidth * (rect.height / rect.width)), 600, 960);
            if (Math.abs(nextH - this.logicalHeight) > 4) {
                this.logicalHeight = nextH;
                this._setupHiDpi();
            }
        }
    }

    _getGridGeometry() {
        const w = this.logicalWidth;
        const h = this.logicalHeight;
        const midY = Math.round(h * 0.525);
        const laneStep = clamp(Math.round(h * 0.125), 88, 108);
        const colStep = 68;
        const footOffset = 18;
        const leftCols = [184, 116, 48];   // col 0=Front, 1=Mid, 2=Back
        const rightCols = [296, 364, 432]; // col 0=Front, 1=Mid, 2=Back
        const laneYs = [midY - laneStep, midY, midY + laneStep];
        return { w, h, midY, laneStep, colStep, footOffset, leftCols, rightCols, laneYs };
    }

    _slotToPosition(playerSide, slotIndex) {
        if (this.previewMode) {
            const centerY = Math.round(this.logicalHeight * 0.60);
            return playerSide ? { x: 114, y: centerY } : { x: this.logicalWidth - 114, y: centerY };
        }
        const g = this._getGridGeometry();
        const col = clamp(Math.floor(slotIndex / 3), 0, 2); // 0=Front, 1=Mid, 2=Back
        const lane = ((slotIndex % 3) + 3) % 3;            // 0=Top, 1=Mid, 2=Bottom
        return {
            x: playerSide ? g.leftCols[col] : g.rightCols[col],
            y: g.laneYs[lane]
        };
    }

    _logEventOnce(idx, ev) {
        if (this.loggedEventIndices.has(idx)) return;
        this.loggedEventIndices.add(idx);
        this.callbacks.onEventLog?.(ev);
    }

    _applyEventOnce(idx, ev) {
        if (this.appliedEventIndices.has(idx)) return;
        this.appliedEventIndices.add(idx);
        this._applyEventInstant(ev);
    }

    _applyEventInstant(ev) {
        if (ev.type === 'ROUND_START') {
            this.currentRound = ev.round || 1;
            this.callbacks.onRoundChange?.(ev.round);
        }
        const actor = ev.actorUnitId ? this.units.get(ev.actorUnitId) : null;
        const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
        if (actor) {
            actor.skill1Cd = ev.actorSkill1Cd ?? actor.skill1Cd;
            actor.skill2Cd = ev.actorSkill2Cd ?? actor.skill2Cd;
            if (ev.actorStatuses) actor.statuses = ev.actorStatuses;
        }
        if (target) {
            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;
            if (target.currentHp <= 0) {
                target.animState = 'DEATH';
                target.sheetFrame = this._getHurtFrame(target);
            } else if (target.animState === 'DEATH' || (target.deathProgress || 0) > 0) {
                target.animState = 'IDLE';
                target.sheetFrame = -1;
                target.deathProgress = 0;
                target.alpha = 1;
            }
            this.callbacks.onUnitStateChange?.(target);
        }
    }

    _collectNextBatch() {
        if (this.eventIndex >= this.events.length) return null;
        const startIdx = this.eventIndex++;
        const first = this.events[startIdx];
        const indices = [startIdx];

        const peek = () => (this.eventIndex < this.events.length ? this.events[this.eventIndex] : null);

        if (first.type === 'ROUND_START' || first.type === 'BATTLE_END' || first.type === 'STUNNED' || first.type === 'DEATH') {
            return { kind: first.type, indices };
        }

        if (first.type === 'DOT_TICK' || first.type === 'BASIC_ATTACK') {
            const next = peek();
            if (next && next.type === 'DEATH' && next.targetUnitId === first.targetUnitId) {
                indices.push(this.eventIndex++);
            }
            return { kind: first.type, indices };
        }

        if (first.type === 'PASSIVE_TRIGGER'
                || (first.type === 'HEAL' && (first.skillName === 'Hút Máu' || first.skillName === 'Hồi Sinh'))) {
            const next = peek();
            if (next && next.type === 'DEATH' && next.targetUnitId === first.targetUnitId) {
                indices.push(this.eventIndex++);
            }
            return { kind: 'PASSIVE_BATCH', indices };
        }

        if (first.type === 'ACTIVE_SKILL' || first.type === 'ULTIMATE' || first.type === 'HEAL' || first.type === 'BUFF') {
            const seenTargets = new Set();
            if (first.targetUnitId) seenTargets.add(first.targetUnitId);
            while (this.eventIndex < this.events.length) {
                const next = this.events[this.eventIndex];
                const sameSkill =
                    (next.type === 'ACTIVE_SKILL' || next.type === 'ULTIMATE' || next.type === 'HEAL' || next.type === 'BUFF') &&
                    next.round === first.round &&
                    next.actorUnitId === first.actorUnitId &&
                    next.skillName === first.skillName;
                const linkedDeath = next.type === 'DEATH' && next.targetUnitId && seenTargets.has(next.targetUnitId);
                if (!sameSkill && !linkedDeath) break;
                if (next.targetUnitId) seenTargets.add(next.targetUnitId);
                indices.push(this.eventIndex++);
            }
            const isUltimate = first.type === 'ULTIMATE'
                || ((first.type === 'HEAL' || first.type === 'BUFF') && (first.actorSkill2Cd || 0) >= 4);
            return { kind: isUltimate ? 'ULTIMATE_BATCH' : 'SKILL1_BATCH', indices };
        }

        if (first.type === 'ARTIFACT_SKILL') {
            const seenTargets = new Set();
            if (first.targetUnitId) seenTargets.add(first.targetUnitId);
            while (this.eventIndex < this.events.length) {
                const next = this.events[this.eventIndex];
                const sameArtifact =
                    next.type === 'ARTIFACT_SKILL' &&
                    next.round === first.round &&
                    next.skillName === first.skillName;
                const linkedDeath = next.type === 'DEATH' && next.targetUnitId && seenTargets.has(next.targetUnitId);
                if (!sameArtifact && !linkedDeath) break;
                if (next.targetUnitId) seenTargets.add(next.targetUnitId);
                indices.push(this.eventIndex++);
            }
            return { kind: 'ARTIFACT_BATCH', indices };
        }

        if (first.type === 'DUEL_DISK_SKILL') {
            const seenTargets = new Set();
            if (first.targetUnitId) seenTargets.add(first.targetUnitId);
            while (this.eventIndex < this.events.length) {
                const next = this.events[this.eventIndex];
                const sameDuel =
                    next.type === 'DUEL_DISK_SKILL' &&
                    next.round === first.round &&
                    next.skillName === first.skillName;
                const linkedDeath = next.type === 'DEATH' && next.targetUnitId && seenTargets.has(next.targetUnitId);
                if (!sameDuel && !linkedDeath) break;
                if (next.targetUnitId) seenTargets.add(next.targetUnitId);
                indices.push(this.eventIndex++);
            }
            return { kind: 'DUEL_DISK_BATCH', indices };
        }

        return { kind: first.type, indices };
    }

    _updateCamera(rawDt) {
        const cam = this.cam;
        const followRate = clamp(rawDt * 8.5, 0, 1);
        cam.x = lerp(cam.x, cam.targetX, followRate);
        cam.y = lerp(cam.y, cam.targetY, followRate);
        cam.zoom = lerp(cam.zoom, cam.targetZoom, followRate);

        const stiffness = 420;
        const damping = 24;
        const ax = -stiffness * cam.shakeX - damping * cam.shakeVx;
        const ay = -stiffness * cam.shakeY - damping * cam.shakeVy;
        cam.shakeVx += ax * rawDt;
        cam.shakeVy += ay * rawDt;
        cam.shakeX += cam.shakeVx * rawDt;
        cam.shakeY += cam.shakeVy * rawDt;
        if (Math.abs(cam.shakeX) < 0.04 && Math.abs(cam.shakeVx) < 0.5) {
            cam.shakeX = 0;
            cam.shakeVx = 0;
        }
        if (Math.abs(cam.shakeY) < 0.04 && Math.abs(cam.shakeVy) < 0.5) {
            cam.shakeY = 0;
            cam.shakeVy = 0;
        }
    }

    _update(dt, rawDt, timeSec) {
        this._updateCamera(rawDt);

        if (this.impactFlash) {
            this.impactFlash.life -= rawDt;
            if (this.impactFlash.life <= 0) this.impactFlash = null;
        }

        if (Math.abs(this.dimAlpha - this.targetDimAlpha) > 0.002) {
            const rate = this.targetDimAlpha > this.dimAlpha ? 6.5 : 4.5;
            this.dimAlpha += (this.targetDimAlpha - this.dimAlpha) * Math.min(1, dt * rate);
        } else {
            this.dimAlpha = this.targetDimAlpha;
        }

        if (this.ultimateBanner) {
            this.ultimateBanner.elapsed += dt;
            this.ultimateBanner.ttl -= dt;
            if (this.ultimateBanner.ttl <= 0) this.ultimateBanner = null;
        }

        if (this.skillShowcase) {
            this.skillShowcase.elapsed += dt;
            this.skillShowcase.ttl -= dt;
            this.skillShowcase.hitFlash = Math.max(0, (this.skillShowcase.hitFlash || 0) - dt * 4.8);
            this.skillShowcase.shakeMag = Math.max(0, (this.skillShowcase.shakeMag || 0) - dt * 28);
            if (this.skillShowcase.ttl <= 0) this.skillShowcase = null;
        }

        if (this.roundBanner) {
            this.roundBanner.life -= dt;
            if (this.roundBanner.life <= 0) this.roundBanner = null;
        }

        if (this.totalSummary) {
            this.totalSummary.elapsed += dt;
            this.totalSummary.life -= dt;
            if (this.totalSummary.life <= 0) this.totalSummary = null;
        }

        if (this.introTimer > 0) {
            this.introTimer = Math.max(0, this.introTimer - dt);
            const elapsedIntro = this.introDuration - this.introTimer;
            for (const u of this.units.values()) {
                const p = clamp((elapsedIntro - u.enterDelay) / Math.max(0.18, this.introDuration - 0.16), 0, 1);
                const ease = easeOutCubic(p);
                u.x = lerp(u.enterFromX, u.baseX, ease);
                u.jumpY = Math.sin(p * Math.PI) * 18;
                u.alpha = Math.min(1, p * 1.6);
                u.lean = (u.playerSide ? 0.08 : -0.08) * (1 - p);
                if (this._is12FrameUnit(u)) {
                    u.sheetFrame = p < 0.80 ? 3 : (p < 1 ? 10 : -1);
                }
                if (p >= 1 && !u.enterLanded) {
                    u.enterLanded = true;
                    u.animState = 'IDLE';
                    u.sheetFrame = -1;
                    u.lean = 0;
                    u.jumpY = 0;
                    this._spawnTakeoffDust(u.baseX, u.baseY + (u.boss ? 24 : 20), u.playerSide ? -1 : 1);
                    if (u.boss) {
                        this._spawnGroundDecal(u.baseX, u.baseY + 24, 38);
                        this.rings.push({ x: u.baseX, y: u.baseY + 24, color: '#ef4444', maxR: 48, life: 0.36, maxLife: 0.36 });
                    }
                }
            }
            if (this.introTimer === 0) {
                for (const u of this.units.values()) {
                    u.x = u.baseX;
                    u.jumpY = 0;
                    u.lean = 0;
                    u.alpha = u.currentHp > 0 ? 1 : 0;
                    u.animState = u.currentHp > 0 ? 'IDLE' : 'DEATH';
                }
            }
        }

        for (const m of this.ambientMotes) {
            m.x += m.vx * dt;
            m.y += m.vy * dt;
            if (m.y < -6) m.y = this.logicalHeight + 6;
            if (m.x > this.logicalWidth + 6) m.x = -6;
            if (m.x < -6) m.x = this.logicalWidth + 6;
        }

        if (this.victoryMode === 'WIN' && Math.random() < dt * 18) {
            const colors = ['#facc15', '#38bdf8', '#4ade80', '#f472b6'];
            this.particles.push({
                kind: 'confetti',
                x: 24 + Math.random() * (this.logicalWidth - 48),
                y: 16 + Math.random() * 34,
                vx: (Math.random() - 0.5) * 45,
                vy: 58 + Math.random() * 60,
                gravity: 22,
                life: 0.9 + Math.random() * 0.55,
                maxLife: 1.45,
                color: colors[Math.floor(Math.random() * colors.length)],
                size: 3 + Math.random() * 2.2
            });
        }

        for (const u of this.units.values()) {
            if (u.hitFlash > 0) u.hitFlash = Math.max(0, u.hitFlash - dt * 4.2);
            if (u.shieldFlash > 0) u.shieldFlash = Math.max(0, u.shieldFlash - dt * 3.8);
            if (u.muzzleFlare > 0) u.muzzleFlare = Math.max(0, u.muzzleFlare - dt * 4.8);

            if (u.hurtTimer > 0) {
                u.hurtTimer = Math.max(0, u.hurtTimer - dt);
                const hp = u.hurtTimer / 0.28;
                u.hurtHopY = Math.sin(hp * Math.PI) * 7;
                if (u.hurtTimer === 0 && u.animState === 'HURT') {
                    u.animState = u.currentHp <= 0 ? 'DEATH' : 'IDLE';
                    u.sheetFrame = u.currentHp <= 0 ? this._getHurtFrame(u) : -1;
                    u.hurtHopY = 0;
                    u.lean = 0;
                    u.scaleX = 1;
                    u.scaleY = 1;
                }
            }

            if (u.passivePoseTimer > 0) {
                u.passivePoseTimer = Math.max(0, u.passivePoseTimer - dt);
                if (u.passivePoseTimer === 0 && !u.isActiveActor && u.currentHp > 0 && u.animState === 'ATTACK') {
                    u.animState = 'IDLE';
                    u.sheetFrame = -1;
                    u.lean = 0;
                }
            }

            if (u.recoilX) {
                u.recoilX *= Math.max(0, 1 - dt * 11);
                if (Math.abs(u.recoilX) < 0.25) u.recoilX = 0;
            }

            if (u.currentHp <= 0) {
                u.animState = 'DEATH';
                u.sheetFrame = this._getHurtFrame(u);
                u.deathProgress = Math.min(1, u.deathProgress + dt * 2.5);
                u.alpha = Math.max(0, 1 - easeOutCubic(u.deathProgress));
            }

            if (this._shouldHideOverheadHud(u) || u.animState === 'ENTER') {
                u.hudAlpha = 0;
            } else {
                u.hudAlpha = Math.min(1, (u.hudAlpha ?? 1) + dt * 8.5);
            }

            const hpDiff = u.currentHp - u.displayHp;
            if (Math.abs(hpDiff) <= Math.max(1, u.maxHp * 0.004)) {
                u.displayHp = u.currentHp;
            } else {
                u.displayHp += hpDiff * Math.min(1, dt * 14);
            }
            if (u.trailHp > u.currentHp) {
                u.trailHp = Math.max(u.currentHp, u.trailHp - Math.max(u.maxHp * 0.42, 120) * dt);
            } else {
                u.trailHp = u.currentHp;
            }

            if (u.currentHp > 0 && u.statuses) {
                if (u.statuses.includes('BURN') && Math.random() < dt * 8) {
                    this.particles.push({
                        kind: 'spark',
                        x: u.x + (Math.random() - 0.5) * 24,
                        y: u.y + 8 - Math.random() * 14,
                        vx: (Math.random() - 0.5) * 16,
                        vy: -32 - Math.random() * 22,
                        life: 0.35 + Math.random() * 0.2,
                        maxLife: 0.55,
                        color: Math.random() < 0.5 ? '#fb923c' : '#facc15',
                        size: 2.2 + Math.random() * 1.6
                    });
                }
                if (u.statuses.includes('POISON') && Math.random() < dt * 7) {
                    this.particles.push({
                        kind: 'spark',
                        x: u.x + (Math.random() - 0.5) * 24,
                        y: u.y + 6 - Math.random() * 16,
                        vx: (Math.random() - 0.5) * 12,
                        vy: -24 - Math.random() * 18,
                        life: 0.4 + Math.random() * 0.2,
                        maxLife: 0.6,
                        color: Math.random() < 0.6 ? '#4ade80' : '#a855f7',
                        size: 2.4 + Math.random() * 1.4
                    });
                }
                if (u.statuses.includes('BLEED') && Math.random() < dt * 7) {
                    this.particles.push({
                        kind: 'spark',
                        x: u.x + (Math.random() - 0.5) * 22,
                        y: u.y - 16 - Math.random() * 14,
                        vx: (Math.random() - 0.5) * 10,
                        vy: 28 + Math.random() * 20,
                        life: 0.35 + Math.random() * 0.15,
                        maxLife: 0.5,
                        color: Math.random() < 0.6 ? '#dc2626' : '#f87171',
                        size: 2.2 + Math.random() * 1.3
                    });
                }
                if (u.statuses.includes('FREEZE') && Math.random() < dt * 6) {
                    this.particles.push({
                        kind: 'spark',
                        x: u.x + (Math.random() - 0.5) * 28,
                        y: u.y - Math.random() * 28,
                        vx: (Math.random() - 0.5) * 8,
                        vy: -10 - Math.random() * 10,
                        life: 0.45 + Math.random() * 0.2,
                        maxLife: 0.65,
                        color: Math.random() < 0.5 ? '#67e8f9' : '#e0f2fe',
                        size: 2.0 + Math.random() * 1.4
                    });
                }
            }
        }

        if (this.activeAction) {
            const act = this.activeAction;
            const prevT = act.elapsed;
            act.elapsed += dt;
            if (act.motionFn) {
                act.motionFn(act.elapsed, prevT, dt);
            }
            if (act.triggers) {
                for (const tr of act.triggers) {
                    if (!tr.fired && act.elapsed >= tr.at) {
                        tr.fired = true;
                        tr.fn();
                    }
                }
            }
            if (act.elapsed >= act.duration) {
                this._resetUnitPose(act.actor);
                this.targetDimAlpha = 0;
                this.cam.targetZoom = 1;
                this.cam.targetX = this.logicalWidth / 2;
                this.cam.targetY = this.logicalHeight / 2;
                this.activeAction = null;
                this.activeWait = 0.14;
            }
        }

        for (let i = this.projectiles.length - 1; i >= 0; i--) {
            const p = this.projectiles[i];
            const prevT = p.t;
            p.t = Math.min(1, p.t + dt / Math.max(0.05, p.flightDur || 0.22));
            const cur = this._evalProjectilePos(p, p.t);
            p.trail.push({ x: cur.x, y: cur.y });
            if (p.trail.length > 10) p.trail.shift();

            if (p.t >= 1 && prevT < 1) {
                this._spawnBurst(p.toX, p.toY, p.color, p.big ? 14 : 8, p.style === 'star' ? 'star' : 'spark');
                this.projectiles.splice(i, 1);
            }
        }
        for (let i = this.shockwaves.length - 1; i >= 0; i--) {
            const sw = this.shockwaves[i];
            sw.t += dt / Math.max(0.12, sw.dur || 0.44);
            if (sw.t < 0.94 && Math.random() < dt * 32) {
                const p = waveProgressCurve(sw.t);
                const wx = lerp(sw.laneStartX, sw.laneEndX, p);
                this.particles.push({
                    kind: Math.random() < 0.55 ? 'star' : 'spark',
                    x: wx - (sw.dir || 1) * (10 + Math.random() * 18),
                    y: sw.laneY + 14 - Math.random() * 52,
                    vx: -(sw.dir || 1) * (42 + Math.random() * 75),
                    vy: -20 - Math.random() * 40,
                    gravity: 90,
                    life: 0.24 + Math.random() * 0.14,
                    maxLife: 0.38,
                    color: Math.random() < 0.55 ? '#facc15' : '#67e8f9',
                    size: 2.8 + Math.random() * 1.8
                });
            }
            if (sw.t >= 1) {
                this.shockwaves.splice(i, 1);
            }
        }

        for (let i = this.vfxStamps.length - 1; i >= 0; i--) {
            this.vfxStamps[i].life -= dt;
            if (this.vfxStamps[i].life <= 0) this.vfxStamps.splice(i, 1);
        }
        for (let i = this.groundDecals.length - 1; i >= 0; i--) {
            this.groundDecals[i].life -= dt;
            if (this.groundDecals[i].life <= 0) this.groundDecals.splice(i, 1);
        }
        for (let i = this.afterimages.length - 1; i >= 0; i--) {
            this.afterimages[i].life -= dt;
            if (this.afterimages[i].life <= 0) this.afterimages.splice(i, 1);
        }
        for (let i = this.beams.length - 1; i >= 0; i--) {
            this.beams[i].age += dt;
            this.beams[i].life -= dt;
            if (this.beams[i].life <= 0) this.beams.splice(i, 1);
        }
        for (let i = this.meteors.length - 1; i >= 0; i--) {
            const m = this.meteors[i];
            m.t += dt / Math.max(0.08, m.dur);
            if (m.t >= 1) {
                this._spawnPaintedVfx('explosion', m.toX, m.toY, 108, (Math.random() - 0.5) * 0.6, 0.42, false);
                this._spawnAnimeSmokeAndDebris(m.toX, m.toY + 14, true);
                this._spawnGroundDecal(m.toX, m.toY + 18, 34);
                this._addCameraImpulse((Math.random() - 0.5) * 90, 120);
                this.rings.push({ x: m.toX, y: m.toY + 12, color: m.color, maxR: 48, life: 0.36, maxLife: 0.36 });
                this.meteors.splice(i, 1);
            }
        }
        for (let i = this.lightnings.length - 1; i >= 0; i--) {
            const l = this.lightnings[i];
            l.life -= dt;
            l.regenTimer -= dt;
            if (l.regenTimer <= 0) {
                l.regenTimer = 0.04;
                l.branches = this._buildLightningPath(l.x, l.yBottom);
            }
            if (l.life <= 0) this.lightnings.splice(i, 1);
        }
        for (let i = this.pillars.length - 1; i >= 0; i--) {
            this.pillars[i].age += dt;
            this.pillars[i].life -= dt;
            if (this.pillars[i].life <= 0) this.pillars.splice(i, 1);
        }
        for (let i = this.rings.length - 1; i >= 0; i--) {
            this.rings[i].life -= dt;
            if (this.rings[i].life <= 0) this.rings.splice(i, 1);
        }
        for (let i = this.skyRunes.length - 1; i >= 0; i--) {
            const sr = this.skyRunes[i];
            sr.life -= dt;
            sr.rot += dt * 3.5;
            if (sr.life <= 0) this.skyRunes.splice(i, 1);
        }
        for (let i = this.particles.length - 1; i >= 0; i--) {
            const pt = this.particles[i];
            pt.x += pt.vx * dt;
            pt.y += pt.vy * dt;
            if (pt.gravity) pt.vy += pt.gravity * dt;
            if (pt.drag) {
                pt.vx *= Math.max(0, 1 - pt.drag * dt);
                pt.vy *= Math.max(0, 1 - pt.drag * dt);
            }
            pt.life -= dt;
            if (pt.life <= 0) this.particles.splice(i, 1);
        }
        for (let i = this.slashes.length - 1; i >= 0; i--) {
            this.slashes[i].life -= dt;
            if (this.slashes[i].life <= 0) this.slashes.splice(i, 1);
        }
        for (let i = this.slashLines.length - 1; i >= 0; i--) {
            this.slashLines[i].life -= dt;
            if (this.slashLines[i].life <= 0) this.slashLines.splice(i, 1);
        }
        for (let i = this.plantedSwords.length - 1; i >= 0; i--) {
            const ps = this.plantedSwords[i];
            ps.age += dt;
            ps.life -= dt;
            if (ps.life <= 0) this.plantedSwords.splice(i, 1);
        }
        for (let i = this.floatingTexts.length - 1; i >= 0; i--) {
            const ft = this.floatingTexts[i];
            ft.age += dt;
            ft.y -= 26 * dt;
            ft.life -= dt;
            if (ft.life <= 0) this.floatingTexts.splice(i, 1);
        }

        if (!this.finished && this.introTimer <= 0 && !this.activeAction) {
            this.activeWait -= dt;
            if (this.activeWait <= 0 && this.eventIndex < this.events.length) {
                const batch = this._collectNextBatch();
                if (batch) {
                    const lastBatchEvent = this.events[batch.indices[batch.indices.length - 1]];
                    this.activeWait = this._startBatch(batch);

                    if (lastBatchEvent?.type === 'BATTLE_END' || (!this.activeAction && this.eventIndex >= this.events.length)) {
                        this.finished = true;
                        const waitMs = Math.max(480, Math.round((this.activeWait * 1000) / Math.max(0.4, this._getEffectiveSpeed() * this.basePlaybackScale)));
                        this.completeTimerId = setTimeout(() => {
                            this.completeTimerId = null;
                            if (this.report && !this.completeDispatched) {
                                this.completeDispatched = true;
                                this.callbacks.onComplete?.(this.report);
                            }
                        }, waitMs);
                    } else if (this.eventIndex >= this.events.length && this.activeAction) {
                        const finishDelay = Math.max(300, Math.round((this.activeAction.duration * 1000) / Math.max(0.4, this._getEffectiveSpeed() * this.basePlaybackScale)) + 320);
                        this.finished = true;
                        this.completeTimerId = setTimeout(() => {
                            this.completeTimerId = null;
                            if (this.report && !this.completeDispatched) {
                                this.completeDispatched = true;
                                this.callbacks.onComplete?.(this.report);
                            }
                        }, finishDelay);
                    }
                }
            }
        }
    }

    _evalProjectilePos(p, t) {
        const arc = p.arc || 0;
        const x = p.fromX + (p.toX - p.fromX) * t;
        const y = p.fromY + (p.toY - p.fromY) * t - Math.sin(t * Math.PI) * arc;
        return { x, y };
    }

    _buildLightningPath(targetX, yBottom) {
        const main = [{ x: targetX + (Math.random() - 0.5) * 18, y: 0 }];
        const segs = 7;
        for (let s = 1; s < segs; s++) {
            const jitter = (1 - s / segs) * 18 + 6;
            main.push({
                x: targetX + (Math.random() - 0.5) * jitter * 2,
                y: (yBottom * s) / segs
            });
        }
        main.push({ x: targetX, y: yBottom });
        const b1Start = main[2];
        const b2Start = main[4];
        const fork1 = [b1Start, { x: b1Start.x - 16, y: b1Start.y + 26 }, { x: b1Start.x - 24, y: b1Start.y + 46 }];
        const fork2 = [b2Start, { x: b2Start.x + 18, y: b2Start.y + 24 }, { x: b2Start.x + 26, y: b2Start.y + 42 }];
        return [main, fork1, fork2];
    }

    _spawnPaintedVfx(vfxKey, x, y, size = 96, angle = 0, life = 0.36, flipX = false) {
        this.vfxStamps.push({
            vfxKey, x, y, size, angle, flipX,
            life, maxLife: life
        });
    }

    _spawnGroundDecal(x, y, radius = 28) {
        const angles = [0.2, 1.1, 2.0, 3.1, 4.1, 5.2].map(a => a + (Math.random() - 0.5) * 0.35);
        this.groundDecals.push({
            x, y, radius, angles,
            life: 2.4, maxLife: 2.4
        });
    }

    _spawnAnimeSmokeAndDebris(x, y, heavy = false) {
        const smokeCount = heavy ? 8 : 5;
        for (let i = 0; i < smokeCount; i++) {
            const ang = (Math.PI * 2 * i) / smokeCount + (Math.random() - 0.5) * 0.5;
            const spd = (heavy ? 50 : 32) + Math.random() * 38;
            this.particles.push({
                kind: 'smoke_dark',
                x: x + (Math.random() - 0.5) * 14,
                y: y - Math.random() * 8,
                vx: Math.cos(ang) * spd,
                vy: Math.sin(ang) * spd * 0.45 - 12,
                drag: 4.0,
                life: 0.42 + Math.random() * 0.22,
                maxLife: 0.64,
                color: Math.random() < 0.5 ? '#1e293b' : '#334155',
                size: (heavy ? 10 : 7) + Math.random() * 5
            });
        }
        const rockCount = heavy ? 8 : 4;
        for (let i = 0; i < rockCount; i++) {
            const vx = (Math.random() - 0.5) * (heavy ? 150 : 100);
            const vy = -(70 + Math.random() * (heavy ? 95 : 55));
            this.particles.push({
                kind: 'debris',
                x: x + (Math.random() - 0.5) * 16,
                y,
                vx, vy,
                gravity: 280,
                life: 0.45 + Math.random() * 0.22,
                maxLife: 0.67,
                color: Math.random() < 0.5 ? '#475569' : '#64748b',
                size: 2.8 + Math.random() * 2.2
            });
        }
    }

    _startBatch(batch) {
        const firstIdx = batch.indices[0];
        const first = this.events[firstIdx];

        if (batch.kind === 'ROUND_START') {
            this._logEventOnce(firstIdx, first);
            this._applyEventOnce(firstIdx, first);
            this.roundBanner = { text: `⚔️ HIỆP ${first.round}`, life: 0.55, maxLife: 0.55 };
            return 0.34;
        }

        if (batch.kind === 'BATTLE_END') {
            this._logEventOnce(firstIdx, first);
            this._applyEventOnce(firstIdx, first);
            const win = !!this.report?.victory;
            this.victoryMode = win ? 'WIN' : 'LOSE';
            for (const u of this.units.values()) {
                if (u.currentHp > 0 && ((win && u.playerSide) || (!win && !u.playerSide))) {
                    u.animState = 'VICTORY';
                    u.sheetFrame = -1;
                }
            }
            this.roundBanner = {
                text: win ? '🏆 CHIẾN THẮNG!' : '💀 THẤT BẠI!',
                life: 0.95,
                maxLife: 0.95
            };
            return 0.78;
        }

        if (batch.kind === 'STUNNED') {
            this._logEventOnce(firstIdx, first);
            this._applyEventOnce(firstIdx, first);
            const actor = first.actorUnitId ? this.units.get(first.actorUnitId) : null;
            if (actor) {
                const isFreeze = first.appliedStatus === 'FREEZE';
                actor.recoilX = isFreeze ? 0 : (actor.playerSide ? -5 : 5);
                this._addFloatingText(
                    actor.baseX, actor.baseY - 64,
                    isFreeze ? '❄️ ĐÓNG BĂNG!' : '⚡ CHOÁNG!',
                    isFreeze ? '#67e8f9' : '#facc15', 13
                );
            }
            return 0.42;
        }

        if (batch.kind === 'DOT_TICK') {
            for (const idx of batch.indices) {
                const ev = this.events[idx];
                this._logEventOnce(idx, ev);
                this._applyEventOnce(idx, ev);
                const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
                if (!target) continue;
                if (ev.type === 'DOT_TICK') {
                    const dotType = ev.appliedStatus || 'BURN';
                    const dotCfg = dotType === 'POISON'
                        ? { color: '#4ade80', burst: '#22c55e', icon: '☠️' }
                        : (dotType === 'BLEED'
                            ? { color: '#f87171', burst: '#dc2626', icon: '🩸' }
                            : { color: '#fb923c', burst: '#f97316', icon: '🔥' });
                    this._triggerHurt(target, false, dotCfg.color, 0);
                    this._spawnBurst(target.baseX, target.baseY, dotCfg.burst, 10, 'spark');
                    this._addFloatingText(target.baseX, target.baseY - 62, `-${this._fmtCompact(ev.amount)} ${dotCfg.icon}`, dotCfg.color, 13);
                } else if (ev.type === 'DEATH') {
                    this._spawnDeathEffect(target);
                }
            }
            return 0.36;
        }

        if (batch.kind === 'DEATH') {
            this._logEventOnce(firstIdx, first);
            this._applyEventOnce(firstIdx, first);
            const target = first.targetUnitId ? this.units.get(first.targetUnitId) : null;
            if (target) this._spawnDeathEffect(target);
            return 0.25;
        }

        if (batch.kind === 'BASIC_ATTACK') {
            return this._scheduleBasicAttack(batch);
        }

        if (batch.kind === 'SKILL1_BATCH') {
            return this._scheduleUltimateBatch(batch, false);
        }

        if (batch.kind === 'ULTIMATE_BATCH') {
            return this._scheduleUltimateBatch(batch, true);
        }

        if (batch.kind === 'PASSIVE_BATCH') {
            return this._schedulePassiveBatch(batch);
        }

        if (batch.kind === 'ARTIFACT_BATCH') {
            return this._scheduleArtifactBatch(batch);
        }

        if (batch.kind === 'DUEL_DISK_BATCH') {
            return this._scheduleDuelDiskBatch(batch);
        }

        for (const idx of batch.indices) {
            this._logEventOnce(idx, this.events[idx]);
            this._applyEventOnce(idx, this.events[idx]);
        }
        return 0.25;
    }

    _triggerHurt(target, heavy = false, flashColor = '#ffffff', hitDir = 0, allowHitstop = true) {
        if (!target) return;
        const hadShield = target.shield > 0;
        const pushDir = hitDir !== 0 ? hitDir : (target.playerSide ? -1 : 1);
        target.animState = target.currentHp <= 0 ? 'DEATH' : 'HURT';
        target.sheetFrame = this._getHurtFrame(target); // Authentic Hurt/Recoil pose
        target.hitFlash = 1.0;
        target.hitFlashColor = hadShield ? '#7dd3fc' : flashColor;
        target.hurtTimer = 0.28;
        target.recoilX = pushDir * (heavy ? 13 : 8);
        target.lean = pushDir * (heavy ? 0.08 : 0.04);

        if (hadShield) {
            target.shieldFlash = 1.0;
        }
        if (heavy && allowHitstop) {
            this.hitstopTime = 0.036;
            this.impactFlash = { x: target.baseX, y: target.baseY - 6, color: flashColor, life: 0.055, maxLife: 0.055 };
            this._addCameraImpulse(pushDir * 145, (Math.random() - 0.5) * 75);
        }
    }

    _unitBodyY(u) {
        return (u.y ?? u.baseY) - (u.boss ? 18 : 14);
    }

    _unitBaseBodyY(u) {
        return u.baseY - (u.boss ? 18 : 14);
    }

    _launchBasicHeroVfx(basicAnim, actor, target, color, isCrit) {
        const dir = actor.playerSide ? 1 : -1;
        const ox = actor.x ?? actor.baseX;
        const oy = this._unitBodyY(actor);
        const ty = this._unitBaseBodyY(target);
        switch (basicAnim) {
            case 'railbolt':
                actor.muzzleFlare = 1.0;
                this.projectiles.push({
                    fromX: ox + dir * 22, fromY: oy,
                    toX: target.baseX, toY: ty,
                    color: '#38bdf8', t: 0, flightDur: 0.17, arc: 0, style: 'railbolt', big: isCrit, trail: []
                });
                break;
            case 'nano_beam':
                actor.muzzleFlare = 0.9;
                this.beams.push({
                    x1: ox + dir * 20, y1: oy,
                    x2: target.baseX, y2: ty,
                    width: 10, color: '#22d3ee', age: 0, life: 0.28, maxLife: 0.28
                });
                break;
            case 'shooting_star':
                this.projectiles.push({
                    fromX: ox + dir * 20, fromY: oy - 4,
                    toX: target.baseX, toY: ty,
                    color: '#e879f9', t: 0, flightDur: 0.21, arc: 20, style: 'star', big: isCrit, trail: []
                });
                break;
            case 'rune_disc':
                this.projectiles.push({
                    fromX: ox + dir * 20, fromY: oy,
                    toX: target.baseX, toY: ty,
                    color: '#c084fc', t: 0, flightDur: 0.21, arc: 8, style: 'disc', big: isCrit, trail: []
                });
                break;
            case 'vine_whip':
                this.beams.push({
                    x1: ox + dir * 18, y1: oy + 2,
                    x2: target.baseX, y2: ty,
                    width: 8, color: '#4ade80', age: 0, life: 0.28, maxLife: 0.28
                });
                break;
            case 'shadow_chain':
                this.beams.push({
                    x1: ox + dir * 18, y1: oy,
                    x2: target.baseX, y2: ty,
                    width: 9, color: '#dc2626', age: 0, life: 0.30, maxLife: 0.30
                });
                break;
            case 'light_lance':
                this.projectiles.push({
                    fromX: ox + dir * 20, fromY: oy - 4,
                    toX: target.baseX, toY: ty,
                    color: '#fef08a', t: 0, flightDur: 0.19, arc: 10, style: 'lance', big: isCrit, trail: []
                });
                break;
            case 'gate_weapon': {
                const gx = ox + dir * 24;
                const gy = oy - 6;
                this.skyRunes.push({
                    x: gx, y: gy, r: 22,
                    color: '#facc15', rot: 0, life: 0.34, maxLife: 0.34
                });
                this.projectiles.push({
                    fromX: gx, fromY: gy - 3,
                    toX: target.baseX, toY: ty,
                    color: '#facc15', t: 0, flightDur: 0.17, arc: 6, style: 'lance', big: true, trail: []
                });
                this.projectiles.push({
                    fromX: gx - dir * 4, fromY: gy + 7,
                    toX: target.baseX, toY: ty + 4,
                    color: '#ef4444', t: -0.05, flightDur: 0.17, arc: 4, style: 'lance', big: isCrit, trail: []
                });
                break;
            }
            case 'mini_thunder':
                this.lightnings.push({
                    x: target.baseX, yBottom: target.baseY + 14,
                    color: '#facc15', life: 0.28, maxLife: 0.28,
                    regenTimer: 0.04, branches: this._buildLightningPath(target.baseX, target.baseY + 14)
                });
                break;
            default:
                this.projectiles.push({
                    fromX: ox + dir * 20, fromY: oy,
                    toX: target.baseX, toY: ty,
                    color, t: 0, flightDur: 0.20, arc: 10, style: 'orb', big: isCrit, trail: []
                });
        }
    }

    _scheduleBasicAttack(batch) {
        const atkIdx = batch.indices[0];
        const atkEv = this.events[atkIdx];
        const deathEntries = batch.indices.slice(1).map(idx => ({ idx, ev: this.events[idx] }));
        const actor = atkEv.actorUnitId ? this.units.get(atkEv.actorUnitId) : null;
        const target = atkEv.targetUnitId ? this.units.get(atkEv.targetUnitId) : null;

        this._logEventOnce(atkIdx, atkEv);
        if (!actor || !target) {
            this._applyEventOnce(atkIdx, atkEv);
            deathEntries.forEach(d => {
                this._logEventOnce(d.idx, d.ev);
                this._applyEventOnce(d.idx, d.ev);
            });
            return 0.3;
        }

        const profile = this._getHeroProfile(actor);
        const dir = actor.playerSide ? 1 : -1;
        actor.isActiveActor = true;

        const applyImpact = () => {
            this._applyEventOnce(atkIdx, atkEv);
            const shieldBefore = target.shield;
            this._triggerHurt(target, atkEv.crit || profile.basicAnim === 'hammer_smash', '#ffffff', dir);

            const slashColor = atkEv.crit ? '#facc15' : (actor.accentColor || profile.color || actor.factionColor);
            const flipVfx = !actor.playerSide;

            const bodyY = this._unitBaseBodyY(target);
            if (profile.basicAnim === 'venom_x') {
                this._spawnPaintedVfx('slash', target.baseX, bodyY, 86, -0.55, 0.30, flipVfx);
                this._spawnPaintedVfx('slash', target.baseX, bodyY, 86, 0.55, 0.30, !flipVfx);
            } else if (profile.basicAnim === 'shield_bash') {
                this._spawnPaintedVfx('magic', target.baseX, bodyY, 92, 0, 0.32, flipVfx);
                this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, false);
                this._spawnGroundDecal(target.baseX, target.baseY + 18, 26);
                this.rings.push({ x: target.baseX, y: target.baseY + 12, color: '#67e8f9', maxR: 40, life: 0.30, maxLife: 0.30 });
            } else if (profile.basicAnim === 'hammer_smash') {
                this._spawnPaintedVfx('explosion', target.baseX, bodyY, 100, 0, 0.36, flipVfx);
                this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, true);
                this._spawnGroundDecal(target.baseX, target.baseY + 18, 32);
                this.rings.push({ x: target.baseX, y: target.baseY + 18, color: '#fb923c', maxR: 46, life: 0.32, maxLife: 0.32 });
                this._addCameraImpulse(0, 150);
            } else if (profile.basicAnim === 'sun_spear') {
                this.beams.push({ x1: actor.x + dir * 10, y1: this._unitBodyY(actor), x2: target.baseX + dir * 14, y2: bodyY, width: 9, color: '#facc15', age: 0, life: 0.24, maxLife: 0.24 });
                this._spawnPaintedVfx('slash', target.baseX, bodyY, 92, 0, 0.30, flipVfx);
            } else if (profile.basicAnim === 'astral_greatsword') {
                this._spawnPaintedVfx('slash', target.baseX, bodyY, atkEv.crit ? 114 : 96, -0.34, 0.32, flipVfx);
                this._spawnPaintedVfx('slash', target.baseX, bodyY, atkEv.crit ? 104 : 88, 0.42, 0.30, flipVfx);
                this._spawnBurst(target.baseX, bodyY, '#c7d2fe', 7, 'star');
            } else if (profile.basicAnim === 'blood_cleave' || profile.basicAnim === 'wind_slash') {
                this._spawnPaintedVfx('slash', target.baseX, bodyY, atkEv.crit ? 104 : 88, (Math.random() - 0.5) * 0.45, 0.32, flipVfx);
                this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 16, false);
            } else if (profile.basicAnim === 'shooting_star' || profile.basicAnim === 'rune_disc' || profile.basicAnim === 'railbolt' || profile.basicAnim === 'mini_thunder') {
                this._spawnPaintedVfx('magic', target.baseX, bodyY, atkEv.crit ? 96 : 78, Math.random() * 0.6, 0.32, flipVfx);
            } else if (profile.basicAnim === 'nano_beam' || profile.basicAnim === 'vine_whip' || profile.basicAnim === 'light_lance') {
                this._spawnPaintedVfx('heal', target.baseX, bodyY, 76, 0, 0.30, false);
            } else {
                this._spawnSlash(target.baseX, bodyY, slashColor, actor.playerSide ? -0.22 : Math.PI + 0.22, atkEv.crit);
            }

            if (atkEv.crit) {
                this._spawnGroundDecal(target.baseX, target.baseY + 18, 24);
            }

            if (shieldBefore > 0) {
                this.rings.push({ x: target.baseX, y: target.baseY, color: '#67e8f9', maxR: 30, life: 0.24, maxLife: 0.24 });
            } else {
                this.rings.push({ x: target.baseX, y: target.baseY + 14, color: slashColor, maxR: atkEv.crit ? 36 : 26, life: 0.26, maxLife: 0.26 });
            }

            const dmgColor = atkEv.crit ? '#facc15' : '#ffffff';
            const prefix = atkEv.crit ? '💥 ' : '-';
            this._addFloatingText(target.baseX, target.baseY - 62, `${prefix}${this._fmtCompact(atkEv.amount)}`, dmgColor, atkEv.crit ? 16 : 13);
            if (atkEv.factionCounter) {
                this._addFloatingText(target.baseX, target.baseY - 78, 'KHẮC CHẾ!', '#38bdf8', 10);
            }

            for (const d of deathEntries) {
                this._logEventOnce(d.idx, d.ev);
                this._applyEventOnce(d.idx, d.ev);
                if (d.ev.targetUnitId) {
                    const dtgt = this.units.get(d.ev.targetUnitId);
                    if (dtgt) this._spawnDeathEffect(dtgt);
                }
            }
        };

        if (profile.style === 'BLINK') {
            const is12f = this._is12FrameUnit(actor);
            const dur = is12f ? 0.54 : 0.50;
            let smokeIn = false;
            let smokeOut = false;
            let slashSmear = false;
            let followSmear = false;
            let afterT = 0;
            // Always dash in front of the enemy facing directly at them
            const blinkX = clamp(target.baseX - dir * 44, 44, this.logicalWidth - 44);
            const blinkY = target.baseY;
            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers: [{ at: 0.20, fired: false, fn: applyImpact }],
                motionFn: (t, _prev, dt) => {
                    if (is12f) {
                        if (t < 0.09) {
                            actor.animState = 'MOVE';
                            actor.sheetFrame = 2;
                            if (!smokeIn) {
                                smokeIn = true;
                                this._spawnBurst(actor.baseX, actor.baseY, '#fb7185', 10, 'smoke_dark');
                            }
                            const p = smoothstep(t / 0.09);
                            actor.ghostAlpha = 1 - p * 0.85;
                            actor.lean = -dir * 0.05 * p;
                            actor.scaleX = lerp(1, 1.06, p);
                            actor.scaleY = lerp(1, 0.94, p);
                        } else if (t < 0.17) {
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 5;
                            const p = smoothstep((t - 0.09) / 0.08);
                            actor.ghostAlpha = 0.25 + p * 0.75;
                            actor.x = blinkX;
                            actor.y = blinkY;
                            actor.lean = -dir * 0.04;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                        } else if (t < 0.25) {
                            actor.animState = 'ATTACK';
                            if (!slashSmear) {
                                slashSmear = true;
                                this._spawnAfterimage(actor, '#f43f5e', 0.10);
                            }
                            actor.sheetFrame = 6;
                            actor.ghostAlpha = 1;
                            actor.x = blinkX;
                            actor.y = blinkY;
                            actor.lean = dir * 0.12;
                            actor.scaleX = 1.05;
                            actor.scaleY = 0.96;
                        } else if (t < 0.34) {
                            actor.animState = 'ATTACK';
                            if (!followSmear) {
                                followSmear = true;
                                this._spawnAfterimage(actor, '#fb7185', 0.10);
                            }
                            actor.sheetFrame = 7;
                            actor.ghostAlpha = 1;
                            actor.x = blinkX;
                            actor.y = blinkY;
                            actor.lean = dir * 0.05;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                        } else {
                            if (!smokeOut) {
                                smokeOut = true;
                                this._spawnBurst(blinkX, blinkY, '#f43f5e', 8, 'smoke_dark');
                            }
                            const p = easeInOutQuad(clamp((t - 0.34) / (dur - 0.34), 0, 1));
                            actor.animState = p < 0.96 ? 'MOVE' : 'IDLE';
                            actor.sheetFrame = p < 0.74 ? 3 : (p < 0.96 ? 10 : -1);
                            actor.x = lerp(blinkX, actor.baseX, p);
                            actor.y = lerp(blinkY, actor.baseY, p);
                            actor.ghostAlpha = 0.45 + p * 0.55;
                            actor.lean = p < 0.74 ? -dir * 0.09 * Math.sin(p * Math.PI) : 0;
                            if (p < 0.70) {
                                afterT += dt;
                                if (afterT >= 0.036) {
                                    afterT = 0;
                                    this._spawnAfterimage(actor, '#f43f5e', 0.18);
                                }
                            }
                        }
                        return;
                    }
                    if (t < 0.09) {
                        actor.animState = 'MOVE';
                        actor.sheetFrame = 0;
                        if (!smokeIn) {
                            smokeIn = true;
                            this._spawnBurst(actor.baseX, actor.baseY, '#fb7185', 10, 'smoke_dark');
                        }
                        actor.ghostAlpha = 1 - smoothstep(t / 0.09) * 0.78;
                    } else if (t < 0.31) {
                        actor.animState = 'ATTACK';
                        actor.sheetFrame = t < 0.24 ? 1 : 2;
                        actor.ghostAlpha = 0.96;
                        actor.x = blinkX;
                        actor.y = blinkY;
                        actor.lean = dir * 0.08;
                        afterT += dt;
                        if (afterT >= 0.036) {
                            afterT = 0;
                            this._spawnAfterimage(actor, '#f43f5e', 0.22);
                        }
                    } else {
                        actor.animState = 'MOVE';
                        actor.sheetFrame = -1;
                        if (!smokeOut) {
                            smokeOut = true;
                            this._spawnBurst(blinkX, blinkY, '#f43f5e', 8, 'smoke_dark');
                        }
                        const p = easeOutCubic((t - 0.31) / 0.19);
                        actor.x = lerp(blinkX, actor.baseX, p);
                        actor.y = lerp(blinkY, actor.baseY, p);
                        actor.ghostAlpha = 0.35 + p * 0.65;
                        actor.lean = 0;
                    }
                }
            };
            return dur + 0.04;
        }

        if (profile.style === 'MELEE') {
            const is12f = this._is12FrameUnit(actor);
            const isTohkaBasic = is12f && actor.templateCode === 'DIV_TOHKA';
            const dur = isTohkaBasic ? 0.64 : (is12f ? 0.56 : (profile.basicAnim === 'flame_combo' ? 0.58 : 0.54));
            const crouchX = actor.baseX - dir * 8;
            const strikeX = clamp(target.baseX - dir * 46, 42, this.logicalWidth - 42);
            const strikeY = target.baseY;
            let afterTimer = 0;
            let dustSpawned = false;
            const triggers = profile.basicAnim === 'flame_combo'
                ? [
                    { at: 0.22, fired: false, fn: () => {
                        this._spawnPaintedVfx('slash', target.baseX, target.baseY - 4, 82, -0.35, 0.26, !actor.playerSide);
                        this._spawnBurst(target.baseX, target.baseY, '#f97316', 8, 'spark');
                        target.hitFlash = 0.65;
                        target.recoilX = target.playerSide ? -7 : 7;
                    }},
                    { at: 0.32, fired: false, fn: applyImpact }
                ]
                : [{ at: isTohkaBasic ? 0.27 : 0.26, fired: false, fn: applyImpact }];

            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    if (isTohkaBasic) {
                        // Tohka Basic (8 stabilized frames):
                        // 0.00-0.07s crouch (#0->#1) -> 0.07-0.20s dash & raise sword (#1->#2) ->
                        // 0.20-0.34s exact cleave at strikeX (#2->#3->#4, exact #3 slash arc synced to t=0.27s!) ->
                        // 0.34-0.44s follow-through (#4->#5) -> 0.44-0.64s smooth dash back (#5->#7 -> 60fps Idle)
                        actor.smoothPose = null;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.jumpY = 0;
                        let framePos = 0;
                        if (t < 0.07) {
                            const p = smoothstep(t / 0.07);
                            actor.animState = 'MOVE';
                            actor.sheetFrame = 2;
                            actor.x = lerp(actor.baseX, crouchX, p);
                            actor.y = actor.baseY;
                            actor.lean = -dir * 0.03 * p;
                            actor.castGlow = p * 0.30;
                            framePos = lerp(0.0, 1.0, p);
                        } else if (t < 0.20) {
                            const p = easeOutCubic((t - 0.07) / 0.13);
                            actor.animState = 'MOVE';
                            actor.sheetFrame = 3;
                            if (!dustSpawned) {
                                dustSpawned = true;
                                this._spawnTakeoffDust(actor.baseX, actor.baseY + 20, -dir);
                            }
                            actor.x = lerp(crouchX, strikeX, p);
                            actor.y = lerp(actor.baseY, strikeY, p);
                            actor.lean = dir * 0.06 * Math.sin(p * Math.PI);
                            actor.castGlow = lerp(0.30, 0.72, p);
                            framePos = lerp(1.0, 2.0, p);
                            afterTimer += dt;
                            if (afterTimer >= 0.032 && p < 0.88) {
                                afterTimer = 0;
                                this._spawnAfterimage(actor, profile.color, 0.18);
                            }
                        } else if (t < 0.34) {
                            const p = clamp((t - 0.20) / 0.14, 0, 1);
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 6;
                            actor.x = strikeX;
                            actor.y = strikeY;
                            actor.lean = dir * 0.04 * Math.sin(p * Math.PI);
                            actor.castGlow = lerp(0.75, 0.92, Math.sin(p * Math.PI));
                            // Hits exact frame #3.0 at t=0.27s (p=0.50) — 100% locked to astral_greatsword slash VFX!
                            framePos = lerp(2.0, 4.0, p);
                        } else if (t < 0.44) {
                            const p = smoothstep((t - 0.34) / 0.10);
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 7;
                            actor.x = strikeX;
                            actor.y = strikeY;
                            actor.lean = 0;
                            actor.castGlow = lerp(0.42, 0.12, p);
                            framePos = lerp(4.0, 5.0, p);
                        } else {
                            const p = easeInOutQuad(clamp((t - 0.44) / Math.max(0.08, dur - 0.44), 0, 1));
                            actor.x = lerp(strikeX, actor.baseX, p);
                            actor.y = lerp(strikeY, actor.baseY, p);
                            actor.lean = -dir * 0.05 * Math.sin(p * Math.PI);
                            actor.castGlow = lerp(0.12, 0, p);
                            framePos = lerp(5.0, 7.0, p);
                            if (p < 0.96) {
                                actor.animState = 'MOVE';
                                actor.sheetFrame = p < 0.72 ? 3 : 10;
                            } else {
                                actor.animState = 'IDLE';
                                actor.sheetFrame = -1;
                                actor.actionClip = null;
                                actor.lean = 0;
                                actor.castGlow = 0;
                                actor.x = actor.baseX;
                                actor.y = actor.baseY;
                                return;
                            }
                        }
                        actor.actionClip = { type: 'basic', tNorm: clamp(framePos / 7, 0, 0.999) };
                        return;
                    }
                    if (is12f) {
                        if (t < 0.10) {
                            // 2: CROUCH anticipation
                            actor.animState = 'MOVE';
                            actor.sheetFrame = 2;
                            const p = smoothstep(t / 0.10);
                            actor.x = lerp(actor.baseX, crouchX, p);
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                            actor.lean = -dir * 0.04 * p;
                        } else if (t < 0.21) {
                            // 3: DASH forward
                            actor.animState = 'MOVE';
                            actor.sheetFrame = 3;
                            if (!dustSpawned) {
                                dustSpawned = true;
                                this._spawnTakeoffDust(actor.baseX, actor.baseY + 20, -dir);
                            }
                            const p = easeOutCubic(clamp((t - 0.10) / 0.11, 0, 1));
                            actor.x = lerp(crouchX, strikeX, p);
                            actor.y = lerp(actor.baseY, strikeY, p);
                            actor.jumpY = 0;
                            actor.lean = dir * 0.10 * (1 - p * 0.4);
                            afterTimer += dt;
                            if (afterTimer >= 0.032 && p < 0.92) {
                                afterTimer = 0;
                                this._spawnAfterimage(actor, profile.color, 0.20);
                            }
                        } else if (t < 0.245) {
                            // 5: Quick overhead raise before cleave
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 5;
                            actor.x = strikeX;
                            actor.y = strikeY;
                            actor.jumpY = 0;
                            actor.lean = -dir * 0.04;
                        } else if (t < 0.30) {
                            // 6: MID_SLASH peak impact
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 6;
                            actor.x = strikeX;
                            actor.y = strikeY;
                            actor.jumpY = 0;
                            actor.lean = dir * 0.08;
                        } else if (t < 0.39) {
                            // 7: FOLLOW lunge follow-through
                            actor.animState = 'ATTACK';
                            actor.sheetFrame = 7;
                            actor.x = strikeX;
                            actor.y = strikeY;
                            actor.jumpY = 0;
                            actor.lean = dir * 0.04;
                        } else {
                            // 3: DASH return -> 10: LAND_RECOVER -> Idle
                            const p = easeInOutQuad(clamp((t - 0.39) / (dur - 0.39), 0, 1));
                            actor.animState = p < 0.96 ? 'MOVE' : 'IDLE';
                            actor.sheetFrame = p < 0.72 ? 3 : (p < 0.96 ? 10 : -1);
                            actor.x = lerp(strikeX, actor.baseX, p);
                            actor.y = lerp(strikeY, actor.baseY, p);
                            actor.jumpY = 0;
                            actor.lean = p < 0.72 ? -dir * 0.08 * Math.sin(p * Math.PI) : 0;
                        }
                        return;
                    }
                    const followStart = profile.basicAnim === 'flame_combo' ? 0.32 : 0.27;
                    const returnStart = profile.basicAnim === 'flame_combo' ? 0.42 : 0.38;
                    if (t < 0.11) {
                        // Frame 0: Windup crouch!
                        actor.animState = 'MOVE';
                        actor.sheetFrame = 0;
                        const p = smoothstep(t / 0.11);
                        actor.x = lerp(actor.baseX, crouchX, p);
                    } else if (t < followStart) {
                        // Frame 1: Dash & Peak Strike!
                        actor.animState = 'ATTACK';
                        actor.sheetFrame = 1;
                        if (!dustSpawned) {
                            dustSpawned = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 20, -dir);
                        }
                        const p = easeOutCubic(clamp((t - 0.11) / 0.14, 0, 1));
                        actor.x = lerp(crouchX, strikeX, p);
                        actor.y = lerp(actor.baseY, strikeY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * (profile.basicAnim === 'hammer_smash' ? 22 : 12);
                        afterTimer += dt;
                        if (afterTimer >= 0.036 && p < 0.95) {
                            afterTimer = 0;
                            this._spawnAfterimage(actor, profile.color, 0.22);
                        }
                    } else if (t < returnStart) {
                        // Frame 2: Planted Follow-Through!
                        actor.animState = 'ATTACK';
                        actor.sheetFrame = 2;
                        actor.x = strikeX;
                        actor.y = strikeY;
                        actor.jumpY = 0;
                    } else {
                        // Return leap to formation slot
                        actor.animState = 'MOVE';
                        actor.sheetFrame = -1;
                        const p = easeInOutQuad((t - returnStart) / (dur - returnStart));
                        actor.x = lerp(strikeX, actor.baseX, p);
                        actor.y = lerp(strikeY, actor.baseY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * 16;
                    }
                }
            };
            return dur + 0.04;
        }

        // RANGED basic attack — smooth 12-frame cast in-place with subtle recoil & smear ghosts
        const is12fRanged = this._is12FrameUnit(actor);
        const isGilBasic = is12fRanged && actor.templateCode === 'DIV_GILGAMESH';
        const dur = isGilBasic ? 0.66 : 0.56;
        const fireAt = isGilBasic ? 0.24 : 0.16;
        let projFired = false;
        let rChargeSmear = false;
        let rReleaseSmear = false;
        let rFollowSmear = false;
        const impactAt = isGilBasic
            ? 0.41
            : ((profile.basicAnim === 'nano_beam' || profile.basicAnim === 'vine_whip' || profile.basicAnim === 'shadow_chain') ? 0.24 : 0.37);
        this.activeAction = {
            elapsed: 0,
            duration: dur,
            actor,
            rawIndices: batch.indices,
            triggers: [
                {
                    at: fireAt,
                    fired: false,
                    fn: () => {
                        if (projFired) return;
                        projFired = true;
                        this._launchBasicHeroVfx(profile.basicAnim, actor, target, actor.accentColor || profile.color || actor.factionColor, atkEv.crit);
                    }
                },
                { at: impactAt, fired: false, fn: applyImpact }
            ],
            motionFn: (t) => {
                actor.x = actor.baseX;
                actor.y = actor.baseY;
                actor.jumpY = 0;
                if (isGilBasic) {
                    // Phase-locked Basic Attack:
                    // 0.00-0.18s: windup (#0->#3) -> 0.18-0.30s: forward hand sweep (#3->#5, fires right at t=0.24s!)
                    // -> 0.30-0.44s: follow-through hold (#5) during flight/impact -> 0.44-0.66s: fold back (#5->#7)
                    const pProg = clamp(t / dur, 0, 1);
                    if (pProg >= 0.98) {
                        actor.animState = 'IDLE';
                        actor.sheetFrame = -1;
                        actor.smoothPose = null;
                        actor.actionClip = null;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else {
                        actor.animState = 'ATTACK';
                        let fPos = 0;
                        if (t < 0.18) {
                            fPos = lerp(0, 3, smoothstep(t / 0.18));
                        } else if (t < 0.30) {
                            fPos = lerp(3, 5, smoothstep((t - 0.18) / 0.12));
                        } else if (t < 0.44) {
                            fPos = lerp(5, 5.4, (t - 0.30) / 0.14);
                        } else {
                            fPos = lerp(5.4, 7, smoothstep((t - 0.44) / (dur - 0.44)));
                        }
                        actor.actionClip = { type: 'basic', tNorm: clamp(fPos / 7, 0, 0.9999) };
                        actor.castGlow = t < 0.44 ? Math.sin(clamp(t / 0.44, 0, 1) * Math.PI) * 0.55 : 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    }
                    return;
                }
                if (is12fRanged) {
                    if (t < 0.09) {
                        actor.animState = 'ATTACK';
                        actor.sheetFrame = 2;
                        const p = smoothstep(t / 0.09);
                        actor.castGlow = p * 0.6;
                        actor.lean = -dir * 0.03 * p;
                        actor.scaleX = lerp(1, 1.03, p);
                        actor.scaleY = lerp(1, 0.97, p);
                    } else if (t < 0.16) {
                        actor.animState = 'ATTACK';
                        if (!rChargeSmear) {
                            rChargeSmear = true;
                            this._spawnAfterimage(actor, profile.color, 0.09);
                        }
                        actor.sheetFrame = 5;
                        const p = smoothstep((t - 0.09) / 0.07);
                        actor.castGlow = 0.6 + p * 0.4;
                        actor.lean = -dir * 0.04;
                        actor.scaleX = 1;
                        actor.scaleY = 1 + 0.03 * p;
                    } else if (t < 0.28) {
                        actor.animState = 'ATTACK';
                        if (!rReleaseSmear) {
                            rReleaseSmear = true;
                            this._spawnAfterimage(actor, profile.color, 0.10);
                        }
                        actor.sheetFrame = 6;
                        const rp = smoothstep((t - 0.16) / 0.12);
                        actor.castGlow = Math.max(0.2, 1 - rp * 0.7);
                        actor.lean = lerp(dir * 0.06, dir * 0.02, rp);
                        actor.scaleX = 1 + 0.04 * (1 - rp);
                        actor.scaleY = 1 - 0.03 * (1 - rp);
                    } else if (t < 0.42) {
                        actor.animState = 'ATTACK';
                        if (!rFollowSmear) {
                            rFollowSmear = true;
                            this._spawnAfterimage(actor, profile.color, 0.09);
                        }
                        actor.sheetFrame = 7;
                        const fp = clamp((t - 0.28) / 0.14, 0, 1);
                        actor.castGlow = 0.2 * (1 - fp);
                        actor.lean = lerp(dir * 0.02, 0, fp);
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else if (t < 0.51) {
                        actor.animState = 'ATTACK';
                        actor.sheetFrame = 10;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else {
                        actor.animState = 'IDLE';
                        actor.sheetFrame = -1;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    }
                    return;
                }
                if (t < 0.16) {
                    actor.animState = 'ATTACK';
                    actor.sheetFrame = 0;
                    actor.castGlow = smoothstep(t / 0.16);
                } else if (t < 0.30) {
                    actor.animState = 'ATTACK';
                    actor.sheetFrame = 1;
                    const rp = smoothstep((t - 0.16) / 0.14);
                    actor.castGlow = Math.max(0, 1 - rp);
                } else if (t < 0.44) {
                    actor.animState = 'ATTACK';
                    actor.sheetFrame = 2;
                    actor.castGlow = 0;
                } else {
                    actor.animState = 'IDLE';
                    actor.sheetFrame = -1;
                    actor.castGlow = 0;
                }
            }
        };
        return dur + 0.04;
    }

    _schedulePassiveBatch(batch) {
        let duration = 0.36;
        for (const idx of batch.indices) {
            const ev = this.events[idx];
            this._logEventOnce(idx, ev);
            this._applyEventOnce(idx, ev);
            const actor = ev.actorUnitId ? this.units.get(ev.actorUnitId) : null;
            const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
            if (ev.type === 'DEATH') {
                if (target) this._spawnDeathEffect(target);
                continue;
            }
            if (!target) continue;

            if (ev.skillName === 'Hồi Sinh') {
                this._spawnBurst(target.baseX, target.baseY - 10, '#f97316', 12, 'star');
                this._spawnBurst(target.baseX, target.baseY - 16, '#fde047', 8, 'star');
                this._spawnPaintedVfx('heal', target.baseX, target.baseY - 6, 92, 0, 0.42, false);
                this._addFloatingText(target.baseX, target.baseY - 70, `🔥 HỒI SINH! +${this._fmtCompact(ev.amount)}`, '#fde047', 13);
                duration = Math.max(duration, 0.56);
            } else if (ev.skillName === 'Hút Máu') {
                this._spawnPaintedVfx('heal', target.baseX, target.baseY - 6, 62, 0, 0.24, false);
                this._addFloatingText(target.baseX, target.baseY - 62, `🩸 +${this._fmtCompact(ev.amount)} HP`, '#4ade80', 11);
                duration = Math.min(duration, 0.26);
            } else if (ev.appliedStatus === 'SHIELD') {
                target.shieldFlash = 1.0;
                this._spawnBurst(target.baseX, target.baseY, '#67e8f9', 6, 'star');
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ ${ev.skillName} 🛡️`, '#67e8f9', 11);
            } else if (ev.appliedStatus === 'ATK_UP') {
                this._spawnBurst(target.baseX, target.baseY, '#facc15', 7, 'star');
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ +${ev.amount}% Công`, '#facc15', 11);
            } else if (actor && target && actor.playerSide !== target.playerSide) {
                const dir = actor.playerSide ? 1 : -1;
                const isReflect = ev.skillName === 'Phản Chấn';
                if (!isReflect && actor.currentHp > 0) {
                    actor.animState = 'ATTACK';
                    actor.sheetFrame = this._is12FrameUnit(actor) ? 6 : 1;
                    actor.passivePoseTimer = 0.30;
                    actor.recoilX = dir * 10;
                }
                this._triggerHurt(target, false, isReflect ? '#fb923c' : '#fde047', dir);
                if (isReflect) {
                    this._spawnBurst(target.baseX, this._unitBaseBodyY(target), '#fb923c', 8, 'star');
                    this._addFloatingText(actor.baseX, actor.baseY - 68, `✴️ ${ev.skillName}`, '#fb923c', 10);
                    this._addFloatingText(target.baseX, target.baseY - 60, `-${this._fmtCompact(ev.amount)}`, '#fb923c', 13);
                } else {
                    this._spawnPaintedVfx('slash', target.baseX, this._unitBaseBodyY(target), 92, 0, 0.28, !actor.playerSide);
                    this._addFloatingText(actor.baseX, actor.baseY - 68, `✨ ${ev.skillName}`, '#facc15', 10);
                    this._addFloatingText(target.baseX, target.baseY - 60, `-${this._fmtCompact(ev.amount)}`, '#fbbf24', 14);
                }
            } else if (ev.skillName === 'Né tránh') {
                const sidestep = target.playerSide ? -12 : 12;
                target.recoilX = sidestep;
                this._spawnBurst(target.baseX, target.baseY - 12, '#7dd3fc', 6, 'star');
                this._addFloatingText(target.baseX, target.baseY - 64, '💨 NÉ TRÁNH!', '#7dd3fc', 12);
                duration = Math.min(duration, 0.28);
            } else if ((ev.amount || 0) <= 0) {
                // Cleanse / non-heal passive (e.g., Thanh Tẩy)
                this._spawnBurst(target.baseX, target.baseY - 12, '#38bdf8', 8, 'star');
                this._addFloatingText(target.baseX, target.baseY - 64, `✨ ${ev.skillName}!`, '#38bdf8', 11);
            } else {
                this._spawnPaintedVfx('heal', target.baseX, target.baseY - 6, 72, 0, 0.28, false);
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ +${this._fmtCompact(ev.amount)} HP`, '#4ade80', 11);
            }
        }
        return duration;
    }

    _scheduleUltimateBatch(batch, isUltimate = true) {
        const primaryIdx = batch.indices[0];
        const primary = this.events[primaryIdx];
        const actor = primary.actorUnitId ? this.units.get(primary.actorUnitId) : null;

        if (!actor) {
            for (const idx of batch.indices) {
                this._logEventOnce(idx, this.events[idx]);
                this._applyEventOnce(idx, this.events[idx]);
            }
            return 0.4;
        }

        const profile = this._getHeroProfile(actor);
        const is12f = this._is12FrameUnit(actor);
        const dir = actor.playerSide ? 1 : -1;
        actor.isActiveActor = true;
        actor.animState = 'SKILL';
        actor.sheetFrame = is12f ? 2 : 0;

        const effectEntries = [];
        const deathByTarget = new Map();
        for (const idx of batch.indices) {
            const ev = this.events[idx];
            this._logEventOnce(idx, ev);
            if (ev.type === 'DEATH' && ev.targetUnitId) {
                deathByTarget.set(ev.targetUnitId, { idx, ev });
            } else {
                effectEntries.push({ idx, ev });
            }
        }

        const enemyTargets = [];
        const allyTargets = [];
        const seenEnemy = new Set();
        const seenAlly = new Set();
        for (const e of effectEntries) {
            if (!e.ev.targetUnitId) continue;
            const u = this.units.get(e.ev.targetUnitId);
            if (!u) continue;
            if (u.playerSide !== actor.playerSide) {
                if (!seenEnemy.has(e.ev.targetUnitId)) {
                    seenEnemy.add(e.ev.targetUnitId);
                    enemyTargets.push(u);
                }
            } else {
                if (!seenAlly.has(e.ev.targetUnitId)) {
                    seenAlly.add(e.ev.targetUnitId);
                    allyTargets.push(u);
                }
            }
        }
        const vfxTargets = enemyTargets.length > 0 ? enemyTargets : allyTargets;
        const isTohkaOmnislash = !isUltimate && actor.templateCode === 'DIV_TOHKA' && enemyTargets.length > 0;
        const isTohkaUltWave = isUltimate && actor.templateCode === 'DIV_TOHKA' && enemyTargets.length > 0;
        const isGilgameshKn1 = !isUltimate && actor.templateCode === 'DIV_GILGAMESH' && enemyTargets.length > 0;
        const isGilgameshUlt = isUltimate && actor.templateCode === 'DIV_GILGAMESH' && enemyTargets.length > 0;

        if (isUltimate) {
            this.targetDimAlpha = 0.28;
            if (!isGilgameshUlt && !isTohkaUltWave) {
                this.ultimateBanner = {
                    header: `⚡ TUYỆT KỸ — ${actor.name.toUpperCase()}`,
                    skillName: primary.skillName || 'Tuyệt Kỹ',
                    color: actor.factionColor || profile.color,
                    assetKey: actor.assetKey,
                    isUltimate: true,
                    elapsed: 0,
                    ttl: 1.05
                };
            } else {
                this.ultimateBanner = null;
            }
        } else {
            this.targetDimAlpha = isTohkaOmnislash ? 0.16 : 0.10;
            this.ultimateBanner = {
                header: actor.name,
                skillName: primary.skillName || 'Kỹ Năng',
                color: actor.factionColor || profile.color,
                assetKey: actor.assetKey,
                isUltimate: false,
                elapsed: 0,
                ttl: 0.78
            };
        }

        const chargeEnd = isUltimate ? 0.16 : 0.08;
        const windupEnd = isUltimate ? 0.36 : 0.22;
        const impactAt = isUltimate ? 0.48 : 0.32;
        const strikeEnd = isUltimate ? 0.70 : 0.48;
        const followEnd = isUltimate ? 0.92 : 0.66;
        const dur = isGilgameshUlt ? 1.76 : (isGilgameshKn1 ? 1.14 : (isTohkaOmnislash ? 1.48 : (isTohkaUltWave ? 1.42 : (isUltimate ? 1.24 : 0.88))));

        let batchTotalDmg = 0;
        let batchTotalHeal = 0;
        for (const e of effectEntries) {
            if (e.ev.type === 'ACTIVE_SKILL' || e.ev.type === 'ULTIMATE') {
                batchTotalDmg += (e.ev.amount || 0);
            } else if (e.ev.type === 'HEAL') {
                batchTotalHeal += (e.ev.amount || 0);
            }
        }

        for (let i = 0; i < 12; i++) {
            const ang = (Math.PI * 2 * i) / 12;
            const dist = 38 + Math.random() * 14;
            this.particles.push({
                kind: 'star',
                x: actor.baseX + Math.cos(ang) * dist,
                y: actor.baseY + Math.sin(ang) * dist,
                vx: -Math.cos(ang) * dist * 2.4,
                vy: -Math.sin(ang) * dist * 2.4,
                life: 0.34,
                maxLife: 0.34,
                color: profile.color,
                size: 3.4
            });
        }

        const triggers = [];
        if (!this.previewMode && (batchTotalDmg > 0 || batchTotalHeal > 0)) {
            const summaryAt = isGilgameshUlt ? 1.16 : (isGilgameshKn1 ? 0.62 : (impactAt + (isTohkaOmnislash ? 0.34 : 0.10)));
            triggers.push({
                at: summaryAt,
                fn: () => {
                    const isHeal = batchTotalHeal > 0 && batchTotalDmg <= 0;
                    this.totalSummary = {
                        kind: isHeal ? 'HEAL' : 'DAMAGE',
                        label: isHeal ? 'Tổng trị liệu' : 'Tổng sát thương',
                        value: isHeal ? batchTotalHeal : batchTotalDmg,
                        elapsed: 0,
                        life: 1.05,
                        maxLife: 1.05
                    };
                }
            });
        }

        const getEventHits = (ev) => (Array.isArray(ev.hitDamages) && ev.hitDamages.length > 0 ? ev.hitDamages : [ev.amount]);

        const applyIntermediateHit = (entry, hitDmg, hitIdx, offsetIdx = 0) => {
            const { ev } = entry;
            const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
            if (!target) return;
            let rem = Math.max(1, hitDmg);
            if (target.shield > 0) {
                const absorbed = Math.min(target.shield, rem);
                target.shield -= absorbed;
                rem -= absorbed;
            }
            const floorHp = Math.max(1, ev.targetHpAfter ?? 1);
            if (target.currentHp > floorHp && rem > 0) {
                target.currentHp = Math.max(floorHp, target.currentHp - rem);
            }
            this._triggerHurt(target, false, '#fde047', dir);
            this._spawnBurst(target.baseX, target.baseY - 6, profile.color, 4, 'spark');
            const hitJitterX = ((offsetIdx + hitIdx) % 3 - 1) * 14 + (hitIdx % 2 === 0 ? -6 : 6);
            const hitLiftY = -48 - (hitIdx % 4) * 14;
            const hitColor = ev.crit && hitIdx % 2 === 1 ? '#fde047' : '#ffffff';
            this._addFloatingText(target.baseX + hitJitterX, target.baseY + hitLiftY, `-${this._fmtCompact(hitDmg)}`, hitColor, 12.5);
        };

        const applyEffectEntry = (entry, offsetIdx = 0, finalDisplayAmount = null, allowHitstop = true) => {
            const { idx, ev } = entry;
            this._applyEventOnce(idx, ev);
            const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
            if (!target) return;

            const tx = target.x ?? target.baseX;
            const ty = target.y ?? target.baseY;
            const staggerX = ((offsetIdx % 3) - 1) * 8;
            if (ev.type === 'HEAL') {
                if (ev.amount <= 0 && target.statuses && target.statuses.includes('HEAL_BLOCK')) {
                    this._addFloatingText(tx + staggerX, ty - 62, '🚫 CẤM HỒI!', '#f87171', 12);
                } else if (ev.amount > 0) {
                    this._spawnPaintedVfx('heal', tx, ty - 6, 98, 0, 0.42, false);
                    this._spawnBurst(tx, ty, '#4ade80', 8, 'star');
                    this._addFloatingText(tx + staggerX, ty - 62, `+${this._fmtCompact(ev.amount)} HP`, '#4ade80', 13);
                } else {
                    this._spawnBurst(tx, ty, '#4ade80', 5, 'star');
                    const buffLbl = ev.appliedStatus === 'IMMUNITY' ? '✨ MIỄN NHIỄM!'
                        : (ev.appliedStatus === 'ATK_UP' ? '⬆️ TĂNG CÔNG!'
                        : (ev.appliedStatus === 'DEF_UP' ? '🛡️ TĂNG THỦ!'
                        : (ev.appliedStatus === 'SPD_UP' ? '💨 TĂNG TỐC!' : null)));
                    if (buffLbl) {
                        this._addFloatingText(tx + staggerX, ty - 62, buffLbl, '#fde047', 11);
                    }
                }
            } else if (ev.type === 'BUFF') {
                const buffMap = {
                    TAUNT: { text: '🎯 KHIÊU KHÍCH!', color: '#fb923c', fx: '#fb923c' },
                    SHIELD: { text: `🔰 +${this._fmtCompact(ev.amount)}`, color: '#67e8f9', fx: '#38bdf8' },
                    CRIT_UP: { text: '💥 TĂNG BẠO!', color: '#facc15', fx: '#facc15' },
                    ATK_UP: { text: '⬆️ TĂNG CÔNG!', color: '#facc15', fx: '#facc15' },
                    DEF_UP: { text: '🛡️ TĂNG THỦ!', color: '#60a5fa', fx: '#60a5fa' },
                    SPD_UP: { text: '💨 TĂNG TỐC!', color: '#34d399', fx: '#34d399' },
                    IMMUNITY: { text: '✨ MIỄN NHIỄM!', color: '#fde047', fx: '#fde047' }
                };
                const cfg = buffMap[ev.appliedStatus] || { text: '✨ BUFF!', color: '#67e8f9', fx: '#38bdf8' };
                if (ev.appliedStatus === 'SHIELD') {
                    target.shieldFlash = 1.0;
                    this._spawnPaintedVfx('heal', tx, ty - 6, 84, 0, 0.36, false);
                }
                this._spawnBurst(tx, ty, cfg.fx, 8, 'star');
                this._addFloatingText(tx + staggerX, ty - 62, cfg.text, cfg.color, 12);
            } else {
                this._triggerHurt(target, true, '#ffffff', dir, allowHitstop);
                const flipVfx = !actor.playerSide;
                const ultVfx = profile.ultVfx;
                const bodyY = this._unitBaseBodyY(target);
                if (ultVfx === 'METEOR_RAIN' || ultVfx === 'HELLFIRE' || ultVfx === 'FORTRESS_SLAM' || ultVfx === 'FIST_BARRAGE') {
                    this._spawnPaintedVfx('explosion', target.baseX, bodyY, 112, (Math.random() - 0.5) * 0.5, 0.42, flipVfx);
                    this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, true);
                    this._spawnGroundDecal(target.baseX, target.baseY + 18, 34);
                } else if (ultVfx === 'BLADE_WAVE' || ultVfx === 'SHADOW_BLINK' || ultVfx === 'CELESTIAL_GREATSWORD_FALL') {
                    this._spawnPaintedVfx('slash', target.baseX, bodyY, 110, (Math.random() - 0.5) * 0.5, 0.36, flipVfx);
                    this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, false);
                } else {
                    this._spawnPaintedVfx('magic', target.baseX, bodyY, 106, 0, 0.38, flipVfx);
                    this._spawnGroundDecal(target.baseX, target.baseY + 18, 28);
                }
                this.rings.push({ x: target.baseX, y: target.baseY + 14, color: profile.color, maxR: 42, life: 0.32, maxLife: 0.32 });

                const shownAmount = finalDisplayAmount !== null ? finalDisplayAmount : ev.amount;
                const isMultiFinale = finalDisplayAmount !== null;
                const dmgColor = ev.crit ? '#facc15' : '#ffffff';
                const prefix = ev.crit ? '💥 ' : '-';
                const textY = isMultiFinale ? target.baseY - 72 : target.baseY - 62;
                this._addFloatingText(target.baseX + staggerX, textY, `${prefix}${this._fmtCompact(shownAmount)}`, dmgColor, (ev.crit || isMultiFinale) ? 16 : 14);
                if (ev.factionCounter) {
                    this._addFloatingText(target.baseX + staggerX, target.baseY - 78, 'KHẮC CHẾ!', '#38bdf8', 10);
                }
            }

            if (ev.targetUnitId && deathByTarget.has(ev.targetUnitId)) {
                const d = deathByTarget.get(ev.targetUnitId);
                deathByTarget.delete(ev.targetUnitId);
                this._applyEventOnce(d.idx, d.ev);
                this._spawnDeathEffect(target);
            }
        };

        let afterT = 0;

        if (isTohkaOmnislash) {
            const g = this._getGridGeometry();
            const enemyCenterX = this.previewMode
                ? enemyTargets[0].baseX
                : (actor.playerSide ? g.rightCols[1] : g.leftCols[1]);
            const enemyCenterY = this.previewMode
                ? enemyTargets[0].baseY
                : g.midY;
            const landX = this.previewMode
                ? clamp(enemyCenterX - dir * 18, 44, this.logicalWidth - 44)
                : enemyCenterX;
            const landY = this.previewMode ? enemyCenterY + 2 : enemyCenterY;
            const crouchX = actor.baseX - dir * 6;
            const vanishX = clamp(actor.baseX + dir * (this.previewMode ? 52 : 90), 36, this.logicalWidth - 36);
            const vanishY = actor.baseY;

            // 1. Flat Dash & Vanish trigger (0.26s)
            triggers.push({
                at: 0.26,
                fired: false,
                fn: () => {
                    this.rings.push({ x: vanishX, y: vanishY + g.footOffset, color: '#67e8f9', maxR: 54, life: 0.34, maxLife: 0.34 });
                    this._spawnBurst(vanishX, vanishY - 8, '#facc15', 12, 'star');
                    this._spawnBurst(vanishX, vanishY - 8, '#67e8f9', 8, 'spark');
                    this.targetDimAlpha = 0.30;
                }
            });

            // 2. Crisp astral afterimages (bóng ảo) + wide criss-cross slashes sweeping across the middle of the enemy formation (0.29s -> 0.71s)
            const waveTimes = [0.29, 0.35, 0.41, 0.47, 0.53, 0.59, 0.65, 0.71];
            const slashPalette = ['#facc15', '#67e8f9', '#ffffff', '#c7d2fe'];
            const ghostFrames = [3, 6, 7, 4, 6, 8, 7, 3];
            const spreadX = this.previewMode ? 58 : Math.round(g.colStep * 1.55);
            const spreadY = this.previewMode ? 42 : Math.round(g.laneStep * 1.15);

            waveTimes.forEach((wt, wIdx) => {
                triggers.push({
                    at: wt,
                    fired: false,
                    fn: () => {
                        const focusT = enemyTargets.length > 0 ? enemyTargets[wIdx % enemyTargets.length] : null;
                        const anchorX = focusT ? focusT.baseX : enemyCenterX;
                        const anchorY = focusT ? focusT.baseY : enemyCenterY;
                        const sideFlip = (wIdx % 2 === 0) ? 1 : -1;
                        const ghostFrame = is12f ? ghostFrames[wIdx % ghostFrames.length] : 1;
                        const ghostCol = wIdx % 2 === 0 ? '#facc15' : '#67e8f9';

                        // Spawn glowing Tohka astral afterimage (bóng ảo) flashing right inside the enemy formation!
                        const gx = clamp(anchorX - dir * sideFlip * (24 + (wIdx % 3) * 8), 36, this.logicalWidth - 36);
                        const gy = clamp(anchorY + ((wIdx % 3) - 1) * 14, 150, this.logicalHeight - 90);
                        this._spawnAfterimage({
                            ...actor,
                            animState: 'SKILL',
                            x: gx,
                            y: gy,
                            jumpY: ghostFrame === 4 || ghostFrame === 8 ? 16 : 0,
                            sheetFrame: ghostFrame,
                            playerSide: sideFlip > 0 ? actor.playerSide : !actor.playerSide,
                            lean: dir * sideFlip * 0.14,
                            scaleX: 1.04,
                            scaleY: 0.98
                        }, ghostCol, 0.30);

                        // Secondary dash trail afterimage mid-formation on alternating waves
                        if (wIdx % 2 === 1) {
                            const gx2 = clamp(enemyCenterX + sideFlip * (18 + (wIdx % 2) * 20), 36, this.logicalWidth - 36);
                            const gy2 = clamp(enemyCenterY + (wIdx % 4 < 2 ? -24 : 24), 150, this.logicalHeight - 90);
                            this._spawnAfterimage({
                                ...actor,
                                animState: 'SKILL',
                                x: gx2,
                                y: gy2,
                                jumpY: 8,
                                sheetFrame: is12f ? 6 : 1,
                                playerSide: sideFlip < 0 ? actor.playerSide : !actor.playerSide,
                                lean: -dir * sideFlip * 0.12,
                                scaleX: 1.0,
                                scaleY: 1.0
                            }, wIdx % 4 === 1 ? '#67e8f9' : '#facc15', 0.24);
                        }

                        const burstCount = (wIdx % 2 === 0) ? 3 : 2;
                        for (let s = 0; s < burstCount; s++) {
                            let cx, cy;
                            if (s === 0) {
                                cx = anchorX + (Math.random() - 0.5) * 18;
                                cy = anchorY - 10 + (Math.random() - 0.5) * 14;
                            } else {
                                cx = enemyCenterX + (Math.random() - 0.5) * spreadX * 1.45;
                                cy = enemyCenterY - 10 + (Math.random() - 0.5) * spreadY * 1.45;
                            }
                            const ang = (s === 0 ? (sideFlip > 0 ? -0.42 : 0.42) : ((Math.random() - 0.5) * 2.4));
                            const halfLen = (this.previewMode ? 56 : 108) + Math.random() * (this.previewMode ? 24 : 38);
                            const col = slashPalette[(wIdx + s) % slashPalette.length];
                            this.slashLines.push({
                                x1: cx - Math.cos(ang) * halfLen,
                                y1: cy - Math.sin(ang) * halfLen,
                                x2: cx + Math.cos(ang) * halfLen,
                                y2: cy + Math.sin(ang) * halfLen,
                                width: 4.8 + Math.random() * 2.4,
                                color: col,
                                life: 0.24,
                                maxLife: 0.24
                            });
                            if (s === 0) {
                                this.slashes.push({
                                    x: cx,
                                    y: cy,
                                    angle: ang,
                                    color: col,
                                    big: !this.previewMode && (wIdx % 2 === 0),
                                    life: 0.24,
                                    maxLife: 0.24
                                });
                            }
                        }
                        if (wIdx % 2 === 0) {
                            this._spawnPaintedVfx('slash', anchorX, anchorY - 10, this.previewMode ? 96 : 126, sideFlip * 0.45, 0.28, sideFlip < 0);
                        }
                        this._spawnBurst(anchorX, anchorY - 8, ghostCol, 5, 'star');
                        this._addCameraImpulse(sideFlip * 4, (Math.random() - 0.5) * 3);
                    }
                });
            });

            // 3. Reappear & Plunge Greatsword into Ground Impact (0.90s synced to landing)
            triggers.push({
                at: 0.90,
                fired: false,
                fn: () => {
                    const swordX = landX + dir * (is12f ? 16 : 13);
                    const groundImpactY = landY + g.footOffset;
                    const swordY = groundImpactY - 1;
                    if (!is12f) {
                        this.plantedSwords.push({
                            x: swordX,
                            y: swordY,
                            dir,
                            scale: this.previewMode ? 1.08 : 1.0,
                            age: 0,
                            life: 0.34,
                            maxLife: 0.34
                        });
                    }
                    this._spawnGroundDecal(swordX, groundImpactY, this.previewMode ? 38 : 60);
                    this._spawnAnimeSmokeAndDebris(swordX, groundImpactY, true);
                    this.rings.push({ x: swordX, y: groundImpactY, color: '#facc15', maxR: this.previewMode ? 80 : 136, life: 0.44, maxLife: 0.44 });
                    this.rings.push({ x: swordX, y: groundImpactY, color: '#67e8f9', maxR: this.previewMode ? 56 : 98, life: 0.38, maxLife: 0.38 });
                    this.pillars.push({ x: swordX, y: groundImpactY, w: 42, h: 155, color: '#facc15', age: 0, life: 0.36, maxLife: 0.36 });
                    this._spawnBurst(swordX, landY + 8, '#facc15', 14, 'star');
                    this._addCameraImpulse(0, 13);
                    this.impactFlash = { x: swordX, y: landY, color: '#fef08a', life: 0.12, maxLife: 0.12 };
                    this.hitstopTime = 0.026;
                }
            });

            // 4. Multi-hit ticks across Omnislash storm (0.33s -> 0.69s) + Finale & team CRIT_UP at sword plant (0.90s)
            effectEntries.forEach((entry, i) => {
                const hits = getEventHits(entry.ev);
                if (hits.length > 1 && entry.ev.type !== 'HEAL' && entry.ev.type !== 'BUFF') {
                    const preCount = hits.length - 1;
                    for (let h = 0; h < preCount; h++) {
                        const tHit = 0.33 + (h / Math.max(1, preCount - 1)) * 0.36;
                        triggers.push({
                            at: tHit,
                            fired: false,
                            fn: () => applyIntermediateHit(entry, hits[h], h, i)
                        });
                    }
                    triggers.push({
                        at: 0.90,
                        fired: false,
                        fn: () => applyEffectEntry(entry, i, hits[hits.length - 1], false)
                    });
                } else {
                    triggers.push({
                        at: 0.90,
                        fired: false,
                        fn: () => applyEffectEntry(entry, i, null, false)
                    });
                }
            });
            triggers.push({
                at: 1.16,
                fired: false,
                fn: () => {
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            });

            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    if (t < 0.10) {
                        // Phase 1: Anticipation Crouch (2:CROUCH)
                        actor.animState = 'SKILL';
                        actor.sheetFrame = is12f ? 2 : 0;
                        const p = smoothstep(t / 0.10);
                        actor.castGlow = 0.45 + p * 0.45;
                        actor.ghostAlpha = 1;
                        actor.lean = -dir * 0.04 * p;
                        actor.scaleX = lerp(1, 1.04, p);
                        actor.scaleY = lerp(1, 0.96, p);
                        actor.x = lerp(actor.baseX, crouchX, p);
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                    } else if (t < 0.28) {
                        // Phase 2: Accelerating Flat Phantom Dash with Cached Afterimages -> Vanish (3:DASH)
                        actor.animState = 'MOVE';
                        actor.sheetFrame = is12f ? 3 : 1;
                        const p = easeInQuad(clamp((t - 0.10) / 0.18, 0, 1));
                        actor.castGlow = 1.0;
                        actor.x = lerp(crouchX, vanishX, p);
                        actor.y = lerp(actor.baseY, vanishY, p);
                        actor.jumpY = 0;
                        actor.lean = lerp(-dir * 0.04, dir * 0.12, smoothstep(p));
                        actor.scaleX = lerp(1.04, 1.08, p);
                        actor.scaleY = lerp(0.96, 0.93, p);
                        actor.ghostAlpha = p < 0.22 ? 1 : clamp(1 - (p - 0.22) / 0.78, 0, 1);
                        if (actor.ghostAlpha > 0.08) {
                            afterT += dt;
                            if (afterT >= 0.024) {
                                afterT = 0;
                                this._spawnAfterimage(actor, p < 0.55 ? '#facc15' : '#67e8f9', 0.24);
                            }
                        }
                    } else if (t < 0.80) {
                        // Phase 3: Vanished during Full-Formation Omnislash Barrage
                        actor.animState = 'SKILL';
                        actor.sheetFrame = is12f ? 8 : 2;
                        actor.ghostAlpha = 0;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.x = landX;
                        actor.y = landY;
                        actor.jumpY = 0;
                    } else if (t < 1.22) {
                        // Phase 4: Vertical Plunge Drop (8:PLUNGE_DROP) -> Sword Plant (9:SWORD_PLANT) -> Lift Recover (10:LAND_RECOVER)
                        actor.animState = 'SKILL';
                        actor.lean = 0;
                        actor.x = landX;
                        actor.y = landY;
                        if (t < 0.90) {
                            actor.sheetFrame = is12f ? 8 : 2;
                            const p = clamp((t - 0.80) / 0.10, 0, 1);
                            actor.ghostAlpha = smoothstep(p);
                            actor.jumpY = lerp(54, 0, easeInQuad(p));
                            actor.scaleX = lerp(0.95, 1.0, p);
                            actor.scaleY = lerp(1.06, 1.0, p);
                            actor.castGlow = 1.0;
                        } else if (t < 1.14) {
                            actor.sheetFrame = is12f ? 9 : 2;
                            const holdP = clamp((t - 0.90) / 0.24, 0, 1);
                            actor.ghostAlpha = 1;
                            actor.jumpY = 0;
                            actor.castGlow = lerp(0.95, 0.25, holdP);
                            if (t - 0.90 < 0.12) {
                                const sp = clamp((t - 0.90) / 0.12, 0, 1);
                                const bump = Math.sin(sp * Math.PI);
                                actor.scaleX = 1 + 0.08 * (1 - sp) * (1 - 0.3 * bump);
                                actor.scaleY = 1 - 0.07 * (1 - sp);
                            } else {
                                actor.scaleX = 1;
                                actor.scaleY = 1;
                            }
                        } else {
                            actor.sheetFrame = is12f ? 10 : 2;
                            actor.ghostAlpha = 1;
                            actor.jumpY = 0;
                            actor.castGlow = lerp(0.25, 0, clamp((t - 1.14) / 0.08, 0, 1));
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                        }
                    } else {
                        // Phase 5: Smooth Flat Dash Return (3:DASH -> 10:LAND_RECOVER -> Idle)
                        this.targetDimAlpha = 0;
                        this.cam.targetZoom = 1;
                        this.cam.targetX = this.logicalWidth / 2;
                        this.cam.targetY = this.logicalHeight / 2;
                        const p = easeInOutQuad(clamp((t - 1.22) / (dur - 1.22), 0, 1));
                        if (p < 0.98) {
                            actor.animState = 'MOVE';
                            actor.sheetFrame = is12f ? (p < 0.78 ? 3 : 10) : (p < 0.72 ? 1 : -1);
                            actor.ghostAlpha = 1;
                            actor.castGlow = 0;
                            const dashArc = Math.sin(p * Math.PI);
                            actor.lean = -dir * 0.09 * dashArc;
                            actor.scaleX = 1 + 0.04 * dashArc;
                            actor.scaleY = 1 - 0.03 * dashArc;
                            actor.x = lerp(landX, actor.baseX, p);
                            actor.y = lerp(landY, actor.baseY, p);
                            actor.jumpY = 0;
                            if (p < 0.78) {
                                afterT += dt;
                                if (afterT >= 0.036) {
                                    afterT = 0;
                                    this._spawnAfterimage(actor, '#67e8f9', 0.20);
                                }
                            }
                        } else {
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
                            actor.smoothPose = null;
                            actor.actionClip = null;
                            actor.ghostAlpha = 1;
                            actor.castGlow = 0;
                            actor.lean = 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                        }
                    }
                    if (actor.animState !== 'IDLE' && is12f) {
                        // Phase-lock KN1 (24 stabilized frames) directly to Tohka's 5 physical Omnislash phases:
                        // 0.00-0.10s crouch (#0..#1.8) -> 0.10-0.28s dash vanish (#2.0..#4.5) ->
                        // 0.80-0.90s plunge drop (#12.0..#13.8) -> 0.90-1.14s EXACT sword-plant impact (#14.0->#15.2->#16.2) ->
                        // 1.14-1.22s lift sword (#16.5..#18.5) -> 1.22-dur dash return (#19.0..#23.0)
                        let fPos = 0;
                        if (t < 0.10) {
                            fPos = lerp(0.0, 1.8, smoothstep(t / 0.10));
                        } else if (t < 0.28) {
                            fPos = lerp(2.0, 4.5, clamp((t - 0.10) / 0.18, 0, 1));
                        } else if (t < 0.80) {
                            fPos = 12.0;
                        } else if (t < 0.90) {
                            fPos = lerp(12.0, 13.8, clamp((t - 0.80) / 0.10, 0, 1));
                        } else if (t < 0.98) {
                            fPos = lerp(14.0, 15.2, clamp((t - 0.90) / 0.08, 0, 1));
                        } else if (t < 1.14) {
                            fPos = lerp(15.2, 16.2, smoothstep(clamp((t - 0.98) / 0.16, 0, 1)));
                        } else if (t < 1.22) {
                            fPos = lerp(16.5, 18.5, clamp((t - 1.14) / 0.08, 0, 1));
                        } else {
                            fPos = lerp(19.0, 23.0, clamp((t - 1.22) / Math.max(0.08, dur - 1.22), 0, 1));
                        }
                        actor.smoothPose = null;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.actionClip = { type: 'kn1', tNorm: clamp(fPos / 23, 0, 0.999) };
                    }
                }
            };

            return dur + 0.08;
        }

        if (isTohkaUltWave) {
            this.skillShowcase = {
                assetKey: actor.assetKey,
                heroName: actor.name,
                skillName: primary.skillName || 'Thánh Kiếm Tinh Nguyệt',
                playerSide: actor.playerSide,
                color: '#facc15',
                accent: '#38bdf8',
                elapsed: 0,
                ttl: dur,
                maxTtl: dur,
                hitFlash: 0,
                hitCount: 0,
                shakeMag: 0
            };
            const g = this._getGridGeometry();
            const sortedTargets = enemyTargets.slice().sort((a, b) => (a.baseX - b.baseX) * dir);
            const targetLaneY = sortedTargets.reduce((s, u) => s + u.baseY, 0) / sortedTargets.length;
            const launchX = this.previewMode
                ? clamp(actor.baseX + dir * 18, 44, this.logicalWidth - 44)
                : (actor.playerSide ? (g.leftCols[0] + 12) : (g.rightCols[0] - 12));
            const launchY = targetLaneY;
            const flyHeight = this.previewMode ? 36 : Math.min(96, Math.max(66, launchY - 178));
            const laneStartX = this.previewMode
                ? clamp(launchX + dir * 34, 40, this.logicalWidth - 40)
                : (actor.playerSide ? (g.rightCols[0] - 46) : (g.leftCols[0] + 46));
            const laneEndX = this.previewMode
                ? clamp(sortedTargets[sortedTargets.length - 1].baseX + dir * 48, 30, this.logicalWidth - 30)
                : (actor.playerSide ? (g.rightCols[2] + 34) : (g.leftCols[2] - 34));

            // 1. Mid-air charge rune & aura particles (0.28s)
            triggers.push({
                at: 0.28,
                fired: false,
                fn: () => {
                    const apexY = launchY - flyHeight - 20;
                    this.skyRunes.push({ x: launchX, y: apexY, r: this.previewMode ? 34 : 46, color: '#facc15', rot: 0, life: 0.44, maxLife: 0.44 });
                    this.rings.push({ x: launchX, y: apexY + 8, color: '#67e8f9', maxR: this.previewMode ? 44 : 58, life: 0.30, maxLife: 0.30 });
                    for (let i = 0; i < 10; i++) {
                        const a = (Math.PI * 2 * i) / 10;
                        const r = 42 + Math.random() * 14;
                        this.particles.push({
                            kind: 'star',
                            x: launchX + Math.cos(a) * r,
                            y: apexY + Math.sin(a) * r,
                            vx: -Math.cos(a) * r * 2.6,
                            vy: -Math.sin(a) * r * 2.6,
                            life: 0.24,
                            maxLife: 0.24,
                            color: i % 2 === 0 ? '#facc15' : '#67e8f9',
                            size: 3.1
                        });
                    }
                }
            });

            // 2. Overhead cleave & launch crescent shockwave down the enemy column (0.54s exact mid-swing!)
            triggers.push({
                at: 0.54,
                fired: false,
                fn: () => {
                    const cleaveStartY = launchY - flyHeight - 20;
                    const bladeX = launchX + dir * 24;
                    this.slashLines.push({
                        x1: bladeX,
                        y1: cleaveStartY,
                        x2: laneStartX,
                        y2: targetLaneY,
                        width: 5.5,
                        color: '#facc15',
                        life: 0.22,
                        maxLife: 0.22
                    });
                    this.rings.push({
                        x: laneStartX,
                        y: targetLaneY + 12,
                        color: '#67e8f9',
                        maxR: this.previewMode ? 48 : 66,
                        life: 0.32,
                        maxLife: 0.32
                    });
                    this.shockwaves.push({
                        laneStartX,
                        laneEndX,
                        laneY: targetLaneY,
                        dir,
                        color: '#facc15',
                        scale: this.previewMode ? 1.15 : 1.38,
                        t: 0,
                        dur: 0.42
                    });
                    this.slashes.push({
                        x: bladeX + dir * 4,
                        y: cleaveStartY + 12,
                        angle: dir > 0 ? 0.35 : Math.PI - 0.35,
                        color: '#facc15',
                        big: true,
                        life: 0.24,
                        maxLife: 0.24
                    });
                    this._spawnPaintedVfx('slash', launchX + dir * 26, cleaveStartY + 14, this.previewMode ? 88 : 112, dir * 0.25, 0.28, !actor.playerSide);
                    this._addCameraImpulse(dir * 16, 6);
                }
            });

            // 3. Sequential multi-hit impacts synced to waveProgressCurve (zero mid-flight hitstop or violent camera yank!)
            const spanX = Math.max(1, Math.abs(laneEndX - laneStartX));
            effectEntries.forEach((entry, i) => {
                const target = entry.ev.targetUnitId ? this.units.get(entry.ev.targetUnitId) : null;
                let hitTime = 0.64;
                if (target && target.playerSide !== actor.playerSide) {
                    const rawFrac = clamp(((target.baseX - laneStartX) * dir) / spanX, 0, 1);
                    const waveProg = invWaveProgressCurve(rawFrac);
                    hitTime = clamp(0.55 + waveProg * 0.34, 0.56, 0.89);
                }
                const hits = getEventHits(entry.ev);
                if (hits.length > 1 && entry.ev.type !== 'HEAL' && entry.ev.type !== 'BUFF') {
                    for (let h = 0; h < hits.length - 1; h++) {
                        triggers.push({
                            at: hitTime + h * 0.045,
                            fired: false,
                            fn: () => applyIntermediateHit(entry, hits[h], h, i)
                        });
                    }
                    triggers.push({
                        at: hitTime + (hits.length - 1) * 0.045,
                        fired: false,
                        fn: () => {
                            applyEffectEntry(entry, i, hits[hits.length - 1], false);
                            if (target && target.playerSide !== actor.playerSide) {
                                this._spawnGroundDecal(target.baseX, target.baseY + 16, 32);
                                this._spawnSlash(target.baseX, this._unitBaseBodyY(target), '#67e8f9', dir > 0 ? 0.22 : Math.PI - 0.22, true);
                                this._addCameraImpulse(dir * 12, 4);
                            }
                        }
                    });
                } else {
                    triggers.push({
                        at: hitTime,
                        fired: false,
                        fn: () => {
                            applyEffectEntry(entry, i, null, false);
                            if (target && target.playerSide !== actor.playerSide) {
                                this._spawnGroundDecal(target.baseX, target.baseY + 16, 32);
                                this._spawnSlash(target.baseX, this._unitBaseBodyY(target), '#67e8f9', dir > 0 ? 0.22 : Math.PI - 0.22, true);
                                this._addCameraImpulse(dir * 12, 4);
                            }
                        }
                    });
                }
            });

            triggers.push({
                at: 1.02,
                fired: false,
                fn: () => {
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            });

            let takeoffDustDone = false;
            let landingDustDone = false;
            let chargeSmearDone = false;
            let cleaveSmearDone = false;
            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    if (t < 0.08) {
                        // Phase 0: Crisp Ground Takeoff Crouch (2:CROUCH)
                        actor.animState = 'SKILL';
                        actor.sheetFrame = is12f ? 2 : 0;
                        actor.ghostAlpha = 1;
                        const p = smoothstep(t / 0.08);
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.castGlow = 0.25 + p * 0.25;
                        actor.lean = -dir * 0.04 * p;
                        actor.scaleX = lerp(1, 1.05, p);
                        actor.scaleY = lerp(1, 0.94, p);
                    } else if (t < 0.52) {
                        // Phase 1-2: Single Smooth Parabolic Ascent & Overhead Charge — TUCKED LEGS (4:LEAP -> 5:CHARGE, zero hitch!)
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        if (!takeoffDustDone) {
                            takeoffDustDone = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, -dir);
                        }
                        const riseP = easeOutCubic(clamp((t - 0.08) / 0.36, 0, 1));
                        const crestHover = Math.sin(clamp((t - 0.08) / 0.44, 0, 1) * Math.PI) * 6;
                        actor.x = lerp(actor.baseX, launchX, riseP);
                        actor.y = lerp(actor.baseY, launchY, riseP);
                        actor.jumpY = lerp(0, flyHeight, riseP) + crestHover;
                        actor.castGlow = 0.50 + riseP * 0.50;
                        actor.lean = lerp(-dir * 0.04, -dir * 0.10, smoothstep(clamp((t - 0.08) / 0.44, 0, 1)));
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        if (is12f && t >= 0.26) {
                            if (!chargeSmearDone) {
                                chargeSmearDone = true;
                                this._spawnAfterimage(actor, '#facc15', 0.14);
                            }
                            actor.sheetFrame = 5; // 5:CHARGE (tucked airborne legs, sword raised overhead)
                        } else {
                            actor.sheetFrame = is12f ? 4 : 0; // 4:LEAP (tucked airborne legs)
                        }
                        afterT += dt;
                        if (afterT >= 0.05 && t < 0.34) {
                            afterT = 0;
                            this._spawnAfterimage(actor, '#facc15', 0.18);
                        }
                    } else if (t < 0.98) {
                        // Phase 3-4: Unbroken Smooth Mid-Air Cleave & Parabolic Descent — KEEPS TUCKED LEGS (8:PLUNGE_DROP) until touchdown!
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        if (!cleaveSmearDone) {
                            cleaveSmearDone = true;
                            this._spawnAfterimage(actor, '#fde047', 0.16);
                        }
                        actor.sheetFrame = is12f ? 8 : 1; // 8:PLUNGE_DROP (tucked knees in mid-air, sword sweeping downward, cape billowing!)
                        const dp = clamp((t - 0.52) / 0.46, 0, 1);
                        // Smooth continuous return arc: gentle forward cleave crest then unbroken curve back to home tile
                        const easeBack = easeInOutQuad(dp);
                        const arcBoost = Math.sin(dp * Math.PI) * 10;
                        actor.x = lerp(launchX, actor.baseX, easeBack) + dir * Math.sin(clamp(dp * 2.2, 0, 1) * Math.PI) * 6;
                        actor.y = lerp(launchY, actor.baseY, easeBack);
                        actor.jumpY = Math.max(0, lerp(flyHeight, 0, easeInQuad(dp)) + arcBoost * (1 - dp));
                        actor.castGlow = lerp(1.0, 0, clamp(dp * 1.4, 0, 1));
                        actor.lean = lerp(dir * 0.12, 0, smoothstep(dp));
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        if (dp > 0.55) {
                            this.targetDimAlpha = 0;
                        }
                        afterT += dt;
                        if (afterT >= 0.055 && dp < 0.72) {
                            afterT = 0;
                            this._spawnAfterimage(actor, '#67e8f9', 0.16);
                        }
                    } else {
                        // Phase 5: Touchdown Land & Settle -> 60 FPS Idle (feet firmly on ground!)
                        this.targetDimAlpha = 0;
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.ghostAlpha = 1;
                        if (!landingDustDone) {
                            landingDustDone = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, dir);
                        }
                        const p = clamp((t - 0.98) / Math.max(0.08, dur - 0.98), 0, 1);
                        if (p < 0.70) {
                            actor.animState = 'MOVE';
                            actor.sheetFrame = is12f ? 10 : -1;
                            const absorb = Math.sin(clamp(p / 0.70, 0, 1) * Math.PI);
                            actor.scaleX = 1 + 0.05 * absorb;
                            actor.scaleY = 1 - 0.05 * absorb;
                        } else {
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
                            actor.smoothPose = null;
                            actor.actionClip = null;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                        }
                    }
                    if (actor.animState !== 'IDLE' && is12f) {
                        // Phase-lock KN3 (24 stabilized frames) directly to Tohka's tucked-knees mid-air cleave & shockwave:
                        // 0.00-0.09s takeoff crouch (#0..#1.4) -> 0.09-0.28s tucked ascent (#2.0..#4.8) ->
                        // 0.28-0.50s mid-air overhead charge (#5.0..#9.2, synced to 0.28s skyRune) ->
                        // 0.50-0.64s EXACT golden-cyan cleave (#9.5->#10.4 at 0.54s shockwave launch -> #11.8) ->
                        // 0.64-0.98s tucked descent (#12.0..#17.4) -> 0.98-1.10s landing crouch absorb (#18.0..#19.2) ->
                        // 1.10-dur stand up cleanly (#19.2..#23.0 -> 60fps Idle)
                        let fPos = 0;
                        if (t < 0.09) {
                            fPos = lerp(0.0, 1.4, smoothstep(t / 0.09));
                        } else if (t < 0.28) {
                            fPos = lerp(2.0, 4.8, clamp((t - 0.09) / 0.19, 0, 1));
                        } else if (t < 0.50) {
                            fPos = lerp(5.0, 9.2, smoothstep(clamp((t - 0.28) / 0.22, 0, 1)));
                        } else if (t < 0.55) {
                            // Crosses exact golden arc frame #10 right at t=0.54s when shockwave fires!
                            fPos = lerp(9.5, 10.6, clamp((t - 0.50) / 0.05, 0, 1));
                        } else if (t < 0.64) {
                            fPos = lerp(10.6, 11.8, clamp((t - 0.55) / 0.09, 0, 1));
                        } else if (t < 0.98) {
                            fPos = lerp(12.0, 17.4, clamp((t - 0.64) / 0.34, 0, 1));
                        } else if (t < 1.10) {
                            fPos = lerp(18.0, 19.2, smoothstep(clamp((t - 0.98) / 0.12, 0, 1)));
                        } else {
                            fPos = lerp(19.2, 23.0, clamp((t - 1.10) / Math.max(0.08, dur - 1.10), 0, 1));
                        }
                        actor.smoothPose = null;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.lean = 0;
                        actor.actionClip = { type: 'kn3', tNorm: clamp(fPos / 23, 0, 0.999) };
                    }
                }
            };

            return dur + 0.08;
        }

        if (isGilgameshKn1) {
            // Gilgamesh KN1 (Thiên Tỏa Enkidu) — 20 stabilized frames (0..7 raise -> 8..11 high fist clench flash at #9 -> 12..19 lower):
            // Syncs fist clench VFX & Enkidu chains directly to exact clenched-fist peak (K1 #9 at t=0.52s)!
            const kn1Dur = 1.24;
            triggers.push({
                at: 0.52,
                fired: false,
                fn: () => {
                    const fistX = actor.baseX - dir * 22;
                    const fistY = this._unitBaseBodyY(actor) - 26;
                    this.skyRunes.push({ x: fistX, y: fistY, r: 24, color: '#facc15', rot: 0, life: 0.42, maxLife: 0.42 });
                    this.rings.push({ x: fistX, y: fistY + 4, color: '#facc15', maxR: 44, life: 0.34, maxLife: 0.34 });
                    this._spawnBurst(fistX, fistY, '#facc15', 10, 'star');
                    this._launchUltimateVfx('GATE_OF_BABYLON', actor, enemyTargets, '#f59e0b', { x: actor.baseX, y: actor.baseY }, false);
                    this._addCameraImpulse(dir * 10, 4);
                }
            });

            effectEntries.forEach((entry, i) => {
                const target = entry.ev.targetUnitId ? this.units.get(entry.ev.targetUnitId) : null;
                const hits = getEventHits(entry.ev);
                if (hits.length > 1 && entry.ev.type !== 'HEAL' && entry.ev.type !== 'BUFF') {
                    for (let h = 0; h < hits.length - 1; h++) {
                        triggers.push({
                            at: 0.60 + h * 0.12 + i * 0.03,
                            fired: false,
                            fn: () => {
                                applyIntermediateHit(entry, hits[h], h, i);
                                if (target) {
                                    this._spawnBurst(target.baseX, this._unitBaseBodyY(target), '#facc15', 7, 'star');
                                }
                            }
                        });
                    }
                    triggers.push({
                        at: 0.60 + (hits.length - 1) * 0.12 + i * 0.03,
                        fired: false,
                        fn: () => {
                            applyEffectEntry(entry, i, hits[hits.length - 1], false);
                            if (target && target.playerSide !== actor.playerSide) {
                                this.rings.push({ x: target.baseX, y: target.baseY + 14, color: '#f59e0b', maxR: 52, life: 0.36, maxLife: 0.36 });
                                this._spawnGroundDecal(target.baseX, target.baseY + 16, 26);
                            }
                        }
                    });
                } else {
                    triggers.push({
                        at: 0.62 + i * 0.03,
                        fired: false,
                        fn: () => applyEffectEntry(entry, i, null, false)
                    });
                }
            });

            triggers.push({
                at: 1.02,
                fired: false,
                fn: () => {
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            });

            this.activeAction = {
                elapsed: 0,
                duration: kn1Dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t) => {
                    actor.x = actor.baseX;
                    actor.y = actor.baseY;
                    actor.jumpY = 0;
                    actor.ghostAlpha = 1;
                    const pProg = clamp(t / kn1Dur, 0, 1);
                    if (pProg >= 0.98) {
                        this.targetDimAlpha = 0;
                        actor.animState = 'IDLE';
                        actor.sheetFrame = -1;
                        actor.smoothPose = null;
                        actor.actionClip = null;
                        actor.castGlow = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.lean = 0;
                    } else {
                        if (pProg > 0.72) this.targetDimAlpha = 0;
                        actor.animState = 'SKILL';
                        // Phase-locked frame mapping across the 20 stabilized KN1 frames:
                        // 0.00-0.46s: raise (#0..#8), 0.46-0.86s: hold clenched fist (#8..#12), 0.86-1.24s: lower (#12..#19)
                        let fPos = 0;
                        if (t < 0.46) {
                            fPos = lerp(0, 8, smoothstep(t / 0.46));
                        } else if (t < 0.86) {
                            fPos = lerp(8, 12, (t - 0.46) / 0.40);
                        } else {
                            fPos = lerp(12, 19, smoothstep((t - 0.86) / (kn1Dur - 0.86)));
                        }
                        actor.actionClip = { type: 'kn1', tNorm: fPos / 19 };
                        actor.castGlow = pProg < 0.72 ? (0.35 + 0.55 * Math.sin(clamp(pProg / 0.72, 0, 1) * Math.PI)) : 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.lean = 0;
                    }
                }
            };
            return kn1Dur + 0.08;
        }

        if (isGilgameshUlt) {
            // Gilgamesh KN3 (Vương Chi Bảo Khố • Ea) — 29 stabilized frames strictly phase-locked to flight & downward pointing hand:
            // Ascent (0..6) -> Extend downward point (6..14) -> Beam + Giant Magic Circle + 5 lightning hits (14..20) -> Descent (21..28)!
            const ultDur = 1.66;
            this.skillShowcase = {
                assetKey: actor.assetKey,
                heroName: actor.name,
                skillName: primary.skillName || 'Vương Chi Bảo Khố • Ea',
                playerSide: actor.playerSide,
                color: '#facc15',
                accent: '#ef4444',
                elapsed: 0,
                ttl: ultDur,
                maxTtl: ultDur,
                hitFlash: 0,
                hitCount: 0,
                shakeMag: 0
            };
            const g = this._getGridGeometry();
            const allyCenterX = this.previewMode
                ? clamp(actor.baseX, 46, this.logicalWidth - 46)
                : (actor.playerSide ? g.leftCols[1] : g.rightCols[1]);
            const allyCenterY = this.previewMode ? actor.baseY : g.laneYs[1];
            const enemyCenterX = this.previewMode
                ? clamp(enemyTargets.reduce((s, u) => s + u.baseX, 0) / enemyTargets.length, 46, this.logicalWidth - 46)
                : (actor.playerSide ? g.rightCols[1] : g.leftCols[1]);
            const enemyCenterY = this.previewMode
                ? (enemyTargets.reduce((s, u) => s + u.baseY, 0) / enemyTargets.length) + 12
                : (g.midY + g.footOffset);
            const flyHeight = this.previewMode ? 52 : Math.min(96, Math.max(82, allyCenterY - 195));
            const circleRx = this.previewMode ? 124 : Math.round(g.colStep * 2.55);
            const circleRy = this.previewMode ? 96 : Math.round(g.laneStep * 1.92);
            const circleScaleY = circleRy / Math.max(1, circleRx);

            // 1. Exact moment downward pointing arm reaches spark frame K3 #14 (t = 0.52s) -> fire beam from pointing hand & spawn Grand Magic Circle!
            triggers.push({
                at: 0.52,
                fired: false,
                fn: () => {
                    const handX = allyCenterX + dir * 24;
                    const handY = allyCenterY - flyHeight - 16;
                    this.beams.push({
                        x1: handX, y1: handY,
                        x2: enemyCenterX, y2: enemyCenterY,
                        width: 12, color: '#facc15', age: 0, life: 0.78, maxLife: 0.78
                    });
                    this.skyRunes.push({
                        x: enemyCenterX,
                        y: enemyCenterY,
                        r: circleRx,
                        scaleY: circleScaleY,
                        color: '#facc15',
                        innerColor: '#ef4444',
                        isGrandCircle: true,
                        rot: 0,
                        life: 1.02,
                        maxLife: 1.02
                    });
                    this.rings.push({ x: enemyCenterX, y: enemyCenterY, color: '#facc15', maxR: circleRx * 1.06, life: 0.50, maxLife: 0.50 });
                    this.rings.push({ x: enemyCenterX, y: enemyCenterY, color: '#ef4444', maxR: circleRx * 0.88, life: 0.44, maxLife: 0.44 });
                    this._spawnBurst(handX, handY, '#facc15', 12, 'star');
                    this._addCameraImpulse(dir * 10, 6);
                }
            });

            // 2. Five sequential lightning storm hits across ALL enemies while Gil holds downward point (K3 #14..#20)
            const dmgEntries = effectEntries.filter(e => e.ev.type === 'ULTIMATE' || e.ev.type === 'ACTIVE_SKILL');
            const otherEntries = effectEntries.filter(e => e.ev.type !== 'ULTIMATE' && e.ev.type !== 'ACTIVE_SKILL');
            const maxHits = 5;
            for (let h = 0; h < maxHits; h++) {
                const hitAt = 0.58 + h * 0.14;
                triggers.push({
                    at: hitAt,
                    fired: false,
                    fn: () => {
                        if (this.skillShowcase) {
                            this.skillShowcase.hitCount = h + 1;
                        }
                        const perimCount = this.previewMode ? 4 : 6;
                        for (let k = 0; k < perimCount; k++) {
                            const ang = (Math.PI * 2 * (k + h * 0.42)) / perimCount;
                            const radFactor = 0.72 + (k % 2) * 0.22;
                            const lx = enemyCenterX + Math.cos(ang) * circleRx * radFactor;
                            const ly = enemyCenterY + Math.sin(ang) * circleRy * radFactor;
                            this.lightnings.push({
                                x: lx,
                                yBottom: ly,
                                color: (k + h) % 2 === 0 ? '#facc15' : '#67e8f9',
                                life: 0.24,
                                maxLife: 0.24,
                                regenTimer: 0.04,
                                branches: this._buildLightningPath(lx, ly)
                            });
                        }

                        dmgEntries.forEach((entry, idx) => {
                            const target = entry.ev.targetUnitId ? this.units.get(entry.ev.targetUnitId) : null;
                            const hits = getEventHits(entry.ev);
                            const hitVal = hits[Math.min(h, hits.length - 1)] || 0;
                            if (h < hits.length - 1) {
                                applyIntermediateHit(entry, hitVal, h, idx);
                            } else if (h === hits.length - 1) {
                                applyEffectEntry(entry, idx, hitVal, false);
                            }
                            if (target) {
                                const offsetX = ((h % 3) - 1) * 14;
                                this.lightnings.push({
                                    x: target.baseX + offsetX,
                                    yBottom: target.baseY + 18,
                                    color: h === maxHits - 1 ? '#ef4444' : '#fef08a',
                                    life: 0.26,
                                    maxLife: 0.26,
                                    regenTimer: 0.04,
                                    branches: this._buildLightningPath(target.baseX + offsetX, target.baseY + 18)
                                });
                                this._spawnBurst(target.baseX, this._unitBaseBodyY(target), h % 2 === 0 ? '#facc15' : '#38bdf8', 7, 'star');
                                if (h === maxHits - 1) {
                                    this._spawnPaintedVfx('explosion', target.baseX, this._unitBaseBodyY(target), 104, 0, 0.36, false);
                                    this._spawnGroundDecal(target.baseX, target.baseY + 16, 30);
                                }
                            }
                        });
                        this._addCameraImpulse((h % 2 === 0 ? 1 : -1) * 9, 5);
                    }
                });
            }

            // 3. Apply self Golden Shield & deaths right after the 5th lightning strike
            triggers.push({
                at: 1.24,
                fired: false,
                fn: () => {
                    otherEntries.forEach((entry, idx) => applyEffectEntry(entry, idx, null, false));
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            });

            let takeoffDone = false;
            let landingDone = false;
            this.activeAction = {
                elapsed: 0,
                duration: ultDur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t) => {
                    let fPos = 0;
                    if (t < 0.36) {
                        // Phase 1: Ascent (exact frames K3 #0..#6)
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        if (!takeoffDone) {
                            takeoffDone = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, dir);
                            this.rings.push({ x: actor.baseX, y: actor.baseY + 16, color: '#facc15', maxR: 48, life: 0.30, maxLife: 0.30 });
                        }
                        const p = easeOutCubic(t / 0.36);
                        actor.x = lerp(actor.baseX, allyCenterX, p);
                        actor.y = lerp(actor.baseY, allyCenterY, p);
                        actor.jumpY = lerp(0, flyHeight, p);
                        actor.castGlow = 0.45 + p * 0.50;
                        actor.lean = dir * 0.04 * p;
                        fPos = lerp(0, 6, p);
                    } else if (t < 0.52) {
                        // Phase 2: Hover at apex & smoothly extend arm downward (exact frames K3 #6..#14)
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        const u = smoothstep((t - 0.36) / 0.16);
                        actor.x = allyCenterX;
                        actor.y = allyCenterY;
                        actor.jumpY = flyHeight;
                        actor.castGlow = 0.95;
                        actor.lean = dir * lerp(0.04, 0.05, u);
                        fPos = lerp(6, 14, u);
                    } else if (t < 1.30) {
                        // Phase 3: Sustained downward point through beam + 5 lightning hits (exact frames K3 #14..#20)
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        const hoverU = clamp((t - 0.52) / 0.78, 0, 1);
                        const hoverEnv = Math.sin(hoverU * Math.PI);
                        const hoverBob = Math.sin(hoverU * Math.PI * 2.5) * 3.0 * hoverEnv;
                        actor.x = allyCenterX;
                        actor.y = allyCenterY;
                        actor.jumpY = flyHeight + hoverBob;
                        actor.castGlow = 0.95;
                        actor.lean = dir * 0.05;
                        fPos = lerp(14, 20.4, hoverU);
                    } else if (t < 1.62) {
                        // Phase 4: Graceful descent folding arm back to crossed arms (exact frames K3 #21..#28)
                        this.targetDimAlpha = 0;
                        actor.animState = 'SKILL';
                        actor.ghostAlpha = 1;
                        const p = easeInOutQuad(clamp((t - 1.30) / 0.32, 0, 1));
                        actor.x = lerp(allyCenterX, actor.baseX, p);
                        actor.y = lerp(allyCenterY, actor.baseY, p);
                        actor.jumpY = lerp(flyHeight, 0, p);
                        actor.castGlow = lerp(0.65, 0, p);
                        actor.lean = dir * 0.05 * (1 - p);
                        fPos = lerp(21, 28, p);
                    } else {
                        // Phase 5: Landed smoothly in crossed-arms Idle
                        this.targetDimAlpha = 0;
                        if (!landingDone) {
                            landingDone = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, dir);
                        }
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.animState = 'IDLE';
                        actor.sheetFrame = -1;
                        actor.smoothPose = null;
                        actor.actionClip = null;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        return;
                    }
                    actor.scaleX = 1;
                    actor.scaleY = 1;
                    actor.actionClip = { type: 'kn3', tNorm: clamp(fPos / 28, 0, 0.9999) };
                }
            };
            return ultDur + 0.08;
        }

        let strikeX = actor.baseX;
        let strikeY = actor.baseY;
        const isDashUlt = (profile.style === 'MELEE' || profile.style === 'BLINK')
            && enemyTargets.length > 0
            && (isUltimate || enemyTargets.length <= 3);

        if (enemyTargets.length > 0) {
            const avgEnemyY = enemyTargets.reduce((s, u) => s + u.baseY, 0) / enemyTargets.length;
            const frontMostX = actor.playerSide
                ? Math.min(...enemyTargets.map(u => u.baseX))
                : Math.max(...enemyTargets.map(u => u.baseX));

            if (isDashUlt && profile.style === 'BLINK') {
                if (enemyTargets.length === 1) {
                    const t0 = enemyTargets[0];
                    strikeX = clamp(t0.baseX - dir * 44, 44, this.logicalWidth - 44);
                    strikeY = t0.baseY;
                } else {
                    strikeX = clamp(frontMostX - dir * 44, 52, this.logicalWidth - 52);
                    strikeY = clamp(avgEnemyY, 272, 436);
                }
            } else if (isDashUlt && profile.style === 'MELEE') {
                if (enemyTargets.length === 1) {
                    const t0 = enemyTargets[0];
                    strikeX = clamp(t0.baseX - dir * 46, 44, this.logicalWidth - 44);
                    strikeY = t0.baseY;
                } else {
                    strikeX = clamp(frontMostX - dir * 48, 56, this.logicalWidth - 56);
                    strikeY = clamp(avgEnemyY, 272, 436);
                }
            } else {
                // RANGED / SUPPORT / wide-AoE Skill 1: cast in-place inside own square
                strikeX = actor.baseX;
                strikeY = actor.baseY;
            }
        }
        const castOrigin = { x: strikeX, y: strikeY };

        const ultVfx = profile.ultVfx;
        const staggeredModes = new Set(['METEOR_RAIN', 'NIGHTMARE_CHAINS', 'FIST_BARRAGE', 'LIGHTNING_STRIKE', 'GATE_OF_BABYLON']);

        triggers.push({
            at: windupEnd,
            fired: false,
            fn: () => {
                this.cam.targetZoom = 1;
                this.cam.targetX = this.logicalWidth / 2;
                this.cam.targetY = this.logicalHeight / 2;
                this._launchUltimateVfx(ultVfx, actor, vfxTargets, profile.color, castOrigin, isUltimate);
            }
        });

        effectEntries.forEach((entry, i) => {
            const impactDelay = staggeredModes.has(ultVfx) ? Math.min(impactAt + 0.16, impactAt + i * 0.04) : impactAt;
            const hits = getEventHits(entry.ev);
            if (hits.length > 1 && entry.ev.type !== 'HEAL' && entry.ev.type !== 'BUFF') {
                const step = Math.min(0.068, Math.max(0.04, (followEnd - 0.06 - impactDelay) / hits.length));
                for (let h = 0; h < hits.length - 1; h++) {
                    triggers.push({
                        at: impactDelay + h * step,
                        fired: false,
                        fn: () => applyIntermediateHit(entry, hits[h], h, i)
                    });
                }
                triggers.push({
                    at: impactDelay + (hits.length - 1) * step,
                    fired: false,
                    fn: () => applyEffectEntry(entry, i, hits[hits.length - 1], i === 0)
                });
            } else {
                triggers.push({
                    at: impactDelay,
                    fired: false,
                    fn: () => applyEffectEntry(entry, i, null, i === 0)
                });
            }
        });

        triggers.push({
            at: followEnd - 0.02,
            fired: false,
            fn: () => {
                for (const d of deathByTarget.values()) {
                    this._applyEventOnce(d.idx, d.ev);
                    const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                    if (target) this._spawnDeathEffect(target);
                }
                deathByTarget.clear();
            }
        });

        let gWindupSmear = false;
        let gStrikeSmear = false;
        let gFinishSmear = false;
        let gFollowSmear = false;
        let gLandDust = false;
        const isPlungeUlt = isUltimate && (ultVfx === 'FORTRESS_SLAM' || ultVfx === 'HELLFIRE' || ultVfx === 'SHADOW_BLINK' || ultVfx === 'FIST_BARRAGE');
        const isAerialCaster = !isDashUlt && isUltimate && actor.templateCode !== 'SCI_KAEL';

        this.activeAction = {
            elapsed: 0,
            duration: dur,
            actor,
            rawIndices: batch.indices,
            triggers,
            motionFn: (t, _prev, dt) => {
                if (is12f) {
                    if (t < chargeEnd) {
                        // Phase 1a: Coiled anticipation crouch (2:CROUCH)
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 2;
                        const p = smoothstep(t / Math.max(0.04, chargeEnd));
                        actor.castGlow = 0.35 + p * 0.45;
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.lean = -dir * 0.05 * p;
                        actor.scaleX = lerp(1, 1.05, p);
                        actor.scaleY = lerp(1, 0.94, p);
                    } else if (t < windupEnd) {
                        // Phase 1b: Leap/Dash/Rise into Charge/Spec1
                        const p = easeOutCubic(clamp((t - chargeEnd) / Math.max(0.08, windupEnd - chargeEnd), 0, 1));
                        actor.castGlow = 0.80 + p * 0.20;
                        if (isDashUlt) {
                            actor.animState = 'MOVE';
                            const peakJump = isPlungeUlt ? 42 : (isUltimate ? 28 : 0);
                            actor.x = lerp(actor.baseX, strikeX, p);
                            actor.y = lerp(actor.baseY, strikeY, p);
                            actor.jumpY = peakJump > 0 ? Math.sin(p * Math.PI) * peakJump : 0;
                            if (p < 0.65) {
                                actor.sheetFrame = isUltimate ? 4 : 3;
                                actor.lean = dir * 0.10 * (1 - p * 0.3);
                            } else {
                                if (!gWindupSmear) {
                                    gWindupSmear = true;
                                    this._spawnAfterimage(actor, profile.color, 0.10);
                                }
                                actor.sheetFrame = isPlungeUlt ? 8 : 5;
                                actor.lean = isPlungeUlt ? dir * 0.04 : -dir * 0.08;
                            }
                            actor.scaleX = 1 - 0.03 * Math.sin(p * Math.PI);
                            actor.scaleY = 1 + 0.04 * Math.sin(p * Math.PI);
                            if (p < 0.92) {
                                afterT += dt;
                                if (afterT >= 0.032) {
                                    afterT = 0;
                                    this._spawnAfterimage(actor, profile.color, 0.20);
                                }
                            }
                        } else {
                            actor.animState = 'SKILL';
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            if (isAerialCaster) {
                                actor.jumpY = lerp(0, 18, p);
                                if (p < 0.45) {
                                    actor.sheetFrame = 4;
                                } else {
                                    if (!gWindupSmear) {
                                        gWindupSmear = true;
                                        this._spawnAfterimage(actor, profile.color, 0.10);
                                    }
                                    actor.sheetFrame = 8;
                                }
                            } else if (isUltimate && actor.templateCode === 'SCI_KAEL') {
                                actor.jumpY = 0;
                                if (!gWindupSmear) {
                                    gWindupSmear = true;
                                    this._spawnAfterimage(actor, profile.color, 0.10);
                                }
                                actor.sheetFrame = 8; // Kael sniper overcharge kneel!
                            } else {
                                actor.jumpY = 0;
                                if (!gWindupSmear) {
                                    gWindupSmear = true;
                                    this._spawnAfterimage(actor, profile.color, 0.09);
                                }
                                actor.sheetFrame = 5;
                            }
                            actor.lean = -dir * 0.05;
                            actor.scaleX = 1;
                            actor.scaleY = 1 + 0.03 * p;
                        }
                    } else if (t < strikeEnd) {
                        // Phase 2: Whip Strike (6:MID_STRIKE) -> Iconic Ultimate Pose (9:SPEC_2)
                        actor.animState = 'SKILL';
                        const p = clamp((t - windupEnd) / Math.max(0.08, strikeEnd - windupEnd), 0, 1);
                        actor.castGlow = 1.0;
                        actor.x = isDashUlt ? strikeX : actor.baseX;
                        actor.y = isDashUlt ? strikeY : actor.baseY;
                        actor.jumpY = isAerialCaster ? lerp(18, 12, p) : 0;
                        if (isUltimate && p >= 0.36) {
                            if (!gFinishSmear) {
                                gFinishSmear = true;
                                this._spawnAfterimage(actor, profile.color, 0.10);
                                if (isPlungeUlt && !gLandDust) {
                                    gLandDust = true;
                                    this._spawnTakeoffDust(strikeX, strikeY + 18, dir);
                                }
                            }
                            actor.sheetFrame = 9;
                            const sp = clamp((p - 0.36) / 0.34, 0, 1);
                            const absorb = Math.sin(sp * Math.PI);
                            actor.scaleX = isPlungeUlt ? (1 + 0.08 * absorb) : (1 + 0.03 * absorb);
                            actor.scaleY = isPlungeUlt ? (1 - 0.07 * absorb) : (1 - 0.02 * absorb);
                            actor.lean = dir * 0.05 * (1 - sp);
                        } else {
                            if (!gStrikeSmear) {
                                gStrikeSmear = true;
                                this._spawnAfterimage(actor, profile.color, 0.10);
                            }
                            actor.sheetFrame = 6;
                            const swing = Math.sin(p * Math.PI);
                            actor.scaleX = 1 + 0.05 * swing;
                            actor.scaleY = 1 - 0.04 * swing;
                            actor.lean = dir * 0.10;
                        }
                    } else if (t < followEnd) {
                        // Phase 3: Active Follow-Through / Recovery transition
                        actor.animState = 'SKILL';
                        const p = clamp((t - strikeEnd) / Math.max(0.10, followEnd - strikeEnd), 0, 1);
                        actor.castGlow = Math.max(0, 1 - p);
                        actor.x = isDashUlt ? strikeX : actor.baseX;
                        actor.y = isDashUlt ? strikeY : actor.baseY;
                        actor.jumpY = isAerialCaster ? lerp(12, 0, easeInOutQuad(p)) : 0;
                        if (!gFollowSmear) {
                            gFollowSmear = true;
                            this._spawnAfterimage(actor, profile.color, 0.09);
                        }
                        if (isUltimate) {
                            actor.sheetFrame = p < 0.55 ? 9 : 10;
                        } else {
                            actor.sheetFrame = p < 0.72 ? 7 : 10;
                        }
                        actor.lean = dir * 0.04 * (1 - p);
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else {
                        // Phase 4: Smooth Return Dash or Soft Landing Settle -> 60 FPS Idle
                        this.targetDimAlpha = 0;
                        const p = easeInOutQuad(clamp((t - followEnd) / Math.max(0.10, dur - followEnd), 0, 1));
                        if (isDashUlt) {
                            actor.animState = p < 0.96 ? 'MOVE' : 'IDLE';
                            actor.sheetFrame = p < 0.74 ? 3 : (p < 0.96 ? 10 : -1);
                            actor.x = lerp(strikeX, actor.baseX, p);
                            actor.y = lerp(strikeY, actor.baseY, p);
                            actor.jumpY = 0;
                            actor.lean = p < 0.74 ? -dir * 0.09 * Math.sin(p * Math.PI) : 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            if (p < 0.70) {
                                afterT += dt;
                                if (afterT >= 0.036) {
                                    afterT = 0;
                                    this._spawnAfterimage(actor, profile.color, 0.18);
                                }
                            }
                        } else {
                            actor.animState = p < 0.75 ? 'SKILL' : 'IDLE';
                            actor.sheetFrame = p < 0.75 ? 10 : -1;
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                            actor.lean = 0;
                            const absorb = p < 0.55 ? Math.sin((p / 0.55) * Math.PI) : 0;
                            actor.scaleX = 1 + 0.04 * absorb;
                            actor.scaleY = 1 - 0.04 * absorb;
                        }
                    }
                    return;
                }
                if (t < chargeEnd) {
                    // Phase 1a: Gather energy cleanly at own square
                    actor.animState = 'SKILL';
                    actor.sheetFrame = 0;
                    const p = smoothstep(t / chargeEnd);
                    actor.castGlow = 0.4 + p * 0.6;
                    actor.x = actor.baseX;
                    actor.y = actor.baseY;
                    actor.jumpY = isDashUlt ? Math.sin(p * Math.PI * 0.5) * 6 : 0;
                } else if (t < windupEnd) {
                    // Phase 1b: Dash only if MELEE/BLINK; RANGED/SUPPORT stay planted in own square
                    actor.animState = isDashUlt ? 'MOVE' : 'SKILL';
                    actor.sheetFrame = 0;
                    const p = easeOutCubic(clamp((t - chargeEnd) / Math.max(0.08, windupEnd - chargeEnd), 0, 1));
                    actor.castGlow = 0.8 + p * 0.3;
                    if (isDashUlt) {
                        actor.x = lerp(actor.baseX, strikeX, p);
                        actor.y = lerp(actor.baseY, strikeY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * 16;
                        if (p < 0.95) {
                            afterT += dt;
                            if (afterT >= 0.032) {
                                afterT = 0;
                                this._spawnAfterimage(actor, profile.color, 0.24);
                            }
                        }
                    } else {
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                    }
                } else if (t < strikeEnd) {
                    // Phase 2: Peak Strike (Frame 1) while VFX hits
                    actor.animState = 'SKILL';
                    actor.sheetFrame = 1;
                    actor.castGlow = 1.0;
                    actor.x = isDashUlt ? strikeX : actor.baseX;
                    actor.y = isDashUlt ? strikeY : actor.baseY;
                    actor.jumpY = 0;
                } else if (t < followEnd) {
                    // Phase 3: Follow-Through stance
                    actor.animState = 'SKILL';
                    actor.sheetFrame = 2;
                    actor.castGlow = Math.max(0, 1 - (t - strikeEnd) / Math.max(0.12, followEnd - strikeEnd));
                    actor.x = isDashUlt ? strikeX : actor.baseX;
                    actor.y = isDashUlt ? strikeY : actor.baseY;
                    actor.jumpY = 0;
                } else {
                    this.targetDimAlpha = 0;
                    if (isDashUlt) {
                        actor.animState = 'MOVE';
                        actor.sheetFrame = -1;
                        const p = easeInOutQuad((t - followEnd) / Math.max(0.12, dur - followEnd));
                        actor.x = lerp(strikeX, actor.baseX, p);
                        actor.y = lerp(strikeY, actor.baseY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * 12;
                    } else {
                        actor.animState = 'IDLE';
                        actor.sheetFrame = -1;
                        actor.x = actor.baseX;
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                    }
                }
            }
        };

        return dur + 0.06;
    }

    _launchUltimateVfx(ultVfx, actor, targets, color, castOrigin = null, isUltimate = true) {
        const dir = actor.playerSide ? 1 : -1;
        const originX = castOrigin ? castOrigin.x : actor.baseX;
        const originY = castOrigin ? castOrigin.y : actor.baseY;
        const originBodyY = originY - (actor.boss ? 18 : 14);
        const centerX = targets.length
            ? targets.reduce((s, t) => s + t.baseX, 0) / targets.length
            : (actor.playerSide ? this.logicalWidth * 0.72 : this.logicalWidth * 0.28);
        const centerY = targets.length
            ? targets.reduce((s, t) => s + t.baseY, 0) / targets.length
            : this.logicalHeight * 0.55;

        switch (ultVfx) {
            case 'LASER_BEAM': {
                actor.muzzleFlare = 1.3;
                targets.forEach((t, idx) => {
                    this.beams.push({
                        x1: originX + dir * 24, y1: originBodyY,
                        x2: t.baseX, y2: this._unitBaseBodyY(t),
                        width: idx === 0 ? 22 : 16,
                        color: idx === 0 ? color : '#7dd3fc',
                        age: 0, life: 0.44, maxLife: 0.44
                    });
                });
                break;
            }
            case 'METEOR_RAIN': {
                targets.forEach((t, idx) => {
                    this.meteors.push({
                        fromX: t.baseX - dir * 100, fromY: -35 - idx * 28,
                        toX: t.baseX, toY: this._unitBaseBodyY(t),
                        color: idx % 2 === 0 ? '#e879f9' : '#c084fc',
                        t: -idx * 0.14, dur: 0.24
                    });
                });
                break;
            }
            case 'TIME_PRISON': {
                this.skyRunes.push({ x: centerX, y: centerY + 6, r: 74, color: '#c084fc', rot: 0, life: 0.62, maxLife: 0.62 });
                targets.forEach(t => {
                    this.rings.push({ x: t.baseX, y: this._unitBaseBodyY(t), color: '#a855f7', maxR: 44, life: 0.45, maxLife: 0.45 });
                    this.pillars.push({ x: t.baseX, y: t.baseY + 20, w: 38, h: 125, color: '#c084fc', age: 0, life: 0.48, maxLife: 0.48 });
                });
                break;
            }
            case 'HELLFIRE': {
                this.rings.push({ x: centerX, y: centerY + 10, color: '#ef4444', maxR: 92, life: 0.46, maxLife: 0.46 });
                targets.forEach(t => {
                    this.pillars.push({ x: t.baseX, y: t.baseY + 22, w: 46, h: 150, color: '#ef4444', age: 0, life: 0.52, maxLife: 0.52 });
                });
                break;
            }
            case 'NIGHTMARE_CHAINS': {
                targets.forEach((t, idx) => {
                    this.beams.push({
                        x1: originX + dir * 20, y1: originBodyY,
                        x2: t.baseX, y2: this._unitBaseBodyY(t),
                        width: 10, color: '#dc2626', age: 0, life: 0.48 + idx * 0.05, maxLife: 0.48 + idx * 0.05
                    });
                });
                break;
            }
            case 'SHADOW_BLINK': {
                targets.forEach(t => {
                    this._spawnAfterimage({ ...actor, x: t.baseX - dir * 24, y: t.baseY, jumpY: 0, sheetFrame: 1 }, '#f43f5e', 0.34);
                });
                break;
            }
            case 'FIST_BARRAGE': {
                targets.forEach(t => {
                    const ty = this._unitBaseBodyY(t);
                    this._spawnPaintedVfx('slash', t.baseX, ty, 98, -0.4, 0.32, !actor.playerSide);
                    this._spawnPaintedVfx('slash', t.baseX, ty, 98, 0.4, 0.32, actor.playerSide);
                });
                break;
            }
            case 'FORTRESS_SLAM': {
                this.rings.push({ x: centerX, y: centerY + 18, color, maxR: 88, life: 0.48, maxLife: 0.48 });
                this.rings.push({ x: originX, y: originY + 18, color: '#67e8f9', maxR: 64, life: 0.44, maxLife: 0.44 });
                targets.forEach(t => {
                    this.pillars.push({ x: t.baseX, y: t.baseY + 20, w: 42, h: 115, color, age: 0, life: 0.44, maxLife: 0.44 });
                });
                break;
            }
            case 'BLADE_WAVE': {
                targets.forEach(t => {
                    this.projectiles.push({
                        fromX: originX + dir * 22, fromY: originBodyY,
                        toX: t.baseX, toY: this._unitBaseBodyY(t),
                        color: '#fde047', t: 0, flightDur: 0.18, arc: 0, style: 'slashwave', big: true, trail: []
                    });
                });
                break;
            }
            case 'LIGHTNING_STRIKE': {
                targets.forEach(t => {
                    this.lightnings.push({
                        x: t.baseX, yBottom: t.baseY + 18,
                        color: '#facc15', life: 0.46, maxLife: 0.46,
                        regenTimer: 0.04, branches: this._buildLightningPath(t.baseX, t.baseY + 18)
                    });
                });
                break;
            }
            case 'CELESTIAL_GREATSWORD_FALL': {
                if (!isUltimate) {
                    this._spawnBurst(originX, originBodyY, '#facc15', 10, 'star');
                    this.rings.push({ x: originX, y: originY + 14, color: '#facc15', maxR: 54, life: 0.36, maxLife: 0.36 });
                    targets.forEach((t, idx) => {
                        this.projectiles.push({
                            fromX: originX + dir * 18, fromY: originBodyY,
                            toX: t.baseX, toY: this._unitBaseBodyY(t),
                            color: idx % 2 === 0 ? '#facc15' : '#a5b4fc',
                            t: 0, flightDur: 0.19, arc: 0, style: 'slashwave', big: true, trail: []
                        });
                    });
                } else {
                    this.skyRunes.push({
                        x: centerX, y: Math.max(122, centerY - 115), r: 62,
                        color: '#facc15', rot: 0, life: 0.72, maxLife: 0.72
                    });
                    if (targets.length) {
                        const laneY = this._unitBaseBodyY(targets[0]);
                        const sortedByDepth = targets.slice().sort((a, b) => (a.baseX - b.baseX) * dir);
                        const frontMost = sortedByDepth[0];
                        const farthest = sortedByDepth[sortedByDepth.length - 1];
                        const beamStartX = (frontMost.baseX - originX) * dir > 24
                            ? frontMost.baseX - dir * 32
                            : originX + dir * 24;
                        this.beams.push({
                            x1: beamStartX, y1: laneY,
                            x2: farthest.baseX + dir * 26, y2: laneY,
                            width: 24, color: '#facc15', age: 0, life: 0.46, maxLife: 0.46
                        });
                    }
                    targets.forEach(t => {
                        const ty = this._unitBaseBodyY(t);
                        this.pillars.push({ x: t.baseX, y: t.baseY + 22, w: 46, h: 175, color: '#facc15', age: 0, life: 0.52, maxLife: 0.52 });
                        this.lightnings.push({
                            x: t.baseX, yBottom: t.baseY + 18,
                            color: '#c7d2fe', life: 0.42, maxLife: 0.42,
                            regenTimer: 0.05, branches: this._buildLightningPath(t.baseX, t.baseY + 18)
                        });
                        this._spawnPaintedVfx('slash', t.baseX, ty, 118, -0.25, 0.36, !actor.playerSide);
                        this.rings.push({ x: t.baseX, y: t.baseY + 16, color: '#facc15', maxR: 50, life: 0.44, maxLife: 0.44 });
                    });
                }
                break;
            }
            case 'GATE_OF_BABYLON': {
                if (!isUltimate) {
                    // KN1: Thiên Tỏa Enkidu — Golden portals open around target & criss-cross Chains of Heaven!
                    targets.forEach((t) => {
                        const ty = this._unitBaseBodyY(t);
                        const portalOffsets = [
                            { dx: -52, dy: -46 },
                            { dx: 52, dy: -42 },
                            { dx: -48, dy: 24 },
                            { dx: 48, dy: 26 }
                        ];
                        portalOffsets.forEach((po, pIdx) => {
                            const px = t.baseX + po.dx;
                            const py = ty + po.dy;
                            this.skyRunes.push({
                                x: px, y: py, r: 20,
                                color: '#facc15', rot: pIdx * 0.8, life: 0.56, maxLife: 0.56
                            });
                            this.beams.push({
                                x1: px, y1: py,
                                x2: t.baseX, y2: ty,
                                width: 8, color: pIdx % 2 === 0 ? '#facc15' : '#f59e0b',
                                age: 0, life: 0.48, maxLife: 0.48
                            });
                        });
                        this.rings.push({ x: t.baseX, y: t.baseY + 14, color: '#facc15', maxR: 56, life: 0.46, maxLife: 0.46 });
                        this._spawnBurst(t.baseX, ty, '#facc15', 14, 'star');
                    });
                } else {
                    // KN2: Vương Chi Bảo Khố • Ea — 5 golden Gate of Babylon portals rain weapons + crimson Enuma Elish!
                    const portalYs = [-62, -38, -74, -42, -58];
                    const portalXs = [-44, -22, 0, 22, 44];
                    portalXs.forEach((dx, idx) => {
                        this.skyRunes.push({
                            x: originX - dir * 18 + dx * 0.75,
                            y: Math.max(88, originBodyY + portalYs[idx]),
                            r: 26 + (idx === 2 ? 10 : 0),
                            color: idx === 2 ? '#ef4444' : '#facc15',
                            rot: idx * 0.6, life: 0.82, maxLife: 0.82
                        });
                    });
                    targets.forEach((t, idx) => {
                        const ty = this._unitBaseBodyY(t);
                        for (let k = 0; k < 3; k++) {
                            const pIdx = (idx + k) % portalXs.length;
                            const fx = originX - dir * 18 + portalXs[pIdx] * 0.75;
                            const fy = Math.max(88, originBodyY + portalYs[pIdx]);
                            this.projectiles.push({
                                fromX: fx, fromY: fy,
                                toX: t.baseX + (k - 1) * 10, toY: ty + (k - 1) * 6,
                                color: k === 2 ? '#ef4444' : '#facc15',
                                t: -(idx * 0.04 + k * 0.06), flightDur: 0.22, arc: 4, style: 'lance', big: true, trail: []
                            });
                        }
                        this.pillars.push({ x: t.baseX, y: t.baseY + 22, w: 44, h: 165, color: idx % 2 === 0 ? '#facc15' : '#ef4444', age: 0, life: 0.50, maxLife: 0.50 });
                        this.lightnings.push({
                            x: t.baseX, yBottom: t.baseY + 18,
                            color: '#ef4444', life: 0.42, maxLife: 0.42,
                            regenTimer: 0.04, branches: this._buildLightningPath(t.baseX, t.baseY + 18)
                        });
                    });
                    this.rings.push({ x: centerX, y: centerY + 14, color: '#facc15', maxR: 104, life: 0.52, maxLife: 0.52 });
                    this.rings.push({ x: originX, y: originY + 14, color: '#facc15', maxR: 58, life: 0.44, maxLife: 0.44 });
                }
                break;
            }
            case 'NANO_HEAL':
            case 'FOREST_HEAL':
            case 'HOLY_BLESSING': {
                const beamCol = ultVfx === 'FOREST_HEAL' ? '#4ade80' : (ultVfx === 'NANO_HEAL' ? '#22d3ee' : '#fef08a');
                targets.forEach(t => {
                    this.pillars.push({ x: t.baseX, y: t.baseY + 22, w: 40, h: 155, color: beamCol, age: 0, life: 0.56, maxLife: 0.56 });
                    this.rings.push({ x: t.baseX, y: t.baseY + 18, color: beamCol, maxR: 38, life: 0.42, maxLife: 0.42 });
                });
                break;
            }
            default:
                targets.forEach(t => this.rings.push({ x: t.baseX, y: t.baseY + 14, color, maxR: 40, life: 0.35, maxLife: 0.35 }));
        }
    }

    _scheduleArtifactBatch(batch) {
        const firstIdx = batch.indices[0];
        const first = this.events[firstIdx];

        const effectEntries = [];
        const deathByTarget = new Map();
        for (const idx of batch.indices) {
            const ev = this.events[idx];
            this._logEventOnce(idx, ev);
            if (ev.type === 'DEATH' && ev.targetUnitId) {
                deathByTarget.set(ev.targetUnitId, { idx, ev });
            } else {
                effectEntries.push({ idx, ev });
            }
        }

        this.targetDimAlpha = 0.42;
        this.cam.targetZoom = 1;
        this.ultimateBanner = {
            header: '🔱 THẦN KHÍ KÍCH HOẠT',
            skillName: first.skillName || 'Thần Khí',
            color: '#facc15',
            elapsed: 0,
            ttl: 0.92
        };
        this.skyRunes.push({ x: this.logicalWidth / 2, y: 148, r: 54, color: '#facc15', rot: 0, life: 0.82, maxLife: 0.82 });

        const triggers = [
            {
                at: 0.36,
                fired: false,
                fn: () => {
                    this.cam.targetZoom = 1;
                    effectEntries.forEach((entry, i) => {
                        const { idx, ev } = entry;
                        this._applyEventOnce(idx, ev);
                        const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
                        if (!target) return;
                        const staggerX = ((i % 3) - 1) * 8;
                        if (target.playerSide) {
                            this._spawnPaintedVfx('heal', target.baseX, target.baseY - 4, 88, 0, 0.38, false);
                            this.pillars.push({ x: target.baseX, y: target.baseY + 20, w: 38, h: 145, color: '#fde047', age: 0, life: 0.48, maxLife: 0.48 });
                            if (ev.appliedStatus === 'SHIELD') {
                                const lbl = ev.amount > 0 ? `+${this._fmtCompact(ev.amount)} HP & Khiên 🔱` : '🔰 +Khiên 🔱';
                                this._addFloatingText(target.baseX + staggerX, target.baseY - 62, lbl, '#4ade80', 12);
                            } else {
                                this._addFloatingText(target.baseX + staggerX, target.baseY - 62, `⏳ -${ev.amount || 1} Hồi Chiêu 🔱`, '#c084fc', 12);
                            }
                        } else {
                            this.lightnings.push({
                                x: target.baseX, yBottom: target.baseY + 18,
                                color: '#fb923c', life: 0.42, maxLife: 0.42,
                                regenTimer: 0.04, branches: this._buildLightningPath(target.baseX, target.baseY + 18)
                            });
                            this._spawnPaintedVfx('explosion', target.baseX, target.baseY - 4, 102, 0, 0.38, false);
                            this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, true);
                            this._spawnGroundDecal(target.baseX, target.baseY + 18, 30);
                            this._triggerHurt(target, true, '#fb923c', 1);
                            this._addFloatingText(target.baseX + staggerX, target.baseY - 62, `-${this._fmtCompact(ev.amount)} 🔱`, '#fb923c', 15);
                        }
                        if (ev.targetUnitId && deathByTarget.has(ev.targetUnitId)) {
                            const d = deathByTarget.get(ev.targetUnitId);
                            deathByTarget.delete(ev.targetUnitId);
                            this._applyEventOnce(d.idx, d.ev);
                            this._spawnDeathEffect(target);
                        }
                    });
                }
            },
            {
                at: 0.72,
                fired: false,
                fn: () => {
                    this.targetDimAlpha = 0;
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            }
        ];

        this.activeAction = {
            elapsed: 0,
            duration: 0.94,
            actor: null,
            rawIndices: batch.indices,
            triggers,
            motionFn: null
        };
        return 0.98;
    }

    _getDuelMonsterTheme(actorUnitId) {
        const code = String(actorUnitId || '').replace(/^DUEL:/, '');
        const themes = {
            RA_PHOENIX:       { color: '#f59e0b', icon: '🦅' },
            DARK_MAGICIAN:    { color: '#a855f7', icon: '🧙' },
            WINGED_KURIBOH:   { color: '#22c55e', icon: '🪽' },
            BLUE_EYES_DRAGON: { color: '#38bdf8', icon: '🐉' },
            OBELISK_TITAN:    { color: '#3b82f6', icon: '🗿' },
            SLIFER_SKY:       { color: '#ef4444', icon: '⚡' },
            RED_EYES_DRAGON:  { color: '#dc2626', icon: '🔥' },
            STARDUST_DRAGON:  { color: '#22d3ee', icon: '⭐' }
        };
        return themes[code] || { color: '#38bdf8', icon: '🎴' };
    }

    _scheduleDuelDiskBatch(batch) {
        const firstIdx = batch.indices[0];
        const first = this.events[firstIdx];
        const theme = this._getDuelMonsterTheme(first.actorUnitId);

        const effectEntries = [];
        const deathByTarget = new Map();
        for (const idx of batch.indices) {
            const ev = this.events[idx];
            this._logEventOnce(idx, ev);
            if (ev.type === 'DEATH' && ev.targetUnitId) {
                deathByTarget.set(ev.targetUnitId, { idx, ev });
            } else {
                effectEntries.push({ idx, ev });
            }
        }

        this.targetDimAlpha = 0.40;
        this.cam.targetZoom = 1;
        this.callbacks.onDuelDiskTrigger?.(first.actorUnitId, first.round);
        this.ultimateBanner = {
            header: `${theme.icon} DUEL DISK • TRIỆU HỒI`,
            skillName: first.skillName || 'Duel Disk',
            color: theme.color,
            elapsed: 0,
            ttl: 0.92
        };
        this.skyRunes.push({ x: this.logicalWidth / 2, y: 146, r: 58, color: theme.color, rot: 0, life: 0.85, maxLife: 0.85 });

        const triggers = [
            {
                at: 0.36,
                fired: false,
                fn: () => {
                    this.cam.targetZoom = 1;
                    let totalDmg = 0;
                    let totalHeal = 0;
                    effectEntries.forEach((entry, i) => {
                        const { idx, ev } = entry;
                        this._applyEventOnce(idx, ev);
                        const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
                        if (!target) return;
                        const staggerX = ((i % 3) - 1) * 8;
                        if (target.playerSide) {
                            this._spawnPaintedVfx('heal', target.baseX, target.baseY - 4, 88, 0, 0.38, false);
                            this.pillars.push({ x: target.baseX, y: target.baseY + 20, w: 36, h: 145, color: theme.color, age: 0, life: 0.48, maxLife: 0.48 });
                            if (ev.appliedStatus === 'SHIELD') {
                                totalHeal += Math.max(0, Number(ev.amount || 0));
                                const lbl = ev.amount > 0 ? `+${this._fmtCompact(ev.amount)} HP & Khiên 🎴` : '🔰 Khiên Duel 🎴';
                                this._addFloatingText(target.baseX + staggerX, target.baseY - 62, lbl, '#4ade80', 12);
                            } else if (ev.appliedStatus === 'ATK_UP' || ev.appliedStatus === 'DEF_UP') {
                                const lbl = ev.appliedStatus === 'ATK_UP' ? '⚔️ +Công 🎴' : '🛡️ +Thủ 🎴';
                                this._addFloatingText(target.baseX + staggerX, target.baseY - 62, lbl, '#38bdf8', 12);
                            } else if (ev.amount > 0) {
                                totalHeal += Number(ev.amount || 0);
                                this._addFloatingText(target.baseX + staggerX, target.baseY - 62, `+${this._fmtCompact(ev.amount)} 🎴`, '#4ade80', 12);
                            }
                        } else {
                            totalDmg += Math.max(0, Number(ev.amount || 0));
                            this.lightnings.push({
                                x: target.baseX, yBottom: target.baseY + 18,
                                color: theme.color, life: 0.42, maxLife: 0.42,
                                regenTimer: 0.04, branches: this._buildLightningPath(target.baseX, target.baseY + 18)
                            });
                            this._spawnPaintedVfx('explosion', target.baseX, target.baseY - 4, 102, 0, 0.38, false);
                            this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, true);
                            this._spawnGroundDecal(target.baseX, target.baseY + 18, 30);
                            this._triggerHurt(target, true, theme.color, 1);
                            this._addFloatingText(target.baseX + staggerX, target.baseY - 62, `-${this._fmtCompact(ev.amount)} 🎴`, theme.color, 15);
                        }
                        if (ev.targetUnitId && deathByTarget.has(ev.targetUnitId)) {
                            const d = deathByTarget.get(ev.targetUnitId);
                            deathByTarget.delete(ev.targetUnitId);
                            this._applyEventOnce(d.idx, d.ev);
                            this._spawnDeathEffect(target);
                        }
                    });
                    if (totalDmg > 0) {
                        this.totalSummary = { kind: 'DMG', label: 'Duel Disk ST', value: totalDmg, elapsed: 0, life: 1.15 };
                    } else if (totalHeal > 0) {
                        this.totalSummary = { kind: 'HEAL', label: 'Duel Disk Hồi', value: totalHeal, elapsed: 0, life: 1.15 };
                    }
                }
            },
            {
                at: 0.72,
                fired: false,
                fn: () => {
                    this.targetDimAlpha = 0;
                    for (const d of deathByTarget.values()) {
                        this._applyEventOnce(d.idx, d.ev);
                        const target = d.ev.targetUnitId ? this.units.get(d.ev.targetUnitId) : null;
                        if (target) this._spawnDeathEffect(target);
                    }
                    deathByTarget.clear();
                }
            }
        ];

        this.activeAction = {
            elapsed: 0,
            duration: 0.94,
            actor: null,
            rawIndices: batch.indices,
            triggers,
            motionFn: null
        };
        return 0.98;
    }

    _spawnTakeoffDust(x, y, dirX) {
        for (let i = 0; i < 6; i++) {
            this.particles.push({
                kind: 'smoke_dark',
                x: x + (Math.random() - 0.5) * 14,
                y: y - Math.random() * 6,
                vx: dirX * (25 + Math.random() * 45),
                vy: -8 - Math.random() * 18,
                drag: 3.5,
                life: 0.30 + Math.random() * 0.14,
                maxLife: 0.44,
                color: '#64748b',
                size: 4 + Math.random() * 3
            });
        }
    }

    _spawnDeathEffect(target) {
        target.currentHp = 0;
        target.animState = 'DEATH';
        target.sheetFrame = this._getHurtFrame(target);
        this._spawnBurst(target.baseX, target.baseY, '#334155', 14, 'smoke_dark');
        for (let i = 0; i < 6; i++) {
            this.particles.push({
                kind: 'star',
                x: target.baseX + (Math.random() - 0.5) * 20,
                y: target.baseY,
                vx: (Math.random() - 0.5) * 18,
                vy: -42 - Math.random() * 26,
                life: 0.55,
                maxLife: 0.55,
                color: '#e2e8f0',
                size: 3
            });
        }
        this.rings.push({ x: target.baseX, y: target.baseY + 14, color: '#e2e8f0', maxR: 38, life: 0.34, maxLife: 0.34 });
        this._addFloatingText(target.baseX, target.baseY - 58, '💀 HẠ GỤC', '#cbd5e1', 12);
    }

    _spawnSlash(x, y, color, angle, big) {
        this.slashes.push({
            x, y, color, angle, big,
            life: big ? 0.30 : 0.21,
            maxLife: big ? 0.30 : 0.21
        });
    }

    _spawnAfterimage(actor, tintColor, life = 0.22) {
        this.afterimages.push({
            assetKey: actor.assetKey,
            sheetFrame: actor.sheetFrame ?? -1,
            x: actor.x,
            y: actor.y - (actor.jumpY || 0),
            playerSide: actor.playerSide,
            boss: actor.boss,
            lean: actor.lean || 0,
            color: tintColor || actor.factionColor || '#38bdf8',
            life,
            maxLife: life
        });
    }

    _spawnBurst(x, y, color, count, kind = 'spark') {
        for (let i = 0; i < count; i++) {
            const angle = (Math.PI * 2 * i) / count + (Math.random() - 0.5) * 0.45;
            const speed = (kind === 'smoke' || kind === 'smoke_dark') ? (24 + Math.random() * 44) : (60 + Math.random() * 110);
            this.particles.push({
                kind,
                x, y,
                vx: Math.cos(angle) * speed,
                vy: Math.sin(angle) * speed,
                gravity: kind === 'spark' ? 75 : 0,
                drag: (kind === 'smoke' || kind === 'smoke_dark') ? 3.5 : 1.5,
                life: 0.30 + Math.random() * 0.24,
                maxLife: 0.54,
                color,
                size: (kind === 'smoke' || kind === 'smoke_dark') ? (5 + Math.random() * 3.5) : (2.4 + Math.random() * 2.6)
            });
        }
    }

    _addFloatingText(x, y, text, color, size = 13) {
        const safeX = clamp(x, 42, this.logicalWidth - 42);
        const safeY = Math.max(24, y - 4);
        const scaledSize = Math.round(size * 1.16);
        this.floatingTexts.push({
            x: safeX,
            y: safeY,
            text,
            color,
            size: scaledSize,
            age: 0,
            life: 0.88,
            maxLife: 0.88
        });
    }

    _render(timeSec) {
        const ctx = this.ctx;
        const w = this.logicalWidth;
        const h = this.logicalHeight;

        ctx.save();

        // World-space camera transform
        ctx.save();
        ctx.translate(w / 2 + this.cam.shakeX, h / 2 + this.cam.shakeY);
        ctx.scale(this.cam.zoom, this.cam.zoom);
        ctx.translate(-this.cam.x, -this.cam.y);

        this._drawBackgroundWorld(ctx, w, h, timeSec);
        this._drawGroundDecals(ctx);

        if (this.dimAlpha > 0.01) {
            ctx.fillStyle = `rgba(4, 7, 18, ${this.dimAlpha})`;
            ctx.fillRect(-30, -30, w + 60, h + 60);
        }

        this._drawSkyRunes(ctx);
        this._drawAfterimages(ctx);
        this._drawRings(ctx);

        const ordered = Array.from(this.units.values()).sort((a, b) => {
            if (a.isActiveActor !== b.isActiveActor) return a.isActiveActor ? 1 : -1;
            return a.y - b.y;
        });
        for (const u of ordered) {
            this._drawUnit(ctx, u, timeSec);
        }
        this._drawPlantedSwords(ctx);

        this._drawPillars(ctx);
        this._drawBeams(ctx);
        this._drawMeteors(ctx);
        this._drawLightnings(ctx);
        this._drawProjectiles(ctx);
        this._drawShockwaves(ctx);
        this._drawSlashes(ctx);
        this._drawSlashLines(ctx);
        this._drawVfxStamps(ctx);
        this._drawParticles(ctx);
        this._drawImpactFlash(ctx, w, h);
        this._drawFloatingTexts(ctx);

        ctx.restore(); // end world camera transform

        // Crisp screen-space HVBV HUD: Floating Artifact Relics, Skill Cut-In & Total Summary
        if (!this.previewMode) {
            if (!this.suppressHudRelics) {
                this._drawArtifactRelics(ctx, w, timeSec);
            }
            if (this.totalSummary) {
                this._drawTotalSummary(ctx, w, h);
            }
        }

        if (this.roundBanner && !this.ultimateBanner && this.previewMode) {
            this._drawRoundBanner(ctx, w);
        }
        if (this.skillShowcase) {
            this._drawSkillShowcase(ctx, w, h, timeSec);
        }
        if (this.ultimateBanner) {
            this._drawUltimateBanner(ctx, w, h);
        }

        ctx.restore();
    }

    _drawBackgroundWorld(ctx, w, h, timeSec) {
        const customBg = (!this.previewMode && this.report) ? this.assetLoader.getBackgroundImage(this.report.backgroundKey) : null;
        if (customBg) {
            this._drawImageCover(ctx, customBg, -12, -12, w + 24, h + 24);
            ctx.fillStyle = 'rgba(7, 11, 20, 0.36)';
            ctx.fillRect(-12, -12, w + 24, h + 24);
        } else {
            const grad = ctx.createLinearGradient(0, 0, 0, h);
            grad.addColorStop(0, '#181433');
            grad.addColorStop(0.5, '#0f172a');
            grad.addColorStop(1, '#142038');
            ctx.fillStyle = grad;
            ctx.fillRect(-12, -12, w + 24, h + 24);
        }

        if (this.previewMode) {
            for (const side of [true, false]) {
                const p = this._slotToPosition(side, 0);
                ctx.fillStyle = side ? 'rgba(14, 165, 233, 0.12)' : 'rgba(239, 68, 68, 0.10)';
                ctx.strokeStyle = side ? 'rgba(56, 189, 248, 0.34)' : 'rgba(248, 113, 113, 0.30)';
                ctx.lineWidth = 1.4;
                ctx.beginPath();
                ctx.ellipse(p.x, p.y + 20, 38, 12, 0, 0, Math.PI * 2);
                ctx.fill();
                ctx.stroke();
            }
        } else {
            // Pixel-exact 3x3 Left + 3x3 Right tactical floor grid synchronized with _slotToPosition
            ctx.save();
            const g = this._getGridGeometry();
            const cx = w / 2;
            const halfCol = g.colStep / 2;
            const halfLane = g.laneStep / 2;
            const gridTop = g.laneYs[0] + g.footOffset - halfLane;
            const gridBot = g.laneYs[2] + g.footOffset + halfLane;

            // Subtle upper cosmic arcane ring behind artifacts
            const ringCy = Math.round(h * 0.275);
            ctx.strokeStyle = 'rgba(165, 180, 252, 0.14)';
            ctx.lineWidth = 1.2;
            ctx.beginPath();
            ctx.arc(cx, ringCy, Math.round(w * 0.39), 0, Math.PI * 2);
            ctx.stroke();
            ctx.setLineDash([10, 7]);
            ctx.beginPath();
            ctx.arc(cx, ringCy, Math.round(w * 0.29), 0, Math.PI * 2);
            ctx.stroke();
            ctx.setLineDash([]);

            // Draw Left 3x3 and Right 3x3 grids so every hero's feet ring sits DEAD-CENTER in its cell
            const blocks = [
                { minX: g.leftCols[2] - halfCol, maxX: g.leftCols[0] + halfCol, stroke: 'rgba(147, 197, 253, 0.18)' },
                { minX: g.rightCols[0] - halfCol, maxX: g.rightCols[2] + halfCol, stroke: 'rgba(252, 165, 165, 0.16)' }
            ];
            for (const blk of blocks) {
                ctx.strokeStyle = blk.stroke;
                ctx.lineWidth = 1;
                for (let r = 0; r <= 3; r++) {
                    const yLine = Math.round(gridTop + r * g.laneStep);
                    ctx.beginPath();
                    ctx.moveTo(blk.minX, yLine);
                    ctx.lineTo(blk.maxX, yLine);
                    ctx.stroke();
                }
                for (let c = 0; c <= 3; c++) {
                    const xLine = Math.round(blk.minX + c * g.colStep);
                    ctx.beginPath();
                    ctx.moveTo(xLine, gridTop);
                    ctx.lineTo(xLine, gridBot);
                    ctx.stroke();
                }
            }

            // Subtle connecting center duel-lane baseline guides
            ctx.strokeStyle = 'rgba(180, 198, 255, 0.08)';
            ctx.lineWidth = 1;
            for (let r = 0; r <= 3; r++) {
                const yLine = Math.round(gridTop + r * g.laneStep);
                ctx.beginPath();
                ctx.moveTo(blocks[0].maxX, yLine);
                ctx.lineTo(blocks[1].minX, yLine);
                ctx.stroke();
            }

            ctx.restore();
        }

        for (const m of this.ambientMotes) {
            const my = m.y % h;
            const pulse = 0.7 + Math.sin(timeSec * 2 + m.x) * 0.3;
            ctx.fillStyle = `rgba(196, 224, 255, ${m.alpha * pulse})`;
            ctx.beginPath();
            ctx.arc(m.x, my, m.r, 0, Math.PI * 2);
            ctx.fill();
        }
    }

    _drawGroundDecals(ctx) {
        for (const d of this.groundDecals) {
            const alpha = clamp(d.life / d.maxLife, 0, 1) * 0.65;
            ctx.save();
            ctx.translate(d.x, d.y);
            ctx.scale(1, 0.38);
            ctx.globalAlpha = alpha;

            // Dark scorch crater core
            const grad = ctx.createRadialGradient(0, 0, 2, 0, 0, d.radius);
            grad.addColorStop(0, 'rgba(10, 14, 24, 0.92)');
            grad.addColorStop(0.55, 'rgba(15, 23, 42, 0.55)');
            grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.arc(0, 0, d.radius, 0, Math.PI * 2);
            ctx.fill();

            // Jagged crack fractures
            ctx.strokeStyle = 'rgba(15, 23, 42, 0.9)';
            ctx.lineWidth = 1.6;
            for (const ang of d.angles) {
                ctx.beginPath();
                ctx.moveTo(0, 0);
                const mx = Math.cos(ang + 0.14) * d.radius * 0.52;
                const my = Math.sin(ang + 0.14) * d.radius * 0.52;
                const ex = Math.cos(ang) * d.radius * 0.92;
                const ey = Math.sin(ang) * d.radius * 0.92;
                ctx.lineTo(mx, my);
                ctx.lineTo(ex, ey);
                ctx.stroke();
            }
            ctx.restore();
        }
    }

    _drawVfxStamps(ctx) {
        for (const v of this.vfxStamps) {
            const img = this.assetLoader.getVfxImage(v.vfxKey);
            if (!img) continue;
            const prog = 1 - clamp(v.life / v.maxLife, 0, 1);
            const scale = 0.52 + easeOutCubic(prog) * 0.65;
            const alpha = prog < 0.25 ? (prog / 0.25) : clamp((1 - prog) / 0.75, 0, 1);
            const s = v.size * scale;

            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.globalAlpha = alpha;
            ctx.translate(v.x, v.y);
            ctx.rotate(v.angle || 0);
            if (v.flipX) ctx.scale(-1, 1);
            ctx.drawImage(img, -s / 2, -s / 2, s, s);
            ctx.restore();
        }
    }

    _drawImpactFlash(ctx, w, h) {
        if (!this.impactFlash) return;
        const p = clamp(this.impactFlash.life / this.impactFlash.maxLife, 0, 1);
        ctx.save();
        ctx.fillStyle = `rgba(255, 255, 255, ${p * 0.18})`;
        ctx.fillRect(-30, -30, w + 60, h + 60);
        this._drawGlow(ctx, this.impactFlash.x, this.impactFlash.y, 46 * (1.2 - p * 0.3), this.impactFlash.color || '#ffffff', p * 0.95);
        ctx.restore();
    }

    _drawAfterimages(ctx) {
        for (const ai of this.afterimages) {
            const frameSpec = this._getUnitFrameDrawSpec(ai);
            if (!frameSpec) continue;
            const resolvedFrame = frameSpec.frameIndex ?? (ai.sheetFrame ?? -1);
            const vis = this._getFrameVisualSpec(ai.assetKey, resolvedFrame, frameSpec);
            let sil;
            try {
                sil = this._getTintedFrameSilhouette(frameSpec, ai.color, `${ai.assetKey || 'u'}:${resolvedFrame}:${ai.color || '#ffffff'}`);
            } catch {
                sil = frameSpec;
            }
            const alpha = (ai.life / ai.maxLife) * 0.42;
            const footY = ai.y + 18;
            const heroScale = HERO_BODY_SCALE_OVERRIDES[ai.assetKey] || 1;
            const baseH = (this.previewMode ? 78 : 74) * heroScale;
            const drawH = baseH * vis.scale;
            const drawW = drawH * (sil.sw / Math.max(1, sil.sh));
            const footPad = vis.bottomPadRatio * drawH;
            const drawX = -drawW * (vis.anchorXRatio ?? 0.5);

            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.globalAlpha = alpha;
            ctx.translate(ai.x, footY);
            ctx.rotate(ai.lean || 0);
            ctx.scale(ai.playerSide ? 1 : -1, 1);
            ctx.drawImage(sil.img, sil.sx, sil.sy, sil.sw, sil.sh, drawX, -drawH + footPad, drawW, drawH);
            ctx.restore();
        }
    }

    _drawSkyRunes(ctx) {
        for (const sr of this.skyRunes) {
            const p = sr.life / sr.maxLife;
            const sy = sr.scaleY || 1;
            const enter = easeOutCubic(clamp((sr.maxLife - sr.life) / 0.10, 0, 1));
            const curR = sr.r * (sr.isGrandCircle ? (0.72 + 0.28 * enter) : 1);
            this._drawGlow(ctx, sr.x, sr.y, curR * 1.12, sr.color, p * (sr.isGrandCircle ? 0.42 : 0.35));
            ctx.save();
            ctx.translate(sr.x, sr.y);
            if (sy !== 1) ctx.scale(1, sy);
            ctx.rotate(sr.rot);
            ctx.globalCompositeOperation = 'lighter';
            ctx.globalAlpha = Math.min(1, p * 1.45) * 0.88;
            ctx.strokeStyle = sr.color;
            ctx.lineWidth = sr.isGrandCircle ? 3.2 : 2.2;
            ctx.beginPath();
            ctx.arc(0, 0, curR, 0, Math.PI * 2);
            ctx.stroke();

            if (sr.isGrandCircle) {
                ctx.lineWidth = 1.8;
                ctx.strokeStyle = sr.innerColor || '#ef4444';
                ctx.beginPath();
                ctx.arc(0, 0, curR * 0.90, 0, Math.PI * 2);
                ctx.stroke();

                // Counter-rotating inner star / octagon glyphs
                ctx.save();
                ctx.rotate(-sr.rot * 2.1);
                ctx.strokeStyle = sr.color;
                ctx.lineWidth = 2.0;
                for (let k = 0; k < 2; k++) {
                    ctx.beginPath();
                    for (let j = 0; j < 4; j++) {
                        const a = (Math.PI / 2) * j + (k * Math.PI) / 4;
                        const px = Math.cos(a) * curR * 0.62;
                        const py = Math.sin(a) * curR * 0.62;
                        if (j === 0) ctx.moveTo(px, py);
                        else ctx.lineTo(px, py);
                    }
                    ctx.closePath();
                    ctx.stroke();
                }
                ctx.restore();
            }

            ctx.strokeStyle = sr.color;
            ctx.lineWidth = 1.5;
            ctx.setLineDash([7, 5]);
            ctx.beginPath();
            ctx.arc(0, 0, curR * 0.76, 0, Math.PI * 2);
            ctx.stroke();
            ctx.setLineDash([]);

            for (let k = 0; k < 6; k++) {
                const a = (Math.PI * 2 * k) / 6;
                ctx.beginPath();
                ctx.moveTo(Math.cos(a) * curR * 0.76, Math.sin(a) * curR * 0.76);
                ctx.lineTo(Math.cos(a + Math.PI / 3) * curR * 0.76, Math.sin(a + Math.PI / 3) * curR * 0.76);
                ctx.stroke();
            }
            ctx.restore();
        }
    }

    _drawRings(ctx) {
        for (const r of this.rings) {
            const prog = 1 - r.life / r.maxLife;
            const curR = 10 + (r.maxR - 10) * easeOutCubic(prog);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.globalAlpha = (1 - prog) * 0.85;
            ctx.strokeStyle = r.color;
            ctx.lineWidth = 3.2 * (1 - prog * 0.55);
            ctx.beginPath();
            ctx.ellipse(r.x, r.y, curR, curR * 0.36, 0, 0, Math.PI * 2);
            ctx.stroke();

            ctx.strokeStyle = '#ffffff';
            ctx.lineWidth = 1.3 * (1 - prog * 0.6);
            ctx.beginPath();
            ctx.ellipse(r.x, r.y, curR * 0.88, curR * 0.31, 0, 0, Math.PI * 2);
            ctx.stroke();
            ctx.restore();
        }
    }

    _drawPillars(ctx) {
        for (const pl of this.pillars) {
            const p = pl.life / pl.maxLife;
            const alpha = Math.sin(clamp(p, 0, 1) * Math.PI);
            this._drawGlow(ctx, pl.x, pl.y - 6, pl.w * 0.95, pl.color, alpha * 0.75);

            ctx.save();
            ctx.globalCompositeOperation = 'lighter';

            const hGrad = ctx.createLinearGradient(pl.x - pl.w / 2, pl.y, pl.x + pl.w / 2, pl.y);
            hGrad.addColorStop(0, 'rgba(0,0,0,0)');
            hGrad.addColorStop(0.28, pl.color);
            hGrad.addColorStop(0.5, '#ffffff');
            hGrad.addColorStop(0.72, pl.color);
            hGrad.addColorStop(1, 'rgba(0,0,0,0)');

            ctx.globalAlpha = alpha * 0.62;
            ctx.fillStyle = hGrad;
            ctx.beginPath();
            ctx.ellipse(pl.x, pl.y - pl.h * 0.45, pl.w * 0.52, pl.h * 0.52, 0, 0, Math.PI * 2);
            ctx.fill();

            ctx.globalAlpha = alpha * 0.85;
            ctx.strokeStyle = '#ffffff';
            ctx.lineWidth = 2.4;
            ctx.beginPath();
            ctx.moveTo(pl.x, pl.y);
            ctx.lineTo(pl.x, pl.y - pl.h * 0.92);
            ctx.stroke();

            ctx.strokeStyle = pl.color;
            ctx.lineWidth = 2;
            for (let strand = 0; strand < 2; strand++) {
                ctx.beginPath();
                const dir = strand === 0 ? 1 : -1;
                for (let step = 0; step <= 14; step++) {
                    const f = step / 14;
                    const ry = pl.y - f * pl.h * 0.92;
                    const rx = pl.x + Math.sin(f * Math.PI * 3 + pl.age * 11 * dir) * (pl.w * 0.34) * (1 - f * 0.35);
                    if (step === 0) ctx.moveTo(rx, ry);
                    else ctx.lineTo(rx, ry);
                }
                ctx.stroke();
            }

            ctx.restore();
        }
    }

    _drawBeams(ctx) {
        for (const b of this.beams) {
            const p = clamp(b.life / b.maxLife, 0, 1);
            const pulse = 0.85 + Math.sin((b.age || 0) * 38) * 0.15;

            this._drawGlow(ctx, b.x1, b.y1, b.width * 1.4, b.color, p * 0.85);
            this._drawGlow(ctx, b.x2, b.y2, b.width * 1.6, b.color, p * 0.9);

            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.lineCap = 'round';

            ctx.globalAlpha = Math.min(1, p * 1.35) * 0.65;
            ctx.strokeStyle = b.color;
            ctx.lineWidth = b.width * 1.45 * p * pulse;
            ctx.beginPath();
            ctx.moveTo(b.x1, b.y1);
            ctx.lineTo(b.x2, b.y2);
            ctx.stroke();

            ctx.globalAlpha = Math.min(1, p * 1.5);
            ctx.strokeStyle = '#ffffff';
            ctx.lineWidth = Math.max(2, b.width * 0.42 * p);
            ctx.beginPath();
            ctx.moveTo(b.x1, b.y1);
            ctx.lineTo(b.x2, b.y2);
            ctx.stroke();

            const ang = Math.atan2(b.y2 - b.y1, b.x2 - b.x1);
            for (let k = 0; k < 3; k++) {
                const frac = (((b.age || 0) * 4.2 + k / 3) % 1);
                const rx = lerp(b.x1, b.x2, frac);
                const ry = lerp(b.y1, b.y2, frac);
                ctx.save();
                ctx.translate(rx, ry);
                ctx.rotate(ang);
                ctx.strokeStyle = '#ffffff';
                ctx.lineWidth = 2;
                ctx.globalAlpha = p * (1 - Math.abs(frac - 0.5) * 1.4);
                ctx.beginPath();
                ctx.ellipse(0, 0, 3, b.width * 0.65 * p, 0, 0, Math.PI * 2);
                ctx.stroke();
                ctx.restore();
            }
            ctx.restore();
        }
    }

    _drawMeteors(ctx) {
        for (const m of this.meteors) {
            if (m.t < 0) continue;
            const prog = clamp(m.t, 0, 1);
            const mx = lerp(m.fromX, m.toX, prog);
            const my = lerp(m.fromY, m.toY, prog);

            this._drawGlow(ctx, m.toX, m.toY + 14, 24 * (1 - prog * 0.3), m.color, 0.45);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.strokeStyle = m.color;
            ctx.globalAlpha = 0.72;
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            ctx.ellipse(m.toX, m.toY + 14, 24 * (1 - prog * 0.35), 9 * (1 - prog * 0.35), 0, 0, Math.PI * 2);
            ctx.stroke();

            const tx = lerp(m.fromX, m.toX, Math.max(0, prog - 0.40));
            const ty = lerp(m.fromY, m.toY, Math.max(0, prog - 0.40));
            const dx = mx - tx;
            const dy = my - ty;
            const len = Math.max(1, Math.hypot(dx, dy));
            const nx = -dy / len;
            const ny = dx / len;
            ctx.fillStyle = m.color;
            ctx.globalAlpha = 0.75;
            ctx.beginPath();
            ctx.moveTo(tx, ty);
            ctx.lineTo(mx + nx * 9, my + ny * 9);
            ctx.lineTo(mx - nx * 9, my - ny * 9);
            ctx.closePath();
            ctx.fill();
            ctx.restore();

            this._drawGlow(ctx, mx, my, 22, m.color, 0.95);
        }
    }

    _drawLightnings(ctx) {
        for (const l of this.lightnings) {
            const p = clamp(l.life / l.maxLife, 0, 1);
            this._drawGlow(ctx, l.x, l.yBottom - 10, 32, l.color, p * 0.85);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.lineJoin = 'round';
            ctx.lineCap = 'round';

            const drawPoly = (pts, w, col, alpha) => {
                if (!pts || pts.length < 2) return;
                ctx.globalAlpha = alpha;
                ctx.strokeStyle = col;
                ctx.lineWidth = w;
                ctx.beginPath();
                ctx.moveTo(pts[0].x, pts[0].y);
                for (let k = 1; k < pts.length; k++) ctx.lineTo(pts[k].x, pts[k].y);
                ctx.stroke();
            };

            const [main, fork1, fork2] = l.branches || [];
            drawPoly(main, 7 * p, l.color, p * 0.72);
            drawPoly(main, 2.6 * p, '#ffffff', p);
            drawPoly(fork1, 3 * p, l.color, p * 0.6);
            drawPoly(fork1, 1.2 * p, '#ffffff', p * 0.8);
            drawPoly(fork2, 3 * p, l.color, p * 0.6);
            drawPoly(fork2, 1.2 * p, '#ffffff', p * 0.8);
            ctx.restore();
        }
    }

    _drawProjectiles(ctx) {
        for (const p of this.projectiles) {
            const pos = this._evalProjectilePos(p, p.t);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';

            if (p.trail && p.trail.length > 2) {
                const pts = [...p.trail, pos];
                const leftPts = [];
                const rightPts = [];
                const maxHalf = p.big ? 6.5 : 4.2;
                for (let k = 0; k < pts.length; k++) {
                    const prev = pts[Math.max(0, k - 1)];
                    const next = pts[Math.min(pts.length - 1, k + 1)];
                    const dx = next.x - prev.x;
                    const dy = next.y - prev.y;
                    const len = Math.max(1, Math.hypot(dx, dy));
                    const nx = -dy / len;
                    const ny = dx / len;
                    const hw = maxHalf * (k / (pts.length - 1));
                    leftPts.push({ x: pts[k].x + nx * hw, y: pts[k].y + ny * hw });
                    rightPts.push({ x: pts[k].x - nx * hw, y: pts[k].y - ny * hw });
                }
                ctx.globalAlpha = 0.62;
                ctx.fillStyle = p.color;
                ctx.beginPath();
                ctx.moveTo(leftPts[0].x, leftPts[0].y);
                for (let k = 1; k < leftPts.length; k++) ctx.lineTo(leftPts[k].x, leftPts[k].y);
                for (let k = rightPts.length - 1; k >= 0; k--) ctx.lineTo(rightPts[k].x, rightPts[k].y);
                ctx.closePath();
                ctx.fill();
            }

            ctx.globalAlpha = 1;
            const ang = Math.atan2(pos.y - (p.trail?.[0]?.y ?? p.fromY), pos.x - (p.trail?.[0]?.x ?? p.fromX));

            if (p.style === 'slashwave') {
                ctx.translate(pos.x, pos.y);
                ctx.rotate(ang);
                this._drawTaperedArc(ctx, -4, 0, 20, -Math.PI * 0.44, Math.PI * 0.44, 7, p.color, 1);
            } else if (p.style === 'railbolt' || p.style === 'lance') {
                ctx.translate(pos.x, pos.y);
                ctx.rotate(ang);
                ctx.fillStyle = p.color;
                this._roundRect(ctx, -13, -3.5, 26, 7, 3.5);
                ctx.fill();
                ctx.fillStyle = '#ffffff';
                this._roundRect(ctx, -9, -1.5, 18, 3, 1.5);
                ctx.fill();
            } else if (p.style === 'star') {
                ctx.translate(pos.x, pos.y);
                ctx.rotate(p.t * 14);
                ctx.fillStyle = p.color;
                for (let k = 0; k < 2; k++) {
                    ctx.rotate(Math.PI / 2);
                    ctx.beginPath();
                    ctx.moveTo(-11, 0);
                    ctx.lineTo(0, -3);
                    ctx.lineTo(11, 0);
                    ctx.lineTo(0, 3);
                    ctx.closePath();
                    ctx.fill();
                }
                ctx.fillStyle = '#ffffff';
                ctx.beginPath();
                ctx.arc(0, 0, 3.2, 0, Math.PI * 2);
                ctx.fill();
            } else if (p.style === 'disc') {
                ctx.translate(pos.x, pos.y);
                ctx.rotate(p.t * 18);
                ctx.strokeStyle = p.color;
                ctx.lineWidth = 2.6;
                ctx.beginPath();
                ctx.arc(0, 0, 8.5, 0, Math.PI * 2);
                ctx.stroke();
                ctx.strokeStyle = '#ffffff';
                ctx.lineWidth = 1.6;
                ctx.beginPath();
                ctx.moveTo(-7, 0);
                ctx.lineTo(7, 0);
                ctx.moveTo(0, -7);
                ctx.lineTo(0, 7);
                ctx.stroke();
            }
            ctx.restore();

            this._drawGlow(ctx, pos.x, pos.y, p.big ? 20 : 14, p.color, 0.9);
        }
    }

    _drawShockwaves(ctx) {
        for (const sw of this.shockwaves) {
            const t = clamp(sw.t, 0, 1);
            const dir = sw.dir || 1;
            const fade = t > 0.84 ? clamp(1 - (t - 0.84) / 0.16, 0, 1) : 1;
            const popIn = t < 0.10 ? lerp(0.7, 1.0, t / 0.10) : 1.0;
            const s = (sw.scale || 1) * popIn;

            const surge = waveProgressCurve(t);
            const x = lerp(sw.laneStartX, sw.laneEndX, surge);
            const y = sw.laneY;
            const hScale = 1.0 + Math.sin(t * Math.PI) * 0.12;
            const tilt = 0.14;

            this._drawGlow(ctx, x, y - 22 * s, 64 * s, '#facc15', 0.74 * fade);
            this._drawGlow(ctx, x, y + 12 * s, 44 * s, '#67e8f9', 0.62 * fade);

            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.translate(x, y);
            ctx.scale(dir, 1);

            // Wide ground-skimming energy wake ribbon behind the crescent
            const wakeLen = 175 * s;
            const wakeGrad = ctx.createLinearGradient(-wakeLen, 10 * s, 20 * s, 10 * s);
            wakeGrad.addColorStop(0, 'rgba(250, 204, 21, 0)');
            wakeGrad.addColorStop(0.50, `rgba(103, 232, 249, ${0.46 * fade})`);
            wakeGrad.addColorStop(1, `rgba(250, 204, 21, ${0.84 * fade})`);
            ctx.fillStyle = wakeGrad;
            ctx.beginPath();
            ctx.moveTo(-wakeLen, 10 * s);
            ctx.lineTo(18 * s, -4 * s);
            ctx.lineTo(22 * s, 20 * s);
            ctx.closePath();
            ctx.fill();

            ctx.rotate(tilt);

            const topY = -72 * s * hScale;
            const botY = 24 * s;
            const midY = (topY + botY) * 0.5;

            // Outer golden crescent aura
            ctx.globalAlpha = 0.78 * fade;
            ctx.fillStyle = sw.color || '#facc15';
            ctx.beginPath();
            ctx.moveTo(-24 * s, topY);
            ctx.quadraticCurveTo(50 * s, midY, -16 * s, botY);
            ctx.quadraticCurveTo(10 * s, midY, -24 * s, topY);
            ctx.closePath();
            ctx.fill();

            // Inner cyan crystalline energy wave
            ctx.globalAlpha = 0.92 * fade;
            ctx.fillStyle = '#67e8f9';
            ctx.beginPath();
            ctx.moveTo(-16 * s, topY + 7 * s);
            ctx.quadraticCurveTo(42 * s, midY, -10 * s, botY - 5 * s);
            ctx.quadraticCurveTo(14 * s, midY, -16 * s, topY + 7 * s);
            ctx.closePath();
            ctx.fill();

            // Blazing white razor leading edge
            ctx.globalAlpha = fade;
            ctx.strokeStyle = '#ffffff';
            ctx.lineWidth = 4.4 * s;
            ctx.lineCap = 'round';
            ctx.beginPath();
            ctx.moveTo(-14 * s, topY + 6 * s);
            ctx.quadraticCurveTo(44 * s, midY, -8 * s, botY - 4 * s);
            ctx.stroke();

            ctx.restore();
        }
    }

    _drawTaperedArc(ctx, cx, cy, r, startAng, endAng, thickness, color, alpha) {
        const steps = 16;
        const outer = [];
        const inner = [];
        for (let i = 0; i <= steps; i++) {
            const f = i / steps;
            const ang = lerp(startAng, endAng, f);
            const w = Math.sin(f * Math.PI) * thickness;
            outer.push({ x: cx + Math.cos(ang) * (r + w * 0.5), y: cy + Math.sin(ang) * (r + w * 0.5) });
            inner.push({ x: cx + Math.cos(ang) * (r - w * 0.5), y: cy + Math.sin(ang) * (r - w * 0.5) });
        }
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        ctx.globalAlpha = alpha;
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.moveTo(outer[0].x, outer[0].y);
        for (let i = 1; i < outer.length; i++) ctx.lineTo(outer[i].x, outer[i].y);
        for (let i = inner.length - 1; i >= 0; i--) ctx.lineTo(inner[i].x, inner[i].y);
        ctx.closePath();
        ctx.fill();

        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = Math.max(1.2, thickness * 0.22);
        ctx.beginPath();
        for (let i = 2; i < outer.length - 2; i++) {
            const mx = (outer[i].x + inner[i].x) * 0.5;
            const my = (outer[i].y + inner[i].y) * 0.5;
            if (i === 2) ctx.moveTo(mx, my);
            else ctx.lineTo(mx, my);
        }
        ctx.stroke();
        ctx.restore();
    }

    _drawSlashes(ctx) {
        for (const sl of this.slashes) {
            const progress = 1 - sl.life / sl.maxLife;
            const alpha = clamp(1 - progress * progress, 0, 1);
            const r = (sl.big ? 42 : 28) * (0.62 + easeOutCubic(progress) * 0.52);
            const thickness = (sl.big ? 13 : 9) * (1 - progress * 0.45);
            const sweepEnd = -Math.PI * 0.48 + Math.PI * 0.96 * easeOutCubic(Math.min(1, progress * 2.1));

            this._drawGlow(ctx, sl.x, sl.y, sl.big ? 32 : 22, sl.color, alpha * 0.6);
            ctx.save();
            ctx.translate(sl.x, sl.y);
            ctx.rotate(sl.angle);
            this._drawTaperedArc(ctx, 0, 0, r, -Math.PI * 0.48, sweepEnd, thickness, sl.color, alpha);
            ctx.restore();
        }
    }

    _drawSlashLines(ctx) {
        for (const sl of this.slashLines) {
            const p = clamp(sl.life / sl.maxLife, 0, 1);
            const alpha = clamp(Math.sin(Math.min(1, p * 1.4) * Math.PI * 0.5) * p * 1.35, 0, 1);
            const dx = sl.x2 - sl.x1;
            const dy = sl.y2 - sl.y1;
            const len = Math.max(1, Math.hypot(dx, dy));
            const ang = Math.atan2(dy, dx);
            const cx = (sl.x1 + sl.x2) * 0.5;
            const cy = (sl.y1 + sl.y2) * 0.5;
            const halfW = sl.width * (0.35 + p * 0.85);

            this._drawGlow(ctx, cx, cy, len * 0.34, sl.color, alpha * 0.42);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.translate(cx, cy);
            ctx.rotate(ang);

            // Colored outer razor needle
            ctx.globalAlpha = alpha * 0.85;
            ctx.fillStyle = sl.color || '#facc15';
            ctx.beginPath();
            ctx.moveTo(-len * 0.54, 0);
            ctx.quadraticCurveTo(0, -halfW * 1.5, len * 0.54, 0);
            ctx.quadraticCurveTo(0, halfW * 1.5, -len * 0.54, 0);
            ctx.closePath();
            ctx.fill();

            // Brilliant white inner slice core
            ctx.globalAlpha = alpha;
            ctx.fillStyle = '#ffffff';
            ctx.beginPath();
            ctx.moveTo(-len * 0.46, 0);
            ctx.quadraticCurveTo(0, -halfW * 0.58, len * 0.46, 0);
            ctx.quadraticCurveTo(0, halfW * 0.58, -len * 0.46, 0);
            ctx.closePath();
            ctx.fill();

            ctx.restore();
        }
    }

    _drawPlantedSwords(ctx) {
        for (const ps of this.plantedSwords) {
            const p = clamp(ps.life / ps.maxLife, 0, 1);
            const fade = clamp(p * 2.1, 0, 1);
            const s = ps.scale || 1;
            const pulse = 0.88 + Math.sin((ps.age || 0) * 28) * 0.12;

            // Ground penetration crack & runic seal
            this._drawGlow(ctx, ps.x, ps.y, 34 * s, '#facc15', fade * 0.65);
            this._drawGlow(ctx, ps.x, ps.y - 24 * s, 26 * s, '#67e8f9', fade * 0.55);

            ctx.save();
            ctx.globalAlpha = fade;
            ctx.translate(ps.x, ps.y);
            ctx.scale(s, s);

            // Ground energy ellipse + fracture rays
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.strokeStyle = '#facc15';
            ctx.lineWidth = 2.0;
            ctx.beginPath();
            ctx.ellipse(0, 0, 24 * pulse, 7.5 * pulse, 0, 0, Math.PI * 2);
            ctx.stroke();
            ctx.strokeStyle = '#67e8f9';
            ctx.lineWidth = 1.4;
            for (let k = 0; k < 6; k++) {
                const a = (Math.PI * 2 * k) / 6 + 0.25;
                ctx.beginPath();
                ctx.moveTo(Math.cos(a) * 6, Math.sin(a) * 2.2);
                ctx.lineTo(Math.cos(a) * 26, Math.sin(a) * 8.5);
                ctx.stroke();
            }
            ctx.restore();

            // Crystalline cyan greatsword blade plunged vertically into the earth
            const bladeGrad = ctx.createLinearGradient(-7, -40, 7, 0);
            bladeGrad.addColorStop(0, '#e0f2fe');
            bladeGrad.addColorStop(0.5, '#38bdf8');
            bladeGrad.addColorStop(1, '#0284c7');
            ctx.fillStyle = bladeGrad;
            ctx.beginPath();
            ctx.moveTo(-5.5, -36);
            ctx.lineTo(5.5, -36);
            ctx.lineTo(4.0, -3);
            ctx.lineTo(0, 3);
            ctx.lineTo(-4.0, -3);
            ctx.closePath();
            ctx.fill();

            // Glowing center blade ridge
            ctx.strokeStyle = '#ffffff';
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            ctx.moveTo(0, -35);
            ctx.lineTo(0, -1);
            ctx.stroke();

            // Ornate golden winged crossguard
            ctx.fillStyle = '#facc15';
            ctx.strokeStyle = '#b45309';
            ctx.lineWidth = 1.2;
            ctx.beginPath();
            ctx.moveTo(-14, -40);
            ctx.lineTo(-5, -35);
            ctx.lineTo(5, -35);
            ctx.lineTo(14, -40);
            ctx.lineTo(8, -32);
            ctx.lineTo(0, -30);
            ctx.lineTo(-8, -32);
            ctx.closePath();
            ctx.fill();
            ctx.stroke();

            // Blue core gem on crossguard
            ctx.fillStyle = '#38bdf8';
            ctx.beginPath();
            ctx.arc(0, -35.5, 2.3, 0, Math.PI * 2);
            ctx.fill();

            // Grip & golden pommel up near Tohka's hands
            ctx.fillStyle = '#1e293b';
            ctx.fillRect(-2.1, -50, 4.2, 14);
            ctx.fillStyle = '#facc15';
            ctx.beginPath();
            ctx.arc(0, -52, 3.2, 0, Math.PI * 2);
            ctx.fill();

            ctx.restore();
        }
    }

    _drawParticles(ctx) {
        for (const pt of this.particles) {
            const p = clamp(pt.life / pt.maxLife, 0, 1);
            ctx.save();
            if (pt.kind === 'smoke' || pt.kind === 'smoke_dark') {
                ctx.globalAlpha = p * (pt.kind === 'smoke_dark' ? 0.58 : 0.45);
                ctx.fillStyle = pt.color;
                ctx.beginPath();
                ctx.arc(pt.x, pt.y, pt.size * (1.45 - p * 0.45), 0, Math.PI * 2);
                ctx.fill();
            } else if (pt.kind === 'debris') {
                ctx.globalAlpha = p;
                ctx.fillStyle = pt.color;
                ctx.translate(pt.x, pt.y);
                ctx.rotate(pt.life * 12);
                ctx.beginPath();
                ctx.moveTo(-pt.size, -pt.size * 0.4);
                ctx.lineTo(pt.size * 0.8, -pt.size);
                ctx.lineTo(pt.size, pt.size * 0.6);
                ctx.lineTo(-pt.size * 0.5, pt.size * 0.8);
                ctx.closePath();
                ctx.fill();
            } else if (pt.kind === 'confetti') {
                ctx.globalAlpha = p;
                ctx.fillStyle = pt.color;
                ctx.translate(pt.x, pt.y);
                ctx.rotate(pt.life * 10);
                ctx.fillRect(-pt.size, -pt.size * 0.5, pt.size * 2, pt.size);
            } else if (pt.kind === 'star') {
                ctx.globalCompositeOperation = 'lighter';
                ctx.globalAlpha = p;
                ctx.translate(pt.x, pt.y);
                ctx.fillStyle = pt.color;
                const s = pt.size * 1.8 * p;
                ctx.beginPath();
                ctx.moveTo(0, -s);
                ctx.lineTo(s * 0.3, -s * 0.3);
                ctx.lineTo(s, 0);
                ctx.lineTo(s * 0.3, s * 0.3);
                ctx.lineTo(0, s);
                ctx.lineTo(-s * 0.3, s * 0.3);
                ctx.lineTo(-s, 0);
                ctx.lineTo(-s * 0.3, -s * 0.3);
                ctx.closePath();
                ctx.fill();
            } else {
                ctx.globalCompositeOperation = 'lighter';
                ctx.globalAlpha = p;
                const ang = Math.atan2(pt.vy, pt.vx);
                const streak = Math.max(pt.size * 2, Math.hypot(pt.vx, pt.vy) * 0.045);
                ctx.translate(pt.x, pt.y);
                ctx.rotate(ang);
                ctx.strokeStyle = pt.color;
                ctx.lineWidth = Math.max(1.5, pt.size * 0.85 * p);
                ctx.lineCap = 'round';
                ctx.beginPath();
                ctx.moveTo(-streak, 0);
                ctx.lineTo(streak * 0.5, 0);
                ctx.stroke();

                ctx.fillStyle = '#ffffff';
                ctx.beginPath();
                ctx.arc(streak * 0.5, 0, Math.max(1, pt.size * 0.35 * p), 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.restore();
        }
    }

    _drawFloatingTexts(ctx) {
        for (const ft of this.floatingTexts) {
            const popT = clamp(ft.age / 0.11, 0, 1);
            const popScale = 1.5 - 0.5 * easeOutCubic(popT);
            ctx.save();
            ctx.translate(ft.x, ft.y);
            ctx.scale(popScale, popScale);
            ctx.globalAlpha = Math.min(1, ft.life / ft.maxLife + 0.25);
            ctx.font = `800 ${ft.size}px "Be Vietnam Pro", "Segoe UI", sans-serif`;
            ctx.textAlign = 'center';
            ctx.lineWidth = 3.2;
            ctx.strokeStyle = 'rgba(0,0,0,0.88)';
            ctx.strokeText(ft.text, 0, 0);
            ctx.fillStyle = ft.color;
            ctx.fillText(ft.text, 0, 0);
            ctx.restore();
        }
    }

    _drawRoundBanner(ctx, w) {
        const p = this.roundBanner.life / this.roundBanner.maxLife;
        const alpha = Math.sin(clamp(p, 0, 1) * Math.PI);
        const by = this.previewMode ? 10 : 12;
        ctx.save();
        ctx.globalAlpha = Math.max(0.15, alpha);
        ctx.fillStyle = 'rgba(15, 23, 42, 0.90)';
        this._roundRect(ctx, w / 2 - 76, by, 152, 24, 999);
        ctx.fill();
        ctx.strokeStyle = 'rgba(250, 204, 21, 0.78)';
        ctx.lineWidth = 1.4;
        this._roundRect(ctx, w / 2 - 76, by, 152, 24, 999);
        ctx.stroke();

        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillStyle = '#fef08a';
        ctx.font = '800 12px "Be Vietnam Pro", "Segoe UI", sans-serif';
        ctx.fillText(this.roundBanner.text, w / 2, by + 12);
        ctx.restore();
    }

    _drawArtifactRelics(ctx, w, timeSec) {
        const y = Math.round(this.logicalHeight * 0.21);
        const floatY = Math.sin(timeSec * 2.4) * 3.5;
        const chargeStep = ((Math.max(1, this.currentRound) - 1) % 3) + 1;
        const playerArt = this.playerArtifactInfo;
        const sides = [
            { x: 132, isPlayer: true, color: playerArt?.colorHex || '#38bdf8', icon: playerArt?.icon || '🔱', pips: playerArt ? chargeStep : 0, active: Boolean(playerArt) },
            { x: w - 132, isPlayer: false, color: '#f59e0b', icon: '⚔️', pips: 1, active: false }
        ];

        for (const s of sides) {
            ctx.save();
            ctx.globalAlpha = s.active ? 0.98 : 0.48;
            const cy = y + floatY * (s.isPlayer ? 1 : -1);

            // Outer glowing bronze/gold medallion (larger HVBV scale)
            if (s.active) {
                this._drawGlow(ctx, s.x, cy, 44, s.color, 0.34);
            }
            ctx.fillStyle = 'rgba(34, 18, 16, 0.76)';
            ctx.beginPath();
            ctx.arc(s.x, cy, 32, 0, Math.PI * 2);
            ctx.fill();
            ctx.strokeStyle = s.active ? '#f5c542' : 'rgba(212, 168, 79, 0.58)';
            ctx.lineWidth = 2.6;
            ctx.stroke();

            ctx.strokeStyle = s.color;
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            ctx.arc(s.x, cy, 26, 0, Math.PI * 2);
            ctx.stroke();

            ctx.font = '28px "Segoe UI Emoji", "Segoe UI", sans-serif';
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillStyle = '#fef9c3';
            ctx.fillText(s.icon, s.x, cy + 1);

            // 3 vertical diamond charge pips (matching HVBV relic pips)
            const pipX = s.isPlayer ? (s.x - 41) : (s.x + 41);
            for (let p = 0; p < 3; p++) {
                const py = cy - 16 + p * 16;
                const lit = s.active && (p < s.pips);
                ctx.save();
                ctx.translate(pipX, py);
                ctx.rotate(Math.PI / 4);
                ctx.fillStyle = lit ? (s.pips === 3 ? '#facc15' : '#ef4444') : 'rgba(30, 18, 18, 0.85)';
                ctx.strokeStyle = lit ? '#fef08a' : 'rgba(226, 232, 240, 0.55)';
                ctx.lineWidth = 1.4;
                ctx.fillRect(-5.2, -5.2, 10.4, 10.4);
                ctx.strokeRect(-5.2, -5.2, 10.4, 10.4);
                ctx.restore();
            }
            ctx.restore();
        }
    }

    _drawTotalSummary(ctx, w, h) {
        const s = this.totalSummary;
        const enter = easeOutCubic(clamp(s.elapsed / 0.16, 0, 1));
        const exitAlpha = clamp(s.life / 0.28, 0, 1);
        const y = Math.round(h * 0.785) - (1 - enter) * 8;
        const scale = 0.86 + enter * 0.14;
        const isHeal = s.kind === 'HEAL';
        const formatted = Math.round(s.value || 0).toLocaleString('vi-VN');

        ctx.save();
        ctx.globalAlpha = exitAlpha;
        ctx.translate(w / 2, y);
        ctx.scale(scale, scale);

        ctx.font = 'italic 900 19px "Be Vietnam Pro", "Segoe UI", sans-serif';
        const lblW = ctx.measureText(s.label).width;
        ctx.font = 'italic 900 28px "Be Vietnam Pro", "Segoe UI", sans-serif';
        const valW = ctx.measureText(formatted).width;
        const gap = 9;
        const totalW = lblW + gap + valW;
        const startX = -totalW / 2;

        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';
        ctx.lineJoin = 'round';

        // Label ("Tổng trị liệu" / "Tổng sát thương")
        ctx.font = 'italic 900 19px "Be Vietnam Pro", "Segoe UI", sans-serif';
        ctx.lineWidth = 5;
        ctx.strokeStyle = '#091512';
        ctx.strokeText(s.label, startX, 1);
        ctx.fillStyle = isHeal ? '#4ade80' : '#facc15';
        ctx.fillText(s.label, startX, 1);

        // Big glowing total value
        ctx.font = 'italic 900 28px "Be Vietnam Pro", "Segoe UI", sans-serif';
        ctx.lineWidth = 6;
        ctx.strokeStyle = '#061114';
        ctx.strokeText(formatted, startX + lblW + gap, 0);
        const grad = ctx.createLinearGradient(0, -16, 0, 16);
        if (isHeal) {
            grad.addColorStop(0, '#bbf7d0');
            grad.addColorStop(0.5, '#4ade80');
            grad.addColorStop(1, '#16a34a');
        } else {
            grad.addColorStop(0, '#fef08a');
            grad.addColorStop(0.5, '#fb923c');
            grad.addColorStop(1, '#dc2626');
        }
        ctx.fillStyle = grad;
        ctx.fillText(formatted, startX + lblW + gap, 0);
        ctx.restore();
    }

    _drawUltimateBanner(ctx, w, h) {
        const b = this.ultimateBanner;
        const enter = easeOutCubic(clamp(b.elapsed / 0.14, 0, 1));
        const exitAlpha = clamp(b.ttl / 0.20, 0, 1);
        const slideX = (1 - enter) * -36;

        ctx.save();
        ctx.globalAlpha = exitAlpha;
        ctx.translate(slideX, 0);

        const bannerH = this.previewMode ? 36 : 42;
        const bannerW = this.previewMode ? Math.min(w - 40, 300) : 346;
        const bannerX = (w - bannerW) / 2;
        const bannerY = this.previewMode ? 8 : Math.round(h * 0.105);
        const skew = 22;

        // Slanted HVBV parallelogram skill banner (blue tech gradient + right checkered fade)
        const traceParallelogram = () => {
            ctx.beginPath();
            ctx.moveTo(bannerX + skew, bannerY);
            ctx.lineTo(bannerX + bannerW, bannerY);
            ctx.lineTo(bannerX + bannerW - skew, bannerY + bannerH);
            ctx.lineTo(bannerX, bannerY + bannerH);
            ctx.closePath();
        };

        const grad = ctx.createLinearGradient(bannerX, bannerY, bannerX + bannerW, bannerY);
        if (b.isUltimate) {
            grad.addColorStop(0, 'rgba(30, 88, 178, 0.94)');
            grad.addColorStop(0.55, 'rgba(37, 118, 224, 0.95)');
            grad.addColorStop(1, 'rgba(20, 62, 138, 0.88)');
        } else {
            grad.addColorStop(0, 'rgba(28, 86, 174, 0.92)');
            grad.addColorStop(0.6, 'rgba(42, 126, 228, 0.92)');
            grad.addColorStop(1, 'rgba(24, 68, 146, 0.84)');
        }
        traceParallelogram();
        ctx.fillStyle = grad;
        ctx.fill();

        // Subtle checkered tech squares on the right side (exact HVBV banner detail)
        ctx.save();
        traceParallelogram();
        ctx.clip();
        const sq = 8;
        for (let gx = bannerX + bannerW - 96; gx < bannerX + bannerW; gx += sq) {
            for (let gy = bannerY; gy < bannerY + bannerH; gy += sq) {
                if (((Math.floor(gx / sq) + Math.floor(gy / sq)) % 2) === 0) {
                    const fade = clamp((gx - (bannerX + bannerW - 96)) / 96, 0, 1);
                    ctx.fillStyle = `rgba(147, 197, 253, ${0.08 + fade * 0.16})`;
                    ctx.fillRect(gx, gy, sq, sq);
                }
            }
        }
        // Moving sheen
        const sheenX = bannerX + ((b.elapsed * 2.2) % 1.4) * (bannerW + 60) - 60;
        const sheen = ctx.createLinearGradient(sheenX, bannerY, sheenX + 54, bannerY + bannerH);
        sheen.addColorStop(0, 'rgba(255,255,255,0)');
        sheen.addColorStop(0.5, 'rgba(255,255,255,0.22)');
        sheen.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.fillStyle = sheen;
        ctx.fillRect(sheenX, bannerY, 54, bannerH);
        ctx.restore();

        // Outer crisp dark border + inner sky/gold accent line
        traceParallelogram();
        ctx.strokeStyle = b.isUltimate ? '#facc15' : '#0c1b3a';
        ctx.lineWidth = b.isUltimate ? 2.0 : 2.2;
        ctx.stroke();

        // Centered square hero portrait + skill name
        const portrait = b.assetKey ? this.assetLoader.getHeroAvatar(b.assetKey) : null;
        const pSize = bannerH - 8;
        ctx.font = '800 13.5px "Be Vietnam Pro", "Segoe UI", sans-serif';
        const titleW = ctx.measureText(b.skillName || '').width;
        const contentW = (portrait ? (pSize + 10) : 0) + titleW;
        let curX = bannerX + (bannerW - contentW) / 2;

        if (portrait) {
            const py = bannerY + 4;
            ctx.save();
            ctx.fillStyle = '#0f172a';
            ctx.fillRect(curX, py, pSize, pSize);
            ctx.beginPath();
            ctx.rect(curX, py, pSize, pSize);
            ctx.clip();
            this._drawImageCover(ctx, portrait, curX, py, pSize, pSize);
            ctx.restore();
            ctx.strokeStyle = b.isUltimate ? '#fde047' : '#e0f2fe';
            ctx.lineWidth = 1.5;
            ctx.strokeRect(curX, py, pSize, pSize);
            curX += pSize + 10;
        }

        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';
        ctx.lineJoin = 'round';
        ctx.lineWidth = 3.2;
        ctx.strokeStyle = 'rgba(7, 18, 44, 0.9)';
        ctx.strokeText(b.skillName, curX, bannerY + bannerH / 2 + 0.5);
        ctx.fillStyle = '#ffffff';
        ctx.fillText(b.skillName, curX, bannerY + bannerH / 2 + 0.5);
        ctx.restore();
    }

    _drawSkillShowcase(ctx, w, h, timeSec) {
        const s = this.skillShowcase;
        if (!s) return;

        // Smooth, completely steady entrance & exit — ZERO box, ZERO border, ZERO shake!
        const enterT = easeOutCubic(clamp(s.elapsed / 0.24, 0, 1));
        const exitAlpha = smoothstep(clamp(s.ttl / 0.30, 0, 1));
        const alpha = enterT * exitAlpha;
        if (alpha <= 0.01) return;

        const sideSign = s.playerSide ? 1 : -1;
        const lifeProg = clamp(s.elapsed / Math.max(0.1, s.maxTtl), 0, 1);

        const size = Math.round(w * 0.43);
        const baseX = s.playerSide ? 4 : (w - size - 4);
        const baseY = this.previewMode ? Math.round(h * 0.078) : Math.round(h * 0.088);
        const glideX = (1 - enterT) * (-sideSign * 26);
        const cx = baseX + size * 0.5 + glideX;
        const cy = baseY + size * 0.5;
        const gentleScale = 0.96 + lifeProg * 0.07;

        const primaryColor = s.color || '#facc15';
        const accentColor = s.accent || '#38bdf8';

        ctx.save();
        ctx.globalAlpha = alpha;

        // 1. Soft borderless translucent divine aura mist behind the floating character silhouette
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        const auraR = size * 0.54;
        const auraGrad = ctx.createRadialGradient(cx, cy - 4, auraR * 0.08, cx, cy - 4, auraR);
        auraGrad.addColorStop(0, s.assetKey === 'div_tohka' ? 'rgba(103, 232, 249, 0.30)' : 'rgba(253, 224, 71, 0.32)');
        auraGrad.addColorStop(0.52, s.assetKey === 'div_tohka' ? 'rgba(250, 204, 21, 0.16)' : 'rgba(239, 68, 68, 0.16)');
        auraGrad.addColorStop(1, 'rgba(0, 0, 0, 0)');
        ctx.fillStyle = auraGrad;
        ctx.beginPath();
        ctx.arc(cx, cy - 4, auraR, 0, Math.PI * 2);
        ctx.fill();

        // 2. Slow-rotating transparent arcane halo behind the bust (no box, no sharp edges)
        ctx.save();
        ctx.translate(cx, cy - 8);
        ctx.rotate(timeSec * 0.9 * sideSign);
        ctx.strokeStyle = s.assetKey === 'div_tohka' ? 'rgba(186, 230, 253, 0.34)' : 'rgba(254, 240, 138, 0.36)';
        ctx.lineWidth = 1.4;
        ctx.beginPath();
        ctx.arc(0, 0, size * 0.38, 0, Math.PI * 2);
        ctx.stroke();
        ctx.setLineDash([7, 7]);
        ctx.strokeStyle = s.assetKey === 'div_tohka' ? 'rgba(253, 224, 71, 0.26)' : 'rgba(248, 113, 113, 0.28)';
        ctx.beginPath();
        ctx.arc(0, 0, size * 0.44, 0, Math.PI * 2);
        ctx.stroke();
        ctx.setLineDash([]);
        ctx.restore();
        ctx.restore();

        // 3. True transparent PNG cutout bust floating cleanly over the sky (smooth continuous zoom, 0 shake!)
        const cutinImg = this.assetLoader.getSkillCutinImage(s.assetKey)
            || this.assetLoader.getHeroImage(s.assetKey);
        if (cutinImg) {
            ctx.save();
            ctx.translate(cx, cy);
            ctx.scale(sideSign * gentleScale, gentleScale);
            ctx.shadowColor = s.assetKey === 'div_tohka' ? 'rgba(56, 189, 248, 0.48)' : 'rgba(250, 204, 21, 0.50)';
            ctx.shadowBlur = 14;
            ctx.drawImage(cutinImg, -size * 0.5, -size * 0.5, size, size);
            ctx.restore();
        }

        // 4. Soft translucent drifting energy motes around the silhouette
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        for (let i = 0; i < 8; i++) {
            const p = (timeSec * 0.65 + i * 0.29) % 1;
            const mx = cx + Math.sin(i * 2.3 + timeSec * 1.4) * (size * 0.36);
            const my = cy + size * 0.36 - p * size * 0.78;
            const mr = 1.6 + (i % 3) * 0.8;
            const ma = Math.sin(p * Math.PI) * 0.68;
            ctx.fillStyle = i % 2 === 0 ? primaryColor : accentColor;
            ctx.globalAlpha = alpha * ma;
            ctx.beginPath();
            ctx.arc(mx, my, mr, 0, Math.PI * 2);
            ctx.fill();
        }
        ctx.restore();

        // 5. Sleek borderless floating skill name below the softly feathered waist
        const titleY = baseY + size - 10;
        const lineW = size * 0.86;
        const lineGrad = ctx.createLinearGradient(cx - lineW * 0.5, titleY, cx + lineW * 0.5, titleY);
        lineGrad.addColorStop(0, 'rgba(250, 204, 21, 0)');
        lineGrad.addColorStop(0.5, s.assetKey === 'div_tohka' ? 'rgba(125, 211, 252, 0.82)' : 'rgba(253, 224, 71, 0.85)');
        lineGrad.addColorStop(1, 'rgba(250, 204, 21, 0)');
        ctx.fillStyle = lineGrad;
        ctx.fillRect(cx - lineW * 0.5, titleY + 9, lineW, 1.8);

        ctx.font = '900 11.5px "Be Vietnam Pro", "Segoe UI", sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.lineJoin = 'round';
        ctx.lineWidth = 3.4;
        ctx.strokeStyle = 'rgba(10, 10, 24, 0.90)';
        const labelText = (s.skillName || 'Tuyệt Kỹ').toUpperCase();
        ctx.strokeText(labelText, cx, titleY, size + 12);
        ctx.fillStyle = '#fffbeb';
        ctx.fillText(labelText, cx, titleY, size + 12);

        ctx.restore();
    }

    _drawUnit(ctx, u, timeSec) {
        const frameSpec = this._getUnitFrameDrawSpec(u, timeSec);
        if (frameSpec) {
            this._drawSpriteUnit(ctx, u, frameSpec, timeSec);
            return;
        }
        this._drawCardUnitFallback(ctx, u, timeSec);
    }

    _drawSpriteUnit(ctx, u, frameSpec, timeSec) {
        const x = u.x + (u.recoilX || 0) - (u.currentHp <= 0 ? (u.playerSide ? 8 : -8) * u.deathProgress : 0);
        const victoryHop = (u.animState === 'VICTORY' && u.currentHp > 0)
            ? Math.abs(Math.sin(timeSec * 6.5 + u.slotIndex)) * 12
            : 0;
        const jumpOffset = (u.jumpY || 0) + (u.hurtHopY || 0) + victoryHop;
        const groundY = u.y + 18;
        const footY = groundY - jumpOffset;
        const heroScale = HERO_BODY_SCALE_OVERRIDES[u.assetKey] || 1;
        const actionSheetImg = (u.actionClip && u.currentHp > 0 && (u.hurtTimer || 0) <= 0)
            ? this.assetLoader.getHeroActionSheet?.(u.assetKey, u.actionClip.type)
            : null;
        const baseH = (this.previewMode ? 78 : 74) * heroScale;
        const visFrameSpec = actionSheetImg
            ? { img: actionSheetImg, sx: 0, sy: 0, sw: 256, sh: 256, frameIndex: 0, isActionSheet: true }
            : frameSpec;
        const resolvedFrame = actionSheetImg ? 0 : (frameSpec.frameIndex ?? (u.sheetFrame ?? -1));
        const vis = this._getFrameVisualSpec(u.assetKey, resolvedFrame, visFrameSpec);
        const drawH = baseH * vis.scale;
        const aspect = visFrameSpec.sw / Math.max(1, visFrameSpec.sh);
        const drawW = drawH * aspect;
        const footPad = vis.bottomPadRatio * drawH;
        const drawX = -drawW * (vis.anchorXRatio ?? 0.5);

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1);
        if (totalAlpha <= 0.01) return;

        ctx.save();
        ctx.globalAlpha = totalAlpha;

        // Hollow glowing faction ring under hero feet (anchored to base slot while hero is dashing/casting)
        const ringColor = u.boss ? '#ef4444' : (u.factionColor || '#38bdf8');
        const ringRx = 26;
        const ringRy = 7.5;
        const ringX = u.isActiveActor ? (u.baseX ?? x) : x;
        const ringY = u.isActiveActor ? ((u.baseY ?? u.y) + 18) : groundY;

        ctx.save();
        ctx.strokeStyle = ringColor;
        ctx.globalAlpha = totalAlpha * 0.28;
        ctx.lineWidth = u.boss ? 4.8 : 4.0;
        ctx.beginPath();
        ctx.ellipse(ringX, ringY, ringRx, ringRy, 0, 0, Math.PI * 2);
        ctx.stroke();

        ctx.globalAlpha = totalAlpha * 0.92;
        ctx.lineWidth = u.boss ? 2.1 : 1.6;
        ctx.beginPath();
        ctx.ellipse(ringX, ringY, ringRx, ringRy, 0, 0, Math.PI * 2);
        ctx.stroke();

        ctx.globalAlpha = totalAlpha * 0.55;
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 0.75;
        ctx.beginPath();
        ctx.ellipse(ringX, ringY, ringRx - 2.8, Math.max(2.2, ringRy - 1.2), 0, 0, Math.PI * 2);
        ctx.stroke();
        ctx.restore();

        if (u.isActiveActor && u.currentHp > 0) {
            this._drawGlow(ctx, ringX, ringY, 30, u.accentColor || '#38bdf8', 0.45);
            ctx.save();
            ctx.translate(ringX, ringY);
            ctx.scale(1, 0.36);
            ctx.rotate(timeSec * 4.5);
            ctx.strokeStyle = u.accentColor || '#38bdf8';
            ctx.lineWidth = 2.2;
            ctx.setLineDash([8, 6]);
            ctx.beginPath();
            ctx.arc(0, 0, 26, 0, Math.PI * 2);
            ctx.stroke();
            ctx.restore();
        }

        const hasShieldVisual = (u.shield > 0 || (u.statuses && u.statuses.includes('SHIELD')) || u.shieldFlash > 0) && u.currentHp > 0;
        const shieldCx = x;
        const shieldRx = baseH * 0.44;
        const shieldRy = baseH * 0.44;
        const shieldCy = footY + 4 - shieldRy; // True sphere center: lower 65% spans from feet up to chest (face stays clear)
        const shieldCapAngle = Math.asin(0.30); // 65% of sphere height = 0.50 (lower half) + 0.15 (above equator) -> sin(a) = 0.30
        const shieldTopY = shieldCy - shieldRy * Math.sin(shieldCapAngle);
        const shieldTopRx = shieldRx * Math.cos(shieldCapAngle);
        const shieldPhase = timeSec * 2.9 + (u.slotIndex || 0) * 1.37;

        // Back half of 65%-sphere collar rim & orbiting shield rings (drawn BEHIND hero for real 3D depth)
        if (hasShieldVisual) {
            const boost = u.shieldFlash || 0;
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';

            // Back arc of the 65%-height circular rim collar (behind chest)
            ctx.strokeStyle = `rgba(125, 211, 252, ${0.32 + boost * 0.24})`;
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            ctx.ellipse(shieldCx, shieldTopY, shieldTopRx, 5.5, 0, Math.PI, Math.PI * 2);
            ctx.stroke();

            for (const band of [
                { yOff: -1, rMul: 1.01, tilt: -0.15, ryRatio: 0.27, speed: 1.05, offset: 0 },
                { yOff: 10, rMul: 0.92, tilt: 0.13,  ryRatio: 0.25, speed: -0.88, offset: 2.1 }
            ]) {
                const ang = shieldPhase * band.speed + band.offset;
                ctx.save();
                ctx.translate(shieldCx, shieldCy + band.yOff);
                ctx.rotate(band.tilt);
                ctx.scale(1, band.ryRatio);
                // Back arc (PI -> 2*PI sits behind character)
                ctx.strokeStyle = `rgba(56, 189, 248, ${0.28 + boost * 0.22})`;
                ctx.lineWidth = 2.4;
                ctx.beginPath();
                ctx.arc(0, 0, shieldRx * band.rMul, Math.PI, Math.PI * 2);
                ctx.stroke();

                // Orbiting energy orb when on back half
                const aNorm = ((ang % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
                if (aNorm > Math.PI) {
                    const ox = Math.cos(aNorm) * shieldRx * band.rMul;
                    const oy = Math.sin(aNorm) * shieldRx * band.rMul;
                    ctx.fillStyle = `rgba(186, 230, 253, ${0.55 + boost * 0.3})`;
                    ctx.beginPath();
                    ctx.arc(ox, oy, 3.6, 0, Math.PI * 2);
                    ctx.fill();
                }
                ctx.restore();
            }
            ctx.restore();
        }

        // Ultra-subtle slow natural breathing (~1.0% over 2.6s) anchored firmly at boots + smooth 60fps Idle cross-fade
        const isAliveIdle = u.currentHp > 0 && u.animState === 'IDLE' && (u.hurtTimer || 0) <= 0;
        const idleSeed = (u.slotIndex || 0) * 1.47 + (u.playerSide ? 0.25 : 2.3);
        const slowBreath = (isAliveIdle && u.templateCode !== 'DIV_GILGAMESH' && u.templateCode !== 'DIV_TOHKA') ? Math.sin(timeSec * 2.4 + idleSeed) * 0.010 : 0;
        const animSX = clamp(u.scaleX ?? 1, 0.88, 1.14);
        const animSY = clamp(u.scaleY ?? 1, 0.88, 1.14);
        const scaleX = (u.playerSide ? 1 : -1) * (1 - slowBreath * 0.35) * animSX;
        const scaleY = (1 + slowBreath) * animSY;

        let tilt = (u.lean || 0);
        if (u.currentHp <= 0) {
            const dp = easeOutCubic(u.deathProgress || 0);
            tilt = (u.playerSide ? -0.68 : 0.68) * dp;
        }

        ctx.save();
        ctx.translate(x, footY);
        ctx.rotate(tilt);
        ctx.scale(scaleX, scaleY);

        if ((u.castGlow || 0) > 0.05) {
            this._drawGlow(ctx, 0, -baseH * 0.48, 36, u.accentColor || u.factionColor || '#facc15', u.castGlow * 0.55);
        }

        if (actionSheetImg && u.actionClip) {
            // Smooth multi-frame hand-drawn playback with gentle final-25% edge smoothing (no double-exposure ghosting!)
            const tw = actionSheetImg.naturalWidth || actionSheetImg.width || 0;
            const th = actionSheetImg.naturalHeight || actionSheetImg.height || 256;
            const cnt = th > 0 ? Math.max(1, Math.round(tw / th)) : 1;
            const fw = tw / cnt;
            const rawPos = clamp(u.actionClip.tNorm, 0, 0.9999) * (cnt - 1);
            const f0 = clamp(Math.floor(rawPos), 0, cnt - 1);
            const f1 = Math.min(cnt - 1, f0 + 1);
            const frac = rawPos - f0;
            if (f1 > f0 && frac > 0.55) {
                const edgeT = smoothstep((frac - 0.55) / 0.45);
                ctx.drawImage(actionSheetImg, f0 * fw, 0, fw, th, drawX, -drawH + footPad, drawW, drawH);
                ctx.save();
                ctx.globalAlpha *= edgeT;
                ctx.drawImage(actionSheetImg, f1 * fw, 0, fw, th, drawX, -drawH + footPad, drawW, drawH);
                ctx.restore();
            } else {
                ctx.drawImage(actionSheetImg, f0 * fw, 0, fw, th, drawX, -drawH + footPad, drawW, drawH);
            }
        } else if (frameSpec.isIdleSheet) {
            const idleSeed = (u.slotIndex || 0) * 1.17 + (u.playerSide ? 0.2 : 2.1);
            const idleOpts = SMOOTH_MOTION_HEROES.has(u.templateCode)
                ? { smooth20: true, assetKey: u.assetKey }
                : null;
            drawSilkyIdle(ctx, frameSpec.img, timeSec, idleSeed, drawX, -drawH + footPad, drawW, drawH, idleOpts);
        } else if (u.smoothPose && u.currentHp > 0 && (u.hurtTimer || 0) <= 0 && SMOOTH_MOTION_HEROES.has(u.templateCode)) {
            const rectA = this._getPoseFrameRect(u.assetKey, u.smoothPose.frameA);
            const rectB = this._getPoseFrameRect(u.assetKey, u.smoothPose.frameB);
            drawSmoothInterpolatedPose(
                ctx,
                rectA,
                rectB,
                u.smoothPose.blend,
                drawX,
                -drawH + footPad,
                drawW,
                drawH,
                timeSec,
                u.smoothPose.windAmp ?? 1.0,
                u.smoothPose.motionDir ?? 0
            );
        } else {
            ctx.drawImage(
                frameSpec.img,
                frameSpec.sx, frameSpec.sy, frameSpec.sw, frameSpec.sh,
                drawX, -drawH + footPad, drawW, drawH
            );
        }

        // Pixel-accurate silhouette hit-flash matching active pose frame
        if (u.hitFlash > 0.02) {
            try {
                const sil = this._getTintedFrameSilhouette(
                    frameSpec,
                    u.hitFlashColor || '#ffffff',
                    `${u.assetKey || 'u'}:${resolvedFrame}:${u.hitFlashColor || '#ffffff'}`
                );
                ctx.save();
                ctx.globalCompositeOperation = 'lighter';
                ctx.globalAlpha = u.hitFlash * 0.72;
                ctx.drawImage(sil.img, sil.sx, sil.sy, sil.sw, sil.sh, drawX, -drawH + footPad, drawW, drawH);
                ctx.restore();
            } catch {
                // ignore
            }
        }

        if (u.muzzleFlare > 0.02) {
            this._drawGlow(ctx, drawW * 0.36, -baseH * 0.45, 18 * u.muzzleFlare, u.accentColor || '#7dd3fc', u.muzzleFlare * 0.9);
        }

        ctx.restore();

        if (hasShieldVisual) {
            // Rotating 3D 65%-Sphere Energy Shield (cradles feet past equator up to chest, leaving head/face clear)
            ctx.save();
            const boost = u.shieldFlash || 0;
            const pulse = 0.86 + 0.14 * Math.sin(timeSec * 5.0 + (u.slotIndex || 0));
            const scx = shieldCx;
            const scy = shieldCy;
            const rx = shieldRx;
            const ry = shieldRy;
            const capA = shieldCapAngle;
            const topY = shieldTopY;
            const topRx = shieldTopRx;
            ctx.globalCompositeOperation = 'lighter';

            // Exact 65% lower-sphere path: sweeps from right rim (-capA) around bottom to left rim (PI + capA), closed by front collar arc
            const traceLower65SpherePath = () => {
                ctx.beginPath();
                ctx.ellipse(scx, scy, rx, ry, 0, -capA, Math.PI + capA, false);
                ctx.ellipse(scx, topY, topRx, 5.5, 0, Math.PI, 0, true);
                ctx.closePath();
            };

            // Spherical radial glow inside the 65% sphere (bright curved rim, transparent center)
            const domeGrad = ctx.createRadialGradient(scx, scy, rx * 0.24, scx, scy, rx * 1.06);
            domeGrad.addColorStop(0, 'rgba(56, 189, 248, 0.015)');
            domeGrad.addColorStop(0.66, `rgba(56, 189, 248, ${(0.11 + boost * 0.16) * pulse})`);
            domeGrad.addColorStop(1, `rgba(125, 211, 252, ${(0.44 + boost * 0.32) * pulse})`);
            ctx.fillStyle = domeGrad;
            traceLower65SpherePath();
            ctx.fill();

            // Scrolling honeycomb mesh clipped strictly to the 65% sphere
            ctx.save();
            traceLower65SpherePath();
            ctx.clip();
            const hexR = 5.8;
            const hexDx = hexR * 1.5;
            const hexDy = hexR * Math.sqrt(3);
            const scrollX = (timeSec * (u.playerSide ? 26 : -26) + (u.slotIndex || 0) * 11) % (hexDx * 2);
            const scrollY = Math.sin(timeSec * 1.8 + (u.slotIndex || 0)) * 2.0;
            ctx.strokeStyle = `rgba(186, 230, 253, ${(0.28 + boost * 0.32) * pulse})`;
            ctx.lineWidth = 0.9;
            for (let row = -2; row <= 4; row++) {
                for (let col = -6; col <= 6; col++) {
                    const hx = scx + col * hexDx + scrollX;
                    const hy = scy + row * hexDy + (col % 2 !== 0 ? hexDy / 2 : 0) + scrollY;
                    ctx.beginPath();
                    for (let k = 0; k < 6; k++) {
                        const a = (Math.PI / 3) * k;
                        const px = hx + Math.cos(a) * (hexR - 0.5);
                        const py = hy + Math.sin(a) * (hexR - 0.5);
                        if (k === 0) ctx.moveTo(px, py);
                        else ctx.lineTo(px, py);
                    }
                    ctx.closePath();
                    ctx.stroke();
                }
            }
            ctx.restore();

            // Rotating dashed rim shimmer along the 65% spherical arc + crisp front collar rim
            ctx.save();
            ctx.strokeStyle = `rgba(125, 211, 252, ${(0.62 + boost * 0.30) * pulse})`;
            ctx.lineWidth = 1.6 + boost * 1.0;
            ctx.setLineDash([10, 6]);
            ctx.lineDashOffset = -timeSec * 34;
            ctx.beginPath();
            ctx.ellipse(scx, scy, rx, ry, 0, -capA, Math.PI + capA, false);
            ctx.stroke();

            ctx.setLineDash([7, 5]);
            ctx.lineDashOffset = timeSec * 24;
            ctx.strokeStyle = `rgba(186, 230, 253, ${(0.58 + boost * 0.30) * pulse})`;
            ctx.lineWidth = 1.4;
            ctx.beginPath();
            ctx.ellipse(scx, topY, topRx, 5.5, 0, 0, Math.PI, false);
            ctx.stroke();
            ctx.restore();

            // Front half of 2 3D orbiting comet rings hugging the 65% sphere contour
            for (const band of [
                { yOff: -1, rMul: 1.01, tilt: -0.15, ryRatio: 0.27, speed: 1.05, offset: 0, color: '#7dd3fc' },
                { yOff: 10, rMul: 0.92, tilt: 0.13,  ryRatio: 0.25, speed: -0.88, offset: 2.1, color: '#e0f2fe' }
            ]) {
                const ang = shieldPhase * band.speed + band.offset;
                const aNorm = ((ang % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
                ctx.save();
                ctx.translate(scx, scy + band.yOff);
                ctx.rotate(band.tilt);
                ctx.scale(1, band.ryRatio);

                // Front semi-arc (0 -> PI passes in front of sphere)
                ctx.strokeStyle = `rgba(125, 211, 252, ${(0.52 + boost * 0.32) * pulse})`;
                ctx.lineWidth = 2.4;
                ctx.beginPath();
                ctx.arc(0, 0, rx * band.rMul, 0, Math.PI);
                ctx.stroke();

                // Bright comet arc trail sweeping across the front
                const arcLen = 1.05;
                const trailStart = band.speed > 0 ? Math.max(0, aNorm - arcLen) : Math.max(0, aNorm);
                const trailEnd = band.speed > 0 ? Math.min(Math.PI, aNorm) : Math.min(Math.PI, aNorm + arcLen);
                if (trailEnd > trailStart) {
                    ctx.strokeStyle = '#ffffff';
                    ctx.lineWidth = 3.6;
                    ctx.beginPath();
                    ctx.arc(0, 0, rx * band.rMul, trailStart, trailEnd);
                    ctx.stroke();
                }

                // Glowing orbiting energy orb on front half
                if (aNorm <= Math.PI) {
                    const ox = Math.cos(aNorm) * rx * band.rMul;
                    const oy = Math.sin(aNorm) * rx * band.rMul;
                    ctx.fillStyle = band.color;
                    ctx.beginPath();
                    ctx.arc(ox, oy, 4.6, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.fillStyle = '#ffffff';
                    ctx.beginPath();
                    ctx.arc(ox, oy, 2.3, 0, Math.PI * 2);
                    ctx.fill();
                }
                ctx.restore();
            }
            ctx.restore();
        }

        if (u.statuses && u.statuses.includes('IMMUNITY') && u.currentHp > 0) {
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            ctx.strokeStyle = 'rgba(253, 224, 71, 0.72)';
            ctx.lineWidth = 1.8;
            ctx.setLineDash([5, 4]);
            ctx.beginPath();
            ctx.ellipse(x, footY - baseH * 0.5, baseH * 0.48, baseH * 0.55, 0, 0, Math.PI * 2);
            ctx.stroke();
            ctx.restore();
        }

        if (u.statuses && u.statuses.includes('FREEZE') && u.currentHp > 0) {
            ctx.save();
            ctx.fillStyle = 'rgba(103, 232, 249, 0.22)';
            ctx.strokeStyle = 'rgba(186, 230, 253, 0.85)';
            ctx.lineWidth = 1.6;
            const iceW = baseH * 0.62;
            const iceH = baseH * 0.82;
            ctx.beginPath();
            ctx.moveTo(x - iceW * 0.45, footY - 2);
            ctx.lineTo(x - iceW * 0.54, footY - iceH * 0.45);
            ctx.lineTo(x - iceW * 0.22, footY - iceH);
            ctx.lineTo(x + iceW * 0.26, footY - iceH * 0.94);
            ctx.lineTo(x + iceW * 0.54, footY - iceH * 0.4);
            ctx.lineTo(x + iceW * 0.45, footY - 2);
            ctx.closePath();
            ctx.fill();
            ctx.stroke();
            ctx.restore();
        }

        // Uniform HVBV Overhead HUD: temporarily hidden while the hero is casting/performing a skill
        const hudAlpha = u.hudAlpha ?? (this._shouldHideOverheadHud(u) ? 0 : 1);
        if (u.currentHp > 0 && hudAlpha > 0.01) {
            const hudLift = jumpOffset > 10 ? (jumpOffset - 10) * 0.65 : 0;
            const headY = groundY - (this.previewMode ? 94 : 88) - hudLift;
            ctx.save();
            ctx.globalAlpha = totalAlpha * hudAlpha;
            if (u.statuses && u.statuses.includes('STUN')) {
                for (let k = 0; k < 3; k++) {
                    const a = timeSec * 5.2 + (Math.PI * 2 * k) / 3;
                    const sx = x + Math.cos(a) * 18;
                    const sy = headY - 6 + Math.sin(a) * 4.2;
                    ctx.fillStyle = '#facc15';
                    ctx.beginPath();
                    ctx.arc(sx, sy, 2.8, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
            this._drawUnitBars(ctx, x, headY, 42, u);
            ctx.restore();
        }
        ctx.restore();
    }

    _shouldHideOverheadHud(u) {
        if (!u || u.currentHp <= 0) return true;
        return Boolean(
            u.isActiveActor
            || u.actionClip
            || u.animState === 'SKILL'
            || u.animState === 'ATTACK'
            || u.animState === 'MOVE'
        );
    }

    _drawCardUnitFallback(ctx, u, timeSec) {
        const bob = u.currentHp > 0 ? Math.sin(timeSec * 3.2 + u.slotIndex) * 2.2 : 0;
        const x = u.x + (u.recoilX || 0);
        const y = u.y - (u.jumpY || 0) - (u.hurtHopY || 0) + bob;
        const cardW = u.boss ? 76 : 64;
        const cardH = u.boss ? 86 : 72;

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1);
        if (totalAlpha <= 0.01) return;

        ctx.save();
        ctx.globalAlpha = totalAlpha;

        ctx.fillStyle = 'rgba(0,0,0,0.45)';
        ctx.beginPath();
        ctx.ellipse(x, u.y + cardH / 2 + 4, cardW * 0.45, 7, 0, 0, Math.PI * 2);
        ctx.fill();

        const img = this.assetLoader.getHeroAvatar(u.assetKey);
        const rx = x - cardW / 2;
        const ry = y - cardH / 2;

        ctx.save();
        this._roundRect(ctx, rx, ry, cardW, cardH, 10);
        ctx.clip();

        if (img) {
            this._drawImageCover(ctx, img, rx, ry, cardW, cardH);
        } else {
            const g = ctx.createLinearGradient(rx, ry, rx, ry + cardH);
            g.addColorStop(0, u.primaryColor || '#334155');
            g.addColorStop(1, '#0f172a');
            ctx.fillStyle = g;
            ctx.fillRect(rx, ry, cardW, cardH);
            ctx.fillStyle = '#ffffff';
            ctx.font = `900 ${u.boss ? 20 : 17}px "Be Vietnam Pro", "Segoe UI", sans-serif`;
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillText(u.name.slice(0, 2).toUpperCase(), x, y - 4);
        }

        if (u.hitFlash > 0) {
            ctx.fillStyle = `rgba(255, 255, 255, ${u.hitFlash * 0.6})`;
            ctx.fillRect(rx, ry, cardW, cardH);
        }
        ctx.restore();

        ctx.strokeStyle = u.boss ? '#ef4444' : (u.factionColor || '#94a3b8');
        ctx.lineWidth = u.boss ? 2.5 : 2;
        this._roundRect(ctx, rx, ry, cardW, cardH, 10);
        ctx.stroke();

        const cardHudAlpha = u.hudAlpha ?? (this._shouldHideOverheadHud(u) ? 0 : 1);
        if (u.currentHp > 0 && cardHudAlpha > 0.01) {
            ctx.save();
            ctx.globalAlpha = totalAlpha * cardHudAlpha;
            ctx.font = '700 10px "Be Vietnam Pro", "Segoe UI", sans-serif';
            ctx.textAlign = 'center';
            ctx.fillStyle = '#e2e8f0';
            ctx.fillText(u.name + (u.boss ? ' 👑' : ''), x, ry - 6);

            this._drawUnitBars(ctx, x, u.y + cardH / 2 + 5, cardW + 8, u);
            ctx.restore();
        }
        ctx.restore();
    }

    _drawUnitBars(ctx, x, topY, barW, u) {
        const orbR = 5.6;
        // Center the combined [Faction Orb + Slim HP Bar] cleanly over the hero's center X
        const barX = clamp(Math.round(x - barW / 2 + 3), orbR * 2 + 2, this.logicalWidth - barW - 4);
        const hpY = Math.round(topY + 6);
        const barH = 3.5;

        ctx.save();

        // 1. Slim HP + Shield ("Máu Ảo") Bar FIRST so the Faction Orb draws crisply on top
        const hasShield = (u.shield || 0) > 0;
        ctx.fillStyle = '#090d16';
        ctx.fillRect(barX - 0.8, hpY - 0.8, barW + 1.6, barH + 1.6);
        if (hasShield) {
            ctx.strokeStyle = 'rgba(125, 211, 252, 0.88)';
            ctx.lineWidth = 0.9;
            ctx.strokeRect(barX - 1.0, hpY - 1.0, barW + 2.0, barH + 2.0);
        }

        const maxHp = Math.max(1, u.maxHp || 1);
        const curHp = Math.max(0, u.displayHp ?? u.currentHp ?? 0);
        const trailHp = Math.max(curHp, u.trailHp ?? curHp);
        const shieldVal = Math.max(0, u.shield || 0);
        const effectivePool = Math.max(maxHp, curHp + shieldVal);

        const trailW = barW * clamp(trailHp / effectivePool, 0, 1);
        const hpW = barW * clamp(curHp / effectivePool, 0, 1);
        if (trailW > hpW) {
            ctx.fillStyle = '#fef3c7';
            ctx.fillRect(barX, hpY, trailW, barH);
        }

        // Base HP (Green for Player, Red for Enemy)
        ctx.fillStyle = u.playerSide ? '#22c55e' : '#ef4444';
        ctx.fillRect(barX, hpY, hpW, barH);

        // Distinct Full-Height Shield HP ("Máu Ảo") in bright Ice-White / Sky-Cyan right beside Base HP
        if (shieldVal > 0) {
            const rawShW = barW * clamp(shieldVal / effectivePool, 0, 1);
            const shW = Math.min(barW - hpW, Math.max(3.5, rawShW));
            const shX = Math.min(barX + barW - shW, barX + hpW);
            const shGrad = ctx.createLinearGradient(shX, hpY, shX, hpY + barH);
            shGrad.addColorStop(0, '#f0f9ff');
            shGrad.addColorStop(0.5, '#7dd3fc');
            shGrad.addColorStop(1, '#0284c7');
            ctx.fillStyle = shGrad;
            ctx.fillRect(shX, hpY, shW, barH);

            if (hpW > 1) {
                ctx.fillStyle = '#ffffff';
                ctx.fillRect(shX - 0.5, hpY, 1.0, barH);
            }
        }

        // 2. Circular Faction Orb drawn ON TOP to the left of the HP bar (never obscured by HP bar!)
        const orbX = barX - orbR + 1.2;
        const orbY = hpY + barH * 0.5 - 1.0;
        ctx.fillStyle = u.factionColor || '#38bdf8';
        ctx.beginPath();
        ctx.arc(orbX, orbY, orbR, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = '#fef9c3';
        ctx.lineWidth = 1.2;
        ctx.stroke();
        ctx.font = '7.5px "Segoe UI Emoji", "Segoe UI", sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillStyle = '#ffffff';
        ctx.fillText(FACTION_ICONS[u.faction] || '✦', orbX, orbY + 0.4);

        // 3. Crisp Level number right above HP bar (cleanly clear of the orb)
        const lvText = `${u.level || 1}${u.boss ? '👑' : ''}`;
        ctx.font = '900 9.5px "Be Vietnam Pro", "Segoe UI", sans-serif';
        ctx.textAlign = 'left';
        ctx.textBaseline = 'bottom';
        ctx.lineJoin = 'round';
        ctx.lineWidth = 2.5;
        ctx.strokeStyle = '#070b17';
        ctx.strokeText(lvText, barX + 3.5, hpY - 1.2);
        ctx.fillStyle = u.boss ? '#fde047' : '#ffffff';
        ctx.fillText(lvText, barX + 3.5, hpY - 1.2);

        // 4. Sleek compact row of Buff/Debuff badges directly beneath HP bar
        if (u.statuses && u.statuses.length > 0 && u.currentHp > 0) {
            const visible = u.statuses.slice(0, 5);
            const tileSize = 9.5;
            const gap = 1.3;
            const totalW = visible.length * tileSize + (visible.length - 1) * gap;
            let sx = clamp(barX + 1, 4, this.logicalWidth - totalW - 4);
            const sy = hpY + barH + 2.0;
            for (const st of visible) {
                const ico = STATUS_ICONS[st];
                if (!ico) continue;
                const isBuff = BUFF_STATUS_SET.has(st);
                ctx.fillStyle = isBuff ? 'rgba(16, 48, 36, 0.92)' : 'rgba(64, 18, 28, 0.92)';
                ctx.strokeStyle = isBuff ? '#4ade80' : '#f87171';
                ctx.lineWidth = 0.85;
                ctx.fillRect(sx, sy, tileSize, tileSize);
                ctx.strokeRect(sx, sy, tileSize, tileSize);
                ctx.font = '6.8px "Segoe UI Emoji", "Segoe UI", sans-serif';
                ctx.textAlign = 'center';
                ctx.textBaseline = 'middle';
                ctx.fillStyle = '#ffffff';
                ctx.fillText(ico, sx + tileSize / 2, sy + tileSize / 2 + 0.4);
                sx += tileSize + gap;
            }
        }
        ctx.restore();
    }

    _roundRect(ctx, x, y, w, h, r) {
        const cr = Math.max(0, Math.min(r, w / 2, h / 2));
        ctx.beginPath();
        ctx.moveTo(x + cr, y);
        ctx.arcTo(x + w, y, x + w, y + h, cr);
        ctx.arcTo(x + w, y + h, x, y + h, cr);
        ctx.arcTo(x, y + h, x, y, cr);
        ctx.arcTo(x, y, x + w, y, cr);
        ctx.closePath();
    }
}
