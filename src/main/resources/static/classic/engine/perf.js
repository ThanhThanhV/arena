// Classic — mức đồ họa theo thiết bị + giới hạn FPS nhịp đều dùng chung cho mọi sân khấu Spine.
// Ép tay khi cần: thêm ?gfx=low | ?gfx=high | ?gfx=auto vào địa chỉ; ô đo FPS: ?fps=1 / ?fps=0 (nhớ trong localStorage).

const GFX_KEY = 'hvbv_gfx';
const FPS_KEY = 'hvbv_fps';

function readOption(param, key, clearValue) {
    let v = '';
    try {
        const q = new URLSearchParams(location.search).get(param);
        if (q === clearValue) localStorage.removeItem(key);
        else if (q) localStorage.setItem(key, q);
        v = localStorage.getItem(key) || '';
    } catch { /* localStorage bị chặn: dùng mặc định */ }
    return v;
}

const forced = readOption('gfx', GFX_KEY, 'auto');
/** ?gfx=high: giữ nguyên cỡ ảnh và canvas lớn nhất, tốn RAM nhất (dùng để so hình). */
export const MAX_GFX = forced === 'high';
/** Điện thoại / máy tính bảng: con trỏ chính là ngón tay (laptop cảm ứng vẫn tính là máy tính). */
export const LOW_GFX = forced === 'low' || (forced !== 'high'
    && typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches);

/** iPhone / iPad (iPadOS tự nhận là Mac): chỉ chơi được bằng Safari nên dễ nóng máy hơn app Android. */
const IS_IOS = /iP(hone|ad|od)/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const ECO_KEY = 'classic_low_gfx';
let eco = IS_IOS;
try {
    const saved = localStorage.getItem(ECO_KEY);
    if (saved !== null) eco = saved === '1';
} catch { /* localStorage bị chặn: dùng mặc định theo máy */ }

/** Tiết kiệm pin (ô "Đỡ nóng máy" trong Cài đặt): 30 FPS thay vì 60, tắt ánh sáng nhấp nháy trang trí. iPhone bật sẵn. */
export function isEco() { return eco; }

export function setEco(on) {
    eco = Boolean(on);
    try { localStorage.setItem(ECO_KEY, eco ? '1' : '0'); } catch { /* chỉ có tác dụng tới lúc tải lại */ }
    divider = dividerFor(tickMs);
    nextDivider = divider;
    applyEcoClass();
}

function applyEcoClass() { document.documentElement.classList.toggle('gfx-eco', eco); }

/** Số điểm ảnh thật của màn hình trên mỗi đơn vị thiết kế (khung 720×1280 co theo cửa sổ). */
function screenRatio() {
    return Math.min(window.innerWidth / 720, window.innerHeight / 1280) * (window.devicePixelRatio || 1);
}

/** Tỉ lệ điểm ảnh canvas so với khung thiết kế 720×1280. overlay = lớp hiệu ứng phụ (Tiếp Ứng, cắt cảnh). */
export function canvasRatio({ overlay = false } = {}) {
    if (MAX_GFX) return Math.min(2, Math.max(1.5, window.devicePixelRatio || 1));
    if (LOW_GFX) return overlay ? 1 : 1.5;
    // Máy tính: không bao giờ thấp hơn số điểm ảnh thật trên màn hình, nhưng cũng không vẽ thừa
    const need = Math.ceil(screenRatio() * 4) / 4;
    return Math.min(2, Math.max(overlay ? 1 : 1.5, need));
}

// Tướng và chiêu vẽ ở tỉ lệ 0.3 nên ảnh gốc thừa hơn 2 lần độ nét của canvas 1080×1920: tướng nạp 3/4 cỡ, chiêu nạp nửa cỡ (máy tính 3/4).
// Thần Khí (6000x), Tiếp Ứng / Linh Sủng (7xxxx, 70xxxx) và lá bài Duel Disk (12xxxxx) vẽ to 0.6–0.9 nên giữ nguyên cỡ.
const FULL_SIZE_FX = /^(seffect_(6000\d*|7\d{4}|70\d{4}|12\d{5})|sanim_6000\d*)\.png$/;
export function textureScaleFor(path) {
    if (MAX_GFX || (!LOW_GFX && screenRatio() > 1.5)) return 1;
    const file = String(path).split('/').pop();
    if (FULL_SIZE_FX.test(file)) return 1;
    if (/^(sanim_|gojo)/.test(file)) return 0.75; // nửa cỡ làm mặt tướng nhòe thấy rõ
    if (/^s(effect|buff)_/.test(file)) return LOW_GFX ? 0.5 : 0.75;
    return 1;
}

// ---- Giới hạn FPS theo nhịp đều: vẽ mỗi N nhịp màn hình, N lớn nhất mà vẫn đủ 60 FPS (tiết kiệm pin: 30 FPS)
// (60→60, 75→75, 90→90, 120→60, 144→72, 165→82, 240→60). Không ép đúng 60 trên màn 75/90/144 Hz:
// muốn ra 60 phải bỏ khung không đều (lúc 8 ms, lúc 25 ms), số trung bình đẹp nhưng mắt thấy giật.
let lastTick = -1;
let lastAnswer = true;
let tickMs = 1000 / 60;
const dividerFor = ms => Math.max(1, Math.floor((1000 / ms + 3) / (eco ? 30 : 60)));
let divider = dividerFor(tickMs);
let nextDivider = divider;
applyEcoClass();
let ticksSinceDraw = 0;
const gaps = [];
const renderedAt = [];

function measureRefresh(gap) {
    if (gap < 2 || gap > 100) return;
    gaps.push(gap);
    if (gaps.length < 40) return;
    gaps.sort((a, b) => a - b);
    tickMs = gaps[12]; // lấy phía nhanh: khung trễ do máy bận không làm sai tần số màn hình
    gaps.length = 0;
    const n = dividerFor(tickMs);
    if (n === nextDivider) divider = n; // hai lần đo liền nhau giống nhau mới đổi nhịp
    nextDivider = n;
}

/** Mọi sân khấu gọi với cùng mốc thời gian rAF sẽ nhận cùng câu trả lời, nên các lớp luôn khớp nhịp nhau. */
export function shouldRender(now) {
    if (now === lastTick) return lastAnswer;
    const gap = lastTick < 0 ? tickMs : now - lastTick;
    lastTick = now;
    measureRefresh(gap);
    ticksSinceDraw += Math.max(1, Math.round(gap / tickMs));
    lastAnswer = ticksSinceDraw >= divider;
    if (lastAnswer) {
        ticksSinceDraw = 0;
        renderedAt.push(now);
        if (renderedAt.length > 240) renderedAt.shift();
    }
    return lastAnswer;
}

/** Chờ tới khung kế tiếp; có hẹn giờ dự phòng vì tab ẩn không chạy requestAnimationFrame. */
export function nextFrame() {
    return new Promise((resolve) => {
        let done = false;
        const finish = () => { if (!done) { done = true; clearTimeout(timer); resolve(); } };
        const timer = setTimeout(finish, 120);
        requestAnimationFrame(finish);
    });
}

/** Chạy onStep(t) với t tăng 0→1 theo thời gian thật trong ms mili giây, khớp nhịp vẽ. Dừng sớm khi shouldStop() trả true. */
export async function animateFor(ms, onStep, shouldStop = () => false) {
    const start = performance.now();
    while (!shouldStop()) {
        await nextFrame();
        if (shouldStop()) return;
        const t = ms > 0 ? Math.min(1, (performance.now() - start) / ms) : 1;
        onStep(t);
        if (t >= 1) return;
    }
}

// ---- Hàng đợi việc nặng khi nạp hiệu ứng (đẩy ảnh lên GPU, dựng xương Spine): mỗi khung làm tối đa khoảng 5 ms rồi nhường
const LOAD_BUDGET_MS = 5;
const BURST_BUDGET_MS = 40;
let burst = false;
/** Màn chờ đang che: không ai thấy khựng, nên dồn sức nạp thay vì nhường từng khung hình. */
export function setLoadBurst(on) { burst = Boolean(on); }
const loadQueue = [];
let loading = false;
export function queueLoad(job) {
    loadQueue.push(job);
    if (loading) return;
    loading = true;
    (async () => {
        await null; // gom các việc xếp cùng lúc
        while (loadQueue.length) {
            const start = performance.now();
            do {
                const run = loadQueue.shift();
                try { run(); } catch (e) { console.warn('Nạp hiệu ứng lỗi', e); }
            } while (loadQueue.length && performance.now() - start < (burst ? BURST_BUDGET_MS : LOAD_BUDGET_MS));
            await (burst ? new Promise((r) => { setTimeout(r, 0); }) : nextFrame());
        }
        loading = false;
    })();
}

let battleOpenMs = 0;
/** Thời gian từ lúc bấm đánh tới lúc thấy sân đấu của trận gần nhất, hiện trong ô FPS. */
export function noteBattleOpen(ms) { battleOpenMs = ms; }

/** Ô đo FPS góc trái: số khung vẽ mỗi giây, khung chậm nhất trong giây vừa qua và mức đồ họa đang dùng. */
export function mountFpsMeter() {
    if (readOption('fps', FPS_KEY, '0') !== '1' || document.getElementById('hvbvFps')) return;
    const box = document.createElement('div');
    box.id = 'hvbvFps';
    box.style.cssText = 'position:fixed;left:4px;top:env(safe-area-inset-top,0);z-index:99999;padding:3px 8px;border-radius:6px;'
        + 'background:rgba(0,0,0,.72);color:#7CFC9A;font:700 13px/1.35 monospace;pointer-events:none;white-space:pre';
    document.body.appendChild(box);
    let last = performance.now();
    const loop = (now) => {
        shouldRender(now);
        if (now - last >= 1000) {
            const recent = renderedAt.filter(t => t > last);
            let worst = 0;
            for (let i = 1; i < recent.length; i++) worst = Math.max(worst, recent[i] - recent[i - 1]);
            const fps = Math.round((recent.length * 1000) / (now - last));
            const want = eco ? 30 : 60;
            box.style.color = fps >= want * 0.92 ? '#7CFC9A' : (fps >= want * 0.67 ? '#ffd45e' : '#ff7b6b');
            box.textContent = `${fps} FPS  chậm nhất ${Math.round(worst)}ms\n${LOW_GFX ? 'Đồ họa: điện thoại' : 'Đồ họa: máy tính'}${eco ? ', tiết kiệm pin' : ''}  ${Math.round(1000 / tickMs)}Hz`
                + (battleOpenMs ? `\nVào trận: ${(battleOpenMs / 1000).toFixed(1)} giây` : '');
            last = now;
        }
        requestAnimationFrame(loop);
    };
    requestAnimationFrame(loop);
}
