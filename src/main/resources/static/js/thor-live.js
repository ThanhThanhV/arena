// ============================================================================
// THOR 60 FPS LIVE IDLE (same technique as gilgamesh-live.js)
// - Decomposes the crisp div_thor.png into layers ONCE (cached):
//     static body (incl. full Mjölnir — never clipped), back-hair tips, left/right skirt wings
// - Each layer is drawn whole with a smooth sub-degree pivot rotation (no 2px slicing => no blur, no seams)
// - Gentle breathing anchored at the boots (feet never move) + slow head-free hammer bob
// ============================================================================

const layerCache = new WeakMap();

function makeCanvas(w, h) {
    const c = document.createElement('canvas');
    c.width = w;
    c.height = h;
    return c;
}

function decomposeThor(img) {
    const hit = layerCache.get(img);
    if (hit) return hit;

    const W = 256;
    const H = 256;
    const src = makeCanvas(W, H);
    const sctx = src.getContext('2d', { willReadFrequently: true });
    const nw = img.naturalWidth || img.width || W;
    const nh = img.naturalHeight || img.height || H;
    const srcW = nh > 0 && nw > nh * 1.5 ? nh : nw; // first frame of a horizontal strip
    sctx.drawImage(img, 0, 0, srcW, nh, 0, 0, W, H);
    const sd = sctx.getImageData(0, 0, W, H);
    const d = sd.data;

    // Measure alpha bbox to place layer zones relative to the real silhouette
    let minX = W, maxX = -1, minY = H, maxY = -1;
    for (let y = 0; y < H; y++) {
        for (let x = 0; x < W; x++) {
            if (d[(y * W + x) * 4 + 3] > 40) {
                if (x < minX) minX = x;
                if (x > maxX) maxX = x;
                if (y < minY) minY = y;
                if (y > maxY) maxY = y;
            }
        }
    }
    const footY = maxY;

    const mk = () => {
        const c = makeCanvas(W, H);
        return { c, ctx: c.getContext('2d'), data: c.getContext('2d').createImageData(W, H) };
    };
    const hair = mk();
    const skirtL = mk();
    const skirtR = mk();
    const body = mk();

    // Zones (normalized against the 256 cell, tuned on div_thor.png)
    const hairZone = { x1: 0, x2: 126, y1: 112, y2: 196 };
    const skirtZoneY1 = 184;
    const skirtZoneY2 = Math.min(H, footY - 18);
    const skirtLX2 = 110;
    const skirtRX1 = 186;

    for (let y = 0; y < H; y++) {
        for (let x = 0; x < W; x++) {
            const i = (y * W + x) * 4;
            const a = d[i + 3];
            if (a < 6) continue;
            const r = d[i], g = d[i + 1], b = d[i + 2];
            const isCrimson = r > 105 && r > g * 1.55 && r > b * 1.45;
            const isLight = Math.min(r, g, b) > 150 || (r > 165 && g > 135 && b < 130);
            let target = body.data.data;
            if (isCrimson && x >= hairZone.x1 && x < hairZone.x2 && y >= hairZone.y1 && y < hairZone.y2) {
                target = hair.data.data;
            } else if (isLight && y >= skirtZoneY1 && y < skirtZoneY2 && x < skirtLX2) {
                target = skirtL.data.data;
            } else if (isLight && y >= skirtZoneY1 && y < skirtZoneY2 && x >= skirtRX1) {
                target = skirtR.data.data;
            }
            target[i] = r;
            target[i + 1] = g;
            target[i + 2] = b;
            target[i + 3] = a;
        }
    }
    for (const L of [hair, skirtL, skirtR, body]) L.ctx.putImageData(L.data, 0, 0);

    const out = {
        body: body.c,
        hair: hair.c,
        skirtL: skirtL.c,
        skirtR: skirtR.c,
        footY,
        hairPivot: { x: 126, y: 116 },
        skirtLPivot: { x: 112, y: 186 },
        skirtRPivot: { x: 184, y: 186 }
    };
    layerCache.set(img, out);
    return out;
}

function drawPivot(ctx, layer, px, py, angle, skewX) {
    ctx.save();
    ctx.translate(px, py);
    if (skewX) ctx.transform(1, 0, skewX, 1, 0, 0);
    ctx.rotate(angle);
    ctx.translate(-px, -py);
    ctx.drawImage(layer, 0, 0);
    ctx.restore();
}

export function drawThorLive(ctx, idleSheet, timeSec, phaseOffset, drawX, drawY, drawW, drawH) {
    if (!idleSheet) return;
    // Never cache an undecoded image (would freeze an empty layer set forever)
    if (!(idleSheet.naturalWidth || idleSheet.width)) return;
    let L;
    try {
        L = decomposeThor(idleSheet);
    } catch {
        const nw = idleSheet.naturalWidth || idleSheet.width;
        const nh = idleSheet.naturalHeight || idleSheet.height;
        const fw = nh > 0 && nw > nh * 1.5 ? nh : nw;
        ctx.drawImage(idleSheet, 0, 0, fw, nh, drawX, drawY, drawW, drawH);
        return;
    }
    const t = timeSec + (phaseOffset || 0) * 1.37;

    // ~2.9s breathing + slightly delayed secondary motion (follow-through)
    const breath = Math.sin(t * 2.15);
    const lag = Math.sin(t * 2.15 - 0.85);
    const wind = Math.sin(t * 1.35 + 0.6) * 0.5 + Math.sin(t * 2.9) * 0.18;

    ctx.save();
    ctx.translate(drawX, drawY);
    ctx.scale(drawW / 256, drawH / 256);
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';

    // Breathing about the boots (feet locked)
    const fy = L.footY;
    ctx.translate(128, fy);
    ctx.scale(1 - breath * 0.0035, 1 + breath * 0.0095);
    ctx.translate(-128, -fy);

    // 1. Long crimson back hair (behind body) swaying from the nape
    drawPivot(ctx, L.hair, L.hairPivot.x, L.hairPivot.y, (lag * 0.022) + wind * 0.018, lag * -0.02);

    // 2. Body + full Mjölnir (never clipped)
    ctx.drawImage(L.body, 0, 0);

    // 3. White gold-trimmed battle-skirt wings fluttering in front
    drawPivot(ctx, L.skirtL, L.skirtLPivot.x, L.skirtLPivot.y, -(lag * 0.030) - wind * 0.024, 0);
    drawPivot(ctx, L.skirtR, L.skirtRPivot.x, L.skirtRPivot.y, (lag * 0.026) + wind * 0.020, 0);

    ctx.restore();
}
