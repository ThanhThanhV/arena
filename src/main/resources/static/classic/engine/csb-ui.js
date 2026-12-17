// Bộ dựng màn HVBV gốc từ bố cục Cocos Studio đã xuất (gói cục bộ /assets/hvbv-pack/ui, bị .gitignore).
// Không có gói → hasHvbvUi() = false và game dùng giao diện cũ.
// Toạ độ giữ nguyên đơn vị gốc (khung 720×1280, gốc toạ độ dưới-trái như Cocos); cả màn được co theo .phone-shell.

const UI_BASE = '/assets/hvbv-pack/ui/';
const DESIGN_W = 720;
const DESIGN_H = 1280;
const layoutCache = new Map();
let UI_OK = false;

try {
    let off = false;
    try { off = localStorage.getItem('hvbvPackOff') === '1'; } catch { /* storage bị chặn */ }
    if (!off) {
        const ctrl = new AbortController();
        const timer = setTimeout(() => ctrl.abort(), 1500);
        const res = await fetch(`${UI_BASE}layouts/UIMyHeroGift.json`, { signal: ctrl.signal, cache: 'no-cache' });
        clearTimeout(timer);
        UI_OK = res.ok && (res.headers.get('content-type') || '').includes('json');
        if (UI_OK) layoutCache.set('UIMyHeroGift', await res.json());
    }
} catch {
    UI_OK = false;
}

export function hasHvbvUi() {
    return UI_OK;
}

// ---------------------------------------------------------------- CSS + font
const CSS = `
@font-face{font-family:'HVBV-UTM';src:url('${UI_BASE}fonts/fangzheng.ttf') format('truetype');font-display:block}
@font-face{font-family:'HVBV-Cafeta';src:url('${UI_BASE}fonts/kuhei.ttf') format('truetype');font-display:block}
.hvu-overlay{position:fixed;z-index:1320;overflow:clip;touch-action:manipulation}
.hvu-stage{position:absolute;left:0;top:0;width:${DESIGN_W}px;height:${DESIGN_H}px;transform-origin:0 0}
.hvu{position:absolute;box-sizing:border-box;background-repeat:no-repeat;background-size:100% 100%;font-family:'HVBV-UTM',system-ui,sans-serif;color:#fff;line-height:1.15;pointer-events:none}
.hvu-hide{display:none !important}
.hvu-btn,.hvu-clickable{cursor:pointer;transition:transform .08s,filter .08s;pointer-events:auto}
.hvu-btn:active,.hvu-clickable:active{filter:brightness(.88)}
.hvu-btn.hvu-disabled{filter:grayscale(1) brightness(.85);cursor:default}
.hvu-text{display:flex;white-space:nowrap;pointer-events:none}
.hvu-btn,.hvu-btn.hvu-text,.hvu-clickable,.hvu-list,.hvu-list > .hvu,.hvu-item,[data-n="Panel_touch"],.hvu input,.hvu textarea,.hvu select,.hvu button{pointer-events:auto}
.hvu-text.hvu-wrap{white-space:normal;word-break:break-word}
.hvu-list{overflow-x:hidden;overflow-y:auto;scrollbar-width:none;display:flex;flex-wrap:wrap;align-content:flex-start}
.hvu-list::-webkit-scrollbar{display:none}
.hvu-list > .hvu{position:relative !important;left:auto !important;bottom:auto !important;flex-shrink:0}
.hvu-item{position:absolute;width:110px;height:110px}
.hvu-item > .hvu-item-bg,.hvu-item > .hvu-item-ic{position:absolute;background-size:100% 100%}
.hvu-item > .hvu-item-bg{inset:0}
.hvu-item > .hvu-item-ic{left:5px;top:5px;right:5px;bottom:5px}
.hvu-item > .hvu-item-num{position:absolute;right:6px;bottom:2px;font-family:'HVBV-UTM',sans-serif;font-size:22px;color:#fff;
  text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000,-1px -1px #000,1px 1px #000}
.hvu-item > .hvu-item-lv{position:absolute;left:4px;top:2px;font-family:'HVBV-UTM',sans-serif;font-size:24px;color:#fff;
  text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000}
`;
let cssDone = false;
function ensureCss() {
    if (cssDone || typeof document === 'undefined') return;
    const st = document.createElement('style');
    st.id = 'hvbv-ui-css';
    st.textContent = CSS;
    document.head.appendChild(st);
    cssDone = true;
}

/**
 * g_setStar (utils/help.lua) của Học Viện Bá Vương:
 *  1–5★: star_1 (vàng) × n · 6–9★: star_2 (tím) × (n−5) · 10★: star_3 (đỏ) không số
 *  11–12★: star_3 + số n−10 · 13–17★: star_3 + "3" · 18–22★: common_395 · ≥23★: common_398.
 * Sao thường được căn giữa trong Panel_star như gốc (index = (5 − k)/2 + i).
 */
export function setOriginalStars(normalEl, highEl, nowStar, center = true) {
    const n = Math.max(0, Number(nowStar) || 0);
    if (!normalEl && !highEl) return;
    if (n <= 9) {
        const k = n >= 6 ? n - 5 : n;
        const tex = uiTex(n >= 6 ? 'star_2.png' : 'star_1.png');
        if (normalEl) {
            const stars = [...normalEl.children].filter(c => /^Image_star(_\d+)?$/.test(c.dataset.n || ''));
            const pw = parseFloat(normalEl.style.width) || normalEl.offsetWidth || 150;
            stars.forEach((el, idx) => {
                const i = idx + 1;
                el.style.backgroundImage = `url('${tex}')`;
                el.classList.toggle('hvu-hide', i > k);
                if (center && k > 0) {
                    const index = (5 - k) / 2 + i;
                    el.style.left = `${(index - 1) * (pw / 5)}px`;
                }
            });
            normalEl.classList.remove('hvu-hide');
        }
        if (highEl) highEl.classList.add('hvu-hide');
        return;
    }
    if (normalEl) normalEl.classList.add('hvu-hide');
    if (!highEl) return;
    highEl.classList.remove('hvu-hide');
    const txt = highEl.querySelector('[data-n="Text_star_lv"]');
    const img = highEl.querySelector('[data-n="Image_star"]');
    let tex = 'star_3.png';
    let label = '';
    if (n > 10) {
        label = (n >= 13 && n < 18) ? '3' : String(n - 10);
        if (n >= 18 && n < 23) { tex = 'common_395.png'; label = ''; }
        else if (n >= 23) { tex = 'common_398.png'; label = ''; }
    }
    if (img) img.style.backgroundImage = `url('${uiTex(tex)}')`;
    if (txt) { txt.textContent = label; txt.classList.toggle('hvu-hide', !label); }
}

export function uiTex(file) {
    return `${UI_BASE}tex/${file}`;
}

/** Render canonical APK star artwork for compact hero cards (1–9★, 10★+ variants). */
export function originalStarBadge(nowStar, options = {}) {
    const width = Math.max(24, Number(options.width) || 80);
    const height = Math.max(12, Number(options.height) || 18);
    const root = document.createElement('div');
    root.className = 'hvu-original-star-badge';
    root.style.cssText = `position:absolute;width:${width}px;height:${height}px;pointer-events:none;z-index:5`;

    const normal = document.createElement('div');
    normal.style.cssText = `position:absolute;inset:0;width:${width}px;height:${height}px`;
    for (let i = 1; i <= 5; i++) {
        const star = document.createElement('div');
        star.dataset.n = 'Image_star';
        star.style.cssText = `position:absolute;top:0;width:${height}px;height:${height}px;background-size:contain;background-position:center;background-repeat:no-repeat`;
        normal.appendChild(star);
    }

    const high = document.createElement('div');
    high.style.cssText = `position:absolute;inset:0;width:${width}px;height:${height}px`;
    const image = document.createElement('div');
    image.dataset.n = 'Image_star';
    image.style.cssText = `position:absolute;left:calc(50% - ${height / 2}px);top:0;width:${height}px;height:${height}px;background-size:contain;background-position:center;background-repeat:no-repeat`;
    const label = document.createElement('div');
    label.dataset.n = 'Text_star_lv';
    label.style.cssText = `position:absolute;inset:0;display:flex;align-items:center;justify-content:center;color:#fff;font:900 ${Math.max(10, height * .62)}px/1 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000`;
    high.append(image, label);
    root.append(normal, high);
    setOriginalStars(normal, high, nowStar);
    return root;
}

export function qualityFrame(q) {
    return uiTex(`quality_bg_${Math.max(0, Math.min(6, q | 0))}.png`);
}

// ---------------------------------------------------------------- layout → DOM
export async function loadLayout(name) {
    if (layoutCache.has(name)) return layoutCache.get(name);
    const res = await fetch(`${UI_BASE}layouts/${name}.json`, { cache: 'no-cache' });
    if (!res.ok) throw new Error(`Thiếu bố cục ${name}`);
    const js = await res.json();
    layoutCache.set(name, js);
    return js;
}

function outlineShadow(color, size) {
    const s = Math.max(1, Math.round(size));
    const parts = [];
    for (let dx = -s; dx <= s; dx += s) {
        for (let dy = -s; dy <= s; dy += s) {
            if (dx || dy) parts.push(`${dx}px ${dy}px 0 ${color}`);
        }
    }
    return parts.join(',');
}

function buildNode(n) {
    const el = document.createElement('div');
    el.className = 'hvu';
    if (n.n) el.dataset.n = n.n;
    el.dataset.c = n.c;
    const w = n.w || 0;
    const h = n.h || 0;
    const ax = n.ax || 0;
    const ay = n.ay || 0;
    el.style.left = `${(n.x || 0) - ax * w}px`;
    el.style.bottom = `${(n.y || 0) - ay * h}px`;
    el.style.width = `${w}px`;
    el.style.height = `${h}px`;
    const tf = [];
    if (n.r) tf.push(`rotate(${n.r}deg)`);
    const sx = (n.sx ?? 1) * (n.fx ? -1 : 1);
    const sy = (n.sy ?? 1) * (n.fy ? -1 : 1);
    if (sx !== 1 || sy !== 1) tf.push(`scale(${sx},${sy})`);
    if (tf.length) {
        el.style.transform = tf.join(' ');
        el.style.transformOrigin = `${ax * 100}% ${(1 - ay) * 100}%`;
    }
    if (n.v === false) el.classList.add('hvu-hide');
    if (n.a != null && n.a !== 255) el.style.opacity = String(n.a / 255);
    if (n.bg) el.style.backgroundColor = n.bg;
    if (n.img && n.c !== 'CheckBox' && n.c !== 'LoadingBar') {
        if (n.s9) {
            // nền 9 phần đặt ở lớp riêng để viền không làm lệch toạ độ phần tử con
            const [t, r, b, l] = n.s9;
            const bgl = document.createElement('div');
            bgl.className = 'hvu-s9';
            bgl.style.cssText = `position:absolute;inset:0;box-sizing:border-box;pointer-events:none;border-style:solid;`
                + `border-width:${t}px ${r}px ${b}px ${l}px;border-image:url('${uiTex(n.img)}') ${t} ${r} ${b} ${l} fill stretch`;
            el.appendChild(bgl);
        } else {
            el.style.backgroundImage = `url('${uiTex(n.img)}')`;
        }
    }
    if (n.c === 'Button') el.classList.add('hvu-btn');
    if (n.c === 'ListView' || n.c === 'ScrollView') el.classList.add('hvu-list');
    if (n.c === 'LoadingBar') {
        const bar = document.createElement('div');
        bar.className = 'hvu-bar';
        bar.style.cssText = `position:absolute;left:0;top:0;bottom:0;width:${n.pct ?? 100}%;background:url('${uiTex(n.img)}') 0 0/${w}px ${h}px no-repeat`;
        el.appendChild(bar);
    }
    if (n.c === 'CheckBox') {
        el.style.backgroundImage = `url('${uiTex(n.img)}')`;
        el.classList.add('hvu-btn');
        if (n.cross) {
            const cr = document.createElement('div');
            cr.className = 'hvu-cross';
            cr.style.cssText = `position:absolute;inset:0;background:url('${uiTex(n.cross)}') center/100% 100% no-repeat;${n.on ? '' : 'display:none'}`;
            el.appendChild(cr);
        }
    }
    if (n.t != null) {
        el.classList.add('hvu-text');
        if (n.wrap) el.classList.add('hvu-wrap');
        el.textContent = n.t;
        el.style.fontSize = `${n.fs || 20}px`;
        if (n.ff === 'k') el.style.fontFamily = "'HVBV-Cafeta','HVBV-UTM',sans-serif";
        if (n.col) el.style.color = n.col;
        const ha = n.wrap ? (n.ha || 0) : (ax < 0.25 ? 0 : (ax > 0.75 ? 2 : 1));
        el.style.justifyContent = ['flex-start', 'center', 'flex-end'][ha] || 'flex-start';
        el.style.textAlign = ['left', 'center', 'right'][ha] || 'left';
        el.style.alignItems = n.wrap ? (['flex-start', 'center', 'flex-end'][n.va || 0]) : 'center';
        if (n.ol) el.style.textShadow = outlineShadow(n.ol[0], n.ol[1]);
        else if (n.sh) el.style.textShadow = `2px -2px 0 ${n.sh}`;
        if (!n.wrap) {
            // Text tự co giãn trong Cocos: giữ điểm neo, cho chữ tràn đều ra hai phía
            el.style.overflow = 'visible';
        }
    }
    (n.ch || []).forEach(c => el.appendChild(buildNode(c)));
    return el;
}

function clonePlain(el) {
    const c = el.cloneNode(true);
    c.classList.remove('hvu-hide');
    c.style.left = '';
    c.style.bottom = '';
    c.dataset.clone = '1';
    return c;
}

/** Bọc một cây DOM đã dựng: tìm phần tử theo tên như g_seekWidgetByName (bỏ qua phần tử nằm trong bản nhân bản con). */
export function wrapUi(root) {
    const own = (e) => {
        const c = e.parentElement ? e.parentElement.closest('[data-clone]') : null;
        return !c || c === root || c.contains(root);
    };
    const find = (name) => [...root.querySelectorAll(`[data-n="${name}"]`)].filter(e => e.dataset.clone !== '1' && own(e));
    const api = {
        root,
        el(name) { return find(name)[0] || null; },
        all(name) { return find(name); },
        text(name, value) {
            const e = typeof name === 'string' ? api.el(name) : name;
            if (!e) return e;
            // Giữ các node con (đặc biệt icon kim cương/đồng xu trong CSB), nhưng chuẩn hóa
            // text node trực tiếp về đúng MỘT node để render lặp không làm chữ/icon emoji chồng lớp.
            const textNodes = [...e.childNodes].filter(n => n.nodeType === 3);
            const tn = textNodes.shift();
            if (tn) {
                tn.nodeValue = value;
                textNodes.forEach(node => node.remove());
            } else if (e.children.length) {
                e.insertBefore(document.createTextNode(value), e.firstChild);
            } else {
                e.textContent = value;
            }
            return e;
        },
        show(name, on = true) { const e = typeof name === 'string' ? api.el(name) : name; if (e) e.classList.toggle('hvu-hide', !on); return e; },
        hide(name) { return api.show(name, false); },
        img(name, url) { const e = typeof name === 'string' ? api.el(name) : name; if (e) { e.style.backgroundImage = url ? `url('${url}')` : 'none'; const s9 = e.querySelector(':scope > .hvu-s9'); if (s9) s9.remove(); } return e; },
        click(name, fn) { const e = typeof name === 'string' ? api.el(name) : name; if (e) { e.classList.add('hvu-clickable'); e.onclick = (ev) => { ev.stopPropagation(); if (!e.classList.contains('hvu-disabled')) fn(ev); }; } return e; },
        enable(name, on = true) { const e = typeof name === 'string' ? api.el(name) : name; if (e) e.classList.toggle('hvu-disabled', !on); return e; },
        /** Nhân bản ô mẫu (thường nằm ngoài màn hình) để dùng trong ListView. */
        clone(name) { const t = api.el(name); return t ? wrapUi(clonePlain(t)) : null; },
        bar(name, pct) { const e = api.el(name); const b = e && e.querySelector('.hvu-bar'); if (b) b.style.width = `${Math.max(0, Math.min(100, pct))}%`; return e; },
        check(name, on) { const e = api.el(name); const c = e && e.querySelector('.hvu-cross'); if (c) c.style.display = on ? '' : 'none'; return e; },
    };
    return api;
}

// ---------------------------------------------------------------- overlay
const openScreens = [];

function placeOverlay(ov, stage) {
    const shell = document.querySelector('.phone-shell');
    const r = shell ? shell.getBoundingClientRect() : { left: 0, top: 0, width: innerWidth, height: innerHeight };
    ov.style.left = `${r.left}px`;
    ov.style.top = `${r.top}px`;
    ov.style.width = `${r.width}px`;
    ov.style.height = `${r.height}px`;
    const k = Math.min(r.width / DESIGN_W, r.height / DESIGN_H);
    stage.style.transform = `translate(${(r.width - DESIGN_W * k) / 2}px, ${(r.height - DESIGN_H * k) / 2}px) scale(${k})`;
}

/** Bố cục gốc để Panel_action* trong suốt rồi chạy hiệu ứng hiện ra (Lua) — ở đây cho hiện dần. */
function revealActions(root) {
    root.querySelectorAll('[data-n^="Panel_action"],[data-n^="Panel_aciton"]').forEach(e => {
        // khung đặt lệch ngoài màn để trượt vào (vd Panel_aciton x = -180 → left = -540) → đưa về giữa khung 720×1280
        const left = parseFloat(e.style.left || '0');
        const w = parseFloat(e.style.width || '0');
        if (w >= 700 && left < -100) {
            e.style.left = '0px';
        }
        if (e.style.opacity === '0') {
            e.style.transition = 'opacity .18s ease-out';
            requestAnimationFrame(() => { e.style.opacity = '1'; });
        }
    });
}

/**
 * Mở 1 màn gốc dạng popup.
 * @param {string} name  tên bố cục (vd 'UIMyHeroGift')
 * @param {{onClose?:Function, touchClose?:boolean}} opts
 */
export async function openHvbvScreen(name, opts = {}) {
    ensureCss();
    const layout = await loadLayout(name);
    const ov = document.createElement('div');
    ov.className = 'hvu-overlay';
    ov.dataset.screen = name;
    const stage = document.createElement('div');
    stage.className = 'hvu-stage';
    const root = buildNode(layout);
    root.style.left = '0px';
    root.style.bottom = '0px';
    root.style.width = `${DESIGN_W}px`;
    root.style.height = `${DESIGN_H}px`;
    stage.appendChild(root);
    ov.appendChild(stage);
    document.body.appendChild(ov);
    placeOverlay(ov, stage);
    const onResize = () => placeOverlay(ov, stage);
    window.addEventListener('resize', onResize);
    const ui = wrapUi(root);
    revealActions(root);
    ui.overlay = ov;
    ui.close = () => {
        window.removeEventListener('resize', onResize);
        ov.remove();
        const i = openScreens.indexOf(ui);
        if (i >= 0) openScreens.splice(i, 1);
        if (typeof opts.onClose === 'function') opts.onClose();
    };
    // Panel_touch = nền mờ của popup gốc; chạm vào để đóng ("Nhấp vào chỗ trống để đóng")
    const touch = ui.el('Panel_touch');
    if (touch) touch.style.backgroundColor = touch.style.backgroundColor || 'rgba(0,0,0,0.7)';
    if (opts.touchClose !== false) {
        // Panel_root / Panel_action phủ kín màn nằm trên Panel_touch → chạm trúng lớp phủ kín bất kỳ (≥ 700×1200) = chạm chỗ trống
        ov.addEventListener('click', (ev) => {
            const t = ev.target;
            const full = t === ov || t === stage || (t.classList && t.classList.contains('hvu')
                && parseFloat(t.style.width) >= 700 && parseFloat(t.style.height) >= 1200 && !t.style.backgroundImage);
            if (full) ui.close();
        });
    }
    openScreens.push(ui);
    return ui;
}

export function closeAllHvbvScreens() {
    [...openScreens].forEach(s => s.close());
}

// ---------------------------------------------------------------- dựng màn bên trong một khung có sẵn
/**
 * Dựng màn gốc bên trong `container` (vd khung Túi Đồ giữa thanh trên/dưới), chỉ lấy dải thiết kế [y0, y1] (toạ độ Cocos).
 * Gọi lại với cùng container sẽ dùng lại màn đã dựng.
 */
export async function mountHvbvScreen(name, container, band = {}) {
    ensureCss();
    if (container.__hvbvUi && container.__hvbvUi.name === name) {
        container.__hvbvUi.place();
        return container.__hvbvUi;
    }
    if (container.__hvbvUi) container.__hvbvUi.remove();
    const y0 = band.y0 ?? 0;
    const y1 = band.y1 ?? DESIGN_H;
    const layout = await loadLayout(name);
    const host = document.createElement('div');
    host.className = 'hvu-mount';
    host.style.cssText = 'position:absolute;inset:0;overflow:clip;z-index:6';
    const stage = document.createElement('div');
    stage.className = 'hvu-stage';
    const root = buildNode(layout);
    root.style.left = '0px';
    root.style.bottom = '0px';
    root.style.width = `${DESIGN_W}px`;
    root.style.height = `${DESIGN_H}px`;
    stage.appendChild(root);
    host.appendChild(stage);
    if (getComputedStyle(container).position === 'static') container.style.position = 'relative';
    container.appendChild(host);
    const ui = wrapUi(root);
    revealActions(root);
    ui.name = name;
    ui.host = host;
    ui.place = () => {
        const W = host.clientWidth;
        const H = host.clientHeight;
        if (!W || !H) return;
        const k = Math.min(W / DESIGN_W, H / (y1 - y0));
        const tx = (W - DESIGN_W * k) / 2;
        const ty = -(DESIGN_H - y1) * k + (H - (y1 - y0) * k) / 2;
        stage.style.transform = `translate(${tx}px, ${ty}px) scale(${k})`;
    };
    const ro = typeof ResizeObserver !== 'undefined' ? new ResizeObserver(() => ui.place()) : null;
    if (ro) ro.observe(host);
    ui.remove = () => { if (ro) ro.disconnect(); host.remove(); if (container.__hvbvUi === ui) container.__hvbvUi = null; };
    container.__hvbvUi = ui;
    ui.place();
    return ui;
}

// ---------------------------------------------------------------- popup co giãn (kiểu UITipsItem / UITipsRunes)
const px = (v) => parseFloat(v || '0') || 0;

/** Tăng chiều cao `el` thêm delta, giữ mép trên: phần tử con dời lên, riêng `grow` (danh sách) giãn xuống. */
export function growKeepTop(el, delta, grow = null) {
    if (!el || !delta) return;
    [...el.children].forEach(c => {
        if (!c.classList.contains('hvu') || c.classList.contains('hvu-s9')) return;
        if (c === grow) c.style.height = `${px(c.style.height) + delta}px`;
        else c.style.bottom = `${px(c.style.bottom) + delta}px`;
    });
    const s9 = el.querySelector(':scope > .hvu-s9');
    el.style.height = `${px(el.style.height) + delta}px`;
    if (s9) s9.style.inset = '0';
}

/**
 * Xếp các khối vào thân popup rồi co giãn khung theo nội dung (phần đầu giữ nguyên ở trên), căn giữa màn.
 * @param {{panel:HTMLElement, bg?:HTMLElement, list:HTMLElement, items:HTMLElement[], padBottom?:number, parentH?:number}} o
 */
export function stackPanel(o) {
    const { panel, bg, list, items } = o;
    const padBottom = o.padBottom ?? 24;
    const oldH = px(panel.style.height);
    const listTop = oldH - (px(list.style.bottom) + px(list.style.height));
    list.innerHTML = '';
    list.classList.add('hvu-list');
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.overflow = 'visible';
    let listH = 0;
    items.forEach(it => { list.appendChild(it); listH += px(it.style.height) + (px(it.dataset.gap) || 0); });
    const newH = listTop + listH + padBottom;
    const delta = newH - oldH;
    [...panel.children].forEach(c => {
        if (c === list || c === bg || !c.classList.contains('hvu')) return;
        c.style.bottom = `${px(c.style.bottom) + delta}px`;
    });
    if (bg) bg.style.height = `${px(bg.style.height) + delta}px`;
    list.style.bottom = `${padBottom}px`;
    list.style.height = `${listH}px`;
    panel.style.height = `${newH}px`;
    const parentH = o.parentH ?? DESIGN_H;
    panel.style.bottom = `${Math.max(20, (parentH - newH) / 2)}px`;
    return newH;
}

// ---------------------------------------------------------------- ô vật phẩm kiểu Item.csb
/**
 * Ô vật phẩm gốc: khung phẩm chất + icon (+ số lượng / cấp).
 * @param {{icon?:string, iconHtml?:string, quality?:number, count?:string|number, lv?:string|number, size?:number}} o
 */
export function itemCell(o = {}) {
    ensureCss();
    const el = document.createElement('div');
    el.className = 'hvu-item';
    const size = o.size || 110;
    if (size !== 110) {
        el.style.transform = `scale(${size / 110})`;
        el.style.transformOrigin = '0 0';
    }
    const bg = document.createElement('div');
    bg.className = 'hvu-item-bg';
    bg.style.backgroundImage = `url('${qualityFrame(o.quality ?? 0)}')`;
    el.appendChild(bg);
    const ic = document.createElement('div');
    ic.className = 'hvu-item-ic';
    if (o.icon) ic.style.backgroundImage = `url('${o.icon}')`;
    if (o.iconHtml) {
        ic.innerHTML = o.iconHtml;
        ic.querySelectorAll('img,svg').forEach(x => { x.style.width = '100%'; x.style.height = '100%'; x.removeAttribute('width'); x.removeAttribute('height'); });
    }
    el.appendChild(ic);
    if (o.count != null && o.count !== '') {
        const num = document.createElement('div');
        num.className = 'hvu-item-num';
        num.textContent = String(o.count);
        el.appendChild(num);
    }
    if (o.lv != null && o.lv !== '') {
        const lv = document.createElement('div');
        lv.className = 'hvu-item-lv';
        lv.textContent = String(o.lv);
        el.appendChild(lv);
    }
    return el;
}

/**
 * Ô tướng gốc dựng từ layout `ItemHero` (ItemHero.lua): khung TAB_StarModel.Quality, đầu tướng,
 * icon hệ, cấp, sao theo g_setStar, khóa (Image_lock_0), đã chọn (Image_selected), ra trận (Image_line).
 * `layout` = await loadLayout('ItemHero').
 */
export function heroItemCell(layout, o = {}) {
    ensureCss();
    const el = document.createElement('div');
    el.className = 'hvu-item';
    el.style.width = '110px';
    el.style.height = '110px';
    const size = o.size || 110;
    if (size !== 110) { el.style.transform = `scale(${size / 110})`; el.style.transformOrigin = '0 0'; }
    const rootNode = (layout?.ch || []).find(c => c.n === 'Panel_root') || layout;
    const root = buildNode(rootNode);
    root.style.left = '0px'; root.style.bottom = '0px';
    el.appendChild(root);
    const q = (n) => root.querySelector(`[data-n="${n}"]`);
    const hide = (n, on = true) => q(n)?.classList.toggle('hvu-hide', on);
    const bg = q('Image_bg'); if (bg) bg.style.backgroundImage = `url('${qualityFrame(o.quality ?? 1)}')`;
    const ic = q('Image_icon'); if (ic) ic.style.backgroundImage = o.icon ? `url('${o.icon}')` : '';
    const race = q('Image_race_type');
    if (race) { if (o.raceTex) race.style.backgroundImage = `url('${uiTex(o.raceTex)}')`; race.classList.toggle('hvu-hide', !o.raceTex); }
    const lv = q('Text_lv'); if (lv) lv.textContent = o.level ? String(o.level) : '';
    ['Text_god_equip_quality', 'Text_num', 'Image_help', 'Image_help_player', 'Image_refer', 'Image_dead', 'Image_get', 'Image_line_team']
        .forEach(n => hide(n));
    hide('Image_selected', !o.selected);
    hide('Image_lock_0', !o.locked);
    hide('Image_line', !o.deployed);
    if (o.stars != null) setOriginalStars(q('Panel_star'), q('Panel_star_high'), o.stars);
    else { hide('Panel_star'); hide('Panel_star_high'); }
    return el;
}

/** Đặt ô vật phẩm vào một Panel giữ chỗ (Panel_item / Panel_rune_item ...) */
export function mountItem(panel, cell) {
    if (!panel) return;
    panel.innerHTML = '';
    cell.style.left = '0px';
    cell.style.top = '0px';
    panel.appendChild(cell);
}
