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
    DIV_TOHKA:     { style: 'MELEE',  basicAnim: 'astral_greatsword',  ultVfx: 'CELESTIAL_GREATSWORD_FALL', color: '#facc15' }
};

const FRAME_SCALE_OVERRIDES = {
    'div_tohka:0': 1.33
};

const FRAME_ANCHOR_X_OVERRIDES = {
    'div_tohka:-1': 0.439,
    'div_tohka:0': 0.514,
    'div_tohka:1': 0.375,
    'div_tohka:2': 0.424,
    'div_tohka:3': 0.494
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
        this.logicalHeight = callbacks.logicalHeight || 600;
        this.previewMode = !!callbacks.previewMode;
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

    _getUnitFrameDrawSpec(u) {
        const sheet = this.assetLoader.getHeroSheet(u.assetKey);
        if (sheet && u.sheetFrame >= 0 && u.sheetFrame <= 3) {
            const totalW = sheet.naturalWidth || sheet.width || 1024;
            const totalH = sheet.naturalHeight || sheet.height || 256;
            const fw = totalW / 4;
            return {
                img: sheet,
                sx: u.sheetFrame * fw,
                sy: 0,
                sw: fw,
                sh: totalH
            };
        }
        const base = this.assetLoader.getHeroSprite(u.assetKey);
        if (!base) return null;
        return {
            img: base,
            sx: 0,
            sy: 0,
            sw: base.naturalWidth || base.width || 256,
            sh: base.naturalHeight || base.height || 256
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
        const safeFrame = (sheetFrame >= 0 && sheetFrame <= 3) ? sheetFrame : -1;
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
        this.roundBanner = null;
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
            alpha: startInIntro ? 0 : (u.currentHp > 0 ? 1 : 0.16),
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
                const dt = rawDt * this.speedMultiplier * this.basePlaybackScale;
                this._update(dt, rawDt, now / 1000);
                this._render(now / 1000);
            }

            if (this.running) {
                this.rafId = requestAnimationFrame(loop);
            }
        };
        this.rafId = requestAnimationFrame(loop);
    }

    playReport(report) {
        this.stop();
        this.report = report;
        this.events = report.events || [];
        this.eventIndex = 0;
        this.appliedEventIndices.clear();
        this.loggedEventIndices.clear();
        this.finished = false;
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

    playHeroPreview(hero, mode = 'IDLE') {
        this.stop();
        this.previewMode = true;
        this.speedMultiplier = 1;
        this.report = {
            stageNumber: 0,
            stageCode: 'PREVIEW',
            stageTitle: hero?.name || 'Xem Thử',
            backgroundKey: 'academy_courtyard',
            victory: true,
            events: []
        };
        this.events = [];
        this.eventIndex = 0;
        this.appliedEventIndices.clear();
        this.loggedEventIndices.clear();
        this.finished = false;
        this.activeAction = null;
        this.victoryMode = null;
        this.introTimer = 0;
        this._clearVfxPools();
        this._resetCamera();

        const isHealerUlt = mode === 'ULTIMATE' && (hero?.templateCode === 'SCI_NOVA' || hero?.templateCode === 'MAG_SYLVIE' || hero?.templateCode === 'DIV_SERAPHINA');
        const isHealerSkill1 = mode === 'SKILL1' && (hero?.templateCode === 'SCI_NOVA' || hero?.templateCode === 'MAG_SYLVIE' || hero?.templateCode === 'DIV_SERAPHINA');
        const actorUnit = {
            unitId: 'preview_hero',
            playerSide: true,
            slotIndex: 0,
            templateCode: hero.templateCode,
            name: hero.name,
            faction: hero.faction,
            factionColor: hero.factionColor || '#38bdf8',
            role: hero.role,
            rarity: hero.rarity,
            level: hero.level || 1,
            boss: false,
            maxHp: Math.max(1000, hero.stats?.hp || 2000),
            currentHp: (isHealerUlt || isHealerSkill1) ? Math.round((hero.stats?.hp || 2000) * 0.68) : Math.max(1000, hero.stats?.hp || 2000),
            atk: hero.stats?.atk || 400,
            def: hero.stats?.def || 150,
            spd: hero.stats?.spd || 115,
            skill1Cd: 0,
            skill2Cd: 0,
            shield: mode === 'HURT' ? 400 : 0,
            assetKey: hero.assetKey,
            primaryColor: hero.primaryColor || '#38bdf8',
            accentColor: hero.accentColor || '#67e8f9',
            statuses: mode === 'HURT' ? ['SHIELD'] : []
        };

        const dummyUnit = {
            unitId: 'preview_dummy',
            playerSide: false,
            slotIndex: 0,
            templateCode: 'SCI_AEGIS',
            name: 'Hình Nộm',
            faction: 'SCIENCE',
            factionColor: '#94a3b8',
            role: 'TANK',
            rarity: 'R',
            level: 1,
            boss: false,
            maxHp: 5000,
            currentHp: 5000,
            atk: 320,
            def: 120,
            spd: 90,
            skill1Cd: 0,
            skill2Cd: 0,
            shield: 0,
            assetKey: 'sci_aegis',
            primaryColor: '#475569',
            accentColor: '#94a3b8',
            statuses: []
        };

        this.units.clear();

        if (mode === 'ENTER') {
            this.introDuration = 0.54;
            this.introTimer = this.introDuration;
            this.units.set(actorUnit.unitId, this._createUnitState(actorUnit, true));
            this.units.set(dummyUnit.unitId, this._createUnitState(dummyUnit, true));
            this.roundBanner = { text: '⚔️ XUẤT TRẬN!', life: 0.58, maxLife: 0.58 };
            this._startLoop();
            return;
        }

        const heroState = this._createUnitState(actorUnit, false);
        const dummyState = this._createUnitState(dummyUnit, false);
        this.units.set(heroState.unitId, heroState);
        this.units.set(dummyState.unitId, dummyState);

        if (mode === 'IDLE') {
            this.finished = true;
            this._startLoop();
            return;
        }

        if (mode === 'VICTORY') {
            this.finished = true;
            this.victoryMode = 'WIN';
            heroState.animState = 'VICTORY';
            this.roundBanner = { text: '🏆 CHIẾN THẮNG!', life: 1.4, maxLife: 1.4 };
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
            const hurtEv = {
                round: 1,
                type: 'BASIC_ATTACK',
                actorUnitId: 'preview_dummy',
                targetUnitId: 'preview_hero',
                skillName: 'Công Kích Thử',
                amount: 320,
                shieldAfter: 120,
                targetHpAfter: Math.round(heroState.maxHp * 0.72),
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
            const atkEv = {
                round: 1,
                type: 'BASIC_ATTACK',
                actorUnitId: 'preview_hero',
                targetUnitId: 'preview_dummy',
                skillName: hero.normalSkillName || 'Đánh Thường',
                amount: Math.max(250, Math.round((hero.stats?.atk || 400) * 1.15)),
                shieldAfter: 0,
                targetHpAfter: 4100,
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

        if (mode === 'SKILL1') {
            const s1Name = hero.activeSkill1?.name || 'Kỹ Năng 1';
            const ev = isHealerSkill1
                ? {
                    round: 1,
                    type: 'HEAL',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_hero',
                    skillName: s1Name,
                    amount: Math.round(heroState.maxHp * 0.24),
                    shieldAfter: 0,
                    targetHpAfter: heroState.maxHp,
                    actorSkill1Cd: 2,
                    actorSkill2Cd: 0,
                    crit: false,
                    factionCounter: false,
                    appliedStatus: 'ATK_UP',
                    targetStatuses: ['ATK_UP'],
                    actorStatuses: ['ATK_UP'],
                    message: 'Xem thử Kỹ năng 1 hồi phục'
                }
                : {
                    round: 1,
                    type: 'ACTIVE_SKILL',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_dummy',
                    skillName: s1Name,
                    amount: Math.max(420, Math.round((hero.stats?.atk || 400) * 1.45)),
                    shieldAfter: 0,
                    targetHpAfter: 3600,
                    actorSkill1Cd: 2,
                    actorSkill2Cd: 0,
                    crit: true,
                    factionCounter: false,
                    appliedStatus: 'DEF_DOWN',
                    targetStatuses: ['DEF_DOWN'],
                    actorStatuses: [],
                    message: 'Xem thử Kỹ năng 1',
                    hitDamages: this._splitPreviewHits(
                        Math.max(420, Math.round((hero.stats?.atk || 400) * 1.45)),
                        hero.activeSkill1?.hitCount || 1
                    )
                };
            if (hero?.templateCode === 'DIV_TOHKA') {
                const buffEv = {
                    round: 1,
                    type: 'BUFF',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_hero',
                    skillName: s1Name,
                    amount: 0,
                    shieldAfter: 0,
                    targetHpAfter: heroState.maxHp,
                    actorSkill1Cd: 2,
                    actorSkill2Cd: 0,
                    crit: false,
                    factionCounter: false,
                    appliedStatus: 'CRIT_UP',
                    targetStatuses: ['CRIT_UP'],
                    actorStatuses: ['CRIT_UP'],
                    message: 'Xem thử Kỹ năng 1 (+Bạo kích)'
                };
                this.events = [ev, buffEv];
                this._startBatch({ kind: 'SKILL1_BATCH', indices: [0, 1] });
            } else {
                this.events = [ev];
                this._startBatch({ kind: 'SKILL1_BATCH', indices: [0] });
            }
            this._startLoop();
            return;
        }

        if (mode === 'ULTIMATE') {
            const ultName = hero.ultimateSkill?.name || 'Tuyệt Kỹ';
            const ev = isHealerUlt
                ? {
                    round: 2,
                    type: 'HEAL',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_hero',
                    skillName: ultName,
                    amount: Math.round(heroState.maxHp * 0.32),
                    shieldAfter: 350,
                    targetHpAfter: heroState.maxHp,
                    actorSkill1Cd: 1,
                    actorSkill2Cd: 4,
                    crit: false,
                    factionCounter: false,
                    appliedStatus: 'SHIELD',
                    targetStatuses: ['SHIELD', 'ATK_UP'],
                    actorStatuses: ['SHIELD', 'ATK_UP'],
                    message: 'Xem thử tuyệt kỹ hồi phục'
                }
                : {
                    round: 2,
                    type: 'ULTIMATE',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_dummy',
                    skillName: ultName,
                    amount: Math.max(680, Math.round((hero.stats?.atk || 400) * 2.4)),
                    shieldAfter: 0,
                    targetHpAfter: 2900,
                    actorSkill1Cd: 1,
                    actorSkill2Cd: 4,
                    crit: true,
                    factionCounter: true,
                    appliedStatus: null,
                    targetStatuses: ['DEF_DOWN'],
                    actorStatuses: [],
                    message: 'Xem thử tuyệt kỹ',
                    hitDamages: this._splitPreviewHits(
                        Math.max(680, Math.round((hero.stats?.atk || 400) * 2.4)),
                        hero.ultimateSkill?.hitCount || 1
                    )
                };
            this.events = [ev];
            this._startBatch({ kind: 'ULTIMATE_BATCH', indices: [0] });
            this._startLoop();
        }
    }

    skipToEnd() {
        if (!this.report || (this.finished && !this.completeTimerId)) return;

        this.introTimer = 0;

        if (this.activeAction && Array.isArray(this.activeAction.rawIndices)) {
            for (const idx of this.activeAction.rawIndices) {
                const ev = this.events[idx];
                if (!ev) continue;
                this._logEventOnce(idx, ev);
                this._applyEventOnce(idx, ev);
            }
        }
        this.activeAction = null;

        while (this.eventIndex < this.events.length) {
            const idx = this.eventIndex++;
            const ev = this.events[idx];
            this._logEventOnce(idx, ev);
            this._applyEventOnce(idx, ev);
        }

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
            u.alpha = u.currentHp <= 0 ? 0.16 : 1;
        }

        this._clearVfxPools();
        this._resetCamera();
        this._render(performance.now() / 1000);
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
        u.castGlow = 0;
        u.muzzleFlare = 0;
        u.sheetFrame = u.currentHp <= 0 ? 3 : -1;
        u.isActiveActor = false;
        u.animState = u.currentHp <= 0
            ? 'DEATH'
            : (this.victoryMode && ((this.victoryMode === 'WIN' && u.playerSide) || (this.victoryMode === 'LOSE' && !u.playerSide)) ? 'VICTORY' : 'IDLE');
    }

    _slotToPosition(playerSide, slotIndex) {
        if (this.previewMode) {
            const centerY = Math.round(this.logicalHeight * 0.58);
            return playerSide ? { x: 118, y: centerY } : { x: this.logicalWidth - 118, y: centerY };
        }
        const col = clamp(Math.floor(slotIndex / 3), 0, 2); // 0=Front, 1=Mid, 2=Back
        const lane = ((slotIndex % 3) + 3) % 3;            // 0=Top, 1=Mid, 2=Bottom
        const laneY = [272, 354, 436][lane];
        if (playerSide) {
            const colX = [190, 116, 42][col];
            return { x: colX, y: laneY };
        }
        const colX = [290, 364, 438][col];
        return { x: colX, y: laneY };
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
                target.sheetFrame = 3;
            }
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

        if (first.type === 'PASSIVE_TRIGGER') {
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

        if (this.roundBanner) {
            this.roundBanner.life -= dt;
            if (this.roundBanner.life <= 0) this.roundBanner = null;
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
                if (p >= 1 && !u.enterLanded) {
                    u.enterLanded = true;
                    u.animState = 'IDLE';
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
                    u.alpha = u.currentHp > 0 ? 1 : 0.16;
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
                    u.sheetFrame = u.currentHp <= 0 ? 3 : -1;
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
                u.sheetFrame = 3;
                u.deathProgress = Math.min(1, u.deathProgress + dt * 2.4);
                u.alpha = 1 - 0.84 * easeOutCubic(u.deathProgress);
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
                        const waitMs = Math.max(480, Math.round((this.activeWait * 1000) / Math.max(0.4, this.speedMultiplier * this.basePlaybackScale)));
                        this.completeTimerId = setTimeout(() => {
                            this.completeTimerId = null;
                            if (this.report) {
                                this.callbacks.onComplete?.(this.report);
                            }
                        }, waitMs);
                    } else if (this.eventIndex >= this.events.length && this.activeAction) {
                        const finishDelay = Math.max(300, Math.round((this.activeAction.duration * 1000) / Math.max(0.4, this.speedMultiplier * this.basePlaybackScale)) + 320);
                        this.finished = true;
                        this.completeTimerId = setTimeout(() => {
                            this.completeTimerId = null;
                            if (this.report) {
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
        target.sheetFrame = 3; // Authentic Frame 4 (Hurt/Recoil pose)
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
            const dur = 0.50;
            let smokeIn = false;
            let smokeOut = false;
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
            const dur = profile.basicAnim === 'flame_combo' ? 0.58 : 0.54;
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
                : [{ at: 0.26, fired: false, fn: applyImpact }];

            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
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

        // RANGED basic attack — cast in-place inside square: Windup (0) -> Release (1) -> Follow-through (2) -> Idle (-1)
        const dur = 0.56;
        let projFired = false;
        const impactAt = (profile.basicAnim === 'nano_beam' || profile.basicAnim === 'vine_whip' || profile.basicAnim === 'shadow_chain') ? 0.24 : 0.37;
        this.activeAction = {
            elapsed: 0,
            duration: dur,
            actor,
            rawIndices: batch.indices,
            triggers: [
                {
                    at: 0.16,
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

            if (ev.appliedStatus === 'SHIELD') {
                target.shieldFlash = 1.0;
                this._spawnBurst(target.baseX, target.baseY, '#67e8f9', 6, 'star');
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ ${ev.skillName} 🛡️`, '#67e8f9', 11);
            } else if (ev.appliedStatus === 'ATK_UP') {
                this._spawnBurst(target.baseX, target.baseY, '#facc15', 7, 'star');
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ +${ev.amount}% Công`, '#facc15', 11);
            } else if (actor && target && actor.playerSide !== target.playerSide) {
                // Counter-attack strike!
                const dir = actor.playerSide ? 1 : -1;
                actor.animState = 'ATTACK';
                actor.sheetFrame = 1;
                actor.passivePoseTimer = 0.30;
                actor.recoilX = dir * 10;
                this._triggerHurt(target, false, '#fde047', dir);
                this._spawnPaintedVfx('slash', target.baseX, this._unitBaseBodyY(target), 92, 0, 0.28, !actor.playerSide);
                this._addFloatingText(actor.baseX, actor.baseY - 68, `✨ ${ev.skillName}`, '#facc15', 10);
                this._addFloatingText(target.baseX, target.baseY - 60, `-${this._fmtCompact(ev.amount)}`, '#fbbf24', 14);
            } else {
                this._spawnPaintedVfx('heal', target.baseX, target.baseY - 6, 72, 0, 0.28, false);
                this._addFloatingText(target.baseX, target.baseY - 62, `✨ +${this._fmtCompact(ev.amount)} HP`, '#4ade80', 11);
            }
        }
        return 0.36;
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
        const dir = actor.playerSide ? 1 : -1;
        actor.isActiveActor = true;
        actor.animState = 'SKILL';
        actor.sheetFrame = 0;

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

        if (isUltimate) {
            this.targetDimAlpha = 0.30;
            this.ultimateBanner = {
                header: `⚡ TUYỆT KỸ — ${actor.name.toUpperCase()}`,
                skillName: primary.skillName || 'Tuyệt Kỹ',
                color: actor.factionColor || profile.color,
                assetKey: actor.assetKey,
                elapsed: 0,
                ttl: 1.05
            };
        } else {
            this.targetDimAlpha = isTohkaOmnislash ? 0.18 : 0.14;
            this._addFloatingText(actor.baseX, actor.baseY - 68, `⚡ ${primary.skillName || 'Kỹ Năng'}`, '#38bdf8', 11);
        }

        const chargeEnd = isUltimate ? 0.16 : 0.08;
        const windupEnd = isUltimate ? 0.36 : 0.22;
        const impactAt = isUltimate ? 0.48 : 0.32;
        const strikeEnd = isUltimate ? 0.70 : 0.48;
        const followEnd = isUltimate ? 0.92 : 0.66;
        const dur = isTohkaOmnislash ? 1.44 : (isTohkaUltWave ? 1.42 : (isUltimate ? 1.24 : 0.88));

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
            const enemyCenterX = this.previewMode ? enemyTargets[0].baseX : (actor.playerSide ? 364 : 116);
            const enemyCenterY = this.previewMode ? enemyTargets[0].baseY : 354;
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
                    this.rings.push({ x: vanishX, y: vanishY + 12, color: '#67e8f9', maxR: 54, life: 0.34, maxLife: 0.34 });
                    this._spawnBurst(vanishX, vanishY - 8, '#facc15', 12, 'star');
                    this._spawnBurst(vanishX, vanishY - 8, '#67e8f9', 8, 'spark');
                    this.targetDimAlpha = 0.30;
                }
            });

            // 2. Crisp wide criss-cross slashes sweeping across the entire enemy formation (0.29s -> 0.71s)
            const waveTimes = [0.29, 0.35, 0.41, 0.47, 0.53, 0.59, 0.65, 0.71];
            const slashPalette = ['#facc15', '#67e8f9', '#ffffff', '#c7d2fe'];
            const spreadX = this.previewMode ? 58 : 112;
            const spreadY = this.previewMode ? 42 : 102;

            waveTimes.forEach((wt, wIdx) => {
                triggers.push({
                    at: wt,
                    fired: false,
                    fn: () => {
                        const burstCount = (wIdx % 2 === 0) ? 3 : 2;
                        for (let s = 0; s < burstCount; s++) {
                            let cx, cy;
                            if (s === 0 && enemyTargets.length > 0) {
                                const focusT = enemyTargets[(wIdx + s) % enemyTargets.length];
                                cx = focusT.baseX + (Math.random() - 0.5) * 24;
                                cy = focusT.baseY - 10 + (Math.random() - 0.5) * 18;
                            } else {
                                cx = enemyCenterX + (Math.random() - 0.5) * spreadX * 1.45;
                                cy = enemyCenterY - 10 + (Math.random() - 0.5) * spreadY * 1.45;
                            }
                            const ang = (Math.random() - 0.5) * 2.6 + (s % 2 === 0 ? 0.55 : -0.65);
                            const halfLen = (this.previewMode ? 56 : 104) + Math.random() * (this.previewMode ? 24 : 40);
                            const col = slashPalette[(wIdx + s) % slashPalette.length];
                            this.slashLines.push({
                                x1: cx - Math.cos(ang) * halfLen,
                                y1: cy - Math.sin(ang) * halfLen,
                                x2: cx + Math.cos(ang) * halfLen,
                                y2: cy + Math.sin(ang) * halfLen,
                                width: 4.5 + Math.random() * 2.4,
                                color: col,
                                life: 0.23,
                                maxLife: 0.23
                            });
                            if (s === 0) {
                                this.slashes.push({
                                    x: cx,
                                    y: cy,
                                    angle: ang,
                                    color: col,
                                    big: !this.previewMode && (wIdx % 2 === 0),
                                    life: 0.22,
                                    maxLife: 0.22
                                });
                            }
                        }
                        if (wIdx % 3 === 0) {
                            const vx = enemyCenterX + (Math.random() - 0.5) * spreadX * 1.1;
                            const vy = enemyCenterY - 12 + (Math.random() - 0.5) * spreadY * 1.1;
                            this._spawnPaintedVfx('slash', vx, vy, this.previewMode ? 96 : 132, (Math.random() - 0.5) * 1.8, 0.28, wIdx % 2 === 0);
                        }
                        this._spawnBurst(enemyCenterX + (Math.random() - 0.5) * spreadX * 0.9, enemyCenterY - 8 + (Math.random() - 0.5) * spreadY * 0.9, slashPalette[wIdx % slashPalette.length], 3, 'star');
                        this._addCameraImpulse((Math.random() - 0.5) * 4, (Math.random() - 0.5) * 3);
                    }
                });
            });

            // 3. Reappear & Plunge Greatsword into Ground Impact (0.90s synced to landing)
            triggers.push({
                at: 0.90,
                fired: false,
                fn: () => {
                    const swordX = landX + dir * 13;
                    const swordY = landY + 13;
                    this.plantedSwords.push({
                        x: swordX,
                        y: swordY,
                        dir,
                        scale: this.previewMode ? 1.08 : 1.0,
                        age: 0,
                        life: 0.34,
                        maxLife: 0.34
                    });
                    this._spawnGroundDecal(landX, landY + 14, this.previewMode ? 38 : 60);
                    this._spawnAnimeSmokeAndDebris(landX, landY + 14, true);
                    this.rings.push({ x: landX, y: landY + 14, color: '#facc15', maxR: this.previewMode ? 80 : 136, life: 0.44, maxLife: 0.44 });
                    this.rings.push({ x: landX, y: landY + 14, color: '#67e8f9', maxR: this.previewMode ? 56 : 98, life: 0.38, maxLife: 0.38 });
                    this.pillars.push({ x: swordX, y: landY + 14, w: 42, h: 155, color: '#facc15', age: 0, life: 0.36, maxLife: 0.36 });
                    this._spawnBurst(landX, landY + 8, '#facc15', 14, 'star');
                    this._addCameraImpulse(0, 13);
                    this.impactFlash = { x: landX, y: landY, color: '#fef08a', life: 0.12, maxLife: 0.12 };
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
                        // Phase 1: Anticipation Crouch
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 0;
                        const p = smoothstep(t / 0.10);
                        actor.castGlow = 0.45 + p * 0.45;
                        actor.ghostAlpha = 1;
                        actor.lean = -dir * 0.05 * p;
                        actor.scaleX = lerp(1, 1.04, p);
                        actor.scaleY = lerp(1, 0.96, p);
                        actor.x = lerp(actor.baseX, crouchX, p);
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                    } else if (t < 0.28) {
                        // Phase 2: Accelerating Flat Phantom Dash with Cached Afterimages -> Vanish
                        actor.animState = 'MOVE';
                        actor.sheetFrame = 1;
                        const p = easeInQuad(clamp((t - 0.10) / 0.18, 0, 1));
                        actor.castGlow = 1.0;
                        actor.x = lerp(crouchX, vanishX, p);
                        actor.y = lerp(actor.baseY, vanishY, p);
                        actor.jumpY = 0;
                        actor.lean = lerp(-dir * 0.05, dir * 0.15, smoothstep(p));
                        actor.scaleX = lerp(1.04, 1.09, p);
                        actor.scaleY = lerp(0.96, 0.92, p);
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
                        actor.sheetFrame = 2;
                        actor.ghostAlpha = 0;
                        actor.castGlow = 0;
                        actor.lean = 0;
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                        actor.x = landX;
                        actor.y = landY;
                        actor.jumpY = 0;
                    } else if (t < 1.18) {
                        // Phase 4: Reappear Drop, Greatsword Plunge & Elastic Settle
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 2;
                        actor.lean = 0;
                        actor.x = landX;
                        actor.y = landY;
                        if (t < 0.90) {
                            const p = clamp((t - 0.80) / 0.10, 0, 1);
                            actor.ghostAlpha = smoothstep(p);
                            actor.jumpY = lerp(54, 0, easeInQuad(p));
                            actor.scaleX = lerp(0.94, 1.0, p);
                            actor.scaleY = lerp(1.08, 1.0, p);
                            actor.castGlow = 1.0;
                        } else {
                            const holdP = clamp((t - 0.90) / 0.28, 0, 1);
                            actor.ghostAlpha = 1;
                            actor.jumpY = 0;
                            actor.castGlow = lerp(0.95, 0.20, holdP);
                            if (t - 0.90 < 0.12) {
                                const sp = clamp((t - 0.90) / 0.12, 0, 1);
                                const bump = Math.sin(sp * Math.PI);
                                actor.scaleX = 1 + 0.09 * (1 - sp) * (1 - 0.3 * bump);
                                actor.scaleY = 1 - 0.08 * (1 - sp);
                            } else {
                                actor.scaleX = 1;
                                actor.scaleY = 1;
                            }
                        }
                    } else {
                        // Phase 5: Smooth Flat Dash Return to Base Square
                        this.targetDimAlpha = 0;
                        this.cam.targetZoom = 1;
                        this.cam.targetX = this.logicalWidth / 2;
                        this.cam.targetY = this.logicalHeight / 2;
                        const p = easeInOutQuad(clamp((t - 1.18) / (dur - 1.18), 0, 1));
                        if (p < 0.98) {
                            actor.animState = 'MOVE';
                            actor.sheetFrame = p < 0.72 ? 1 : -1;
                            actor.ghostAlpha = 1;
                            actor.castGlow = 0;
                            const dashArc = Math.sin(p * Math.PI);
                            actor.lean = -dir * 0.11 * dashArc;
                            actor.scaleX = 1 + 0.05 * dashArc;
                            actor.scaleY = 1 - 0.04 * dashArc;
                            actor.x = lerp(landX, actor.baseX, p);
                            actor.y = lerp(landY, actor.baseY, p);
                            actor.jumpY = 0;
                            if (p < 0.82) {
                                afterT += dt;
                                if (afterT >= 0.036) {
                                    afterT = 0;
                                    this._spawnAfterimage(actor, '#67e8f9', 0.20);
                                }
                            }
                        } else {
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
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
                }
            };

            return dur + 0.08;
        }

        if (isTohkaUltWave) {
            const sortedTargets = enemyTargets.slice().sort((a, b) => (a.baseX - b.baseX) * dir);
            const targetLaneY = sortedTargets.reduce((s, u) => s + u.baseY, 0) / sortedTargets.length;
            const launchX = this.previewMode
                ? clamp(actor.baseX + dir * 18, 44, this.logicalWidth - 44)
                : (actor.playerSide ? 196 : 284);
            const launchY = targetLaneY;
            const flyHeight = this.previewMode ? 36 : Math.min(96, Math.max(66, launchY - 178));
            const laneStartX = this.previewMode
                ? clamp(launchX + dir * 34, 40, this.logicalWidth - 40)
                : (actor.playerSide ? 246 : 234);
            const laneEndX = this.previewMode
                ? clamp(sortedTargets[sortedTargets.length - 1].baseX + dir * 48, 30, this.logicalWidth - 30)
                : (actor.playerSide ? 464 : 16);

            // 1. Mid-air charge rune & aura particles (0.30s)
            triggers.push({
                at: 0.30,
                fired: false,
                fn: () => {
                    const apexY = launchY - flyHeight - 20;
                    this.skyRunes.push({ x: launchX, y: apexY, r: this.previewMode ? 34 : 46, color: '#facc15', rot: 0, life: 0.56, maxLife: 0.56 });
                    this.rings.push({ x: launchX, y: apexY + 8, color: '#67e8f9', maxR: this.previewMode ? 44 : 58, life: 0.34, maxLife: 0.34 });
                    for (let i = 0; i < 10; i++) {
                        const a = (Math.PI * 2 * i) / 10;
                        const r = 42 + Math.random() * 14;
                        this.particles.push({
                            kind: 'star',
                            x: launchX + Math.cos(a) * r,
                            y: apexY + Math.sin(a) * r,
                            vx: -Math.cos(a) * r * 2.5,
                            vy: -Math.sin(a) * r * 2.5,
                            life: 0.26,
                            maxLife: 0.26,
                            color: i % 2 === 0 ? '#facc15' : '#67e8f9',
                            size: 3.1
                        });
                    }
                }
            });

            // 2. Overhead cleave & launch crescent shockwave down the enemy column (0.61s synced to mid-cleave peak)
            triggers.push({
                at: 0.61,
                fired: false,
                fn: () => {
                    const cleaveStartY = launchY - flyHeight - 22;
                    const bladeX = launchX + dir * 22;
                    this.slashLines.push({
                        x1: bladeX,
                        y1: cleaveStartY,
                        x2: laneStartX,
                        y2: targetLaneY,
                        width: 5.5,
                        color: '#facc15',
                        life: 0.24,
                        maxLife: 0.24
                    });
                    this.rings.push({
                        x: laneStartX,
                        y: targetLaneY + 12,
                        color: '#67e8f9',
                        maxR: this.previewMode ? 48 : 66,
                        life: 0.34,
                        maxLife: 0.34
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
                        life: 0.26,
                        maxLife: 0.26
                    });
                    this._spawnPaintedVfx('slash', launchX + dir * 26, cleaveStartY + 14, this.previewMode ? 88 : 112, dir * 0.25, 0.30, !actor.playerSide);
                    this._addCameraImpulse(dir * 24, 10);
                }
            });

            // 3. Sequential multi-hit impacts synced to waveProgressCurve (zero mid-flight hitstop freeze!)
            const spanX = Math.max(1, Math.abs(laneEndX - laneStartX));
            effectEntries.forEach((entry, i) => {
                const target = entry.ev.targetUnitId ? this.units.get(entry.ev.targetUnitId) : null;
                let hitTime = 0.72;
                if (target && target.playerSide !== actor.playerSide) {
                    const rawFrac = clamp(((target.baseX - laneStartX) * dir) / spanX, 0, 1);
                    const waveProg = invWaveProgressCurve(rawFrac);
                    hitTime = clamp(0.62 + waveProg * 0.34, 0.63, 0.96);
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
                                this._addCameraImpulse(dir * 42, 6);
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
                                this._addCameraImpulse(dir * 42, 6);
                            }
                        }
                    });
                }
            });

            triggers.push({
                at: 1.12,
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
            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    if (t < 0.30) {
                        // Phase 1: Leap high into the air aligned with target lane
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 0;
                        actor.ghostAlpha = 1;
                        if (!takeoffDustDone) {
                            takeoffDustDone = true;
                            this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, -dir);
                        }
                        const p = easeOutCubic(clamp(t / 0.30, 0, 1));
                        const stretch = Math.sin(p * Math.PI);
                        actor.x = lerp(actor.baseX, launchX, p);
                        actor.y = lerp(actor.baseY, launchY, p);
                        actor.jumpY = lerp(0, flyHeight, p);
                        actor.castGlow = 0.35 + p * 0.40;
                        actor.lean = -dir * 0.08 * p;
                        actor.scaleX = 1 - 0.05 * stretch;
                        actor.scaleY = 1 + 0.06 * stretch;
                        afterT += dt;
                        if (afterT >= 0.048) {
                            afterT = 0;
                            this._spawnAfterimage(actor, '#facc15', 0.20);
                        }
                    } else if (t < 0.56) {
                        // Phase 2: Hover at Apex & Gather Sacred Sword Energy
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 0;
                        actor.ghostAlpha = 1;
                        actor.x = launchX;
                        actor.y = launchY;
                        const p = clamp((t - 0.30) / 0.26, 0, 1);
                        actor.jumpY = flyHeight + Math.sin(p * Math.PI * 2) * 3.0;
                        actor.castGlow = lerp(0.75, 1.0, p);
                        actor.lean = lerp(-dir * 0.08, -dir * 0.12, smoothstep(p));
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else if (t < 0.72) {
                        // Phase 3: Mid-air Overhead Cleave launching Shockwave
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 1;
                        actor.ghostAlpha = 1;
                        actor.x = launchX;
                        actor.y = launchY;
                        const p = clamp((t - 0.56) / 0.16, 0, 1);
                        const swing = Math.sin(p * Math.PI);
                        actor.jumpY = flyHeight - Math.sin(p * Math.PI * 0.5) * 8;
                        actor.castGlow = 1.0;
                        actor.lean = lerp(-dir * 0.12, dir * 0.15, smoothstep(p));
                        actor.scaleX = 1 + 0.05 * swing;
                        actor.scaleY = 1 - 0.04 * swing;
                    } else if (t < 1.06) {
                        // Phase 4: Follow-Through Hover watching shockwave sweep lane
                        actor.animState = 'SKILL';
                        actor.sheetFrame = 2;
                        actor.ghostAlpha = 1;
                        actor.x = launchX;
                        actor.y = launchY;
                        const p = clamp((t - 0.72) / 0.34, 0, 1);
                        actor.jumpY = lerp(flyHeight - 8, flyHeight - 14, smoothstep(p));
                        actor.castGlow = lerp(1.0, 0.20, p);
                        actor.lean = lerp(dir * 0.15, 0, smoothstep(p));
                        actor.scaleX = 1;
                        actor.scaleY = 1;
                    } else {
                        // Phase 5: Graceful Descent & Soft Landing back to own square
                        this.targetDimAlpha = 0;
                        const p = easeInOutQuad(clamp((t - 1.06) / (dur - 1.06), 0, 1));
                        actor.ghostAlpha = 1;
                        actor.x = lerp(launchX, actor.baseX, p);
                        actor.y = lerp(launchY, actor.baseY, p);
                        actor.jumpY = lerp(flyHeight - 14, 0, p);
                        actor.castGlow = lerp(0.20, 0, clamp(p * 1.4, 0, 1));
                        actor.lean = 0;
                        actor.sheetFrame = p < 0.30 ? 2 : -1;
                        actor.animState = p < 0.96 ? 'MOVE' : 'IDLE';
                        if (p >= 0.92 && p < 0.99) {
                            if (!landingDustDone) {
                                landingDustDone = true;
                                this._spawnTakeoffDust(actor.baseX, actor.baseY + 18, dir);
                            }
                            const landFrac = clamp((p - 0.92) / 0.08, 0, 1);
                            actor.scaleX = 1 + 0.05 * (1 - landFrac);
                            actor.scaleY = 1 - 0.05 * (1 - landFrac);
                        } else {
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                        }
                    }
                }
            };

            return dur + 0.08;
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
        const staggeredModes = new Set(['METEOR_RAIN', 'NIGHTMARE_CHAINS', 'FIST_BARRAGE', 'LIGHTNING_STRIKE']);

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
                    fn: () => applyEffectEntry(entry, i, hits[hits.length - 1])
                });
            } else {
                triggers.push({
                    at: impactDelay,
                    fired: false,
                    fn: () => applyEffectEntry(entry, i)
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

        this.activeAction = {
            elapsed: 0,
            duration: dur,
            actor,
            rawIndices: batch.indices,
            triggers,
            motionFn: (t, _prev, dt) => {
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
        target.sheetFrame = 3;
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
        const safeX = clamp(x, 46, this.logicalWidth - 46);
        const safeY = Math.max(22, y);
        this.floatingTexts.push({
            x: safeX,
            y: safeY,
            text,
            color,
            size,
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

        // Crisp screen-space HUD & Anime Cut-In banners
        if (!this.previewMode) {
            ctx.font = '800 10px "Segoe UI", sans-serif';
            ctx.textAlign = 'left';
            ctx.textBaseline = 'middle';
            ctx.fillStyle = 'rgba(15, 23, 42, 0.78)';
            this._roundRect(ctx, 10, 10, 62, 20, 6);
            ctx.fill();
            ctx.fillStyle = '#7dd3fc';
            ctx.fillText('PHE TA', 18, 20);

            ctx.fillStyle = 'rgba(15, 23, 42, 0.78)';
            this._roundRect(ctx, w - 82, 10, 72, 20, 6);
            ctx.fill();
            ctx.fillStyle = '#fca5a5';
            ctx.fillText('PHE ĐỊCH', w - 73, 20);
            ctx.textBaseline = 'alphabetic';
        }

        if (this.roundBanner && !this.ultimateBanner) {
            this._drawRoundBanner(ctx, w);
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
            for (const side of [true, false]) {
                const gridX = side ? 5 : 253;
                const gridY = 238;
                const gridW = 222;
                const gridH = 240;
                ctx.fillStyle = side ? 'rgba(14, 165, 233, 0.04)' : 'rgba(239, 68, 68, 0.04)';
                ctx.strokeStyle = side ? 'rgba(56, 189, 248, 0.28)' : 'rgba(248, 113, 113, 0.28)';
                ctx.lineWidth = 1.4;
                this._roundRect(ctx, gridX, gridY, gridW, gridH, 10);
                ctx.fill();
                ctx.stroke();

                const cellW = 66;
                const cellH = 68;
                const padStroke = side ? 'rgba(56, 189, 248, 0.22)' : 'rgba(248, 113, 113, 0.22)';
                const padFill = side ? 'rgba(14, 165, 233, 0.07)' : 'rgba(239, 68, 68, 0.07)';
                for (let cell = 0; cell < 9; cell++) {
                    const p = this._slotToPosition(side, cell);
                    ctx.fillStyle = padFill;
                    ctx.strokeStyle = padStroke;
                    ctx.lineWidth = 1;
                    this._roundRect(ctx, p.x - cellW / 2, p.y + 4 - cellH / 2, cellW, cellH, 7);
                    ctx.fill();
                    ctx.stroke();

                    ctx.fillStyle = side ? 'rgba(14, 165, 233, 0.10)' : 'rgba(239, 68, 68, 0.10)';
                    ctx.beginPath();
                    ctx.ellipse(p.x, p.y + 14, 20, 6, 0, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }

        for (const m of this.ambientMotes) {
            const my = m.y % h;
            const pulse = 0.7 + Math.sin(timeSec * 2 + m.x) * 0.3;
            ctx.fillStyle = `rgba(148, 197, 255, ${m.alpha * pulse})`;
            ctx.beginPath();
            ctx.arc(m.x, my, m.r, 0, Math.PI * 2);
            ctx.fill();
        }

        ctx.strokeStyle = 'rgba(250, 204, 21, 0.28)';
        ctx.lineWidth = 1.2;
        ctx.setLineDash([6, 6]);
        ctx.beginPath();
        ctx.moveTo(w / 2, this.previewMode ? 24 : 44);
        ctx.lineTo(w / 2, h - 14);
        ctx.stroke();
        ctx.setLineDash([]);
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
            const vis = this._getFrameVisualSpec(ai.assetKey, ai.sheetFrame ?? -1, frameSpec);
            let sil;
            try {
                sil = this._getTintedFrameSilhouette(frameSpec, ai.color, `${ai.assetKey || 'u'}:${ai.sheetFrame ?? -1}:${ai.color || '#ffffff'}`);
            } catch {
                sil = frameSpec;
            }
            const alpha = (ai.life / ai.maxLife) * 0.42;
            const footY = ai.y + (ai.boss ? 18 : 13);
            const baseH = ai.boss ? 66 : (this.previewMode ? 62 : 54);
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
            this._drawGlow(ctx, sr.x, sr.y, sr.r * 1.1, sr.color, p * 0.35);
            ctx.save();
            ctx.translate(sr.x, sr.y);
            ctx.rotate(sr.rot);
            ctx.globalCompositeOperation = 'lighter';
            ctx.globalAlpha = Math.min(1, p * 1.4) * 0.85;
            ctx.strokeStyle = sr.color;
            ctx.lineWidth = 2.2;
            ctx.beginPath();
            ctx.arc(0, 0, sr.r, 0, Math.PI * 2);
            ctx.stroke();

            ctx.lineWidth = 1.4;
            ctx.setLineDash([7, 5]);
            ctx.beginPath();
            ctx.arc(0, 0, sr.r * 0.76, 0, Math.PI * 2);
            ctx.stroke();
            ctx.setLineDash([]);

            for (let k = 0; k < 6; k++) {
                const a = (Math.PI * 2 * k) / 6;
                ctx.beginPath();
                ctx.moveTo(Math.cos(a) * sr.r * 0.76, Math.sin(a) * sr.r * 0.76);
                ctx.lineTo(Math.cos(a + Math.PI / 3) * sr.r * 0.76, Math.sin(a + Math.PI / 3) * sr.r * 0.76);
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
            ctx.font = `800 ${ft.size}px "Segoe UI", sans-serif`;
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
        ctx.font = '800 12px "Segoe UI", sans-serif';
        ctx.fillText(this.roundBanner.text, w / 2, by + 12);
        ctx.restore();
    }

    _drawUltimateBanner(ctx, w, h) {
        const b = this.ultimateBanner;
        const enter = easeOutCubic(clamp(b.elapsed / 0.16, 0, 1));
        const exitAlpha = clamp(b.ttl / 0.22, 0, 1);
        const dropOffset = (1 - enter) * -28;

        ctx.save();
        ctx.globalAlpha = exitAlpha;
        ctx.translate(0, dropOffset);

        const bannerH = this.previewMode ? 44 : 52;
        const bannerW = this.previewMode ? Math.min(w - 24, 340) : Math.min(w - 24, 436);
        const bannerX = (w - bannerW) / 2;
        const bannerY = this.previewMode ? 6 : 34;

        const grad = ctx.createLinearGradient(bannerX, bannerY, bannerX + bannerW, bannerY);
        grad.addColorStop(0, 'rgba(10, 15, 32, 0.94)');
        grad.addColorStop(0.5, 'rgba(30, 41, 68, 0.92)');
        grad.addColorStop(1, 'rgba(10, 15, 32, 0.94)');
        ctx.fillStyle = grad;
        this._roundRect(ctx, bannerX, bannerY, bannerW, bannerH, 12);
        ctx.fill();

        ctx.save();
        this._roundRect(ctx, bannerX, bannerY, bannerW, bannerH, 12);
        ctx.clip();

        ctx.strokeStyle = b.color || '#facc15';
        ctx.globalAlpha = exitAlpha * 0.22;
        ctx.lineWidth = 2;
        for (let sx = bannerX - 20; sx < bannerX + bannerW + 40; sx += 38) {
            const ox = sx + ((b.elapsed * 260) % 38);
            ctx.beginPath();
            ctx.moveTo(ox, bannerY + bannerH);
            ctx.lineTo(ox + 26, bannerY);
            ctx.stroke();
        }

        const sheenX = bannerX + ((b.elapsed * 1.9) % 1.4) * (bannerW + 80) - 80;
        const sheen = ctx.createLinearGradient(sheenX, bannerY, sheenX + 70, bannerY + bannerH);
        sheen.addColorStop(0, 'rgba(255,255,255,0)');
        sheen.addColorStop(0.5, 'rgba(255,255,255,0.22)');
        sheen.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.fillStyle = sheen;
        ctx.globalAlpha = exitAlpha;
        ctx.fillRect(sheenX, bannerY, 70, bannerH);
        ctx.restore();

        ctx.strokeStyle = b.color || '#facc15';
        ctx.lineWidth = 2;
        this._roundRect(ctx, bannerX, bannerY, bannerW, bannerH, 12);
        ctx.stroke();

        const portrait = b.assetKey ? this.assetLoader.getHeroImage(b.assetKey) : null;
        let textCenterX = bannerX + bannerW / 2;
        if (portrait) {
            const pSize = bannerH - 10;
            const px = bannerX + 12;
            const py = bannerY + 5;
            const skew = 7;
            ctx.save();
            ctx.beginPath();
            ctx.moveTo(px + skew, py);
            ctx.lineTo(px + pSize + skew, py);
            ctx.lineTo(px + pSize - skew, py + pSize);
            ctx.lineTo(px - skew, py + pSize);
            ctx.closePath();
            ctx.save();
            ctx.clip();
            this._drawImageCover(ctx, portrait, px - skew, py, pSize + skew * 2, pSize);
            ctx.restore();
            ctx.strokeStyle = b.color || '#facc15';
            ctx.lineWidth = 1.8;
            ctx.stroke();
            ctx.restore();
            textCenterX = bannerX + pSize + 24 + (bannerW - pSize - 32) / 2;
        }

        ctx.textAlign = 'center';
        ctx.fillStyle = '#facc15';
        ctx.font = '800 11px "Segoe UI", sans-serif';
        ctx.fillText(b.header, textCenterX, bannerY + (this.previewMode ? 16 : 19));
        ctx.fillStyle = '#ffffff';
        ctx.font = '700 14px "Segoe UI", sans-serif';
        ctx.fillText(b.skillName, textCenterX, bannerY + (this.previewMode ? 33 : 38));
        ctx.restore();
    }

    _drawUnit(ctx, u, timeSec) {
        const frameSpec = this._getUnitFrameDrawSpec(u);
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
        const levitate = (u.currentHp > 0 && u.animState === 'IDLE' && (u.faction === 'MAGIC' || u.faction === 'DIVINE' || u.role === 'SUPPORT'))
            ? Math.sin(timeSec * 3.4 + u.slotIndex) * 3.2
            : 0;
        const groundY = u.y + (u.boss ? 18 : 13);
        const footY = groundY - jumpOffset - levitate;
        const baseH = u.boss ? 66 : (this.previewMode ? 62 : 54);
        const vis = this._getFrameVisualSpec(u.assetKey, u.sheetFrame ?? -1, frameSpec);
        const drawH = baseH * vis.scale;
        const aspect = frameSpec.sw / Math.max(1, frameSpec.sh);
        const drawW = drawH * aspect;
        const footPad = vis.bottomPadRatio * drawH;
        const drawX = -drawW * (vis.anchorXRatio ?? 0.5);

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1);
        if (totalAlpha <= 0.01) return;

        ctx.save();
        ctx.globalAlpha = totalAlpha;

        const shadowScale = clamp(1 - (jumpOffset + Math.max(0, levitate)) / 70, 0.52, 1);
        ctx.fillStyle = 'rgba(0, 0, 0, 0.48)';
        ctx.beginPath();
        ctx.ellipse(x, groundY, (u.boss ? 30 : 22) * shadowScale, 7.5 * shadowScale, 0, 0, Math.PI * 2);
        ctx.fill();

        ctx.strokeStyle = u.boss ? '#ef4444' : (u.factionColor || '#38bdf8');
        ctx.lineWidth = u.boss ? 2.2 : 1.6;
        ctx.beginPath();
        ctx.ellipse(x, groundY, (u.boss ? 31 : 23), 8, 0, 0, Math.PI * 2);
        ctx.stroke();

        if (u.isActiveActor && u.currentHp > 0) {
            this._drawGlow(ctx, x, groundY, 26, u.accentColor || '#38bdf8', 0.45);
            ctx.save();
            ctx.translate(x, groundY);
            ctx.scale(1, 0.36);
            ctx.rotate(timeSec * 4.5);
            ctx.strokeStyle = u.accentColor || '#38bdf8';
            ctx.lineWidth = 2.4;
            ctx.setLineDash([8, 6]);
            ctx.beginPath();
            ctx.arc(0, 0, (u.boss ? 38 : 30), 0, Math.PI * 2);
            ctx.stroke();
            ctx.restore();
        }

        // Crisp un-warped grounded breathing & KO collapse
        const idleBreath = (u.currentHp > 0 && u.animState === 'IDLE')
            ? Math.sin(timeSec * 3.8 + u.slotIndex * 1.1) * 0.016
            : 0;
        const animSX = clamp(u.scaleX ?? 1, 0.88, 1.14);
        const animSY = clamp(u.scaleY ?? 1, 0.88, 1.14);
        const scaleX = (u.playerSide ? 1 : -1) * (1 - idleBreath * 0.5) * animSX;
        const scaleY = (1 + idleBreath) * animSY;

        let tilt = u.lean || 0;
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

        ctx.drawImage(
            frameSpec.img,
            frameSpec.sx, frameSpec.sy, frameSpec.sw, frameSpec.sh,
            drawX, -drawH + footPad, drawW, drawH
        );

        // Pixel-accurate silhouette hit-flash matching active pose frame
        if (u.hitFlash > 0.02) {
            try {
                const sil = this._getTintedFrameSilhouette(
                    frameSpec,
                    u.hitFlashColor || '#ffffff',
                    `${u.assetKey || 'u'}:${u.sheetFrame ?? -1}:${u.hitFlashColor || '#ffffff'}`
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

        if ((u.shield > 0 || (u.statuses && u.statuses.includes('SHIELD')) || u.shieldFlash > 0) && u.currentHp > 0) {
            ctx.save();
            const boost = u.shieldFlash || 0;
            ctx.globalCompositeOperation = 'lighter';
            ctx.strokeStyle = boost > 0 ? `rgba(125, 211, 252, ${0.75 + boost * 0.25})` : 'rgba(103, 232, 249, 0.55)';
            ctx.fillStyle = boost > 0 ? `rgba(56, 189, 248, ${0.10 + boost * 0.16})` : 'rgba(56, 189, 248, 0.06)';
            ctx.lineWidth = 1.6 + boost * 1.4;
            ctx.beginPath();
            ctx.ellipse(x, footY - baseH * 0.5, baseH * 0.44, baseH * 0.52, 0, 0, Math.PI * 2);
            ctx.fill();
            ctx.stroke();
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

        const label = `${ROLE_ICONS[u.role] || ''}${u.name}${u.boss ? ' 👑' : ''}`;
        ctx.font = '700 9.5px "Segoe UI", sans-serif';
        const pillW = Math.min(72, Math.max(40, ctx.measureText(label).width + 8));
        const headY = footY - baseH - 11;
        ctx.fillStyle = 'rgba(11, 15, 29, 0.78)';
        this._roundRect(ctx, x - pillW / 2, headY, pillW, 12, 4);
        ctx.fill();
        ctx.strokeStyle = u.boss ? 'rgba(239, 68, 68, 0.7)' : 'rgba(148, 163, 184, 0.35)';
        ctx.lineWidth = 1;
        this._roundRect(ctx, x - pillW / 2, headY, pillW, 12, 4);
        ctx.stroke();

        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillStyle = u.boss ? '#fecaca' : '#f1f5f9';
        ctx.fillText(label, x, headY + 6);
        ctx.textBaseline = 'alphabetic';

        if (u.currentHp > 0 && u.statuses && u.statuses.includes('STUN')) {
            for (let k = 0; k < 3; k++) {
                const a = timeSec * 5.2 + (Math.PI * 2 * k) / 3;
                const sx = x + Math.cos(a) * 14;
                const sy = headY - 4 + Math.sin(a) * 3.5;
                ctx.fillStyle = '#facc15';
                ctx.beginPath();
                ctx.arc(sx, sy, 2.2, 0, Math.PI * 2);
                ctx.fill();
            }
        }

        this._drawUnitBars(ctx, x, groundY + 2, u.boss ? 50 : 44, u);
        ctx.restore();
    }

    _drawCardUnitFallback(ctx, u, timeSec) {
        const bob = u.currentHp > 0 ? Math.sin(timeSec * 3.2 + u.slotIndex) * 2.2 : 0;
        const x = u.x + (u.recoilX || 0);
        const y = u.y - (u.jumpY || 0) - (u.hurtHopY || 0) + bob;
        const cardW = u.boss ? 62 : 52;
        const cardH = u.boss ? 68 : 58;

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1);
        if (totalAlpha <= 0.01) return;

        ctx.save();
        ctx.globalAlpha = totalAlpha;

        ctx.fillStyle = 'rgba(0,0,0,0.45)';
        ctx.beginPath();
        ctx.ellipse(x, u.y + cardH / 2 + 4, cardW * 0.45, 7, 0, 0, Math.PI * 2);
        ctx.fill();

        const img = this.assetLoader.getHeroImage(u.assetKey);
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
            ctx.font = `900 ${u.boss ? 20 : 17}px "Segoe UI", sans-serif`;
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

        ctx.font = '700 10px "Segoe UI", sans-serif';
        ctx.textAlign = 'center';
        ctx.fillStyle = '#e2e8f0';
        ctx.fillText(u.name + (u.boss ? ' 👑' : ''), x, ry - 6);

        this._drawUnitBars(ctx, x, u.y + cardH / 2 + 5, cardW + 8, u);
        ctx.restore();
    }

    _drawUnitBars(ctx, x, hpY, barW, u) {
        const barX = x - barW / 2;
        ctx.fillStyle = '#090d16';
        ctx.fillRect(barX, hpY, barW, 5);

        const trailRatio = clamp((u.trailHp ?? u.currentHp) / Math.max(1, u.maxHp), 0, 1);
        const hpRatio = clamp((u.displayHp ?? u.currentHp) / Math.max(1, u.maxHp), 0, 1);
        if (trailRatio > hpRatio) {
            ctx.fillStyle = '#fef3c7';
            ctx.fillRect(barX, hpY, barW * trailRatio, 5);
        }

        ctx.fillStyle = u.playerSide ? '#22c55e' : '#ef4444';
        ctx.fillRect(barX, hpY, barW * hpRatio, 5);

        if (u.shield > 0) {
            const shRatio = Math.min(1, u.shield / Math.max(1, u.maxHp));
            ctx.fillStyle = 'rgba(103, 232, 249, 0.88)';
            ctx.fillRect(barX, hpY, barW * shRatio, 2.5);
        }

        if (u.statuses && u.statuses.length > 0 && u.currentHp > 0) {
            const visible = u.statuses.slice(0, 5);
            const icons = visible.map(s => STATUS_ICONS[s] || '').filter(Boolean).join(' ');
            if (icons) {
                ctx.font = '9.5px "Segoe UI", sans-serif';
                ctx.textAlign = 'center';
                const rowW = Math.min(68, Math.max(20, ctx.measureText(icons).width + 6));
                ctx.fillStyle = 'rgba(9, 13, 22, 0.72)';
                this._roundRect(ctx, x - rowW / 2, hpY + 6, rowW, 11, 4);
                ctx.fill();
                ctx.fillStyle = '#f8fafc';
                ctx.fillText(icons, x, hpY + 14.5);
            }
        }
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
