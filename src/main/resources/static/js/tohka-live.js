// ============================================================================
// TOHKA 60 FPS SILKY IDLE RENDERER (Pure original div_tohka idle art!)
// - Zero added VFX, zero altered poses, zero size change
// - Exact original Tohka standing greatsword stance at 100% original scale
// - Continuous 60 FPS traveling-wave silver-lavender long hair + blue/white cape
//   + subtle breathing/head sway + smooth 60 FPS natural amber-eye blink
//   (boots 100% anchored to floor, zero shake)
// ============================================================================

const layerCache = new WeakMap();

function clamp(v, lo, hi) {
    return v < lo ? lo : (v > hi ? hi : v);
}

function lerp(a, b, t) {
    return a + (b - a) * t;
}

function smoothstep(t) {
    const c = clamp(t, 0, 1);
    return c * c * (3 - 2 * c);
}

function makeCanvas(w, h) {
    const c = document.createElement('canvas');
    c.width = w;
    c.height = h;
    return c;
}

function decomposeTohkaIdle(baseImg) {
    const cached = layerCache.get(baseImg);
    if (cached) return cached;

    const W = 256;
    const H = 256;

    const srcCanvas = makeCanvas(W, H);
    const sCtx = srcCanvas.getContext('2d', { willReadFrequently: true });
    sCtx.clearRect(0, 0, W, H);
    const nw = baseImg.naturalWidth || baseImg.width || W;
    const nh = baseImg.naturalHeight || baseImg.height || H;
    const srcW = nh > 0 && nw > nh * 1.5 ? nh : nw;
    sCtx.drawImage(baseImg, 0, 0, srcW, nh, 0, 0, W, H);
    const sd = sCtx.getImageData(0, 0, W, H).data;

    // Clean any tiny residual green chroma-key specks near the hilt
    for (let i = 0; i < sd.length; i += 4) {
        if (sd[i + 3] > 0 && sd[i + 1] > sd[i] + 24 && sd[i + 1] > sd[i + 2] + 24) {
            sd[i + 3] = 0;
        }
    }

    const headCanvas = makeCanvas(W, H);
    const torsoCanvas = makeCanvas(W, H);
    const lowerCanvas = makeCanvas(W, H);
    const backHairCanvas = makeCanvas(W, H);
    const capeCanvas = makeCanvas(W, H);

    const headData = headCanvas.getContext('2d').createImageData(W, H);
    const torsoData = torsoCanvas.getContext('2d').createImageData(W, H);
    const lowerData = lowerCanvas.getContext('2d').createImageData(W, H);
    const backHairData = backHairCanvas.getContext('2d').createImageData(W, H);
    const capeData = capeCanvas.getContext('2d').createImageData(W, H);

    const hd = headData.data;
    const td = torsoData.data;
    const ld = lowerData.data;
    const bhd = backHairData.data;
    const cd = capeData.data;

    const copyPx = (dst, idx, alphaMul = 1) => {
        const a = Math.round(sd[idx + 3] * alphaMul);
        if (a <= 0) return;
        dst[idx] = sd[idx];
        dst[idx + 1] = sd[idx + 1];
        dst[idx + 2] = sd[idx + 2];
        dst[idx + 3] = a;
    };

    for (let y = 0; y < H; y++) {
        // Diagonal cape-top separator: hair flows above, blue/white cape flows below
        const leftLegEdge = y < 176 ? 105 : (105 - (y - 176) * 0.28);
        for (let x = 0; x < W; x++) {
            const idx = (y * W + x) * 4;
            if (sd[idx + 3] < 8) continue;

            const capeTopY = 142 + (108 - x) * 0.44;
            const hairRightEdge = y < 126 ? 103 : (103 - (y - 126) * 0.32);

            // 1. Flowing silver-lavender back hair behind left shoulder
            if (x < hairRightEdge && y >= 94 && y < capeTopY) {
                const blendEdge = clamp((hairRightEdge - x) / 3.0, 0, 1);
                copyPx(bhd, idx, blendEdge);
                if (blendEdge >= 0.99) continue;
            }

            // 2. Flowing blue/white cape behind left flank & thighs
            if (x < leftLegEdge && y >= capeTopY - 1 && y <= 216) {
                const blendEdge = clamp((leftLegEdge - x) / 3.0, 0, 1);
                copyPx(cd, idx, blendEdge);
                if (blendEdge >= 0.99) continue;
            }

            // 3. Head + crown + face (strictly left of the raised crystal greatsword at x > 162)
            const localNeckY = x < 114 ? 125 : (x > 148 ? 127 : 126);
            if (x <= 162 && y <= localNeckY + 1) {
                const headFade = y <= localNeckY - 1 ? 1 : clamp((localNeckY + 1.5 - y) / 2.5, 0, 1);
                copyPx(hd, idx, headFade);
                if (headFade >= 0.99) continue;
            }

            // 4. Torso + armored shoulders + hands + full crystal greatsword (locked together!)
            const isSwordZone = x > 152 && y < 182;
            if (isSwordZone || (y >= localNeckY - 2 && y <= 185)) {
                const topFade = isSwordZone ? 1 : (y >= localNeckY ? 1 : clamp((y - (localNeckY - 3)) / 3, 0, 1));
                const botFade = y <= 181 ? 1 : clamp((185.5 - y) / 4.5, 0, 1);
                copyPx(td, idx, topFade * botFade);
            }

            // 5. Lower armor skirt + thighs + boots (100% anchored to floor)
            if (y >= 180) {
                const topFade = y >= 184 ? 1 : clamp((y - 179.5) / 4.5, 0, 1);
                copyPx(ld, idx, topFade);
            }
        }
    }

    headCanvas.getContext('2d').putImageData(headData, 0, 0);
    torsoCanvas.getContext('2d').putImageData(torsoData, 0, 0);
    lowerCanvas.getContext('2d').putImageData(lowerData, 0, 0);
    backHairCanvas.getContext('2d').putImageData(backHairData, 0, 0);
    capeCanvas.getContext('2d').putImageData(capeData, 0, 0);

    const bundle = {
        W, H,
        head: headCanvas,
        torso: torsoCanvas,
        lower: lowerCanvas,
        backHair: backHairCanvas,
        cape: capeCanvas
    };
    layerCache.set(baseImg, bundle);
    return bundle;
}

function drawWavingRibbon(ctx, clothCanvas, rootX, minX, maxX, minY, maxY, timeSec, phaseSeed, ampY, ampX, speed) {
    const sliceW = 3;
    const spanX = Math.max(1, Math.abs(maxX - minX));
    const h = maxY - minY;
    if (h <= 0) return;

    for (let sx = minX; sx < maxX; sx += sliceW) {
        const sw = Math.min(sliceW, maxX - sx);
        const cx = sx + sw * 0.5;
        const u = clamp(Math.abs(cx - rootX) / spanX, 0, 1);
        const flex = Math.pow(u, 1.35);

        const w1 = Math.sin(u * 3.4 - timeSec * speed + phaseSeed);
        const w2 = Math.sin(u * 6.2 - timeSec * (speed * 1.62) + phaseSeed * 1.6) * 0.36;
        const waveY = (w1 + w2) * ampY * flex;
        const waveX = Math.cos(u * 2.5 - timeSec * (speed * 0.88) + phaseSeed) * ampX * flex;

        ctx.drawImage(
            clothCanvas,
            sx, minY, sw + 0.6, h,
            sx + waveX, minY + waveY, sw + 0.6, h
        );
    }
}

function drawSmoothBlink(ctx, timeSec, phaseSeed) {
    const period = 3.95;
    const cycle = ((timeSec + phaseSeed * 0.73) % period + period) % period;
    let blink = 0;
    if (cycle > 3.66 && cycle < 3.86) {
        const u = (cycle - 3.66) / 0.20;
        blink = u < 0.45 ? smoothstep(u / 0.45) : smoothstep((1 - u) / 0.55);
    }
    if (blink <= 0.02) return;

    ctx.save();
    const skinCol = '#fbe7d0';
    const lashCol = '#3b221a';
    const drawLid = (x1, x2, yTop, yBot) => {
        const curY = lerp(yTop, yBot, blink);
        const midX = (x1 + x2) * 0.5;
        ctx.fillStyle = skinCol;
        ctx.beginPath();
        ctx.moveTo(x1 - 0.5, yTop - 0.5);
        ctx.lineTo(x2 + 0.5, yTop - 0.5);
        ctx.lineTo(x2 + 0.5, curY);
        ctx.quadraticCurveTo(midX, curY + 1.6 * blink, x1 - 0.5, curY);
        ctx.closePath();
        ctx.fill();

        ctx.strokeStyle = lashCol;
        ctx.lineWidth = 1.65;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(x1, curY - 0.3);
        ctx.quadraticCurveTo(midX, curY + 1.4 * blink, x2, curY - 0.2);
        ctx.stroke();
    };
    drawLid(118.4, 132.4, 103.2, 111.8);
    drawLid(142.8, 151.8, 105.0, 113.0);
    ctx.restore();
}

export function drawTohkaLive(ctx, baseImg, timeSec, phaseSeed, drawX, drawY, drawW, drawH) {
    if (!baseImg || !(baseImg.naturalWidth || baseImg.width)) return;

    const layers = decomposeTohkaIdle(baseImg);
    const sx = drawW / layers.W;
    const sy = drawH / layers.H;

    const breath = Math.sin(timeSec * 2.35 + phaseSeed);
    const headLag = Math.sin(timeSec * 2.35 + phaseSeed - 0.48);
    const torsoY = -breath * 0.95;
    const torsoRot = breath * 0.010;
    const headRot = headLag * 0.018;

    ctx.save();
    ctx.translate(drawX, drawY);
    ctx.scale(sx, sy);

    // 1. Flowing blue & white cape behind left flank (grand silky wave)
    drawWavingRibbon(ctx, layers.cape, 106, 44, 106, 140, 218, timeSec, phaseSeed + 0.9, 4.4, -1.4, 3.6);

    // 2. Flowing silver-lavender long hair behind left shoulder (lighter, faster breeze)
    ctx.save();
    ctx.translate(106, 126 + torsoY * 0.65);
    ctx.rotate(headRot * 0.55);
    ctx.translate(-106, -126);
    drawWavingRibbon(ctx, layers.backHair, 104, 46, 104, 92, 166, timeSec, phaseSeed, 4.2, -1.5, 4.2);
    ctx.restore();

    // 3. Lower armor skirt & boots 100% anchored to floor (zero foot slide!)
    ctx.drawImage(layers.lower, 0, 0);

    // 4. Torso + arms + crystal greatsword + head + smooth 60 FPS amber-eye blink
    ctx.save();
    ctx.translate(125, 183 + torsoY);
    ctx.rotate(torsoRot);
    ctx.translate(-125, -183);

    ctx.drawImage(layers.torso, 0, 0);

    ctx.save();
    ctx.translate(126, 127 - breath * 0.22);
    ctx.rotate(headRot);
    ctx.translate(-126, -127);

    // Rock-solid face + subtle 60 FPS top crown/wing-ornament breeze
    ctx.drawImage(layers.head, 0, 92, 256, 40, 0, 92, 256, 40);
    const hairShear = Math.sin(timeSec * 2.9 + phaseSeed + 0.7) * 0.014;
    ctx.save();
    ctx.translate(126, 93);
    ctx.transform(1, 0, hairShear, 1, 0, 0);
    ctx.translate(-126, -93);
    ctx.drawImage(layers.head, 0, 60, 256, 35, 0, 60, 256, 35);
    ctx.restore();

    drawSmoothBlink(ctx, timeSec, phaseSeed);
    ctx.restore();

    ctx.restore();
    ctx.restore();
}
