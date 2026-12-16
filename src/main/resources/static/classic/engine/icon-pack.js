// Gói icon HVBV gốc (tuỳ chọn, chỉ dùng cục bộ).
// Gói nằm ở /assets/hvbv-pack/ (bị .gitignore). Không có gói → mọi hàm trả về null
// và item-icons.js dùng icon SVG tự vẽ như cũ.
// Tắt tạm thời trong trình duyệt: localStorage.setItem('hvbvPackOff', '1') rồi tải lại trang.

const PACK_BASE = '/assets/hvbv-pack/';
let ICONS = null;

try {
    let off = false;
    try { off = localStorage.getItem('hvbvPackOff') === '1'; } catch { /* storage bị chặn */ }
    if (!off) {
        const ctrl = new AbortController();
        const timer = setTimeout(() => ctrl.abort(), 1500);
        const res = await fetch(`${PACK_BASE}pack.json`, { signal: ctrl.signal, cache: 'no-cache' });
        clearTimeout(timer);
        if (res.ok && (res.headers.get('content-type') || '').includes('json')) {
            const json = await res.json();
            ICONS = (json && json.icons) || null;
        }
    }
} catch {
    ICONS = null;
}

export function hasPackIcons() {
    return !!ICONS;
}

/**
 * @param {string} key   ví dụ 'talent:ULT_RECAST', 'equip:WEAPON:VALOR:RED'
 * @param {number} size  kích thước mặc định (CSS của khung chứa vẫn có thể ghi đè)
 * @param {string} badge HTML nhỏ hiển thị ở góc (tuỳ chọn)
 * @returns {string|null}
 */
export function packIcon(key, size = 44, badge = '') {
    const file = ICONS && ICONS[key];
    if (!file) return null;
    const img = `<img class="hv-svg-ico hv-pack-ico" src="${PACK_BASE}${file}" width="${size}" height="${size}" alt="" draggable="false" decoding="async" style="object-fit:contain">`;
    if (!badge) return img;
    const fs = Math.max(9, Math.round(size * 0.3));
    return `<span class="hv-pack-wrap" style="position:relative;display:inline-flex;line-height:0;flex-shrink:0">${img}`
        + `<span class="hv-pack-badge" style="position:absolute;right:-1px;bottom:-1px;font:700 ${fs}px/1 system-ui,sans-serif;`
        + `color:#fff;text-shadow:0 0 2px #000,0 0 3px #000;pointer-events:none">${badge}</span></span>`;
}

/** Ánh xạ mã vật phẩm túi/tiệm sang khoá gói (giữ đúng thứ tự so khớp của renderItemIcon). */
const ITEM_KEYS = ['SIGIL_SHARD', 'RED_EQUIP_SET_BOX', 'RED_SIGIL_BOX', 'RED_RELIC_SET_BOX', 'HERO_5STAR_SHARD_BOX',
    'GEAR_CHEST', 'SHARD', 'GOLD_POUCH', 'EXP', 'TICKET', 'TALENT_ESSENCE', 'ESSENCE', 'STONE'];

export function packItemKey(code) {
    const k = String(code || '').toUpperCase();
    if (k === 'ORIGINAL_HERO_SELECTOR_BOX') return 'item:HERO_5STAR_SHARD_BOX';
    const hit = ITEM_KEYS.find((x) => k.includes(x));
    return hit ? `item:${hit}` : null;
}

// ---------------------------------------------------------------------------
// Thay emoji tiền tệ/tài nguyên trong giao diện bằng icon gốc (chỉ khi có gói).
// [khoá gói, tên hiển thị, chỉ thay khi đứng cạnh số?]
const EMOJI_MAP = {
    '🪙': ['cur:GOLD', 'Vàng', false],
    '💎': ['cur:GEMS', 'Kim Cương', false],
    '🎫': ['cur:TICKET', 'Vé Chiêu Mộ', false],
    '👻': ['cur:SOUL', 'Xu Linh Hồn', false],
    '💠': ['cur:TALENT_ESSENCE', 'Tinh Hoa Thiên Phú', false],
    '🔹': ['cur:MAGIC_CRYSTAL', 'Bảo Thạch Ma Lực', false],
    '🃏': ['cur:HERO_CARD', 'Thẻ Anh Hùng', false],
    '🧩': ['cur:SHARD', 'Mảnh Tướng', false],
    '🔮': ['cur:STONES', 'Đá Tiến Bậc', true],
    '📘': ['cur:EXP', 'EXP Tướng', true],
    '🏅': ['cur:GUILD_COIN', 'Xu Bang', true],
    '🏆': ['cur:PVP_COIN', 'Xu Đấu Trường', true],
    '🌀': ['cur:WARP', 'Lệnh Xuyên Không', true],
    '🎟': ['cur:NORMAL_TICKET', 'Vé Triệu Hồi Thường', false],
    '🧧': ['cur:TREASURE_TICKET', 'Vé Tầm Bảo', false],
    '🎏': ['cur:TREASURE_TICKET_PREMIUM', 'Vé Tầm Bảo Cao Cấp', false],
    '💗': ['cur:FRIENDSHIP', 'Điểm Tình Bạn', false],
    '💝': ['cur:SUMMON_POINT', 'Điểm Triệu Hồi', false],
    '✴': ['cur:SIGIL_SHARD', 'Mảnh Ấn Ký', true],
    '🧰': ['item:GEAR_CHEST', 'Rương Trang Bị', false],
    '📦': ['item:SHARD', 'Rương Chọn Mảnh Tướng', true],
};
const EMOJI_RE = new RegExp(`(${Object.keys(EMOJI_MAP).join('|')})\\uFE0F?`, 'gu');
const EMOJI_TEST = new RegExp(Object.keys(EMOJI_MAP).join('|'), 'u');
const SKIP_SEL = 'script,style,textarea,input,select,option,svg,canvas,.hv-pack-badge,[contenteditable],[data-no-pack]';
const NUM_AFTER = /^\s*[+×x−-]?\s*\d/;
const NUM_BEFORE = /\d[\d.,]*\s*[KMBkmb]?\s*$/;

function siblingText(node, dir) {
    let n = dir < 0 ? node.previousSibling : node.nextSibling;
    let s = '';
    while (n && s.length < 16) {
        const t = n.nodeType === 3 ? n.nodeValue : (n.textContent || '');
        s = dir < 0 ? t + s : s + t;
        n = dir < 0 ? n.previousSibling : n.nextSibling;
    }
    return s;
}

function swapTextNode(node) {
    const text = node.nodeValue;
    if (!text || !EMOJI_TEST.test(text)) return;
    const parent = node.parentElement;
    if (!parent || parent.closest(SKIP_SEL)) return;
    const before = siblingText(node, -1);
    const after = siblingText(node, 1);
    const frag = document.createDocumentFragment();
    let last = 0;
    let changed = false;
    EMOJI_RE.lastIndex = 0;
    let m;
    while ((m = EMOJI_RE.exec(text))) {
        const [key, label, needNum] = EMOJI_MAP[m[1]];
        const file = ICONS[key];
        if (!file) continue;
        if (needNum) {
            const pre = before + text.slice(0, m.index);
            const post = text.slice(m.index + m[0].length) + after;
            if (!NUM_AFTER.test(post) && !NUM_BEFORE.test(pre)) continue;
        }
        frag.append(text.slice(last, m.index));
        const img = document.createElement('img');
        img.className = 'hv-pack-emo';
        img.src = PACK_BASE + file;
        img.alt = m[1];
        img.title = label;
        img.draggable = false;
        img.style.cssText = 'height:1.25em;width:auto;vertical-align:-0.28em;display:inline-block;margin:0 0.05em;pointer-events:none';
        frag.append(img);
        last = m.index + m[0].length;
        changed = true;
    }
    if (!changed) return;
    frag.append(text.slice(last));
    node.replaceWith(frag);
}

function swapIn(root) {
    if (root.nodeType === 3) { swapTextNode(root); return; }
    if (root.nodeType !== 1 || root.closest?.(SKIP_SEL)) return;
    if (!EMOJI_TEST.test(root.textContent || '')) return;
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    const nodes = [];
    for (let n = walker.nextNode(); n; n = walker.nextNode()) nodes.push(n);
    nodes.forEach(swapTextNode);
}

function installEmojiSwap() {
    if (!ICONS || !ICONS['cur:GOLD'] || typeof document === 'undefined') return;
    const start = () => {
        swapIn(document.body);
        new MutationObserver((muts) => {
            for (const mu of muts) {
                if (mu.type === 'characterData') swapTextNode(mu.target);
                else mu.addedNodes.forEach(swapIn);
            }
        }).observe(document.body, { childList: true, subtree: true, characterData: true });
    };
    if (document.body) start(); else document.addEventListener('DOMContentLoaded', start, { once: true });
}

// Giữ đúng kích thước mà renderTalentIcon(size) yêu cầu ở cả ảnh gói và SVG fallback.
// Không ép ảnh gói phủ kín ô 60×60: SVG fallback chỉ render 46×46 nên sẽ gây lệch mapping.
const PACK_CSS = `
.hv-talent-sq-ico:has(> .hv-pack-ico){filter:none;line-height:0}
.hv-talent-sq-ico > .hv-pack-ico{object-fit:contain;border-radius:0;filter:none;display:block}
.hv-sref-skill-ico > .hv-pack-ico{border-radius:6px;filter:none}
`;

function installPackCss() {
    if (!ICONS || typeof document === 'undefined' || document.getElementById('hvbv-pack-css')) return;
    const st = document.createElement('style');
    st.id = 'hvbv-pack-css';
    st.textContent = PACK_CSS;
    document.head.appendChild(st);
}

installPackCss();
installEmojiSwap();

/** Khoá icon gốc cho một emoji tài nguyên (vd '💎' → 'cur:GEMS'), không có thì null. */
export function emojiIconKey(emoji) {
    const e = EMOJI_MAP[String(emoji || '').trim()];
    return e ? e[0] : null;
}
