const STATUS_ICONS = {
    STUN: '⚡',
    BURN: '🔥',
    ATK_UP: '⬆',
    DEF_DOWN: '⬇',
    SHIELD: '🔰'
};

const ROLE_ICONS = {
    TANK: '🛡️',
    DPS: '⚔️',
    CONTROL: '🌀',
    SUPPORT: '✨'
};

export class BattleCanvasRenderer {
    constructor(canvas, assetLoader, callbacks = {}) {
        this.canvas = canvas;
        this.ctx = canvas.getContext('2d');
        this.assetLoader = assetLoader;
        this.callbacks = callbacks;

        this.logicalWidth = 440;
        this.logicalHeight = 520;
        this._setupHiDpi();

        this.speedMultiplier = 1;
        this.units = new Map();
        this.events = [];
        this.eventIndex = 0;
        this.running = false;
        this.finished = false;
        this.report = null;

        this.particles = [];
        this.floatingTexts = [];
        this.projectiles = [];
        this.ultimateBanner = null;
        this.shakeTime = 0;
        this.activeWait = 0;
        this.lastFrameTime = 0;
        this.rafId = null;
        this.completeTimerId = null;
    }

    _setupHiDpi() {
        const dpr = Math.min(window.devicePixelRatio || 1, 2);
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

    playReport(report) {
        this.stop();
        this.report = report;
        this.events = report.events || [];
        this.eventIndex = 0;
        this.finished = false;
        this.running = true;
        this.particles = [];
        this.floatingTexts = [];
        this.projectiles = [];
        this.ultimateBanner = null;
        this.shakeTime = 0;
        this.activeWait = 0.4;

        this.units.clear();
        for (const u of report.initialUnits) {
            const pos = this._slotToPosition(u.playerSide, u.slotIndex);
            this.units.set(u.unitId, {
                ...u,
                baseX: pos.x,
                baseY: pos.y,
                x: pos.x,
                y: pos.y,
                targetX: pos.x,
                targetY: pos.y,
                lungeProgress: 0,
                lungeToX: pos.x,
                lungeToY: pos.y,
                isLunging: false,
                hitFlash: 0,
                alpha: 1,
                statuses: []
            });
        }

        this.lastFrameTime = performance.now();
        const loop = (now) => {
            if (!this.running) return;
            const rawDt = Math.min(0.05, (now - this.lastFrameTime) / 1000);
            this.lastFrameTime = now;
            const dt = rawDt * this.speedMultiplier;

            this._update(dt, now / 1000);
            this._render(now / 1000);

            if (this.running) {
                this.rafId = requestAnimationFrame(loop);
            }
        };
        this.rafId = requestAnimationFrame(loop);
    }

    skipToEnd() {
        if (!this.report || this.finished) return;
        while (this.eventIndex < this.events.length) {
            const ev = this.events[this.eventIndex];
            this.callbacks.onEventLog?.(ev);
            this._applyEventInstant(ev);
            this.eventIndex++;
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
            u.x = u.baseX;
            u.y = u.baseY;
            u.isLunging = false;
            u.hitFlash = 0;
        }
        this.ultimateBanner = null;
        this.projectiles = [];
        this.particles = [];
        this._render(performance.now() / 1000);
        this.callbacks.onComplete?.(this.report);
    }

    _slotToPosition(playerSide, slotIndex) {
        const col = slotIndex % 3;
        const isFront = slotIndex <= 2;
        const x = 90 + col * 130;
        if (playerSide) {
            const y = isFront ? 335 : 445;
            return { x, y };
        } else {
            const y = isFront ? 185 : 80;
            return { x, y };
        }
    }

    _update(dt, timeSec) {
        if (this.shakeTime > 0) {
            this.shakeTime = Math.max(0, this.shakeTime - dt);
        }

        if (this.ultimateBanner) {
            this.ultimateBanner.ttl -= dt;
            if (this.ultimateBanner.ttl <= 0) {
                this.ultimateBanner = null;
            }
        }

        // Update unit lunge and flash
        for (const u of this.units.values()) {
            if (u.hitFlash > 0) {
                u.hitFlash = Math.max(0, u.hitFlash - dt * 3.5);
            }
            if (u.currentHp <= 0 && u.alpha > 0.15) {
                u.alpha = Math.max(0.15, u.alpha - dt * 2.2);
            }
            if (u.isLunging) {
                u.lungeProgress += dt * 4.5;
                if (u.lungeProgress >= 1) {
                    u.isLunging = false;
                    u.x = u.baseX;
                    u.y = u.baseY;
                } else {
                    const bell = Math.sin(u.lungeProgress * Math.PI);
                    u.x = u.baseX + (u.lungeToX - u.baseX) * bell * 0.65;
                    u.y = u.baseY + (u.lungeToY - u.baseY) * bell * 0.65;
                }
            }
        }

        // Update projectiles
        for (let i = this.projectiles.length - 1; i >= 0; i--) {
            const p = this.projectiles[i];
            p.t += dt * 5.0;
            if (p.t >= 1) {
                this._spawnBurst(p.toX, p.toY, p.color, p.big ? 16 : 8);
                this.projectiles.splice(i, 1);
            }
        }

        // Update particles
        for (let i = this.particles.length - 1; i >= 0; i--) {
            const pt = this.particles[i];
            pt.x += pt.vx * dt;
            pt.y += pt.vy * dt;
            pt.life -= dt;
            if (pt.life <= 0) {
                this.particles.splice(i, 1);
            }
        }

        // Update floating texts
        for (let i = this.floatingTexts.length - 1; i >= 0; i--) {
            const ft = this.floatingTexts[i];
            ft.y -= 28 * dt;
            ft.life -= dt;
            if (ft.life <= 0) {
                this.floatingTexts.splice(i, 1);
            }
        }

        // Step through battle events
        if (!this.finished) {
            this.activeWait -= dt;
            if (this.activeWait <= 0 && this.eventIndex < this.events.length) {
                const ev = this.events[this.eventIndex++];
                this.activeWait = this._processEventAnimated(ev);
                if (ev.type === 'BATTLE_END' || this.eventIndex >= this.events.length) {
                    this.finished = true;
                    this.completeTimerId = setTimeout(() => {
                        this.completeTimerId = null;
                        if (this.report) {
                            this.callbacks.onComplete?.(this.report);
                        }
                    }, 450);
                }
            }
        }
    }

    _applyEventInstant(ev) {
        if (ev.type === 'ROUND_START') {
            this.callbacks.onRoundChange?.(ev.round);
        }
        const actor = ev.actorUnitId ? this.units.get(ev.actorUnitId) : null;
        const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;
        if (actor && ev.actorStatuses) {
            actor.rage = ev.actorRageAfter;
            actor.statuses = ev.actorStatuses;
        }
        if (target) {
            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            target.rage = ev.targetRageAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;
            if (target.currentHp <= 0) target.alpha = 0.15;
        }
    }

    _processEventAnimated(ev) {
        this.callbacks.onEventLog?.(ev);

        if (ev.type === 'ROUND_START') {
            this.callbacks.onRoundChange?.(ev.round);
            return 0.25;
        }

        if (ev.type === 'BATTLE_END') {
            return 0.5;
        }

        const actor = ev.actorUnitId ? this.units.get(ev.actorUnitId) : null;
        const target = ev.targetUnitId ? this.units.get(ev.targetUnitId) : null;

        if (actor && ev.actorStatuses) {
            actor.rage = ev.actorRageAfter;
            actor.statuses = ev.actorStatuses;
        }

        if (ev.type === 'STUNNED' && actor) {
            this._addFloatingText(actor.baseX, actor.baseY - 34, '⚡ CHOÁNG!', '#facc15', 13);
            return 0.45;
        }

        if (ev.type === 'DOT_TICK' && target) {
            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            target.hitFlash = 0.7;
            this._spawnBurst(target.baseX, target.baseY, '#f97316', 8);
            this._addFloatingText(target.baseX, target.baseY - 28, `-${ev.amount} 🔥`, '#fb923c', 13);
            return 0.35;
        }

        if (ev.type === 'DEATH' && target) {
            target.currentHp = 0;
            this._spawnBurst(target.baseX, target.baseY, '#94a3b8', 14);
            this._addFloatingText(target.baseX, target.baseY - 24, '💀 HẠ GỤC', '#cbd5e1', 12);
            return 0.25;
        }

        if ((ev.type === 'BASIC_ATTACK' || ev.type === 'ULTIMATE') && actor && target) {
            actor.isLunging = true;
            actor.lungeProgress = 0;
            actor.lungeToX = target.baseX;
            actor.lungeToY = target.baseY;

            const isUlt = ev.type === 'ULTIMATE';
            if (isUlt) {
                this.ultimateBanner = {
                    header: `⚡ TUYỆT KỸ — ${actor.name.toUpperCase()}`,
                    skillName: ev.skillName,
                    color: actor.factionColor,
                    ttl: 1.05
                };
            }

            this.projectiles.push({
                fromX: actor.baseX,
                fromY: actor.baseY,
                toX: target.baseX,
                toY: target.baseY,
                color: actor.accentColor || actor.factionColor,
                t: 0,
                big: isUlt
            });

            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            target.rage = ev.targetRageAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;
            target.hitFlash = 1.0;

            if (ev.crit || isUlt) {
                this.shakeTime = isUlt ? 0.22 : 0.12;
            }

            const dmgColor = ev.crit ? '#facc15' : '#ffffff';
            const prefix = ev.crit ? '💥 ' : '-';
            this._addFloatingText(target.baseX, target.baseY - 30, `${prefix}${ev.amount}`, dmgColor, ev.crit ? 16 : 13);
            if (ev.factionCounter) {
                this._addFloatingText(target.baseX, target.baseY - 48, 'KHẮC CHẾ!', '#38bdf8', 10);
            }
            return isUlt ? 0.62 : 0.48;
        }

        if (ev.type === 'HEAL' && target) {
            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;
            this._spawnBurst(target.baseX, target.baseY, '#22c55e', 10);
            this._addFloatingText(target.baseX, target.baseY - 30, `+${ev.amount} HP`, '#4ade80', 13);
            return 0.38;
        }

        if (ev.type === 'BUFF' && target) {
            target.shield = ev.shieldAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;
            this._spawnBurst(target.baseX, target.baseY, '#38bdf8', 8);
            this._addFloatingText(target.baseX, target.baseY - 30, `🔰 +${ev.amount}`, '#67e8f9', 12);
            return 0.28;
        }

        if (ev.type === 'ARTIFACT_SKILL' && target) {
            this.ultimateBanner = {
                header: '🔱 THẦN KHÍ KÍCH HOẠT',
                skillName: ev.skillName,
                color: '#facc15',
                ttl: 0.9
            };
            target.currentHp = ev.targetHpAfter;
            target.shield = ev.shieldAfter;
            target.rage = ev.targetRageAfter;
            if (ev.targetStatuses) target.statuses = ev.targetStatuses;

            if (target.playerSide) {
                this._spawnBurst(target.baseX, target.baseY, '#38bdf8', 10);
                if (ev.amount > 0) {
                    this._addFloatingText(target.baseX, target.baseY - 30, `+${ev.amount} HP 🔱`, '#4ade80', 13);
                } else if (ev.appliedStatus === 'SHIELD') {
                    this._addFloatingText(target.baseX, target.baseY - 30, '🔰 +Khiên 🔱', '#67e8f9', 12);
                } else {
                    this._addFloatingText(target.baseX, target.baseY - 30, '⚡ +Nộ 🔱', '#facc15', 12);
                }
            } else {
                target.hitFlash = 1.0;
                this.shakeTime = 0.16;
                this._spawnBurst(target.baseX, target.baseY, '#f97316', 14);
                this._addFloatingText(target.baseX, target.baseY - 30, `-${ev.amount} 🔱`, '#fb923c', 15);
            }
            return 0.34;
        }

        return 0.25;
    }

    _spawnBurst(x, y, color, count) {
        for (let i = 0; i < count; i++) {
            const angle = (Math.PI * 2 * i) / count + Math.random() * 0.4;
            const speed = 45 + Math.random() * 85;
            this.particles.push({
                x, y,
                vx: Math.cos(angle) * speed,
                vy: Math.sin(angle) * speed,
                life: 0.35 + Math.random() * 0.25,
                maxLife: 0.6,
                color,
                size: 2.5 + Math.random() * 3
            });
        }
    }

    _addFloatingText(x, y, text, color, size = 13) {
        this.floatingTexts.push({ x, y, text, color, size, life: 0.85, maxLife: 0.85 });
    }

    _render(timeSec) {
        const ctx = this.ctx;
        const w = this.logicalWidth;
        const h = this.logicalHeight;

        ctx.save();
        if (this.shakeTime > 0) {
            const mag = 4;
            ctx.translate((Math.random() - 0.5) * mag, (Math.random() - 0.5) * mag);
        }

        this._drawBackground(ctx, w, h);

        // Draw units (back-to-front)
        const ordered = Array.from(this.units.values()).sort((a, b) => a.y - b.y);
        for (const u of ordered) {
            this._drawUnit(ctx, u, timeSec);
        }

        // Draw projectiles
        for (const p of this.projectiles) {
            const px = p.fromX + (p.toX - p.fromX) * p.t;
            const py = p.fromY + (p.toY - p.fromY) * p.t;
            ctx.save();
            ctx.fillStyle = p.color;
            ctx.shadowColor = p.color;
            ctx.shadowBlur = p.big ? 16 : 8;
            ctx.beginPath();
            ctx.arc(px, py, p.big ? 9 : 5, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }

        // Draw particles
        for (const pt of this.particles) {
            ctx.save();
            ctx.globalAlpha = Math.max(0, pt.life / pt.maxLife);
            ctx.fillStyle = pt.color;
            ctx.beginPath();
            ctx.arc(pt.x, pt.y, pt.size, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }

        // Draw floating texts
        for (const ft of this.floatingTexts) {
            ctx.save();
            ctx.globalAlpha = Math.min(1, ft.life / ft.maxLife + 0.2);
            ctx.font = `800 ${ft.size}px "Segoe UI", sans-serif`;
            ctx.textAlign = 'center';
            ctx.lineWidth = 3;
            ctx.strokeStyle = 'rgba(0,0,0,0.85)';
            ctx.strokeText(ft.text, ft.x, ft.y);
            ctx.fillStyle = ft.color;
            ctx.fillText(ft.text, ft.x, ft.y);
            ctx.restore();
        }

        // Draw Ultimate Banner
        if (this.ultimateBanner) {
            ctx.save();
            ctx.fillStyle = 'rgba(15, 23, 42, 0.88)';
            ctx.fillRect(0, h / 2 - 26, w, 52);
            ctx.strokeStyle = this.ultimateBanner.color;
            ctx.lineWidth = 2;
            ctx.strokeRect(0, h / 2 - 26, w, 52);

            ctx.textAlign = 'center';
            ctx.fillStyle = '#facc15';
            ctx.font = '800 12px "Segoe UI", sans-serif';
            ctx.fillText(this.ultimateBanner.header, w / 2, h / 2 - 6);
            ctx.fillStyle = '#ffffff';
            ctx.font = '700 15px "Segoe UI", sans-serif';
            ctx.fillText(this.ultimateBanner.skillName, w / 2, h / 2 + 15);
            ctx.restore();
        }

        ctx.restore();
    }

    _drawBackground(ctx, w, h) {
        const customBg = this.report ? this.assetLoader.getBackgroundImage(this.report.backgroundKey) : null;
        if (customBg) {
            ctx.drawImage(customBg, 0, 0, w, h);
            ctx.fillStyle = 'rgba(7, 11, 20, 0.35)';
            ctx.fillRect(0, 0, w, h);
            return;
        }

        const grad = ctx.createLinearGradient(0, 0, 0, h);
        grad.addColorStop(0, '#181433');
        grad.addColorStop(0.5, '#0f172a');
        grad.addColorStop(1, '#142038');
        ctx.fillStyle = grad;
        ctx.fillRect(0, 0, w, h);

        // Arena floor divider & grid
        ctx.strokeStyle = 'rgba(56, 189, 248, 0.12)';
        ctx.lineWidth = 1;
        for (let y = 50; y < h; y += 55) {
            ctx.beginPath();
            ctx.moveTo(20, y);
            ctx.lineTo(w - 20, y);
            ctx.stroke();
        }
        // Center clash line
        ctx.strokeStyle = 'rgba(250, 204, 21, 0.22)';
        ctx.setLineDash([6, 6]);
        ctx.beginPath();
        ctx.moveTo(24, 260);
        ctx.lineTo(w - 24, 260);
        ctx.stroke();
        ctx.setLineDash([]);

        // Side labels
        ctx.font = '700 10px "Segoe UI", sans-serif';
        ctx.fillStyle = 'rgba(248, 113, 113, 0.5)';
        ctx.fillText('PHE ĐỊCH', 14, 20);
        ctx.fillStyle = 'rgba(56, 189, 248, 0.55)';
        ctx.fillText('PHE TA', 14, h - 12);
    }

    _drawUnit(ctx, u, timeSec) {
        const bob = u.currentHp > 0 ? Math.sin(timeSec * 3.2 + u.slotIndex) * 2.2 : 0;
        const x = u.x;
        const y = u.y + bob;
        const cardW = u.boss ? 62 : 52;
        const cardH = u.boss ? 68 : 58;

        ctx.save();
        ctx.globalAlpha = u.alpha;

        // Ground shadow / faction ring
        ctx.fillStyle = 'rgba(0,0,0,0.45)';
        ctx.beginPath();
        ctx.ellipse(x, y + cardH / 2 + 4, cardW * 0.45, 7, 0, 0, Math.PI * 2);
        ctx.fill();

        // Rage full aura glow
        if (u.rage >= 100 && u.currentHp > 0) {
            ctx.strokeStyle = '#facc15';
            ctx.lineWidth = 2.5;
            ctx.shadowColor = '#facc15';
            ctx.shadowBlur = 12;
            ctx.strokeRect(x - cardW / 2 - 2, y - cardH / 2 - 2, cardW + 4, cardH + 4);
            ctx.shadowBlur = 0;
        }

        // Card frame
        const img = this.assetLoader.getHeroImage(u.assetKey);
        const rx = x - cardW / 2;
        const ry = y - cardH / 2;

        ctx.save();
        this._roundRect(ctx, rx, ry, cardW, cardH, 10);
        ctx.clip();

        if (img) {
            ctx.drawImage(img, rx, ry, cardW, cardH);
        } else {
            const g = ctx.createLinearGradient(rx, ry, rx, ry + cardH);
            g.addColorStop(0, u.primaryColor || '#334155');
            g.addColorStop(1, '#0f172a');
            ctx.fillStyle = g;
            ctx.fillRect(rx, ry, cardW, cardH);

            // Inner glowing emblem
            ctx.fillStyle = u.accentColor || '#38bdf8';
            ctx.globalAlpha = u.alpha * 0.25;
            ctx.beginPath();
            ctx.arc(x, y - 4, cardW * 0.34, 0, Math.PI * 2);
            ctx.fill();
            ctx.globalAlpha = u.alpha;

            // Initials
            ctx.fillStyle = '#ffffff';
            ctx.font = `900 ${u.boss ? 20 : 17}px "Segoe UI", sans-serif`;
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillText(u.name.slice(0, 2).toUpperCase(), x, y - 4);
        }

        // Hit flash overlay
        if (u.hitFlash > 0) {
            ctx.fillStyle = `rgba(255, 255, 255, ${u.hitFlash * 0.6})`;
            ctx.fillRect(rx, ry, cardW, cardH);
        }
        ctx.restore();

        // Border stroke
        ctx.strokeStyle = u.boss ? '#ef4444' : (u.factionColor || '#94a3b8');
        ctx.lineWidth = u.boss ? 2.5 : 2;
        this._roundRect(ctx, rx, ry, cardW, cardH, 10);
        ctx.stroke();

        // Role icon corner
        ctx.font = '11px "Segoe UI", sans-serif';
        ctx.textAlign = 'left';
        ctx.fillText(ROLE_ICONS[u.role] || '', rx + 3, ry + 12);

        // Name tag
        ctx.font = '700 10px "Segoe UI", sans-serif';
        ctx.textAlign = 'center';
        ctx.fillStyle = '#e2e8f0';
        ctx.fillText(u.name + (u.boss ? ' 👑' : ''), x, ry - 6);

        // HP Bar
        const barW = cardW + 8;
        const barX = x - barW / 2;
        const hpY = ry + cardH + 5;
        ctx.fillStyle = '#090d16';
        ctx.fillRect(barX, hpY, barW, 6);
        const hpRatio = Math.max(0, Math.min(1, u.currentHp / u.maxHp));
        ctx.fillStyle = u.playerSide ? '#22c55e' : '#ef4444';
        ctx.fillRect(barX, hpY, barW * hpRatio, 6);

        // Shield overlay bar
        if (u.shield > 0) {
            const shRatio = Math.min(1, u.shield / u.maxHp);
            ctx.fillStyle = 'rgba(103, 232, 249, 0.85)';
            ctx.fillRect(barX, hpY, barW * shRatio, 3);
        }

        // Rage Bar
        const rageY = hpY + 7;
        ctx.fillStyle = '#090d16';
        ctx.fillRect(barX, rageY, barW, 4);
        ctx.fillStyle = u.rage >= 100 ? '#fef08a' : '#f59e0b';
        ctx.fillRect(barX, rageY, barW * Math.min(1, u.rage / 100), 4);

        // Status icons
        if (u.statuses && u.statuses.length > 0 && u.currentHp > 0) {
            const icons = u.statuses.map(s => STATUS_ICONS[s] || '').join('');
            ctx.font = '10px "Segoe UI", sans-serif';
            ctx.fillText(icons, x, rageY + 13);
        }

        ctx.restore();
    }

    _roundRect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.arcTo(x + w, y, x + w, y + h, r);
        ctx.arcTo(x + w, y + h, x, y + h, r);
        ctx.arcTo(x, y + h, x, y, r);
        ctx.arcTo(x, y, x + w, y, r);
        ctx.closePath();
    }
}
