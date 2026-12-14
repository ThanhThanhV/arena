// ============================================================================
// LYRA 60 FPS LIVE IDLE (cùng cơ chế gilgamesh-live.js / tohka-live.js)
// - Nguồn: mag_lyra_idle_20f.png (20 khung tóc/lụa/quả cầu đã duyệt, KHÔNG nướng nhịp thở)
// - Trộn mềm giữa các khung ở 60 fps (không nhảy khung 12,5 fps)
// - Thở dưới 1 px + nghiêng thân rất nhẹ; đầu/mũ trễ nhịp; chân-ủng khóa cứng
// - Chớp mắt mềm (mắt nhắm cắt từ sprite gốc mag_lyra_idle.png khung 4)
// Tọa độ theo ô 256×256 (đo trên mag_lyra_idle khung 0). Tài liệu: docs/animation/mag_lyra/
// ============================================================================

const W = 256;
const H = 256;
const SHEET_FPS = 12.5;          // nhịp tóc/lụa/quả cầu (đúng spec 20 khung / 1,6 s)
const WAIST_Y = 182;             // trên eo: khối thân trên (thở); dưới eo: khóa
const NECK_Y = 146;              // trên cổ: khối đầu + mũ (trễ nhịp)
// Đầu trượng (trên cổ) đi theo thân, không theo đầu. Vành mũ phải chạm tới x≈170 ở y<114 → tách 2 dải.
const STAFF_SPLIT = [[0, 114, 172], [114, NECK_Y, 158]];   // [yTừ, yĐến, x bắt đầu phần trượng]
const TORSO_PIVOT = [126, WAIST_Y];
const HEAD_PIVOT = [122, NECK_Y];
const BLINK_POS = [102, 118];    // góc trên-trái ảnh mắt nhắm (36×21)
const BLINK_SRC = '/assets/sprites/mag_lyra_blink.png?v=aa1';

let frameCanvas = null;
let blinkImg = null;

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function smoothstep(t) {
    const p = clamp(t, 0, 1);
    return p * p * (3 - 2 * p);
}

function getFrameCanvas() {
    if (!frameCanvas) {
        frameCanvas = document.createElement('canvas');
        frameCanvas.width = W;
        frameCanvas.height = H;
    }
    return frameCanvas;
}

function getBlinkImg() {
    if (!blinkImg && typeof Image !== 'undefined') {
        blinkImg = new Image();
        blinkImg.src = BLINK_SRC;
    }
    return blinkImg && blinkImg.complete && blinkImg.naturalWidth ? blinkImg : null;
}

/** Trộn 2 khung kề nhau của dải 20 khung vào canvas tạm. */
function composeSheetFrame(sheet, timeSec, phaseSeed) {
    const total = Math.max(1, Math.round((sheet.naturalWidth || sheet.width) / (sheet.naturalHeight || sheet.height)));
    const fw = (sheet.naturalWidth || sheet.width) / total;
    const fh = sheet.naturalHeight || sheet.height;
    const pos = (((timeSec * SHEET_FPS + phaseSeed * 3.1) % total) + total) % total;
    const f0 = Math.floor(pos) % total;
    const f1 = (f0 + 1) % total;
    const mix = pos - Math.floor(pos);
    const c = getFrameCanvas();
    const g = c.getContext('2d');
    g.clearRect(0, 0, W, H);
    g.globalAlpha = 1;
    g.drawImage(sheet, f0 * fw, 0, fw, fh, 0, 0, W, H);
    if (mix > 0.01) {
        g.globalAlpha = mix;
        g.drawImage(sheet, f1 * fw, 0, fw, fh, 0, 0, W, H);
        g.globalAlpha = 1;
    }
    return c;
}

function blinkAmount(timeSec, phaseSeed) {
    const period = 3.7;
    const cycle = ((timeSec + phaseSeed * 0.73) % period + period) % period;
    const start = period - 0.26;
    if (cycle < start) return 0;
    const u = (cycle - start) / 0.22;
    if (u >= 1) return 0;
    return u < 0.45 ? smoothstep(u / 0.45) : smoothstep((1 - u) / 0.55);
}

function part(ctx, src, x, y, w, h) {
    ctx.drawImage(src, x, y, w, h, x, y, w, h);
}

export function drawLyraLive(ctx, sheet, timeSec, phaseSeed, drawX, drawY, drawW, drawH) {
    if (!sheet || !(sheet.naturalWidth || sheet.width)) return;
    const seed = phaseSeed || 0;
    const frame = composeSheetFrame(sheet, timeSec, seed);

    const breath = Math.sin(timeSec * 2.4 + seed);
    const headLag = Math.sin(timeSec * 2.4 + seed - 0.55);
    const torsoY = -breath * 1.0;
    const torsoRot = breath * 0.008;
    const headY = -headLag * 0.35;
    const headRot = headLag * 0.016;

    ctx.save();
    ctx.translate(drawX, drawY);
    ctx.scale(drawW / W, drawH / H);

    // 1. Dưới eo: hông, chân, ủng, vạt áo — khóa cứng (chồng 2 px lên eo để thân trên thở không hở mép)
    part(ctx, frame, 0, WAIST_Y - 2, W, H - WAIST_Y + 2);

    // 2. Thân trên: thở + nghiêng rất nhẹ quanh eo
    ctx.save();
    ctx.translate(TORSO_PIVOT[0], TORSO_PIVOT[1] + torsoY);
    ctx.rotate(torsoRot);
    ctx.translate(-TORSO_PIVOT[0], -TORSO_PIVOT[1]);
    part(ctx, frame, 0, NECK_Y - 1, W, WAIST_Y - NECK_Y + 1);      // vai, tay, ngực
    for (const [y0, y1, x0] of STAFF_SPLIT) part(ctx, frame, x0, y0, W - x0, y1 - y0);   // đầu trượng + quả cầu

    // 3. Đầu + mũ + tóc: trễ nhịp so với thân
    ctx.save();
    ctx.translate(HEAD_PIVOT[0], HEAD_PIVOT[1] + headY);
    ctx.rotate(headRot);
    ctx.translate(-HEAD_PIVOT[0], -HEAD_PIVOT[1]);
    for (const [y0, y1, x0] of STAFF_SPLIT) part(ctx, frame, 0, y0, x0, y1 - y0);
    const blink = blinkAmount(timeSec, seed);
    const eyes = blink > 0.02 ? getBlinkImg() : null;
    if (eyes) {
        ctx.globalAlpha *= blink;
        ctx.drawImage(eyes, BLINK_POS[0], BLINK_POS[1]);
    }
    ctx.restore();

    ctx.restore();
    ctx.restore();
}
