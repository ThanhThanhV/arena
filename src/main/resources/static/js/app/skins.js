// Module app/skins.js — Skin tướng (bản demo thử cơ chế: mua bằng 💎, mặc/tháo; ảnh mẫu = đổi tông màu ảnh gốc).

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtNum, refreshState, showToast, withActionLock } from './core.js';

function popupEl() {
    let el = document.getElementById('hvSkinModal');
    if (!el) {
        el = document.createElement('div');
        el.id = 'hvSkinModal';
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        el.onclick = (e) => { if (e.target === el) el.style.display = 'none'; };
        document.body.appendChild(el);
    }
    return el;
}

function preview(hero, skin) {
    const key = skin?.assetKey || hero.baseAssetKey;
    const img = assetLoader.getHeroImage(key) || assetLoader.getHeroAvatar(key);
    const filter = skin?.cssFilter ? `filter:${skin.cssFilter};` : '';
    return img
        ? `<img src="${img.src}" alt="" style="${filter}">`
        : `<span style="${filter}">${escapeHtml((hero.heroName || '?').slice(0, 2))}</span>`;
}

/**
 * @param {object} hero HeroDto đang mở
 * @param {Function} onChanged gọi lại sau khi mua/mặc để vẽ lại chi tiết tướng
 */
async function openSkinPopup(hero, onChanged) {
    try {
        const data = await GameApi.getHeroSkins(hero.id);
        render(data, hero, onChanged);
    } catch (e) { showToast(e.message, true); }
}

function render(data, hero, onChanged) {
    // Ảnh gốc: nếu đang mặc skin có ảnh riêng thì hero.assetKey đã đổi — dùng mã mẫu tướng để lấy ảnh gốc.
    const base = { heroName: data.heroName, baseAssetKey: (hero.templateCode || '').toLowerCase() };
    const cards = [{ code: 'DEFAULT', name: 'Mặc định', description: 'Trang phục gốc của tướng.', owned: true, equipped: !data.equippedCode, gemCost: 0 }]
        .concat(data.skins);
    const el = popupEl();
    el.innerHTML = `
        <div class="hv-upg-shell hv-afk-shell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon"><span class="hv-upg-ribbon-text">Skin <span class="hv-upg-ribbon-accent">${escapeHtml(data.heroName)}</span></span></div>
            <div class="hv-upg-card"><div class="hv-upg-inner">
                ${data.skins.length ? '' : '<div class="hv-fr-empty">Tướng này chưa có skin.</div>'}
                <div class="hv-skin-grid">${cards.map(s => `
                    <div class="hv-skin-card${s.equipped ? ' on' : ''}">
                        <div class="hv-skin-pv">${preview(base, s.code === 'DEFAULT' ? null : s)}${s.equipped ? '<i>Đang mặc</i>' : ''}</div>
                        <b>${escapeHtml(s.name)}</b>
                        <small>${escapeHtml(s.description || '')}</small>
                        ${s.equipped ? '<button type="button" class="hv-fr-btn" disabled>Đang mặc</button>'
                            : s.owned ? `<button type="button" class="hv-fr-btn ok" data-equip="${s.code}">Mặc</button>`
                                : `<button type="button" class="hv-fr-btn gift" data-buy="${s.code}">Mua ${fmtNum(s.gemCost)}💎</button>`}
                    </div>`).join('')}</div>
                <div class="hv-fr-tip">Bản demo: skin chưa cộng chỉ số và chưa đổi hình trong trận.</div>
            </div></div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
    el.style.display = 'flex';
    const run = (fn, msg) => withActionLock(async () => {
        try {
            const res = await fn();
            showToast(msg);
            await refreshState();
            render(res, hero, onChanged);
            onChanged?.();
        } catch (e) { showToast(e.message, true); }
    });
    el.querySelectorAll('[data-buy]').forEach(b => b.onclick = () => run(() => GameApi.buyHeroSkin(hero.id, b.dataset.buy), 'Đã mua và mặc skin mới!'));
    el.querySelectorAll('[data-equip]').forEach(b => b.onclick = () => run(() => GameApi.equipHeroSkin(hero.id, b.dataset.equip), 'Đã đổi skin!'));
}

export { openSkinPopup };
