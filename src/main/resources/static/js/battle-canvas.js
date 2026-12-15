// BattleCanvasRenderer — diễn hoạt trận đấu trên Canvas.
// File này giữ constructor, camera, vòng lặp, playReport / playHeroPreview / skipToEnd.
// Các nhóm method khác nằm trong js/battle/*.js và được gắn vào prototype ở cuối file.

import { FRAME_ANCHOR_X_OVERRIDES, FRAME_SCALE_OVERRIDES, HERO_ANIM_PROFILES, SMOOTH_ACTION_TRACKS, clamp, lerp, smoothstep } from './battle/shared.js';
import { BattleTimelineMixin } from './battle/timeline.js?v=hvbv146';
import { BattleUltimateMixin } from './battle/ultimate.js?v=hvbv147';
import { BattleSpecialBatchMixin } from './battle/special-batches.js?v=hvbv140';
import { BattleRenderWorldMixin } from './battle/render-world.js?v=hvbv146';
import { BattleRenderUnitsMixin } from './battle/render-units.js?v=tohka-original-idle-1';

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
        this.boomerangHammers = [];
        this.groundArcs = [];
        this.quakeRings = [];
        this.groundCracks = [];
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
        this.boomerangHammers = [];
        this.groundArcs = [];
        this.quakeRings = [];
        this.groundCracks = [];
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
            castDimAlpha: 1,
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
            { slotIndex: 0, templateCode: 'SCI_AEGIS', name: 'Aegis-9', faction: 'SCIENCE', factionColor: '#38bdf8', role: 'TANK', rarity: 'SR', assetKey: 'sci_aegis', atk: 280, hpRatio: 1.0 },
            { slotIndex: 1, templateCode: 'CMB_BRAM', name: 'Bram', faction: 'COMBAT', factionColor: '#ef4444', role: 'TANK', rarity: 'R', assetKey: 'cmb_bram', atk: 310, hpRatio: 1.0 },
            { slotIndex: 4, templateCode: 'MAG_LYRA', name: 'Lyra', faction: 'MAGIC', factionColor: '#22c55e', role: 'DPS', rarity: 'SSR', assetKey: 'mag_lyra', atk: 460, hpRatio: 0.56 },
            { slotIndex: 6, templateCode: 'CMB_KIRA', name: 'Kira', faction: 'COMBAT', factionColor: '#ef4444', role: 'DPS', rarity: 'SR', assetKey: 'cmb_kira', atk: 640, hpRatio: 1.0 },
            { slotIndex: 8, templateCode: 'MAG_ORION', name: 'Orion', faction: 'MAGIC', factionColor: '#22c55e', role: 'CONTROL', rarity: 'SR', assetKey: 'mag_orion', atk: 560, hpRatio: 1.0 }
        ];
        const backups = [
            { templateCode: 'DEM_VEX', name: 'Vex', faction: 'DEMON', factionColor: '#a855f7', role: 'DPS', rarity: 'SSR', assetKey: 'dem_vex' },
            { templateCode: 'DIV_SOLARION', name: 'Solarion', faction: 'DIVINE', factionColor: '#facc15', role: 'TANK', rarity: 'SR', assetKey: 'div_solarion' },
            { templateCode: 'DEM_MORVUS', name: 'Morvus', faction: 'DEMON', factionColor: '#a855f7', role: 'CONTROL', rarity: 'SR', assetKey: 'dem_morvus' }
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
                const isThorHealUlt = isUlt && hero?.templateCode === 'DIV_THOR';
                const healAmt = Math.round(heroState.maxHp * (isThorHealUlt ? 0.50 : (isUlt ? 0.34 : 0.24)));
                const shieldAmt = isThorHealUlt
                    ? Math.round((hero.stats?.atk || 368) * 1.65)
                    : (isUlt ? Math.round(heroState.maxHp * 0.22) : 0);
                events.push({
                    round: isUlt ? 2 : 1,
                    type: 'HEAL',
                    actorUnitId: 'preview_hero',
                    targetUnitId: 'preview_hero',
                    skillName: skName,
                    amount: healAmt,
                    shieldAfter: shieldAmt,
                    targetHpAfter: Math.min(heroState.maxHp, heroState.currentHp + healAmt),
                    actorSkill1Cd: isUlt ? 1 : 2,
                    actorSkill2Cd: isUlt ? 4 : 0,
                    crit: false,
                    factionCounter: false,
                    appliedStatus: isUlt ? 'SHIELD' : 'ATK_UP',
                    targetStatuses: isUlt ? ['SHIELD'] : ['ATK_UP'],
                    actorStatuses: isUlt ? ['SHIELD'] : ['ATK_UP'],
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
        u.castDimAlpha = 1;
        u.recoilX = 0;
        u.hitFlash = 0;
        u.shieldFlash = 0;
        u.smoothPose = null;
        u.actionClip = null;
        u.castGlow = 0;
        u.muzzleFlare = 0;
        u.sheetFrame = u.currentHp <= 0 ? this._getHurtFrame(u) : -1;
        u.isActiveActor = false;
        u.hideCastRing = false;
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
                || (first.type === 'HEAL' && ['Hút Máu', 'Hấp Thu', 'Tham Lam', 'Hồi Sinh', 'Thần Hộ', 'Hộ Mệnh', 'Thánh Linh', 'Tái Sinh'].includes(first.skillName))) {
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
}

for (const mixin of [BattleTimelineMixin, BattleUltimateMixin, BattleSpecialBatchMixin, BattleRenderWorldMixin, BattleRenderUnitsMixin]) {
    for (const name of Object.getOwnPropertyNames(mixin.prototype)) {
        if (name === 'constructor') continue;
        Object.defineProperty(BattleCanvasRenderer.prototype, name, Object.getOwnPropertyDescriptor(mixin.prototype, name));
    }
}
