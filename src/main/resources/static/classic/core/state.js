// Classic — trạng thái dùng chung, tiện ích định dạng, toast, khóa thao tác.
// Dữ liệu lấy từ backend Spring (GET /api/state, /api/inventory); không dùng code giao diện cũ.

import { GameApi, getApiMutationSeq } from './api.js';

export const state = {
    data: null,
    inventoryData: null,
    inventoryTab: 'items',
    actionBusy: false,
};

/** Ảnh tướng của backend: chưa có trong client classic (sẽ thay bằng ảnh / Spine tướng). */
export const assetLoader = {
    getHeroAvatar() {
        return null;
    },
};

export function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
}

export function fmtCompact(n) {
    const val = Number(n || 0);
    const abs = Math.abs(val);
    if (abs >= 999_500_000_000) return `${(val / 1e12).toFixed(2).replace(/\.?0+$/, '')}T`;
    if (abs >= 999_500_000) return `${(val / 1e9).toFixed(2).replace(/\.?0+$/, '')}B`;
    if (abs >= 999_500) return `${(val / 1e6).toFixed(2).replace(/\.?0+$/, '')}M`;
    if (abs >= 100_000) return `${(val / 1e3).toFixed(1).replace(/\.0$/, '')}K`;
    return fmtNum(val);
}

export function escapeHtml(value) {
    return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

export function findHero(id) {
    return state.data?.heroes?.find(h => h.id === id) || null;
}

/** Tính năng liên server: game đang có một server nên mọi lối vào chỉ báo sắp ra mắt. */
export const crossServerSoon = (name) => showToast(`${name} (liên server) sắp ra mắt.`);

let toastTimer = null;
let toastAction = null; // (nội dung lỗi) → {label, run} hoặc null: nút bấm kèm thông báo
export function setToastAction(fn) { toastAction = fn; }

export function showToast(message, isError = false) {
    const text = String(message || '').trim();
    if (!text) return;
    let box = document.getElementById('toastContainer');
    if (!box) {
        box = document.createElement('div');
        box.id = 'toastContainer';
        document.body.appendChild(box);
    }
    box.innerHTML = '';
    const el = document.createElement('div');
    el.className = `toast${isError ? ' error' : ''}`;
    el.textContent = text;
    box.appendChild(el);
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.remove(), isError ? 2800 : 1900);
    const act = toastAction?.(text);
    if (!act) return;
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'toast-act';
    btn.textContent = act.label;
    btn.onclick = (ev) => { ev.stopPropagation(); el.remove(); act.run(); };
    el.appendChild(btn);
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.remove(), 5000);
}

export async function withActionLock(fn) {
    if (state.actionBusy) return;
    state.actionBusy = true;
    try {
        await fn();
    } finally {
        state.actionBusy = false;
    }
}

let refreshStatePromise = null;
let refreshStatePromiseSeq = -1;
let refreshHeaderPromise = null;
let lastStateAt = 0;
let lastStateMutationSeq = -1;
let lastHeaderAt = 0;
let lastHeaderMutationSeq = -1;
let summarySupported = true;

/**
 * Cập nhật nhanh thanh tài nguyên & cấp độ (header) qua `/api/state/summary` (< 5ms).
 * Nếu backend cũ chưa có `/api/state/summary` hoặc `state.data` chưa khởi tạo, tự fallback sang `refreshState()`.
 */
export async function refreshHeader(opts = {}) {
    if (!state.data || !summarySupported) {
        return refreshState(opts);
    }
    const seq = getApiMutationSeq();
    if (!opts.force && Date.now() - lastHeaderAt < 600 && lastHeaderMutationSeq === seq) {
        return state.data;
    }
    if (refreshHeaderPromise && !opts.force) {
        return refreshHeaderPromise;
    }
    refreshHeaderPromise = GameApi.getStateSummary(opts.force ? { force: true } : undefined)
        .then((profile) => {
            if (profile && state.data) {
                state.data.profile = profile;
                lastHeaderAt = Date.now();
                lastHeaderMutationSeq = seq;
                document.dispatchEvent(new CustomEvent('classic:state'));
            }
            return state.data;
        })
        .catch((err) => {
            if (err?.status === 404) {
                summarySupported = false;
                return refreshState(opts);
            }
            return state.data;
        })
        .finally(() => {
            refreshHeaderPromise = null;
        });
    return refreshHeaderPromise;
}

/**
 * Làm mới trạng thái game từ backend (gộp các lời gọi trùng đang bay).
 * Mặc định KHÔNG gọi `/api/inventory` để cắt 50% độ trễ trên mọi màn hình — chỉ nạp khi `includeInventory: true` (màn Túi).
 */
export async function refreshState(opts = {}) {
    const includeInventory = Boolean(opts && opts.includeInventory);
    const force = Boolean(opts && opts.force);
    const seq = getApiMutationSeq();

    if (!force && !includeInventory && state.data
        && Date.now() - lastStateAt < 500 && lastStateMutationSeq === seq) {
        return state.data;
    }

    if (refreshStatePromise && !force && !includeInventory && refreshStatePromiseSeq === seq) {
        return refreshStatePromise;
    }

    const reqOpts = (force || seq !== lastStateMutationSeq) ? { force: true } : undefined;
    const task = (async () => {
        if (includeInventory) {
            const [st, inv] = await Promise.all([
                GameApi.getState(reqOpts),
                GameApi.getInventory(reqOpts).catch(() => state.inventoryData),
            ]);
            state.data = st;
            state.inventoryData = inv;
        } else {
            state.data = await GameApi.getState(reqOpts);
        }
        lastStateAt = Date.now();
        lastStateMutationSeq = seq;
        lastHeaderAt = lastStateAt;
        lastHeaderMutationSeq = seq;
        document.dispatchEvent(new CustomEvent('classic:state'));
        return state.data;
    })();

    if (!includeInventory) {
        refreshStatePromiseSeq = seq;
        refreshStatePromise = task.finally(() => {
            if (refreshStatePromise === task) {
                refreshStatePromise = null;
                refreshStatePromiseSeq = -1;
            }
        });
        return refreshStatePromise;
    }
    return task;
}
