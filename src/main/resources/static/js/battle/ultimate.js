// battle/ultimate.js — Tuyệt kỹ: dàn cảnh từng tướng (_scheduleUltimateBatch) và VFX tuyệt kỹ
// Các method trong class này được gắn vào BattleCanvasRenderer.prototype (xem cuối battle-canvas.js);
// `this` luôn là instance BattleCanvasRenderer.

import { clamp, easeInOutQuad, easeInQuad, easeOutCubic, invWaveProgressCurve, lerp, smoothstep } from './shared.js';

export class BattleUltimateMixin {
    // Thor: low radial ground lightning arcs crackling outward from a point on the floor (perspective-flattened)
    _spawnThorGroundArcs(x, y, count, radius, life = 0.30) {
        if (!this.groundArcs) this.groundArcs = [];
        for (let i = 0; i < count; i++) {
            const ang = Math.random() * Math.PI * 2;
            const len = radius * (0.65 + Math.random() * 0.55);
            this.groundArcs.push({
                x, y, ang, len,
                startR: 6 + Math.random() * 6,
                color: Math.random() < 0.62 ? '#fde047' : '#c084fc',
                life: life * (0.8 + Math.random() * 0.4),
                maxLife: life,
                regen: 0,
                pts: null
            });
        }
    }
    // Thor KN1 finisher: hammer slam that splits the ground across the WHOLE enemy formation
    // (radiating glowing fissures to every enemy + traveling ground lightning + heavy multi-ring shockwave)
    _spawnThorFormationQuake(cx, cy, enemies, power = 1) {
        if (!this.quakeRings) this.quakeRings = [];
        if (!this.groundCracks) this.groundCracks = [];
        const RY = 0.5;
        let far = 90;
        for (const e of enemies) {
            const dx = e.baseX - cx;
            const dy = (e.baseY + 18) - cy;
            far = Math.max(far, Math.sqrt(dx * dx + (dy / RY) * (dy / RY)));
        }
        const R = (far + 46) * power;

        // Heavy shockwave: white flash front + thick gold ring + violet ring + wide dusty band
        this.quakeRings.push({ x: cx, y: cy, maxR: R * 0.75, width: 20, color: '#ffffff', life: 0.22, maxLife: 0.22, delay: 0, ry: RY, fillA: 0.55 });
        this.quakeRings.push({ x: cx, y: cy, maxR: R, width: 13, color: '#fde047', life: 0.52, maxLife: 0.52, delay: 0.02, ry: RY, fillA: 0.34 });
        this.quakeRings.push({ x: cx, y: cy, maxR: R * 0.86, width: 8, color: '#c084fc', life: 0.48, maxLife: 0.48, delay: 0.06, ry: RY, fillA: 0.26 });
        this.quakeRings.push({ x: cx, y: cy, maxR: R * 1.12, width: 26, color: '#fef3c7', life: 0.70, maxLife: 0.70, delay: 0.10, ry: RY, fillA: 0.18 });

        const makeCrack = (tx, ty, extend, life) => {
            const dx = tx - cx;
            const dy = ty - cy;
            const len = Math.sqrt(dx * dx + dy * dy) * extend;
            const ang = Math.atan2(dy, dx);
            const segs = Math.max(5, Math.round(len / 22));
            const pts = [{ x: cx, y: cy }];
            for (let s = 1; s <= segs; s++) {
                const f = s / segs;
                const jit = (Math.random() - 0.5) * 16 * (s === segs ? 0.3 : 1);
                pts.push({
                    x: cx + Math.cos(ang) * len * f + Math.cos(ang + Math.PI / 2) * jit,
                    y: cy + Math.sin(ang) * len * f + Math.sin(ang + Math.PI / 2) * jit * 0.6
                });
            }
            this.groundCracks.push({ pts, age: 0, grow: 0.20, life, maxLife: life, width: 4.5 });
            // short side branch
            if (pts.length > 4) {
                const k = 2 + Math.floor(Math.random() * (pts.length - 3));
                const b0 = pts[k];
                const bAng = ang + (Math.random() < 0.5 ? -1 : 1) * (0.5 + Math.random() * 0.5);
                const bl = 26 + Math.random() * 26;
                const bp = [b0, { x: b0.x + Math.cos(bAng) * bl * 0.5 + (Math.random() - 0.5) * 6, y: b0.y + Math.sin(bAng) * bl * 0.3 }, { x: b0.x + Math.cos(bAng) * bl, y: b0.y + Math.sin(bAng) * bl * 0.55 }];
                this.groundCracks.push({ pts: bp, age: -0.05, grow: 0.14, life: life * 0.85, maxLife: life * 0.85, width: 3 });
            }
            return pts;
        };

        const act = this.activeAction;
        const schedule = (delay, fn) => {
            if (act && act.triggers) act.triggers.push({ at: act.elapsed + delay, fired: false, fn });
            else fn();
        };

        enemies.forEach((e) => {
            const ex = e.baseX;
            const ey = e.baseY + 18;
            const pts = makeCrack(ex, ey, 1.28, 1.15);
            const dist = Math.hypot(ex - cx, ey - cy);
            const arrive = dist / 820;
            // ground lightning racing along the fissure, then erupting around each enemy's feet
            pts.forEach((p, i) => {
                if (i === 0 || i % 2 === 1) return;
                schedule((i / pts.length) * arrive, () => this._spawnThorGroundArcs(p.x, p.y, 2, 22, 0.24));
            });
            schedule(arrive, () => {
                this._spawnThorGroundArcs(ex, ey, 7, 44, 0.40);
                this.quakeRings.push({ x: ex, y: ey, maxR: 46, width: 6, color: '#fde047', life: 0.30, maxLife: 0.30, delay: 0, ry: 0.36, fillA: 0.3 });
                this._spawnBurst(ex, ey - 8, '#fde047', 6, 'spark');
                e.recoilX = (e.playerSide ? -1 : 1) * 9;
                e.hitFlash = Math.max(e.hitFlash || 0, 0.55);
            });
        });
        // a few extra random fissures for a full shattered-ground look
        const extra = 6;
        for (let i = 0; i < extra; i++) {
            const a = (Math.PI * 2 * i) / extra + (Math.random() - 0.5) * 0.6;
            const rl = far * (0.45 + Math.random() * 0.35);
            makeCrack(cx + Math.cos(a) * rl, cy + Math.sin(a) * rl * RY, 1.0, 0.95);
        }
        this._spawnThorGroundArcs(cx, cy, 14, 62, 0.40);
        this._spawnBurst(cx, cy - 8, '#fde047', 18, 'spark');
        this._spawnBurst(cx, cy - 4, '#c084fc', 10, 'spark');
        this.impactFlash = { x: cx, y: cy - 10, color: '#fffbeb', life: 0.16, maxLife: 0.16 };
    }
    // Thor: hammer-to-ground impact => expanding flat quake shockwave rings + low short ground lightning
    _spawnThorGroundQuake(x, y, power = 1) {
        if (!this.quakeRings) this.quakeRings = [];
        const p = Math.max(0.3, power);
        this.quakeRings.push({ x, y, maxR: 120 * p, width: 7 * p, color: '#fde047', life: 0.46, maxLife: 0.46, delay: 0 });
        this.quakeRings.push({ x, y, maxR: 92 * p, width: 5 * p, color: '#c084fc', life: 0.40, maxLife: 0.40, delay: 0.05 });
        this.quakeRings.push({ x, y, maxR: 150 * p, width: 3 * p, color: '#fef3c7', life: 0.56, maxLife: 0.56, delay: 0.09 });
        this._spawnThorGroundArcs(x, y, Math.round(9 + 5 * p), 46 * p, 0.34);
        this._spawnBurst(x, y - 6, '#fde047', Math.round(8 + 6 * p), 'spark');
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
        const isThorKn1 = !isUltimate && actor.templateCode === 'DIV_THOR' && enemyTargets.length > 0;
        const isThorUlt = isUltimate && actor.templateCode === 'DIV_THOR' && allyTargets.length > 0;

        if (isUltimate) {
            this.targetDimAlpha = 0.28;
            if (!isGilgameshUlt && !isTohkaUltWave && !isThorUlt) {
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
                if (isThorUlt) {
                    this.skillShowcase = {
                        assetKey: actor.assetKey,
                        skillName: primary.skillName || 'Lôi Quang Hộ Mệnh',
                        color: '#ef4444',
                        accent: '#fde047',
                        playerSide: actor.playerSide,
                        elapsed: 0,
                        ttl: 1.48,
                        hitFlash: 0,
                        shakeMag: 0
                    };
                }
            }
        } else {
            this.targetDimAlpha = (isTohkaOmnislash || isThorKn1) ? 0.18 : 0.10;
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
        const dur = isGilgameshUlt ? 1.76 : (isGilgameshKn1 ? 1.14 : (isTohkaOmnislash ? 1.52 : (isTohkaUltWave ? 1.42 : (isUltimate ? 1.24 : 0.88))));

        let batchTotalDmg = 0;
        let batchTotalHeal = 0;
        for (const e of effectEntries) {
            if (e.ev.type === 'ACTIVE_SKILL' || e.ev.type === 'ULTIMATE') {
                batchTotalDmg += (e.ev.amount || 0);
            } else if (e.ev.type === 'HEAL') {
                batchTotalHeal += (e.ev.amount || 0);
            }
        }
        const isOffensiveSkill = enemyTargets.length > 0
            && (batchTotalDmg > 0 || effectEntries.some(e =>
                (e.ev.type === 'ACTIVE_SKILL' || e.ev.type === 'ULTIMATE')
                && e.ev.targetUnitId
                && seenEnemy.has(e.ev.targetUnitId)
                && ((e.ev.amount || 0) > 0 || (e.ev.shieldAbsorbed || 0) > 0)
            ));

        // (Cast-start converging star particles removed per design: no star effect when casting skills)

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
                    if (ev.appliedStatus === 'SHIELD') {
                        target.shieldFlash = 1.0;
                        this._spawnBurst(tx, ty - 4, '#38bdf8', 7, 'star');
                        this._addFloatingText(tx + staggerX, ty - 78, '🔰 +Khiên Lôi', '#67e8f9', 11.5);
                    }
                } else {
                    this._spawnBurst(tx, ty, '#4ade80', 5, 'star');
                    const buffLbl = ev.appliedStatus === 'SHIELD' ? '🔰 +Khiên Lôi'
                        : (ev.appliedStatus === 'IMMUNITY' ? '✨ MIỄN NHIỄM!'
                        : (ev.appliedStatus === 'ATK_UP' ? '⬆️ TĂNG CÔNG!'
                        : (ev.appliedStatus === 'DEF_UP' ? '🛡️ TĂNG THỦ!'
                        : (ev.appliedStatus === 'SPD_UP' ? '💨 TĂNG TỐC!' : null))));
                    if (ev.appliedStatus === 'SHIELD') {
                        target.shieldFlash = 1.0;
                    }
                    if (buffLbl) {
                        this._addFloatingText(tx + staggerX, ty - 62, buffLbl, ev.appliedStatus === 'SHIELD' ? '#67e8f9' : '#fde047', 11.5);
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
                if (ultVfx === 'METEOR_RAIN' || ultVfx === 'HELLFIRE' || ultVfx === 'FORTRESS_SLAM' || ultVfx === 'FIST_BARRAGE' || ultVfx === 'THOR_GEIRROD') {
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

            let vanishBackFxFired = false;
            let reappearHomeFxFired = false;
            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                isSkillCast: isOffensiveSkill,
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
                        // Phase 5: Astral Blink Return — Vanish at enemy formation center -> Reappear at home slot
                        const retDur = Math.max(0.12, dur - 1.22);
                        const p = clamp((t - 1.22) / retDur, 0, 1);
                        if (p < 0.40) {
                            const vp = clamp(p / 0.40, 0, 1);
                            actor.animState = 'SKILL';
                            actor.sheetFrame = is12f ? 10 : 2;
                            actor.x = landX;
                            actor.y = landY;
                            actor.jumpY = 0;
                            actor.lean = 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            actor.castGlow = lerp(0.55, 0, vp);
                            actor.ghostAlpha = 1 - smoothstep(vp);
                            if (!vanishBackFxFired) {
                                vanishBackFxFired = true;
                                this.rings.push({ x: landX, y: landY - 8, color: '#67e8f9', maxR: 48, life: 0.24, maxLife: 0.24 });
                                this._spawnBurst(landX, landY - 10, '#facc15', 8, 'star');
                                this._spawnBurst(landX, landY - 8, '#67e8f9', 6, 'spark');
                            }
                        } else if (p < 0.56) {
                            this.targetDimAlpha = 0;
                            this.cam.targetZoom = 1;
                            this.cam.targetX = this.logicalWidth / 2;
                            this.cam.targetY = this.logicalHeight / 2;
                            actor.animState = 'SKILL';
                            actor.sheetFrame = is12f ? 10 : -1;
                            actor.ghostAlpha = 0;
                            actor.castGlow = 0;
                            actor.lean = 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                        } else if (p < 0.96) {
                            this.targetDimAlpha = 0;
                            this.cam.targetZoom = 1;
                            this.cam.targetX = this.logicalWidth / 2;
                            this.cam.targetY = this.logicalHeight / 2;
                            const rp = clamp((p - 0.56) / 0.40, 0, 1);
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
                            actor.smoothPose = null;
                            actor.actionClip = null;
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                            actor.lean = 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            actor.castGlow = lerp(0.42, 0, rp);
                            actor.ghostAlpha = smoothstep(rp);
                            if (!reappearHomeFxFired) {
                                reappearHomeFxFired = true;
                                this.rings.push({ x: actor.baseX, y: actor.baseY - 8, color: '#facc15', maxR: 40, life: 0.24, maxLife: 0.24 });
                                this._spawnBurst(actor.baseX, actor.baseY - 10, '#67e8f9', 7, 'star');
                                this._spawnBurst(actor.baseX, actor.baseY - 8, '#facc15', 5, 'spark');
                            }
                        } else {
                            this.targetDimAlpha = 0;
                            this.cam.targetZoom = 1;
                            this.cam.targetX = this.logicalWidth / 2;
                            this.cam.targetY = this.logicalHeight / 2;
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
                        // 1.14-1.22s lift sword (#16.5..#18.5) -> 1.22-dur astral vanish in place (#18.5..#20.5) & reappear in Idle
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
                            const vp = clamp((t - 1.22) / Math.max(0.06, (dur - 1.22) * 0.40), 0, 1);
                            fPos = lerp(18.5, 20.5, vp);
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
                isSkillCast: isOffensiveSkill,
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
                isSkillCast: isOffensiveSkill,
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
                isSkillCast: isOffensiveSkill,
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

        if (isThorKn1) {
            // Thor KN1 (Lôi Đình Phá Giáp) — 24 smooth frames:
            // 0.00-0.16s coil -> 0.16s throw Mjölnir boomerang across enemy team -> 0.50-0.78s empty-hand dash to enemy center ->
            // 0.78-0.90s leap & catch Mjölnir overhead -> 0.90s THUNDER GROUND SLAM + forked lightnings on all enemies -> 1.22-1.56s return
            const kn1Dur = 1.56;
            const g = this._getGridGeometry();
            const enemyCenterX = this.previewMode
                ? (enemyTargets.reduce((s, u) => s + u.baseX, 0) / Math.max(1, enemyTargets.length))
                : (actor.playerSide ? g.rightCols[1] : g.leftCols[1]);
            const enemyCenterY = this.previewMode
                ? (enemyTargets.reduce((s, u) => s + u.baseY, 0) / Math.max(1, enemyTargets.length))
                : g.midY;
            const landX = clamp(enemyCenterX, 56, this.logicalWidth - 56);
            const landY = enemyCenterY;
            const farX = clamp(actor.playerSide ? (g.rightCols[2] + 18) : (g.leftCols[2] - 18), 32, this.logicalWidth - 32);
            const farY = enemyCenterY - 22;

            // 1. Launch spinning Mjölnir boomerang at throw release (0.16s)
            triggers.push({
                at: 0.16,
                fired: false,
                fn: () => {
                    const startX = actor.baseX + dir * 24;
                    const startY = this._unitBaseBodyY(actor) - 6;
                    this.boomerangHammers.push({
                        fromX: startX,
                        fromY: startY,
                        apexX: farX,
                        apexY: farY,
                        catchX: landX,
                        catchY: landY - 36,
                        x: startX,
                        y: startY,
                        dir,
                        arcH: 52,
                        returnDip: 44,
                        size: 56,
                        angle: 0,
                        spinSpeed: 26,
                        elapsed: 0,
                        dur: 0.62,
                        trail: []
                    });
                    this.rings.push({ x: startX, y: startY, color: '#fde047', maxR: 42, life: 0.26, maxLife: 0.26 });
                    this._spawnBurst(startX, startY, '#fde047', 10, 'star');
                    this._addCameraImpulse(dir * 8, 2);
                }
            });

            // 2. Boomerang sweep Hits 1 & 2 across enemy formation (0.36s & 0.58s)
            effectEntries.forEach((entry, i) => {
                const target = entry.ev.targetUnitId ? this.units.get(entry.ev.targetUnitId) : null;
                const hits = getEventHits(entry.ev);
                if (hits.length > 1 && entry.ev.type !== 'HEAL' && entry.ev.type !== 'BUFF') {
                    for (let h = 0; h < hits.length - 1; h++) {
                        triggers.push({
                            at: 0.36 + h * 0.22 + i * 0.02,
                            fired: false,
                            fn: () => {
                                applyIntermediateHit(entry, hits[h], h, i);
                                if (target) {
                                    this.rings.push({ x: target.baseX, y: this._unitBaseBodyY(target), color: h % 2 === 0 ? '#fde047' : '#c084fc', maxR: 38, life: 0.24, maxLife: 0.24 });
                                    this._spawnBurst(target.baseX, this._unitBaseBodyY(target), '#fde047', 6, 'spark');
                                }
                            }
                        });
                    }
                    triggers.push({
                        at: 0.90 + i * 0.015,
                        fired: false,
                        fn: () => applyEffectEntry(entry, i, hits[hits.length - 1], false)
                    });
                } else {
                    triggers.push({
                        at: 0.90 + i * 0.015,
                        fired: false,
                        fn: () => applyEffectEntry(entry, i, null, false)
                    });
                }
            });

            // 3. Catch flash overhead at enemy center (0.78s)
            triggers.push({
                at: 0.78,
                fired: false,
                fn: () => {
                    this.rings.push({ x: landX, y: landY - 34, color: '#fde047', maxR: 54, life: 0.28, maxLife: 0.28 });
                    this._spawnBurst(landX, landY - 34, '#fde047', 12, 'star');
                    this._spawnBurst(landX, landY - 34, '#c084fc', 8, 'spark');
                }
            });

            // 4. THUNDER GROUND SLAM at enemy formation center (0.90s) — low radial ground lightning + quake shockwave
            triggers.push({
                at: 0.90,
                fired: false,
                fn: () => {
                    const slamGroundY = landY + g.footOffset;
                    const slamX = landX + dir * 22;
                    this._spawnThorFormationQuake(slamX, slamGroundY, enemyTargets, 1);
                    this._spawnGroundDecal(slamX, slamGroundY, this.previewMode ? 52 : 70);
                    this._spawnAnimeSmokeAndDebris(slamX, slamGroundY, true);
                    this._addCameraImpulse(dir * 60, 280);
                    this.hitstopTime = 0.045;
                }
            });

            triggers.push({
                at: 1.06,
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

            let takeoffDust = false;
            this.activeAction = {
                elapsed: 0,
                duration: kn1Dur,
                actor,
                isSkillCast: isOffensiveSkill,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t) => {
                    let fPos = 0;
                    if (t < 0.16) {
                        // Phase 1: Coil & windup at home slot
                        const p = smoothstep(t / 0.16);
                        actor.animState = 'SKILL';
                        actor.x = lerp(actor.baseX, actor.baseX - dir * 8, p);
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.castGlow = 0.35 + p * 0.55;
                        fPos = lerp(0.0, 3.0, p);
                    } else if (t < 0.50) {
                        // Phase 2: Throw release follow-through while Mjölnir boomerangs across enemy backline
                        const p = clamp((t - 0.16) / 0.34, 0, 1);
                        actor.animState = 'SKILL';
                        actor.x = lerp(actor.baseX - dir * 8, actor.baseX + dir * 10, easeOutCubic(Math.min(1, p * 2.4)));
                        actor.y = actor.baseY;
                        actor.jumpY = 0;
                        actor.castGlow = lerp(0.90, 0.45, p);
                        fPos = lerp(3.2, 6.2, p);
                    } else if (t < 0.78) {
                        // Phase 3: Empty-handed high-speed dash to enemy formation center
                        if (!takeoffDust) {
                            takeoffDust = true;
                            this._spawnTakeoffDust(actor.x, actor.baseY + 18, -dir);
                        }
                        const p = easeOutCubic(clamp((t - 0.50) / 0.28, 0, 1));
                        actor.animState = 'MOVE';
                        actor.x = lerp(actor.baseX + dir * 10, landX, p);
                        actor.y = lerp(actor.baseY, landY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * 14;
                        actor.castGlow = 0.75;
                        fPos = lerp(7.0, 11.4, p);
                    } else if (t < 0.90) {
                        // Phase 4: Leap & Catch Mjölnir overhead right at enemy center
                        const p = clamp((t - 0.78) / 0.12, 0, 1);
                        actor.animState = 'SKILL';
                        actor.x = landX;
                        actor.y = landY;
                        actor.jumpY = lerp(26, 0, easeInQuad(p));
                        actor.castGlow = 1.0;
                        fPos = lerp(12.0, 15.6, p);
                    } else if (t < 1.22) {
                        // Phase 5: Massive Ground Thunder Slam hold
                        const p = clamp((t - 0.90) / 0.32, 0, 1);
                        actor.animState = 'SKILL';
                        actor.x = landX;
                        actor.y = landY;
                        actor.jumpY = 0;
                        actor.castGlow = lerp(1.0, 0.20, p);
                        fPos = lerp(16.0, 19.4, p);
                    } else {
                        // Phase 6: Smooth glide back to home tile -> 60 FPS Live2D Idle
                        this.targetDimAlpha = 0;
                        const p = easeInOutQuad(clamp((t - 1.22) / Math.max(0.10, kn1Dur - 1.22), 0, 1));
                        actor.x = lerp(landX, actor.baseX, p);
                        actor.y = lerp(landY, actor.baseY, p);
                        actor.jumpY = Math.sin(p * Math.PI) * 12;
                        actor.castGlow = lerp(0.20, 0, p);
                        if (p >= 0.96) {
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
                            actor.actionClip = null;
                            actor.x = actor.baseX;
                            actor.y = actor.baseY;
                            actor.jumpY = 0;
                            actor.castGlow = 0;
                            return;
                        }
                        actor.animState = 'MOVE';
                        fPos = lerp(20.0, 23.0, p);
                    }
                    // Smooth 60fps secondary motion: forward lean while dashing, heavy squash on the slam, gentle settle
                    let kLean = 0;
                    let kSx = 1;
                    let kSy = 1;
                    if (t >= 0.50 && t < 0.78) {
                        kLean = dir * 0.10 * Math.sin(clamp((t - 0.50) / 0.28, 0, 1) * Math.PI);
                    } else if (t >= 0.78 && t < 0.90) {
                        const p = clamp((t - 0.78) / 0.12, 0, 1);
                        kSx = 1 - 0.03 * (1 - p);
                        kSy = 1 + 0.035 * (1 - p);
                    } else if (t >= 0.90 && t < 1.08) {
                        const p = clamp((t - 0.90) / 0.18, 0, 1);
                        const sq = Math.sin((1 - p) * Math.PI * 0.5);
                        kSx = 1 + 0.07 * sq;
                        kSy = 1 - 0.06 * sq;
                        kLean = dir * 0.05 * sq;
                    } else if (t >= 1.22) {
                        kLean = -dir * 0.05 * Math.sin(clamp((t - 1.22) / 0.34, 0, 1) * Math.PI);
                    }
                    actor.scaleX = kSx;
                    actor.scaleY = kSy;
                    actor.lean = kLean;
                    actor.actionClip = { type: 'kn1', tNorm: clamp(fPos / 23, 0, 0.999) };
                }
            };
            return kn1Dur + 0.08;
        }

        if (isThorUlt) {
            // Thor KN3 (Lôi Quang Hộ Mệnh) — standing in place:
            // 0.00-0.34s lower & drop Mjölnir at his feet (ground thud) -> 0.34-0.86s flex / power-up (muscle tension, rising sparks, low ground arcs)
            // 0.86s PEAK: heal 50% max HP + ATK-scaled virtual shield on 2 lowest-HP allies -> 1.02-1.42s lift Mjölnir back -> 1.42-1.66s settle to idle
            const ultDur = 1.66;
            const hammerX = actor.baseX + dir * 26;
            const groundY = actor.baseY + 18;
            triggers.push({
                at: 0.30,
                fired: false,
                fn: () => {
                    this._spawnThorGroundQuake(hammerX, groundY, 0.55);
                    this._spawnTakeoffDust(hammerX, groundY, dir);
                    this._addCameraImpulse(0, 6);
                }
            });
            triggers.push({
                at: 0.86,
                fired: false,
                fn: () => {
                    this._spawnThorGroundQuake(actor.baseX, groundY, 0.85);
                    this.rings.push({ x: actor.baseX, y: actor.baseY - 10, color: '#fde047', maxR: 70, life: 0.36, maxLife: 0.36 });
                    this._spawnBurst(actor.baseX, this._unitBaseBodyY(actor), '#fde047', 14, 'star');
                    allyTargets.forEach((ally) => {
                        this.pillars.push({ x: ally.baseX, y: ally.baseY + 20, w: 44, h: 150, color: '#4ade80', age: 0, life: 0.56, maxLife: 0.56 });
                        this.rings.push({ x: ally.baseX, y: ally.baseY + 14, color: '#38bdf8', maxR: 62, life: 0.46, maxLife: 0.46 });
                        this._spawnBurst(ally.baseX, this._unitBaseBodyY(ally), '#fde047', 9, 'star');
                        this._spawnBurst(ally.baseX, this._unitBaseBodyY(ally), '#38bdf8', 7, 'spark');
                    });
                    effectEntries.forEach((entry, i) => applyEffectEntry(entry, i, null, false));
                    this.impactFlash = { x: actor.baseX, y: actor.baseY - 12, color: '#fef08a', life: 0.10, maxLife: 0.10 };
                }
            });

            let arcT = 0;
            this.activeAction = {
                elapsed: 0,
                duration: ultDur,
                actor,
                isSkillCast: false, // Buff/heal ultimate: keep allies at full brightness
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    actor.hideCastRing = true; // KN3: no spinning cast circle under Thor while powering up
                    actor.x = actor.baseX;
                    actor.y = actor.baseY;
                    actor.jumpY = 0;
                    actor.ghostAlpha = 1;
                    let fPos = 0;
                    let sx = 1;
                    let sy = 1;
                    let lean = 0;
                    if (t < 0.34) {
                        // Lower & drop Mjölnir at his feet
                        const p = smoothstep(t / 0.34);
                        actor.animState = 'SKILL';
                        actor.castGlow = p * 0.35;
                        fPos = lerp(0.0, 4.4, p);
                        lean = dir * 0.035 * Math.sin(p * Math.PI);
                        const land = t > 0.26 ? Math.sin(clamp((t - 0.26) / 0.08, 0, 1) * Math.PI) : 0;
                        sx = 1 + 0.025 * land;
                        sy = 1 - 0.022 * land;
                    } else if (t < 0.86) {
                        // Flex / power-up: muscle tension ramps with a fine tremor, sparks rise, low ground arcs crackle around boots
                        const p = clamp((t - 0.34) / 0.52, 0, 1);
                        const ramp = smoothstep(p);
                        const tremor = Math.sin(t * 58) * 0.006 * ramp;
                        actor.animState = 'SKILL';
                        actor.castGlow = 0.35 + ramp * 0.65;
                        fPos = lerp(4.6, 15.0, p);
                        sy = 1 + 0.045 * ramp + tremor;
                        sx = 1 - 0.022 * ramp - tremor * 0.6;
                        arcT += dt;
                        if (arcT >= 0.11) {
                            arcT = 0;
                            this._spawnThorGroundArcs(actor.baseX, groundY, 3, 22 + ramp * 26, 0.22);
                        }
                        if (Math.random() < dt * (14 + ramp * 26)) {
                            this.particles.push({
                                kind: 'star',
                                x: actor.baseX + (Math.random() - 0.5) * 46,
                                y: groundY - Math.random() * 10,
                                vx: (Math.random() - 0.5) * 12,
                                vy: -50 - Math.random() * 50,
                                life: 0.38,
                                maxLife: 0.38,
                                color: Math.random() < 0.55 ? '#fde047' : '#38bdf8',
                                size: 2.2 + Math.random() * 1.6
                            });
                        }
                    } else if (t < 1.02) {
                        // Release snap: overshoot then settle
                        const p = clamp((t - 0.86) / 0.16, 0, 1);
                        actor.animState = 'SKILL';
                        actor.castGlow = lerp(1.0, 0.45, p);
                        fPos = 15.2;
                        const ov = Math.sin(p * Math.PI);
                        sy = lerp(1.045, 1.0, p) - 0.03 * ov;
                        sx = lerp(0.978, 1.0, p) + 0.025 * ov;
                    } else if (t < 1.42) {
                        // Grab & lift Mjölnir back up onto the shoulder
                        const p = clamp((t - 1.02) / 0.40, 0, 1);
                        actor.animState = 'SKILL';
                        actor.castGlow = lerp(0.45, 0.10, p);
                        fPos = lerp(15.6, 20.8, smoothstep(p));
                        lean = -dir * 0.04 * Math.sin(p * Math.PI);
                        sy = 1 + 0.015 * Math.sin(p * Math.PI);
                    } else {
                        this.targetDimAlpha = 0;
                        const p = clamp((t - 1.42) / Math.max(0.10, ultDur - 1.42), 0, 1);
                        actor.castGlow = lerp(0.10, 0, p);
                        if (p >= 0.96) {
                            actor.animState = 'IDLE';
                            actor.sheetFrame = -1;
                            actor.actionClip = null;
                            actor.castGlow = 0;
                            actor.scaleX = 1;
                            actor.scaleY = 1;
                            actor.lean = 0;
                            return;
                        }
                        actor.animState = 'SKILL';
                        fPos = lerp(21.0, 23.0, p);
                    }
                    actor.scaleX = sx;
                    actor.scaleY = sy;
                    actor.lean = lean;
                    actor.actionClip = { type: 'kn3', tNorm: clamp(fPos / 23, 0, 0.999) };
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
        const isPlungeUlt = isUltimate && (ultVfx === 'FORTRESS_SLAM' || ultVfx === 'HELLFIRE' || ultVfx === 'SHADOW_BLINK' || ultVfx === 'FIST_BARRAGE' || ultVfx === 'THOR_GEIRROD');
        const isAerialCaster = !isDashUlt && isUltimate && actor.templateCode !== 'SCI_KAEL';

        this.activeAction = {
            elapsed: 0,
            duration: dur,
            actor,
            isSkillCast: isOffensiveSkill,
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
            case 'THOR_GEIRROD': {
                if (isUltimate) {
                    this.skyRunes.push({ x: centerX, y: centerY + 12, r: 108, color: '#fde047', rot: 0, life: 0.72, maxLife: 0.72 });
                    this.rings.push({ x: centerX, y: centerY + 18, color: '#fde047', maxR: 132, life: 0.52, maxLife: 0.52 });
                    this.rings.push({ x: centerX, y: centerY + 18, color: '#a855f7', maxR: 104, life: 0.46, maxLife: 0.46 });
                    this.rings.push({ x: originX, y: originY + 18, color: '#38bdf8', maxR: 62, life: 0.44, maxLife: 0.44 });
                    targets.forEach((t, idx) => {
                        this.lightnings.push({
                            x: t.baseX, yBottom: t.baseY + 18,
                            color: idx % 2 === 0 ? '#fde047' : '#c084fc', life: 0.54, maxLife: 0.54,
                            regenTimer: 0.035, branches: this._buildLightningPath(t.baseX, t.baseY + 18)
                        });
                        this.pillars.push({ x: t.baseX, y: t.baseY + 20, w: 46, h: 155, color: idx % 2 === 0 ? '#fde047' : '#ef4444', age: 0, life: 0.50, maxLife: 0.50 });
                        this._spawnGroundDecal(t.baseX, t.baseY + 18, 36);
                        this._spawnBurst(t.baseX, this._unitBaseBodyY(t), '#fde047', 10, 'star');
                        this._spawnBurst(t.baseX, this._unitBaseBodyY(t), '#c084fc', 7, 'spark');
                    });
                    this.impactFlash = { x: centerX, y: centerY, color: '#fef08a', life: 0.14, maxLife: 0.14 };
                } else {
                    this.rings.push({ x: centerX, y: centerY + 18, color: '#fde047', maxR: 88, life: 0.44, maxLife: 0.44 });
                    this.rings.push({ x: originX, y: originY + 18, color: '#38bdf8', maxR: 56, life: 0.40, maxLife: 0.40 });
                    targets.forEach((t, idx) => {
                        this.lightnings.push({
                            x: t.baseX, yBottom: t.baseY + 18,
                            color: idx % 2 === 0 ? '#fde047' : '#c084fc', life: 0.44, maxLife: 0.44,
                            regenTimer: 0.04, branches: this._buildLightningPath(t.baseX, t.baseY + 18)
                        });
                        this.pillars.push({ x: t.baseX, y: t.baseY + 20, w: 38, h: 120, color: '#fde047', age: 0, life: 0.42, maxLife: 0.42 });
                        this._spawnGroundDecal(t.baseX, t.baseY + 18, 30);
                        this._spawnBurst(t.baseX, this._unitBaseBodyY(t), '#fde047', 8, 'star');
                    });
                }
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
}
