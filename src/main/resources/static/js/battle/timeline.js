// battle/timeline.js — Vòng cập nhật mỗi frame (_update), dựng batch sự kiện, đòn đánh thường, nội tại
// Các method trong class này được gắn vào BattleCanvasRenderer.prototype (xem cuối battle-canvas.js);
// `this` luôn là instance BattleCanvasRenderer.

import { clamp, easeInOutQuad, easeOutCubic, lerp, smoothstep, waveProgressCurve } from './shared.js';

export class BattleTimelineMixin {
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

        const castAct = this.activeAction;
        const isSkillSpotlight = Boolean(castAct && castAct.isSkillCast && castAct.actor && this.targetDimAlpha > 0.01);

        for (const u of this.units.values()) {
            const shouldDimAlly = isSkillSpotlight
                && u.currentHp > 0
                && u.playerSide === castAct.actor.playerSide
                && u !== castAct.actor;
            const targetCastDim = shouldDimAlly ? 0.24 : 1;
            const curCastDim = u.castDimAlpha ?? 1;
            if (Math.abs(curCastDim - targetCastDim) > 0.004) {
                const dimRate = targetCastDim < curCastDim ? 14 : 6.5;
                u.castDimAlpha = curCastDim + (targetCastDim - curCastDim) * Math.min(1, dt * dimRate);
            } else {
                u.castDimAlpha = targetCastDim;
            }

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
        for (let i = this.boomerangHammers.length - 1; i >= 0; i--) {
            const b = this.boomerangHammers[i];
            b.elapsed += dt;
            const u = clamp(b.elapsed / Math.max(0.10, b.dur), 0, 1);
            // Smooth 2-stage boomerang loop: outbound sweep across enemy backline (u 0..0.52) -> return arc into catch center (0.52..1)
            let bx, by;
            if (u <= 0.52) {
                const s = easeOutCubic(u / 0.52);
                const ctrlX = (b.fromX + b.apexX) * 0.5;
                const ctrlY = Math.min(b.fromY, b.apexY) - (b.arcH || 54);
                const inv = 1 - s;
                bx = inv * inv * b.fromX + 2 * inv * s * ctrlX + s * s * b.apexX;
                by = inv * inv * b.fromY + 2 * inv * s * ctrlY + s * s * b.apexY;
            } else {
                const s = easeInOutQuad((u - 0.52) / 0.48);
                const ctrlX = b.apexX + (b.dir || 1) * 28;
                const ctrlY = Math.max(b.apexY, b.catchY) + (b.returnDip || 46);
                const inv = 1 - s;
                bx = inv * inv * b.apexX + 2 * inv * s * ctrlX + s * s * b.catchX;
                by = inv * inv * b.apexY + 2 * inv * s * ctrlY + s * s * b.catchY;
            }
            b.x = bx;
            b.y = by;
            b.angle += dt * (b.spinSpeed || 24) * (b.dir || 1);
            b.trail.push({ x: bx, y: by });
            if (b.trail.length > 13) b.trail.shift();
            if (Math.random() < dt * 28) {
                this.particles.push({
                    kind: 'spark',
                    x: bx + (Math.random() - 0.5) * 18,
                    y: by + (Math.random() - 0.5) * 18,
                    vx: (Math.random() - 0.5) * 45,
                    vy: (Math.random() - 0.5) * 45,
                    life: 0.20,
                    maxLife: 0.20,
                    color: Math.random() < 0.55 ? '#fde047' : '#c084fc',
                    size: 2.2 + Math.random() * 1.4
                });
            }
            if (u >= 1) {
                this.boomerangHammers.splice(i, 1);
            }
        }
        if (this.groundArcs) {
            for (let i = this.groundArcs.length - 1; i >= 0; i--) {
                const a = this.groundArcs[i];
                a.life -= dt;
                a.regen -= dt;
                if (a.life <= 0) { this.groundArcs.splice(i, 1); continue; }
                if (!a.pts || a.regen <= 0) {
                    a.regen = 0.045;
                    const grow = clamp(1 - a.life / a.maxLife, 0, 1);
                    const reach = a.startR + a.len * Math.min(1, 0.45 + grow * 1.4);
                    const segs = 6;
                    const pts = [];
                    for (let s = 0; s <= segs; s++) {
                        const f = s / segs;
                        const r = a.startR + (reach - a.startR) * f;
                        const jit = (s === 0 || s === segs) ? 0 : (Math.random() - 0.5) * 9;
                        const px = a.x + Math.cos(a.ang) * r + Math.cos(a.ang + Math.PI / 2) * jit;
                        const py = a.y + (Math.sin(a.ang) * r + Math.sin(a.ang + Math.PI / 2) * jit) * 0.38 - Math.random() * 3.5 * f;
                        pts.push({ x: px, y: py });
                    }
                    a.pts = pts;
                }
            }
        }
        if (this.quakeRings) {
            for (let i = this.quakeRings.length - 1; i >= 0; i--) {
                const q = this.quakeRings[i];
                if (q.delay > 0) { q.delay -= dt; continue; }
                q.life -= dt;
                if (q.life <= 0) this.quakeRings.splice(i, 1);
            }
        }
        if (this.groundCracks) {
            for (let i = this.groundCracks.length - 1; i >= 0; i--) {
                const c = this.groundCracks[i];
                c.age += dt;
                if (c.age > 0) c.life -= dt;
                if (c.life <= 0) this.groundCracks.splice(i, 1);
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
            } else if (profile.basicAnim === 'thor_hammer') {
                this._spawnPaintedVfx('explosion', target.baseX, bodyY, atkEv.crit ? 108 : 92, 0, 0.34, flipVfx);
                this._spawnThorGroundQuake(target.baseX - dir * 10, target.baseY + 18, atkEv.crit ? 0.62 : 0.48);
                this._spawnAnimeSmokeAndDebris(target.baseX, target.baseY + 18, true);
                this._spawnGroundDecal(target.baseX, target.baseY + 18, 30);
                this._addCameraImpulse(0, 150);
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
            const isSmoothMeleeBasic = is12f && (actor.templateCode === 'DIV_TOHKA' || actor.templateCode === 'DIV_THOR');
            const dur = isSmoothMeleeBasic ? 0.64 : (is12f ? 0.56 : (profile.basicAnim === 'flame_combo' ? 0.58 : 0.54));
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
                : [{ at: isSmoothMeleeBasic ? 0.27 : 0.26, fired: false, fn: applyImpact }];

            this.activeAction = {
                elapsed: 0,
                duration: dur,
                actor,
                rawIndices: batch.indices,
                triggers,
                motionFn: (t, _prev, dt) => {
                    if (isSmoothMeleeBasic) {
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

            if (['Hồi Sinh', 'Thần Hộ', 'Hộ Mệnh', 'Thánh Linh'].includes(ev.skillName)) {
                this._spawnBurst(target.baseX, target.baseY - 10, '#f97316', 12, 'star');
                this._spawnBurst(target.baseX, target.baseY - 16, '#fde047', 8, 'star');
                this._spawnPaintedVfx('heal', target.baseX, target.baseY - 6, 92, 0, 0.42, false);
                this._addFloatingText(target.baseX, target.baseY - 70, `🔥 HỒI SINH [${ev.skillName}]! +${this._fmtCompact(ev.amount)}`, '#fde047', 13);
                duration = Math.max(duration, 0.56);
            } else if (['Hút Máu', 'Hấp Thu', 'Tham Lam', 'Tái Sinh'].includes(ev.skillName)) {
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
            } else if (actor && target && actor.playerSide !== target.playerSide && (ev.amount || 0) > 0) {
                const dir = actor.playerSide ? 1 : -1;
                const isReflect = ev.skillName === 'Phản Chấn' || ev.skillName === 'Phản Thương';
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
}
