// Module app/faction-summon.js — Epic 13 / BL-60: "Triệu Hồi Hệ" theo ảnh gốc Học Viện Bá Vương.
// 3 tab: Triệu Hồi Hệ (chọn thẻ hệ, tốn Bảo Thạch Ma Lực) · Chuyển đổi (Lệnh Xuyên Không) · Tiệm hệ (Thẻ Anh Hùng → tướng 5★).

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, findHero, refreshState, showToast, state, withActionLock } from './core.js';
import { dockScreen, undockScreen } from './shell.js';
import { BACK_ARROW_SVG, FACTION_META, ensureScreenEl } from './screens.js';

const fs = { tab: 'summon', faction: 'SCIENCE', data: null, heroId: null };

function heroImg(assetKey, cls = '') {
    const img = assetKey ? (assetLoader.getHeroAvatar(assetKey) || assetLoader.getHeroImage(assetKey)) : null;
    return img ? `<img class="${cls}" src="${img.src}" alt="">` : '<span class="hv-fs-noimg">👤</span>';
}

function deployedIds() {
    return new Set((state.data.formationSlots || []).map(s => s.heroInstanceId).filter(Boolean));
}

function render() {
    const el = ensureScreenEl('factionSummonScreen');
    const d = fs.data;
    if (!d) return;
    let body = '';
    if (fs.tab === 'summon') {
        body = `
            <div class="hv-fs-cards">
                ${Object.entries(FACTION_META).filter(([k]) => k !== 'CHAOS').map(([k, m]) => `
                    <button type="button" class="hv-fs-card ${fs.faction === k ? 'sel' : ''}" data-fs-faction="${k}" style="--fc:${m.color}">
                        <span class="hv-fs-card-ico">${m.icon}</span><small>${m.name}</small>
                    </button>`).join('')}
            </div>
            <div class="hv-fs-desc">Triệu hồi ngẫu nhiên Anh Hùng <b>4–5★</b> hệ <b style="color:${FACTION_META[fs.faction].color}">${FACTION_META[fs.faction].name}</b><br>
                Mỗi lần tốn <b>1 💠 Bảo Thạch Ma Lực</b>, nhận <b>${d.cardsPerSummon} 🃏 Thẻ Anh Hùng</b></div>
            <div class="hv-fs-cta">
                <button type="button" class="hv-tb-btn gold" id="fsSummon1"><span>Triệu Hồi</span><small>💠 1</small></button>
                <button type="button" class="hv-tb-btn gold" id="fsSummon10"><span>Triệu Hồi ×10</span><small>💠 10</small></button>
            </div>`;
    } else if (fs.tab === 'transmute') {
        const deployed = deployedIds();
        const heroes = (state.data.heroes || []).filter(h => h.rarity !== 'R' && !deployed.has(h.id));
        const sel = heroes.find(h => h.id === fs.heroId);
        body = `
            <div class="hv-fs-desc">Dùng <b>🌀 Lệnh Xuyên Không</b> đổi tướng thành tướng <b>khác cùng hệ, cùng độ hiếm</b> (giữ cấp, bậc, sao).<br>
                Tướng 4★: 1 lệnh • Tướng 5★: 2 lệnh. Tướng đang ra trận không đổi được.</div>
            <div class="hv-fs-grid">
                ${heroes.map(h => `
                    <button type="button" class="hv-fs-hero ${fs.heroId === h.id ? 'sel' : ''}" data-fs-hero="${h.id}" title="${escapeHtml(h.name)}">
                        ${heroImg(h.assetKey)}<small>${escapeHtml(h.name)} ${h.rarity === 'SSR' ? '5★' : '4★'}</small>
                    </button>`).join('') || '<div class="hv-forge-empty">Chưa có tướng 4–5★ rảnh để chuyển đổi.</div>'}
            </div>
            <div class="hv-fs-cta">
                <button type="button" class="hv-tb-btn green" id="fsTransmute" ${sel ? '' : 'disabled'}>
                    <span>Chuyển đổi</span><small>🌀 ${sel ? (sel.rarity === 'SSR' ? 2 : 1) : '-'}</small></button>
            </div>`;
    } else {
        body = `
            <div class="hv-fs-desc">Dùng <b>🃏 Thẻ Anh Hùng</b> (nhận từ Triệu Hồi Hệ) đổi <b>Anh Hùng 5★</b> tự chọn.</div>
            <div class="hv-fs-shop">
                ${d.shop.map(e => `
                    <div class="hv-fs-shop-item" style="--fc:${e.factionColor}">
                        ${heroImg(e.assetKey)}
                        <strong>${escapeHtml(e.name)}</strong><small>${escapeHtml(e.factionName)} • 5★</small>
                        <button type="button" class="hv-pvp-fight" data-fs-buy="${e.templateCode}" ${d.heroCards >= e.cost ? '' : 'disabled'}>🃏 ${e.cost}</button>
                    </div>`).join('')}
            </div>`;
    }
    el.innerHTML = `
        <div class="hv-fs-sheet">
            <div class="hv-tb-tabs">
                <button type="button" class="hv-tb-tab ${fs.tab === 'summon' ? 'active' : ''}" data-fs-tab="summon">Triệu Hồi Hệ</button>
                <button type="button" class="hv-tb-tab ${fs.tab === 'transmute' ? 'active' : ''}" data-fs-tab="transmute">Chuyển đổi</button>
                <button type="button" class="hv-tb-tab ${fs.tab === 'shop' ? 'active' : ''}" data-fs-tab="shop">Tiệm hệ</button>
            </div>
            <div class="hv-fs-currency">
                <span title="Bảo Thạch Ma Lực">💠 <b>${d.magicCrystals}</b></span>
                <span title="Lệnh Xuyên Không">🌀 <b>${d.transmuteOrders}</b></span>
                <span title="Thẻ Anh Hùng">🃏 <b>${d.heroCards}</b></span>
            </div>
            <div class="hv-fs-body">${body}</div>
            <div class="hv-e13-foot">
                <button type="button" class="hv-bag-back-btn" id="fsBack" title="Quay lại">${BACK_ARROW_SVG}</button>
                <span class="hv-e13-bal">Nguồn 💠🌀🃏: Tầm Bảo, Lịch Luyện</span>
            </div>
        </div>`;

    el.querySelectorAll('[data-fs-tab]').forEach(b => { b.onclick = () => { fs.tab = b.dataset.fsTab; fs.heroId = null; render(); }; });
    el.querySelectorAll('[data-fs-faction]').forEach(b => { b.onclick = () => { fs.faction = b.dataset.fsFaction; render(); }; });
    el.querySelectorAll('[data-fs-hero]').forEach(b => { b.onclick = () => { fs.heroId = Number(b.dataset.fsHero); render(); }; });
    el.querySelector('#fsBack').onclick = () => undockScreen('fsummon');
    const act = (fn) => withActionLock(async () => {
        try {
            const res = await fn();
            fs.data = res.state;
            await refreshState();
            fs.heroId = null;
            render();
            const names = (res.pulls || []).map(p => `${p.name}${p.rarity === 'SSR' ? ' 5★' : ' 4★'}`).join(', ');
            showToast(names ? `✨ ${res.message}: ${names}` : `🌀 ${res.message}`);
        } catch (e) { showToast(e.message, true); }
    });
    el.querySelector('#fsSummon1')?.addEventListener('click', () => act(() => GameApi.factionSummon(fs.faction, 1)));
    el.querySelector('#fsSummon10')?.addEventListener('click', () => act(() => GameApi.factionSummon(fs.faction, 10)));
    el.querySelector('#fsTransmute')?.addEventListener('click', () => {
        const h = findHero(fs.heroId);
        if (h) act(() => GameApi.transmuteHero(h.id));
    });
    el.querySelectorAll('[data-fs-buy]').forEach(b => b.addEventListener('click', () => act(() => GameApi.buyFactionHero(b.dataset.fsBuy))));
}

async function openFactionSummonScreen(tab) {
    try {
        if (tab) fs.tab = tab;
        fs.data = await GameApi.getFactionSummon();
        render();
        dockScreen('fsummon');
    } catch (e) {
        showToast(e.message, true);
    }
}

export { openFactionSummonScreen };
