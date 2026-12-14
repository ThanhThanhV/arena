// battle/render-world.js — Vẽ frame: nền, decal, VFX, đạn, sóng xung kích, banner, tổng kết
// Các method trong class này được gắn vào BattleCanvasRenderer.prototype (xem cuối battle-canvas.js);
// `this` luôn là instance BattleCanvasRenderer.

import { HERO_BODY_SCALE_OVERRIDES, clamp, easeOutCubic, lerp, smoothstep, waveProgressCurve } from './shared.js';

export class BattleRenderWorldMixin {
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
        this._drawGroundCracks(ctx);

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
        this._drawBoomerangHammers(ctx);
        this._drawQuakeRings(ctx);
        this._drawGroundArcs(ctx);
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
    _drawBoomerangHammers(ctx) {
        if (!this.boomerangHammers || this.boomerangHammers.length === 0) return;
        const hammerImg = this.assetLoader.getVfxImage('thor_mjolnir');
        for (const b of this.boomerangHammers) {
            if (b.trail && b.trail.length > 1) {
                ctx.save();
                ctx.globalCompositeOperation = 'lighter';
                for (let i = 1; i < b.trail.length; i++) {
                    const frac = i / b.trail.length;
                    ctx.strokeStyle = i % 2 === 0 ? `rgba(253, 224, 71, ${frac * 0.72})` : `rgba(192, 132, 252, ${frac * 0.65})`;
                    ctx.lineWidth = 2.5 + frac * 11;
                    ctx.lineCap = 'round';
                    ctx.beginPath();
                    ctx.moveTo(b.trail[i - 1].x, b.trail[i - 1].y);
                    ctx.lineTo(b.trail[i].x, b.trail[i].y);
                    ctx.stroke();
                }
                ctx.restore();
            }

            ctx.save();
            ctx.translate(b.x, b.y);
            ctx.save();
            ctx.globalCompositeOperation = 'lighter';
            const glowR = (b.size || 56) * 0.68;
            const g = ctx.createRadialGradient(0, 0, 4, 0, 0, glowR);
            g.addColorStop(0, 'rgba(254, 240, 138, 0.75)');
            g.addColorStop(0.55, 'rgba(192, 132, 252, 0.34)');
            g.addColorStop(1, 'rgba(0, 0, 0, 0)');
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, glowR, 0, Math.PI * 2);
            ctx.fill();

            ctx.rotate(-b.angle * 0.65);
            ctx.strokeStyle = 'rgba(253, 224, 71, 0.85)';
            ctx.lineWidth = 2.4;
            ctx.setLineDash([12, 8]);
            ctx.beginPath();
            ctx.arc(0, 0, glowR * 0.74, 0, Math.PI * 2);
            ctx.stroke();
            ctx.setLineDash([]);
            ctx.restore();

            ctx.rotate(b.angle);
            const sz = b.size || 56;
            if (hammerImg) {
                ctx.shadowColor = 'rgba(250, 204, 21, 0.85)';
                ctx.shadowBlur = 12;
                ctx.drawImage(hammerImg, -sz * 0.5, -sz * 0.5, sz, sz);
            } else {
                ctx.fillStyle = '#cbd5e1';
                ctx.strokeStyle = '#facc15';
                ctx.lineWidth = 2;
                ctx.fillRect(-sz * 0.34, -sz * 0.24, sz * 0.68, sz * 0.44);
                ctx.strokeRect(-sz * 0.34, -sz * 0.24, sz * 0.68, sz * 0.44);
            }
            ctx.restore();
        }
    }
    _drawGroundCracks(ctx) {
        if (!this.groundCracks || this.groundCracks.length === 0) return;
        ctx.save();
        ctx.lineCap = 'round';
        ctx.lineJoin = 'round';
        for (const c of this.groundCracks) {
            if (c.age <= 0 || !c.pts || c.pts.length < 2) continue;
            const reveal = clamp(c.age / c.grow, 0, 1);
            const fade = clamp(c.life / (c.maxLife * 0.45), 0, 1);
            const total = (c.pts.length - 1) * reveal;
            const trace = () => {
                ctx.beginPath();
                ctx.moveTo(c.pts[0].x, c.pts[0].y);
                const whole = Math.floor(total);
                for (let i = 1; i <= whole; i++) ctx.lineTo(c.pts[i].x, c.pts[i].y);
                const frac = total - whole;
                if (frac > 0 && whole + 1 < c.pts.length) {
                    const a = c.pts[whole], b = c.pts[whole + 1];
                    ctx.lineTo(a.x + (b.x - a.x) * frac, a.y + (b.y - a.y) * frac);
                }
            };
            // dark split in the ground
            ctx.globalCompositeOperation = 'source-over';
            ctx.globalAlpha = 0.78 * fade;
            ctx.strokeStyle = '#1a0f08';
            ctx.lineWidth = c.width + 1.5;
            trace();
            ctx.stroke();
            // molten thunder glow inside the fissure
            ctx.globalCompositeOperation = 'lighter';
            const pulse = 0.75 + Math.sin((c.age + c.width) * 26) * 0.25;
            ctx.globalAlpha = 0.55 * fade * pulse;
            ctx.strokeStyle = '#fbbf24';
            ctx.lineWidth = c.width * 1.6;
            trace();
            ctx.stroke();
            ctx.globalAlpha = 0.95 * fade;
            ctx.strokeStyle = '#fffbeb';
            ctx.lineWidth = Math.max(1, c.width * 0.32);
            trace();
            ctx.stroke();
        }
        ctx.restore();
    }
    _drawQuakeRings(ctx) {
        if (!this.quakeRings || this.quakeRings.length === 0) return;
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        for (const q of this.quakeRings) {
            if (q.delay > 0) continue;
            const p = clamp(1 - q.life / q.maxLife, 0, 1);
            const r = q.maxR * easeOutCubic(p);
            const ryk = q.ry || 0.34;
            const fade = 1 - p;
            const band = Math.max(2, q.width * 2.2);
            // Soft dusty floor band
            ctx.globalAlpha = (q.fillA ?? 0.28) * fade;
            ctx.fillStyle = q.color;
            ctx.beginPath();
            ctx.ellipse(q.x, q.y, r, r * ryk, 0, 0, Math.PI * 2);
            ctx.ellipse(q.x, q.y, Math.max(0, r - band), Math.max(0, (r - band) * ryk), 0, 0, Math.PI * 2, true);
            ctx.fill('evenodd');
            // Bright leading edge
            ctx.globalAlpha = 0.95 * fade;
            ctx.strokeStyle = q.color;
            ctx.lineWidth = Math.max(0.8, q.width * (0.35 + 0.65 * fade));
            ctx.beginPath();
            ctx.ellipse(q.x, q.y, r, r * ryk, 0, 0, Math.PI * 2);
            ctx.stroke();
        }
        ctx.restore();
    }
    _drawQuakeRingsLegacy(ctx) {
        if (!this.quakeRings || this.quakeRings.length === 0) return;
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        for (const q of this.quakeRings) {
            if (q.delay > 0) continue;
            const p = clamp(1 - q.life / q.maxLife, 0, 1);
            const r = q.maxR * easeOutCubic(p);
            const fade = 1 - p;
            // Soft dusty floor band
            ctx.globalAlpha = 0.28 * fade;
            ctx.fillStyle = q.color;
            ctx.beginPath();
            ctx.ellipse(q.x, q.y, r, r * 0.34, 0, 0, Math.PI * 2);
            ctx.ellipse(q.x, q.y, Math.max(0, r - q.width * 2.2), Math.max(0, (r - q.width * 2.2) * 0.34), 0, 0, Math.PI * 2, true);
            ctx.fill('evenodd');
            // Bright leading edge
            ctx.globalAlpha = 0.9 * fade;
            ctx.strokeStyle = q.color;
            ctx.lineWidth = Math.max(0.8, q.width * fade);
            ctx.beginPath();
            ctx.ellipse(q.x, q.y, r, r * 0.34, 0, 0, Math.PI * 2);
            ctx.stroke();
        }
        ctx.restore();
    }
    _drawGroundArcs(ctx) {
        if (!this.groundArcs || this.groundArcs.length === 0) return;
        ctx.save();
        ctx.globalCompositeOperation = 'lighter';
        ctx.lineCap = 'round';
        ctx.lineJoin = 'round';
        for (const a of this.groundArcs) {
            if (!a.pts) continue;
            const fade = clamp(a.life / a.maxLife, 0, 1);
            const flick = 0.65 + Math.random() * 0.35;
            ctx.globalAlpha = 0.45 * fade * flick;
            ctx.strokeStyle = a.color;
            ctx.lineWidth = 4.6;
            ctx.beginPath();
            ctx.moveTo(a.pts[0].x, a.pts[0].y);
            for (let i = 1; i < a.pts.length; i++) ctx.lineTo(a.pts[i].x, a.pts[i].y);
            ctx.stroke();
            ctx.globalAlpha = 0.95 * fade * flick;
            ctx.strokeStyle = '#fffbeb';
            ctx.lineWidth = 1.5;
            ctx.stroke();
        }
        ctx.restore();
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

        // 3. True transparent PNG cutout bust floating cleanly over the sky (preserve aspect ratio, smooth continuous zoom, 0 shake!)
        const cutinImg = this.assetLoader.getSkillCutinImage(s.assetKey)
            || this.assetLoader.getHeroImage(s.assetKey);
        if (cutinImg) {
            const iw = cutinImg.naturalWidth || cutinImg.width || size;
            const ih = cutinImg.naturalHeight || cutinImg.height || size;
            const ar = iw / Math.max(1, ih);
            const drawW = ar > 1.15 ? size * 1.32 : size;
            const drawH = ar > 1.15 ? drawW / ar : size;
            ctx.save();
            ctx.translate(cx, cy);
            ctx.scale(sideSign * gentleScale, gentleScale);
            ctx.shadowColor = s.assetKey === 'div_tohka'
                ? 'rgba(56, 189, 248, 0.48)'
                : (s.assetKey === 'div_thor' ? 'rgba(250, 204, 21, 0.58)' : 'rgba(250, 204, 21, 0.50)');
            ctx.shadowBlur = 14;
            ctx.drawImage(cutinImg, -drawW * 0.5, -drawH * 0.5, drawW, drawH);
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
}
