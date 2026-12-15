// 60 FPS Live2D-style Silky Idle Animator (Zero body shake + continuous hair/cape breeze + natural eye blink)
import { drawGilgameshLive } from './gilgamesh-live.js?v=hvbv120';
import { drawTohkaLive } from './tohka-live.js?v=hvbv123';
import { drawLyraLive } from './lyra-live.js?v=aa1';
import { drawThorLive } from './thor-live.js?v=hvbv145';

const metricsCache = new WeakMap();
const activeRafs = new WeakMap();

function clamp(v, min, max) {
    return Math.max(min, Math.min(max, v));
}

function measureFrame0(sheet) {
    const cached = metricsCache.get(sheet);
    if (cached) return cached;

    const totalW = sheet.naturalWidth || sheet.width || 0;
    const totalH = sheet.naturalHeight || sheet.height || 0;
    const frameCount = totalH > 0 ? Math.max(1, Math.round(totalW / totalH)) : 1;
    const fw = totalW / frameCount;
    const fh = totalH;

    let fallback = {
        fw, fh, frameCount,
        minX: Math.round(fw * 0.16),
        maxX: Math.round(fw * 0.84),
        minY: Math.round(fh * 0.14),
        maxY: Math.round(fh * 0.96),
        coreCx: Math.round(fw * 0.50),
        bodyH: Math.round(fh * 0.78)
    };

    try {
        const c = document.createElement('canvas');
        c.width = Math.round(fw);
        c.height = Math.round(fh);
        const g = c.getContext('2d', { willReadFrequently: true });
        g.drawImage(sheet, 0, 0, fw, fh, 0, 0, c.width, c.height);
        const data = g.getImageData(0, 0, c.width, c.height).data;
        const w = c.width;
        const h = c.height;

        let minX = w, minY = h, maxX = -1, maxY = -1;
        for (let y = 0; y < h; y++) {
            for (let x = 0; x < w; x++) {
                if (data[(y * w + x) * 4 + 3] > 36) {
                    if (x < minX) minX = x;
                    if (x > maxX) maxX = x;
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }
        if (maxX > minX && maxY > minY) {
            const bodyH = maxY - minY + 1;
            // Measure horizontal center of head/torso/boot spine (central vertical band)
            const bootTop = maxY - Math.max(8, Math.round(bodyH * 0.24));
            let sumX = 0, cnt = 0;
            for (let y = bootTop; y <= maxY; y++) {
                for (let x = minX; x <= maxX; x++) {
                    if (data[(y * w + x) * 4 + 3] > 80) {
                        sumX += x;
                        cnt++;
                    }
                }
            }
            const coreCx = cnt > 0 ? Math.round(sumX / cnt) : Math.round((minX + maxX) / 2);
            fallback = { fw, fh, frameCount, minX, maxX, minY, maxY, coreCx, bodyH };
        }
    } catch {
        // Use fallback metrics safely
    }

    metricsCache.set(sheet, fallback);
    return fallback;
}

const SMOOTH20_HERO_KEYS = new Set(['div_gilgamesh', 'div_tohka']);

function smoothstep01(t) {
    const c = clamp(t, 0, 1);
    return c * c * (3 - 2 * c);
}

/**
 * Draws a 100% body-locked, silky 60 FPS animated idle chibi sprite:
 * - For smooth20 heroes (Gilgamesh & Tohka), runs a continuous 20-phase multi-harmonic
 *   silky cloth/hair ribbon mesh (sliceW=2), continuous bottom-anchored breathing micro-curve,
 *   and cross-faded multi-stage natural eye blinking (0px snap, 0px body/foot shake).
 * - Other heroes keep the lightweight 60 FPS silky idle curve.
 */
export function drawSilkyIdle(ctx, idleSheet, timeSec, phaseOffset, drawX, drawY, drawW, drawH, opts = null) {
    if (!idleSheet) return;
    const sheetSrc = String(idleSheet.currentSrc || idleSheet.src || '');
    if ((opts && opts.assetKey === 'div_gilgamesh') || sheetSrc.includes('div_gilgamesh')) {
        drawGilgameshLive(ctx, idleSheet, timeSec, phaseOffset || 0, drawX, drawY, drawW, drawH, null);
        return;
    }
    if ((opts && opts.assetKey === 'mag_lyra') || sheetSrc.includes('mag_lyra_idle_20f')) {
        drawLyraLive(ctx, idleSheet, timeSec, phaseOffset || 0, drawX, drawY, drawW, drawH);
        return;
    }
    if ((opts && opts.assetKey === 'div_tohka') || sheetSrc.includes('div_tohka')) {
        drawTohkaLive(ctx, (opts && opts.baseSprite) || idleSheet, timeSec, phaseOffset || 0, drawX, drawY, drawW, drawH);
        return;
    }
    if ((opts && opts.assetKey === 'div_thor') || sheetSrc.includes('div_thor')) {
        drawThorLive(ctx, idleSheet, timeSec, phaseOffset || 0, drawX, drawY, drawW, drawH);
        return;
    }
    const m = measureFrame0(idleSheet);
    const { fw, fh, frameCount, minX, maxX, minY, maxY, coreCx, bodyH } = m;
    if (fw <= 0 || fh <= 0) return;

    // Real 20-frame continuous idle sheets (Gilgamesh & Tohka 20f):
    // Play crisp sequential frames directly (zero double-exposure ghosting!)
    if (frameCount >= 16) {
        const fps = 12.5;
        const pos = (((timeSec * fps + phaseOffset * 3.1) % frameCount) + frameCount) % frameCount;
        const f0 = Math.floor(pos) % frameCount;
        ctx.drawImage(idleSheet, f0 * fw, 0, fw, fh, drawX, drawY, drawW, drawH);
        return;
    }

    const isSmooth20 = Boolean(opts && (opts.smooth20 || SMOOTH20_HERO_KEYS.has(opts.assetKey)));
    const sxScale = drawW / fw;
    const syScale = drawH / fh;

    // Define locked core column (head + face + torso + crossed arms + legs) and locked boot floor
    const coreHalfW = Math.max(26, Math.round(bodyH * (isSmooth20 ? 0.165 : 0.175)));
    const coreLeft = clamp(coreCx - coreHalfW, 0, fw);
    const coreRight = clamp(coreCx + coreHalfW + 6, coreLeft + 8, fw);
    const footLockY = clamp(maxY - Math.max(16, Math.round(bodyH * 0.11)), minY + 10, fh);
    const rightTailTopY = clamp(minY + Math.round(bodyH * 0.44), 0, footLockY);

    // 20-frame continuous cycle (mapped smoothly to [0..2*PI] so all 20 phases loop seamlessly at 60 FPS)
    const cycle20 = ((timeSec * 0.48 + phaseOffset * 0.19) % 1) * 20;
    const theta20 = (cycle20 / 20) * Math.PI * 2;
    const waveTime = isSmooth20 ? theta20 : (timeSec * 2.55 + phaseOffset);
    const upperBreathY = isSmooth20 ? (-Math.sin(theta20) * 0.65) : 0;

    // 1. Draw the rock-solid central body/head/torso/legs core (0px shake; smooth20 adds sub-pixel breathing lift on upper torso)
    const coreW = coreRight - coreLeft;
    if (isSmooth20) {
        const waistY = clamp(minY + Math.round(bodyH * 0.62), minY + 12, footLockY);
        // Upper core (head + shoulders + chest) with silky sub-pixel 20-phase breath
        ctx.drawImage(
            idleSheet,
            coreLeft, 0, coreW, waistY + 2,
            drawX + coreLeft * sxScale, drawY + upperBreathY * syScale, coreW * sxScale, (waistY + 2) * syScale
        );
        // Lower core (hips + legs + boots) 100% locked to ground
        const lowerH = fh - waistY;
        if (lowerH > 0) {
            ctx.drawImage(
                idleSheet,
                coreLeft, waistY, coreW, lowerH,
                drawX + coreLeft * sxScale, drawY + waistY * syScale, coreW * sxScale, lowerH * syScale
            );
        }
    } else {
        ctx.drawImage(
            idleSheet,
            coreLeft, 0, coreW, fh,
            drawX + coreLeft * sxScale, drawY, coreW * sxScale, drawH
        );
    }

    // 2. Draw locked boots / lower floor strip across full width so feet stay 100% nailed to ground
    const bootH = fh - footLockY;
    if (bootH > 0) {
        if (coreLeft > 0) {
            ctx.drawImage(
                idleSheet,
                0, footLockY, coreLeft, bootH,
                drawX, drawY + footLockY * syScale, coreLeft * sxScale, bootH * syScale
            );
        }
        if (coreRight < fw) {
            const rw = fw - coreRight;
            ctx.drawImage(
                idleSheet,
                coreRight, footLockY, rw, bootH,
                drawX + coreRight * sxScale, drawY + footLockY * syScale, rw * sxScale, bootH * syScale
            );
        }
    }

    // 3. Draw upper-right static zone (forehead / front hand / weapon) smoothly coupled to upperBreathY
    if (coreRight < fw && rightTailTopY > 0) {
        const rw = fw - coreRight;
        ctx.drawImage(
            idleSheet,
            coreRight, 0, rw, rightTailTopY,
            drawX + coreRight * sxScale, drawY + upperBreathY * syScale, rw * sxScale, rightTailTopY * syScale
        );
    }

    // 4. Silky continuous traveling breeze wave on LEFT trailing hair / cape / waist sash (x < coreLeft)
    const sliceW = isSmooth20 ? 2 : 3;
    const leftSpan = Math.max(1, coreLeft - Math.max(0, minX));
    for (let x = Math.max(0, minX - 2); x < coreLeft; x += sliceW) {
        const sw = Math.min(sliceW, coreLeft - x);
        if (sw <= 0) continue;
        const distOut = coreLeft - (x + sw * 0.5);
        const norm = clamp(distOut / Math.max(24, leftSpan), 0, 1);
        const env = norm * norm;
        const phase = waveTime - distOut * (isSmooth20 ? 0.062 : 0.055);
        const offY = isSmooth20
            ? (Math.sin(phase) * 3.8 + Math.sin(phase * 2.0 + 0.7) * 1.15) * env + upperBreathY * (1 - env * 0.6)
            : Math.sin(phase) * 4.4 * env;
        const offX = isSmooth20
            ? (Math.cos(phase) * 1.55 + Math.cos(phase * 2.0) * 0.45) * env
            : Math.cos(phase * 0.85) * 1.4 * env;
        ctx.drawImage(
            idleSheet,
            x, 0, sw + 0.75, footLockY,
            drawX + (x + offX) * sxScale,
            drawY + offY * syScale,
            (sw + 0.75) * sxScale,
            footLockY * syScale
        );
    }

    // 5. Silky gentle breeze wave on lower-RIGHT trailing sash/cloak tail
    const rightSpan = Math.max(1, Math.min(fw, maxX) - coreRight);
    const tailH = footLockY - rightTailTopY;
    if (tailH > 4 && coreRight < maxX) {
        for (let x = coreRight; x < Math.min(fw, maxX + 2); x += sliceW) {
            const sw = Math.min(sliceW, fw - x);
            if (sw <= 0) continue;
            const distOut = (x + sw * 0.5) - coreRight;
            const norm = clamp(distOut / Math.max(20, rightSpan), 0, 1);
            const env = norm * norm;
            const phase = waveTime - 0.65 - distOut * (isSmooth20 ? 0.065 : 0.06);
            const offY = isSmooth20
                ? (Math.sin(phase) * 2.9 + Math.sin(phase * 2.0 - 0.5) * 0.85) * env
                : Math.sin(phase) * 3.2 * env;
            const offX = isSmooth20
                ? Math.cos(phase) * 1.1 * env
                : Math.cos(phase * 0.85) * 1.0 * env;
            ctx.drawImage(
                idleSheet,
                x, rightTailTopY, sw + 0.75, tailH,
                drawX + (x + offX) * sxScale,
                drawY + (rightTailTopY + offY) * syScale,
                (sw + 0.75) * sxScale,
                tailH * syScale
            );
        }
    }

    // 6. Natural anime eye blink ONLY inside the eye-socket band
    if (frameCount >= 6) {
        const blinkPeriod = 3.7 + (Math.abs(Math.sin(phaseOffset * 3.1)) * 0.9);
        const bt = (timeSec + phaseOffset * 1.7) % blinkPeriod;
        const blinkDur = isSmooth20 ? 0.28 : 0.22;
        if (bt < blinkDur) {
            const eyeX = clamp(coreCx - Math.round(bodyH * 0.14), 0, fw - 12);
            const eyeW = clamp(Math.round(bodyH * 0.34), 12, fw - eyeX);
            const eyeY = clamp(minY + Math.round(bodyH * 0.16), 0, fh - 12);
            const eyeH = clamp(Math.round(bodyH * 0.28), 12, fh - eyeY);
            const dstX = drawX + eyeX * sxScale;
            const dstY = drawY + (eyeY + upperBreathY) * syScale;
            const dstW = eyeW * sxScale;
            const dstH = eyeH * syScale;

            if (isSmooth20) {
                // Smooth 6-stage alpha cross-faded eyelid blink (0 -> 2 -> 3 -> 4 -> 0)
                const p = bt / blinkDur;
                const drawEyeFrame = (fr, alpha) => {
                    if (alpha <= 0.02) return;
                    ctx.save();
                    ctx.globalAlpha *= clamp(alpha, 0, 1);
                    ctx.drawImage(idleSheet, fr * fw + eyeX, eyeY, eyeW, eyeH, dstX, dstY, dstW, dstH);
                    ctx.restore();
                };
                if (p < 0.24) {
                    drawEyeFrame(2, smoothstep01(p / 0.24));
                } else if (p < 0.44) {
                    const k = smoothstep01((p - 0.24) / 0.20);
                    drawEyeFrame(2, 1 - k * 0.4);
                    drawEyeFrame(3, k);
                } else if (p < 0.64) {
                    drawEyeFrame(3, 1);
                } else if (p < 0.84) {
                    const k = smoothstep01((p - 0.64) / 0.20);
                    drawEyeFrame(3, 1 - k);
                    drawEyeFrame(4, k);
                } else {
                    drawEyeFrame(4, 1 - smoothstep01((p - 0.84) / 0.16));
                }
            } else {
                const blinkFrame = bt < 0.055 ? 2 : (bt < 0.165 ? 3 : 4);
                ctx.drawImage(idleSheet, blinkFrame * fw + eyeX, eyeY, eyeW, eyeH, dstX, dstY, dstW, dstH);
            }
        }
    }
}

/**
 * Draws a fluid, sub-frame interpolated action pose between Key Pose A and Key Pose B
 * with continuous alpha cross-morph, directional motion-lead micro-offset, and dynamic
 * trailing hair/cape wind ribbon deformation so action transitions never snap.
 */
export function drawSmoothInterpolatedPose(
    ctx,
    frameA,
    frameB,
    blendT,
    drawX,
    drawY,
    drawW,
    drawH,
    windTime = 0,
    windAmp = 1.0,
    motionDir = 0
) {
    if (!frameA && !frameB) return;
    const t = smoothstep01(blendT);
    const samePose = !frameB || !frameA || (
        frameA.img === frameB.img && frameA.sx === frameB.sx && frameA.sy === frameB.sy
    );

    const drawSingleWithWind = (spec, ox, oy, alpha) => {
        if (!spec || !spec.img || alpha <= 0.01) return;
        ctx.save();
        ctx.globalAlpha *= clamp(alpha, 0, 1);
        if (windAmp > 0.08) {
            // Subtle continuous wind-ripple on the trailing 32% left cape/hair zone during skill cast
            const trailFrac = 0.34;
            const splitSrc = Math.round(spec.sw * trailFrac);
            const splitDst = drawW * trailFrac;
            // Solid main body (right 66%)
            ctx.drawImage(
                spec.img,
                spec.sx + splitSrc, spec.sy, spec.sw - splitSrc, spec.sh,
                drawX + ox + splitDst, drawY + oy, drawW - splitDst, drawH
            );
            // Flowing trailing cape/hair strips (left 34%)
            const strips = 6;
            const stripSrcW = splitSrc / strips;
            const stripDstW = splitDst / strips;
            for (let i = 0; i < strips; i++) {
                const norm = 1 - (i + 0.5) / strips; // 0 near body seam -> 1 at outer tip
                const env = norm * norm;
                const phase = windTime * 4.4 - norm * 2.2;
                const dy = Math.sin(phase) * 3.6 * windAmp * env;
                const dx = Math.cos(phase * 0.9) * 1.4 * windAmp * env;
                ctx.drawImage(
                    spec.img,
                    spec.sx + i * stripSrcW, spec.sy, stripSrcW + 0.8, spec.sh,
                    drawX + ox + i * stripDstW + dx, drawY + oy + dy, stripDstW + 0.8, drawH
                );
            }
        } else {
            ctx.drawImage(
                spec.img,
                spec.sx, spec.sy, spec.sw, spec.sh,
                drawX + ox, drawY + oy, drawW, drawH
            );
        }
        ctx.restore();
    };

    if (samePose || t <= 0.015) {
        drawSingleWithWind(frameA || frameB, 0, 0, 1);
        return;
    }
    if (t >= 0.985) {
        drawSingleWithWind(frameB, 0, 0, 1);
        return;
    }

    // Continuous sub-frame cross-morph with subtle directional lead so limb arcs feel unbroken
    const lead = Math.sin(t * Math.PI) * 2.2 * (motionDir || 0);
    // Keep perceived opacity solid across the midpoint (sqrt curve avoids mid-fade ghostliness)
    const alphaA = Math.sqrt(1 - t);
    const alphaB = Math.sqrt(t);
    drawSingleWithWind(frameA, -lead * 0.45, 0, alphaA);
    drawSingleWithWind(frameB, lead * 0.55, 0, alphaB);
}

/**
 * Mounts a crisp HiDPI 60 FPS silky idle animation loop onto a Hero Detail / Codex / Formation Chibi canvas.
 * Automatically stops itself as soon as the canvas is removed from the DOM.
 */
export function mountHeroDetailIdleCanvas(canvasEl, idleSheet, fallbackImg, phaseOffset = 0.3, logicalSize = 270) {
    if (!canvasEl) return;
    const prevRaf = activeRafs.get(canvasEl);
    if (prevRaf) cancelAnimationFrame(prevRaf);

    const dpr = Math.min(2, window.devicePixelRatio || 1);
    canvasEl.width = Math.round(logicalSize * dpr);
    canvasEl.height = Math.round(logicalSize * dpr);

    const ctx = canvasEl.getContext('2d');
    if (!ctx) return;

    const assetKey = canvasEl.dataset?.idleKey || '';
    const idleOpts = SMOOTH20_HERO_KEYS.has(assetKey) ? { smooth20: true, assetKey } : null;

    const tick = (nowMs) => {
        if (!canvasEl.isConnected) {
            activeRafs.delete(canvasEl);
            return;
        }
        if (canvasEl.offsetWidth > 0 && canvasEl.offsetHeight > 0) {
            ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
            ctx.clearRect(0, 0, logicalSize, logicalSize);
            if (idleSheet) {
                drawSilkyIdle(ctx, idleSheet, nowMs / 1000, phaseOffset, 0, 0, logicalSize, logicalSize, idleOpts);
            } else if (fallbackImg) {
                ctx.drawImage(fallbackImg, 0, 0, logicalSize, logicalSize);
            }
        }
        const id = requestAnimationFrame(tick);
        activeRafs.set(canvasEl, id);
    };

    const id = requestAnimationFrame(tick);
    activeRafs.set(canvasEl, id);
}
