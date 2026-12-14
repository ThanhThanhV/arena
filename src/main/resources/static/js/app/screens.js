// Module app/screens.js — Epic 13: tiện ích dựng "màn" dạng dock (giữa HUD và thanh dưới) cho các tính năng mới.

const BACK_ARROW_SVG = '<svg viewBox="0 0 46 28" width="44" height="26" aria-hidden="true"><path d="M44 16 C31 12 22 12 16 14 L20 22 L3 12 L22 3 L17 9 C26 8 36 10 44 16 Z" fill="#facc15" stroke="#181209" stroke-width="2.4" stroke-linejoin="round"/></svg>';

const FACTION_META = {
    SCIENCE: { icon: '⚙️', name: 'Khoa Học', color: '#38bdf8' },
    MAGIC: { icon: '✨', name: 'Ma Pháp', color: '#22c55e' },
    COMBAT: { icon: '🔥', name: 'Chiến Đấu', color: '#ef4444' },
    DEMON: { icon: '😈', name: 'Ác Ma', color: '#a855f7' },
    DIVINE: { icon: '☀️', name: 'Thần Minh', color: '#facc15' },
    CHAOS: { icon: '🌀', name: 'Hỗn Loạn', color: '#f97316' }
};

/** Tạo (một lần) phần tử màn với id cho trước; CSS chung: .hv-e13-screen */
function ensureScreenEl(id, extraClass = '') {
    let el = document.getElementById(id);
    if (!el) {
        el = document.createElement('div');
        el.id = id;
        el.className = `modal-backdrop hv-e13-screen ${extraClass}`.trim();
        el.style.display = 'none';
        document.body.appendChild(el);
    }
    return el;
}

function fmtHms(sec) {
    const s = Math.max(0, Math.floor(sec || 0));
    return `${String(Math.floor(s / 3600)).padStart(2, '0')}:${String(Math.floor((s % 3600) / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
}

export { BACK_ARROW_SVG, FACTION_META, ensureScreenEl, fmtHms };
