// battle/special-batches.js — Batch Thần Khí, Duel Disk, các hàm spawn hiệu ứng (bụi, chết, chém, nổ, chữ bay)
// Các method trong class này được gắn vào BattleCanvasRenderer.prototype (xem cuối battle-canvas.js);
// `this` luôn là instance BattleCanvasRenderer.

import { clamp } from './shared.js';

export class BattleSpecialBatchMixin {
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
        if (!actor || (actor.templateCode !== 'DIV_TOHKA' && actor.assetKey !== 'div_tohka')) {
            return;
        }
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
}
