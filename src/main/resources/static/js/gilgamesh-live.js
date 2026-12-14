// ============================================================================
// GILGAMESH 60 FPS SILKY IDLE RENDERER (Pure original div_gilgamesh.png art!)
// - Zero added VFX, zero altered poses, zero size change
// - Exact original div_gilgamesh.png crossed-arms stance at 100% original scale
// - Continuous 60 FPS traveling-wave red waist sashes + subtle breathing/head sway
//   + smooth 60 FPS natural eyelid blink (feet 100% locked to floor)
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

function decomposeGilgameshIdle(baseImg) {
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

    const headCanvas = makeCanvas(W, H);
    const torsoCanvas = makeCanvas(W, H);
    const lowerCanvas = makeCanvas(W, H);
    const leftSashCanvas = makeCanvas(W, H);
    const rightSashCanvas = makeCanvas(W, H);
    const centerFlapCanvas = makeCanvas(W, H);

    const headData = headCanvas.getContext('2d').createImageData(W, H);
    const torsoData = torsoCanvas.getContext('2d').createImageData(W, H);
    const lowerData = lowerCanvas.getContext('2d').createImageData(W, H);
    const leftSashData = leftSashCanvas.getContext('2d').createImageData(W, H);
    const rightSashData = rightSashCanvas.getContext('2d').createImageData(W, H);
    const centerFlapData = centerFlapCanvas.getContext('2d').createImageData(W, H);

    const hd = headData.data;
    const td = torsoData.data;
    const ld = lowerData.data;
    const lsd = leftSashData.data;
    const rsd = rightSashData.data;
    const cfd = centerFlapData.data;

    const copyPx = (dst, idx, alphaMul = 1) => {
        const a = Math.round(sd[idx + 3] * alphaMul);
        if (a <= 0) return;
        dst[idx] = sd[idx];
        dst[idx + 1] = sd[idx + 1];
        dst[idx + 2] = sd[idx + 2];
        dst[idx + 3] = a;
    };

    for (let y = 0; y < H; y++) {
        const leftLegEdge = y < 186 ? 114 : (114 - (y - 186) * 0.88);
        const rightLegEdge = y < 186 ? 156 : (156 + (y - 186) * 0.68);
        for (let x = 0; x < W; x++) {
            const idx = (y * W + x) * 4;
            if (sd[idx + 3] < 8) continue;

            const r = sd[idx];
            const g = sd[idx + 1];
            const b = sd[idx + 2];
            const isRedCloth = r > 105 && (r - g) > 38 && (r - b) > 28;
            const localNeckY = x < 118 ? 140 : (x > 152 ? 142 : 141);

            if (y <= localNeckY + 1) {
                const headFade = y <= localNeckY - 1 ? 1 : clamp((localNeckY + 1.5 - y) / 2.5, 0, 1);
                copyPx(hd, idx, headFade);
            }
            if (y >= 164 && y <= 228 && x < leftLegEdge) {
                copyPx(lsd, idx, 1);
                continue;
            }
            if (y >= 184 && y <= 224 && x > rightLegEdge) {
                copyPx(rsd, idx, 1);
                continue;
            }
            if (y >= 198 && y <= 221 && x >= 126 && x <= 148 && isRedCloth) {
                copyPx(cfd, idx, 1);
                continue;
            }
            if (y >= localNeckY - 2 && y <= 174) {
                const topFade = y >= localNeckY ? 1 : clamp((y - (localNeckY - 3)) / 3, 0, 1);
                const botFade = y <= 171 ? 1 : clamp((174.5 - y) / 3.5, 0, 1);
                copyPx(td, idx, topFade * botFade);
            }
            if (y >= 170) {
                const topFade = y >= 173 ? 1 : clamp((y - 169.5) / 3.5, 0, 1);
                copyPx(ld, idx, topFade);
            }
        }
    }

    headCanvas.getContext('2d').putImageData(headData, 0, 0);
    torsoCanvas.getContext('2d').putImageData(torsoData, 0, 0);
    lowerCanvas.getContext('2d').putImageData(lowerData, 0, 0);
    leftSashCanvas.getContext('2d').putImageData(leftSashData, 0, 0);
    rightSashCanvas.getContext('2d').putImageData(rightSashData, 0, 0);
    centerFlapCanvas.getContext('2d').putImageData(centerFlapData, 0, 0);

    const bundle = {
        W, H,
        head: headCanvas,
        torso: torsoCanvas,
        lower: lowerCanvas,
        leftSash: leftSashCanvas,
        rightSash: rightSashCanvas,
        centerFlap: centerFlapCanvas
    };
    layerCache.set(baseImg, bundle);
    return bundle;
}

function drawWavingCloth(ctx, clothCanvas, rootX, minX, maxX, minY, maxY, timeSec, phaseSeed, dirSign) {
    const sliceW = 3;
    const spanX = Math.max(1, Math.abs(maxX - minX));
    const h = maxY - minY;
    if (h <= 0) return;

    for (let sx = minX; sx < maxX; sx += sliceW) {
        const sw = Math.min(sliceW, maxX - sx);
        const cx = sx + sw * 0.5;
        const u = clamp(Math.abs(cx - rootX) / spanX, 0, 1);
        const flex = Math.pow(u, 1.32);

        const w1 = Math.sin(u * 3.5 - timeSec * 4.0 + phaseSeed);
        const w2 = Math.sin(u * 6.4 - timeSec * 6.5 + phaseSeed * 1.7) * 0.38;
        const waveY = (w1 + w2) * 4.8 * flex;
        const waveX = Math.cos(u * 2.6 - timeSec * 3.5 + phaseSeed) * 1.5 * flex * dirSign;

        ctx.drawImage(
            clothCanvas,
            sx, minY, sw + 0.6, h,
            sx + waveX, minY + waveY, sw + 0.6, h
        );
    }
}

function drawSmoothBlink(ctx, timeSec, phaseSeed) {
    const period = 3.85;
    const cycle = ((timeSec + phaseSeed * 0.61) % period + period) % period;
    let blink = 0;
    if (cycle > 3.56 && cycle < 3.76) {
        const u = (cycle - 3.56) / 0.20;
        blink = u < 0.46 ? smoothstep(u / 0.46) : smoothstep((1 - u) / 0.54);
    }
    if (blink <= 0.02) return;

    ctx.save();
    const skinCol = '#fee0c1';
    const lashCol = '#2a1814';
    const drawLid = (x1, x2, yTop, yBot) => {
        const curY = lerp(yTop, yBot, blink);
        const midX = (x1 + x2) * 0.5;
        ctx.fillStyle = skinCol;
        ctx.beginPath();
        ctx.moveTo(x1 - 0.5, yTop - 0.5);
        ctx.lineTo(x2 + 0.5, yTop - 0.5);
        ctx.lineTo(x2 + 0.5, curY);
        ctx.quadraticCurveTo(midX, curY + 1.8 * blink, x1 - 0.5, curY);
        ctx.closePath();
        ctx.fill();

        ctx.strokeStyle = lashCol;
        ctx.lineWidth = 1.85;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(x1, curY - 0.4);
        ctx.quadraticCurveTo(midX, curY + 1.6 * blink, x2, curY - 0.2);
        ctx.stroke();
    };
    drawLid(121.5, 138.0, 114.2, 121.8);
    drawLid(150.2, 161.5, 118.0, 124.2);
    ctx.restore();
}

export function drawGilgameshLive(ctx, baseImg, timeSec, phaseSeed, drawX, drawY, drawW, drawH) {
    if (!baseImg || !(baseImg.naturalWidth || baseImg.width)) return;

    const layers = decomposeGilgameshIdle(baseImg);
    const sx = drawW / layers.W;
    const sy = drawH / layers.H;

    const breath = Math.sin(timeSec * 2.4 + phaseSeed);
    const headLag = Math.sin(timeSec * 2.4 + phaseSeed - 0.50);
    const torsoY = -breath * 1.1;
    const torsoRot = breath * 0.011;
    const headRot = headLag * 0.020;

    ctx.save();
    ctx.translate(drawX, drawY);
    ctx.scale(sx, sy);

    // 1. Flowing red waist sashes (60 FPS silky wave mesh)
    drawWavingCloth(ctx, layers.leftSash, 115, 50, 116, 162, 230, timeSec, phaseSeed, -1);
    drawWavingCloth(ctx, layers.rightSash, 150, 148, 195, 182, 226, timeSec, phaseSeed + 1.4, 1);

    // 2. Lower body 100% anchored to floor + subtle center flap flutter
    ctx.drawImage(layers.lower, 0, 0);
    const flapSway = Math.sin(timeSec * 3.6 + phaseSeed + 0.7) * 2.0;
    ctx.save();
    ctx.translate(136, 198);
    ctx.rotate(flapSway * 0.035);
    ctx.translate(-136, -198);
    ctx.drawImage(layers.centerFlap, 0, 0);
    ctx.restore();

    // 3. Exact original crossed-arms torso + head + smooth 60 FPS blink
    ctx.save();
    ctx.translate(134, 173 + torsoY);
    ctx.rotate(torsoRot);
    ctx.translate(-134, -173);

    ctx.drawImage(layers.torso, 0, 0);

    ctx.save();
    ctx.translate(135, 141 - breath * 0.25);
    ctx.rotate(headRot);
    ctx.translate(-135, -141);

    // Rock-solid face + subtle 60 FPS hair crown breeze
    ctx.drawImage(layers.head, 0, 90, 256, 56, 0, 90, 256, 56);
    const hairShear = Math.sin(timeSec * 3.0 + phaseSeed + 0.9) * 0.016;
    ctx.save();
    ctx.translate(134, 91);
    ctx.transform(1, 0, hairShear, 1, 0, 0);
    ctx.translate(-134, -91);
    ctx.drawImage(layers.head, 0, 54, 256, 39, 0, 54, 256, 39);
    ctx.restore();

    drawSmoothBlink(ctx, timeSec, phaseSeed);
    ctx.restore();

    ctx.restore();
    ctx.restore();
}
