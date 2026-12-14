// Module app/vs-intro.js — Nhóm 2: màn chuẩn bị trận (VS + đội địch trên sân) trước khi phát diễn hoạt.
// Trận đã được server tính xong, màn này chỉ để người chơi xem đội hình hai bên rồi chọn
// "Khiêu chiến" (xem diễn hoạt) hoặc "Ra trận nhanh" (nhảy thẳng tới kết quả).

import { assetLoader, escapeHtml, fmtNum } from './core.js';

// Dùng chung khóa cài đặt với extras.js (Thông tin cá nhân → Cài đặt → "Vào thẳng trận").
const LS_KEY = 'hv-settings';

function readSettings() {
    try { return JSON.parse(localStorage.getItem(LS_KEY) || '{}'); } catch { return {}; }
}
function readSkipPref() {
    return Boolean(readSettings().skipVsIntro);
}
function writeSkipPref(v) {
    try { localStorage.setItem(LS_KEY, JSON.stringify({ ...readSettings(), skipVsIntro: Boolean(v) })); } catch { /* bỏ qua */ }
}

function unitHtml(u) {
    const img = assetLoader.getHeroAvatar(u.assetKey);
    const fc = u.factionColor || '#94a3b8';
    return `<div class="hv-vsi-unit${u.boss ? ' boss' : ''}" style="--fc:${fc}">
        <div class="hv-vsi-ava">${img ? `<img src="${img.src}" alt="">` : `<span>${escapeHtml((u.name || '?').slice(0, 2))}</span>`}
            <b>Lv.${u.level}</b>${u.boss ? '<i>BOSS</i>' : ''}</div>
        <small>${escapeHtml(u.name || '')}</small>
    </div>`;
}

/**
 * Hiện màn VS trong #arenaView. Trả về Promise<'play'|'skip'>.
 * @param {object} report BattleReportDto
 * @param {{playerName:string, playerPower:number, enemyName:string, enemyPower:number}} info
 */
function showVsIntro(report, info) {
    const host = document.getElementById('arenaView');
    document.getElementById('hvVsIntro')?.remove();
    if (!host || readSkipPref()) return Promise.resolve('play');

    const units = report.initialUnits || [];
    const mine = units.filter(u => u.playerSide).sort((a, b) => a.slotIndex - b.slotIndex);
    const foes = units.filter(u => !u.playerSide).sort((a, b) => a.slotIndex - b.slotIndex);
    const ratio = info.enemyPower > 0 ? info.playerPower / info.enemyPower : 2;
    const hint = ratio >= 1.15 ? ['easy', 'Ưu thế'] : ratio >= 0.9 ? ['even', 'Cân sức'] : ['hard', 'Nguy hiểm'];

    const el = document.createElement('div');
    el.id = 'hvVsIntro';
    el.className = 'hv-vsi';
    el.innerHTML = `
        <div class="hv-vsi-head">
            <div class="side me"><strong>${escapeHtml(info.playerName)}</strong><span>LỰC CHIẾN <b>${fmtNum(info.playerPower)}</b></span>
                <em>✡ ${escapeHtml(report.playerAura?.name || '')}</em></div>
            <div class="hv-vsi-vs">VS</div>
            <div class="side foe"><strong>${escapeHtml(info.enemyName)}</strong><span>LỰC CHIẾN <b>${fmtNum(info.enemyPower)}</b></span>
                <em>✡ ${escapeHtml(report.enemyAura?.name || '')}</em></div>
        </div>
        <div class="hv-vsi-field">
            <div class="hv-vsi-team foe">${foes.map(unitHtml).join('')}</div>
            <div class="hv-vsi-mid"><span class="hv-vsi-hint ${hint[0]}">${hint[1]}</span></div>
            <div class="hv-vsi-team me">${mine.map(unitHtml).join('')}</div>
        </div>
        <label class="hv-vsi-skip"><input type="checkbox" id="hvVsiSkipPref"> Lần sau vào thẳng trận (bật lại ở Cài đặt)</label>
        <div class="hv-vsi-actions">
            <button type="button" class="hv-vsi-btn quick" data-vsi="skip">⏩ Ra trận nhanh</button>
            <button type="button" class="hv-vsi-btn go" data-vsi="play">⚔️ Khiêu chiến</button>
        </div>`;
    host.appendChild(el);

    return new Promise(resolve => {
        el.querySelectorAll('[data-vsi]').forEach(b => b.addEventListener('click', () => {
            if (el.querySelector('#hvVsiSkipPref')?.checked) writeSkipPref(true);
            el.remove();
            resolve(b.dataset.vsi);
        }));
    });
}

export { showVsIntro };
