// Classic — trạng thái dùng chung, tiện ích định dạng, toast, khóa thao tác.
// Dữ liệu lấy từ backend Spring (GET /api/state, /api/inventory); không dùng code giao diện cũ.

import { GameApi } from './api.js';
import { applyOriginalNames, loadOriginalNames } from './hero-map.js';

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

let toastTimer = null;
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

export async function refreshState() {
    await loadOriginalNames();
    state.data = applyOriginalNames(await GameApi.getState());
    try {
        state.inventoryData = await GameApi.getInventory();
    } catch {
        // túi đồ chỉ cần khi mở Túi
    }
    document.dispatchEvent(new CustomEvent('classic:state'));
}
