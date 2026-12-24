// Classic — phóng chữ cho dễ đọc trên điện thoại.
// Khung 720×1280 co về bề ngang điện thoại (~390px) nên chữ 18px gốc chỉ còn ~10px. Bố cục CSB giữ nguyên;
// chỉ phóng cỡ chữ, chữ càng nhỏ càng phóng nhiều, và chỉ phóng tới mức không tràn khung, không đè chữ / icon bên cạnh.
// Ép tay khi cần: ?text=big | ?text=normal | ?text=auto (nhớ trong localStorage).

const KEY = 'hvbv_text';
const DESIGN_W = 720;
const MAX_SHELL_W = 560;             // khung rộng hơn mức này (máy tính, máy tính bảng) thì chữ đã đủ to
// Trong trận chữ đổi liên tục, đo lại sẽ giật: cỡ chữ đặt bằng @media trong screens/battle.js, ở đây chỉ xét màn kết quả (.cb-end)
const SKIP = '[data-fnt],.cb-root > :not(.cb-end),input,textarea,select,script,style,#hvbvFps';
const INLINE = /^(SPAN|B|I|EM|STRONG|SMALL|A|U|FONT)$/;
const ROUNDS = 4;
const BATCH = 200; // số chữ xử lý mỗi lượt: danh sách dài làm phần đang nhìn thấy trước, phần dưới làm dần

function forcedMode() {
    try {
        const q = new URLSearchParams(location.search).get('text');
        if (q === 'auto') localStorage.removeItem(KEY);
        else if (q) localStorage.setItem(KEY, q);
        return localStorage.getItem(KEY) || '';
    } catch { return ''; }
}

const mode = forcedMode();
const isPhone = mode === 'big' || (mode !== 'normal' && typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches);

/** Mức phóng mong muốn theo cỡ chữ gốc (đơn vị thiết kế): ≤ 18px → 1,3 lần, giảm dần, từ 34px giữ nguyên. */
function wantedScale(size) {
    if (size >= 34) return 1;
    return Math.min(1.3, 1 + (34 - size) * 0.019);
}

const num = v => parseFloat(v) || 0;
const contains = (a, b, t) => b.l >= a.l - t && b.r <= a.r + t && b.t >= a.t - t && b.b <= a.b + t;
const overlap = (a, b, t, tx = t) => a.l < b.r - tx && b.l < a.r - tx && a.t < b.b - t && b.t < a.b - t;
const box = (r) => ({ l: r.left, r: r.right, t: r.top, b: r.bottom });

/** Phần tử thật sự quyết định cỡ chữ của một đoạn chữ (bỏ qua các span tô màu nằm trong). */
function ownerOf(node) {
    let el = node.parentElement;
    while (el && INLINE.test(el.tagName) && !el.style.fontSize && el.parentElement
        && getComputedStyle(el).fontSize === getComputedStyle(el.parentElement).fontSize) el = el.parentElement;
    return el;
}

/** Khung chữ trên màn hình; chữ bị cắt bớt (dấu …) thì chỉ tính phần nhìn thấy và đánh dấu `cut`. */
function textBox(nodes, el) {
    let out = null;
    for (const n of nodes) {
        const range = document.createRange();
        range.selectNodeContents(n);
        const r = range.getBoundingClientRect();
        if (!r.width || !r.height) continue;
        if (!out) out = box(r);
        else {
            out.l = Math.min(out.l, r.left); out.r = Math.max(out.r, r.right);
            out.t = Math.min(out.t, r.top); out.b = Math.max(out.b, r.bottom);
        }
    }
    if (out && getComputedStyle(el).overflowX !== 'visible') {
        const c = el.getBoundingClientRect();
        if (out.r > c.right + 1 || out.l < c.left - 1) {
            out.cut = true;
            out.l = Math.max(out.l, c.left);
            out.r = Math.min(out.r, c.right);
        }
    }
    return out;
}

/** Vùng cuộn gần nhất chứa phần tử (null = không nằm trong danh sách cuộn). */
function scrollerOf(el, memo) {
    if (!el || el === document.body) return null;
    if (memo.has(el)) return memo.get(el);
    const cs = getComputedStyle(el);
    const own = /auto|scroll/.test(cs.overflowX + cs.overflowY);
    const res = own ? el : scrollerOf(el.parentElement, memo);
    memo.set(el, res);
    return res;
}

/** Các khung bao quanh mà chữ không được tràn ra: vùng cắt, nút, nền có ảnh hoặc màu. */
function framesOf(el, textRect, cache) {
    const frames = [];
    for (let p = el; p && p !== document.body; p = p.parentElement) {
        let f = cache.get(p);
        if (!f) {
            const cs = getComputedStyle(p);
            const scrollY = /auto|scroll/.test(cs.overflowY);
            const scrollX = /auto|scroll/.test(cs.overflowX);
            const clip = cs.overflowX !== 'visible' || cs.overflowY !== 'visible';
            const painted = cs.backgroundImage !== 'none' || Boolean(p.querySelector(':scope > .hvu-s9'))
                || (cs.backgroundColor !== 'rgba(0, 0, 0, 0)' && cs.backgroundColor !== 'transparent');
            f = { use: (clip || painted) && p.offsetWidth > 0, scrollX, scrollY, clip };
            cache.set(p, f);
        }
        if (!f.use) continue;
        const r = box(p.getBoundingClientRect());
        if (f.scrollY) { r.t = -1e6; r.b = 1e6; }
        if (f.scrollX) { r.l = -1e6; r.r = 1e6; }
        if (contains(r, textRect, 1)) frames.push({ el: p, scrollX: f.scrollX, scrollY: f.scrollY, clip: f.clip });
        // dải tiêu đề, ruy băng mà chữ gốc đã dài hơn sẵn: không phóng thêm
        else if (r.r - r.l > 2.5 * (r.b - r.t) && textRect.t >= r.t - 1 && textRect.b <= r.b + 1) frames.full = true;
    }
    return frames;
}

/** Mọi hình trong lớp màn: hình nhỏ là vật cản, hình nằm dưới chữ là tấm nền chữ không được tràn ra. */
function imagesOf(layer, scrollers) {
    const out = [];
    layer.querySelectorAll('.hvu,.hvu-bar,img').forEach(el => {
        const bg = el.style.backgroundImage;
        if (el.tagName !== 'IMG' && (!bg || bg === 'none') && !el.querySelector(':scope > .hvu-s9')) return;
        const r = el.getBoundingClientRect();
        if (r.width && r.height) out.push({ ...box(r), list: scrollerOf(el, scrollers) });
    });
    return out;
}

/** Xếp các khung theo dải ngang để mỗi chữ chỉ so với thứ ở gần nó (danh sách dài có hàng nghìn khung). */
function bandIndex(list, size, rectOf) {
    const bands = new Map();
    const span = r => [Math.floor(r.t / size), Math.floor(r.b / size)];
    for (const x of list) {
        const [a, b] = span(rectOf(x));
        for (let i = a; i <= b; i++) {
            if (!bands.has(i)) bands.set(i, []);
            bands.get(i).push(x);
        }
    }
    return (r, extra = 0) => {
        const [a, b] = span(r);
        const found = new Set();
        for (let i = a - extra; i <= b + extra; i++) bands.get(i)?.forEach(x => found.add(x));
        return found;
    };
}

/** Khung lớn (popup, dòng danh sách): chỉ giữ lề hai bên; chữ gốc đã sát mép thì không lấn thêm về phía đó. */
function panelEdges(b, r, margin) {
    return { l: Math.min(r.l, b.l + margin), r: Math.max(r.r, b.r - margin), t: -1e6, b: 1e6 };
}

/** Dãy tab / nút cùng hàng phải cùng một cỡ chữ: lấy theo chữ bị giới hạn nhiều nhất. */
function levelRows(items, k) {
    const rows = new Map();
    for (const w of items) {
        const name = w.el.dataset.n;
        if (!name) continue;
        const top = Math.round((w.r0.t + w.r0.b) / 2 / (12 * k));
        const id = `${name.replace(/\d+/g, '')}|${w.base}|${top}`;
        if (!rows.has(id)) rows.set(id, []);
        rows.get(id).push(w);
    }
    const changed = [];
    rows.forEach(row => {
        const whole = row.filter(w => !w.off);
        if (!whole.length) return;
        const low = Math.min(...whole.map(w => w.scale));
        row.forEach(w => { if (w.scale !== low) { w.scale = low; changed.push(w); } });
    });
    return changed;
}

const pending = new Set();
let scheduled = 0;
let observer = null;

function baseSize(el) {
    // data-fs1 = cỡ do file này đặt. Màn hình đặt lại cỡ khác thì cỡ đó là cỡ gốc mới (kể cả khi phần tử được nhân bản)
    if (el.dataset.fs1 && el.style.fontSize === el.dataset.fs1) return num(el.dataset.fs0);
    return num(getComputedStyle(el).fontSize);
}

function collect(roots) {
    const items = new Map();
    for (const root of roots) {
        if (!root.isConnected) continue;
        const top = root.nodeType === 3 ? ownerOf(root) : root; // đổi một đoạn chữ thì xét cả câu chứa nó
        const walker = document.createTreeWalker(top, NodeFilter.SHOW_TEXT);
        for (let n = walker.nextNode(); n; n = walker.nextNode()) {
            if (!n.nodeValue.trim()) continue;
            const parent = n.parentElement;
            if (!parent || parent.closest(SKIP)) continue;
            const el = ownerOf(n);
            if (!el) continue;
            if (!items.has(el)) items.set(el, []);
            if (!items.get(el).includes(n)) items.get(el).push(n);
        }
    }
    return items;
}

function layerOf(el) {
    return el.closest('.hvu-overlay,.hvu-mount,.cl-layer') || document.body;
}

function run() {
    scheduled = 0;
    const roots = [...pending];
    pending.clear();
    const shell = document.querySelector('.phone-shell');
    const k = (shell ? shell.getBoundingClientRect().width : innerWidth) / DESIGN_W;
    if (!k || (mode !== 'big' && k * DESIGN_W > MAX_SHELL_W)) return;

    // 1. Lọc chữ mới hoặc đã đổi nội dung / cỡ. Số đếm giờ nhảy mỗi giây không phải đo lại
    const work = [];
    for (const [el, nodes] of collect(roots)) {
        const base = baseSize(el);
        const key = `${base}|${nodes.map(n => n.nodeValue).join('').replace(/\d/g, '0')}`;
        if (el.__fsKey === key && el.style.fontSize === (el.dataset.fs1 || el.style.fontSize)) continue;
        work.push({ el, nodes, base, key, scale: wantedScale(base) });
    }
    if (!work.length) return;

    // 2. Đo ở cỡ gốc
    work.forEach(w => { if (w.el.dataset.fs1) w.el.style.fontSize = `${w.base}px`; });
    const layers = new Map();
    const frameCache = new Map();
    const scrollers = new Map();
    const active = [];
    work.forEach(w => { w.r0 = textBox(w.nodes, w.el); });
    const seen = work.filter(w => w.r0); // đang ẩn thì thôi: hiện ra sẽ được xét lại
    if (seen.length > BATCH) {
        const far = w => Math.max(0, -w.r0.b, w.r0.t - innerHeight);
        seen.sort((a, b) => far(a) - far(b));
        seen.splice(BATCH).forEach(w => pending.add(w.el));
        setTimeout(() => { if (!scheduled) scheduled = requestAnimationFrame(run); }, 80);
    }
    for (const w of seen) {
        w.frames = framesOf(w.el, w.r0, frameCache);
        w.list = scrollerOf(w.el.parentElement, scrollers);
        const lr = w.list?.getBoundingClientRect();
        w.off = Boolean(lr && (w.r0.l < lr.left || w.r0.r > lr.right)); // tab còn khuất một phần ngoài mép cuộn
        const layer = layerOf(w.el);
        if (!layers.has(layer)) layers.set(layer, { items: [], images: imagesOf(layer, scrollers), others: [] });
        layers.get(layer).items.push(w);
        active.push(w);
    }
    const mine = new Set(active.map(w => w.el));
    layers.forEach((g, layer) => {
        for (const [el, nodes] of collect([layer])) {
            if (mine.has(el)) continue;
            const r = textBox(nodes, el);
            if (r) g.others.push({ ...r, list: scrollerOf(el, scrollers) });
        }
        const slack = 2 * k;
        const nearText = bandIndex(g.others, 60 * k, b => b);
        const nearItem = bandIndex(g.items, 60 * k, o => o.r0);
        const nearImage = bandIndex(g.images, 60 * k, b => b);
        g.items.forEach((w, i) => { w.order = i; });
        g.items.forEach(w => {
            const r = w.r0;
            // Dòng bị danh sách cuộn che khuất không va với thứ nằm ngoài danh sách
            const others = [...nearText(r, 1)].filter(b => b.list === w.list);
            w.near = [...nearItem(r, 1)].filter(o => o.order > w.order && o.list === w.list && !overlap(r, o.r0, 0));
            let full = r.cut || w.frames.full || others.some(b => overlap(r, b, slack))
                || [...nearItem(r)].some(o => o !== w && o.list === w.list && overlap(r, o.r0, slack));
            w.blocks = others.filter(b => !overlap(r, b, 0));
            w.plates = [];
            for (const b of nearImage(r, 1)) {
                if (b.list !== w.list) continue;
                const h = b.b - b.t;
                const small = b.r - b.l <= 260 * k && h <= 130 * k;
                if (contains(b, r, 1)) w.plates.push(h <= 90 * k ? b : panelEdges(b, r, 16 * k));
                else if (small && !overlap(r, b, 0)) w.blocks.push(b);
                else if (h <= 90 * k && b.r - b.l > 2.5 * h && r.t >= b.t - 1 && r.b <= b.b + 1
                    && Math.min(r.r, b.r) - Math.max(r.l, b.l) > (r.r - r.l) * 0.6) full = true;
            }
            if (full) w.scale = 1; // ở cỡ gốc đã chật
        });
    });

    // 3. Phóng rồi kiểm tra; chỗ nào tràn hoặc đè thì hạ dần về cỡ gốc
    const apply = w => { w.el.style.fontSize = `${Math.round(w.base * w.scale * 10) / 10}px`; };
    active.forEach(apply);
    const tight = 1.5 * k;
    const gap = -4 * k; // hai chữ cạnh nhau phải còn hở một khoảng
    for (let round = 1; round <= ROUNDS; round++) {
        active.forEach(w => {
            const r = textBox(w.nodes, w.el) || w.r0;
            const trim = (r.b - r.t) * 0.08; // hộp dòng cao hơn nét chữ
            w.r1 = { l: r.l, r: r.r, t: r.t + trim, b: r.b - trim };
            w.line = r;
        });
        const bad = new Set();
        const rects = new Map();
        const frameRect = f => {
            if (!rects.has(f.el)) {
                const r = box(f.el.getBoundingClientRect());
                const pad = Math.min(8 * k, (r.r - r.l) * 0.04);
                r.l += pad; r.r -= pad;
                if (f.scrollY) { r.t = -1e6; r.b = 1e6; }
                if (f.scrollX) { r.l = -1e6; r.r = 1e6; }
                rects.set(f.el, r);
            }
            return rects.get(f.el);
        };
        layers.forEach(g => {
            g.items.forEach(w => {
                const mid = w.r1;
                const out = w.frames.find(f => {
                    const r = frameRect(f); // chữ gốc nằm sát mép (canh trái, canh phải) thì mép đó tính từ chữ gốc
                    const room = { l: Math.min(r.l, w.r0.l), r: Math.max(r.r, w.r0.r), t: Math.min(r.t, w.r0.t), b: Math.max(r.b, w.r0.b) };
                    return !contains(room, f.clip ? w.line : mid, f.clip ? 0.5 : tight); // vùng cắt: giữ cả dấu và nét đuôi
                });
                if (out) {
                    bad.add(w);
                    // vòng cuối vẫn tràn: do chữ khác trong cùng khung đẩy ra → trả cả khung về cỡ gốc
                    if (round >= ROUNDS - 1) g.items.forEach(o => { if (out.el.contains(o.el) && out.el.offsetWidth < 700) bad.add(o); });
                } else if (w.blocks.some(b => overlap(mid, b, tight)) || w.plates.some(b => !contains(b, mid, tight))) bad.add(w);
                for (const o of w.near) if (overlap(mid, o.r1, tight, gap)) { bad.add(w); bad.add(o); }
            });
        });
        let changed = false;
        bad.forEach(w => {
            if (w.scale === 1) return;
            w.scale = round >= ROUNDS - 1 ? 1 : 1 + (w.scale - 1) * 0.55;
            changed = true;
            apply(w);
        });
        if (!changed) break;
    }
    levelRows(active, k).forEach(apply);
    active.forEach(w => {
        w.el.dataset.fs0 = String(w.base);
        w.el.dataset.fs1 = w.el.style.fontSize;
        w.el.__fsKey = w.key;
    });
    observer.takeRecords(); // bỏ qua thay đổi do chính mình gây ra
}

function queue(node) {
    if (node.nodeType !== 1 && node.nodeType !== 3) return;
    const el = node.nodeType === 3 ? node.parentElement : node;
    if (!el || el.closest(SKIP)) return;
    pending.add(node);
    if (!scheduled) scheduled = requestAnimationFrame(run);
}

/** Chỉ xét lại khi vừa hiện ra hoặc bị đặt lại cỡ chữ; hoạt ảnh đổi style liên tục thì bỏ qua. */
function needsRecheck(m) {
    const el = m.target;
    const old = m.oldValue || '';
    if (m.attributeName === 'class') return old.includes('hvu-hide') && !el.classList.contains('hvu-hide');
    if (/display:\s*none/.test(old) && el.style.display !== 'none') return true;
    return Boolean(el.dataset.fs1) && el.style.fontSize !== el.dataset.fs1;
}

export function initReadableText() {
    if (!isPhone || observer || typeof MutationObserver === 'undefined') return;
    observer = new MutationObserver(muts => {
        for (const m of muts) {
            if (m.type === 'childList') m.addedNodes.forEach(queue);
            else if (m.type !== 'attributes' || needsRecheck(m)) queue(m.target);
        }
    });
    observer.observe(document.body, { childList: true, subtree: true, characterData: true, attributes: true, attributeOldValue: true, attributeFilter: ['class', 'style'] });
    queue(document.body);
    const again = () => queue(document.body);
    if (document.fonts) document.fonts.ready.then(again);
    window.addEventListener('resize', again);
}
