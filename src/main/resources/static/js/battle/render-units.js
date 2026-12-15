// battle/render-units.js — Vẽ tướng (sprite / fallback thẻ), thanh HP/Nộ/Khiên, roundRect
// Các method trong class này được gắn vào BattleCanvasRenderer.prototype (xem cuối battle-canvas.js);
// `this` luôn là instance BattleCanvasRenderer.

import { drawSilkyIdle, drawSmoothInterpolatedPose } from '../idle-animator.js?v=hvbv145';
import { BUFF_STATUS_SET, FACTION_ICONS, HERO_BODY_SCALE_OVERRIDES, SMOOTH_MOTION_HEROES, STATUS_ICONS, clamp, easeOutCubic, smoothstep } from './shared.js';

export class BattleRenderUnitsMixin {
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

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1) * (u.castDimAlpha ?? 1);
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

        if (u.isActiveActor && u.currentHp > 0 && !u.hideCastRing) {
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
            const idleBaseSprite = u.assetKey === 'div_tohka'
                ? (this.assetLoader.getHeroSprite?.(u.assetKey) || null)
                : null;
            drawSilkyIdle(ctx, frameSpec.img, timeSec, idleSeed, drawX, -drawH + footPad, drawW, drawH,
                idleBaseSprite ? { ...idleOpts, baseSprite: idleBaseSprite } : idleOpts);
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

        const totalAlpha = u.alpha * (u.ghostAlpha ?? 1) * (u.castDimAlpha ?? 1);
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
