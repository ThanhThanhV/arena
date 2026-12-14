// Module app/pickers.js — Popup chọn rương/tướng/set đỏ, tiện ích Thiên phú (talent)

import { GameApi } from '../api.js?v=hvbv125';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon } from '../item-icons.js?v=hvbv148';
import { assetLoader, escapeHtml, heroAvatarHtml, refreshState, showToast, state, withActionLock, withPreservedScroll } from './core.js';
import { renderInventoryModal } from './bag-shop.js';


function closeItemSelectModal() {
    const modal = document.getElementById('itemSelectModal');
    if (modal) {
        modal.style.display = 'none';
        modal.classList.remove('hv-awaken-pick-mode');
    }
    const body = document.getElementById('itemSelectBody');
    if (body) body.innerHTML = '';
}

function openChestHeroPickerPopup(item) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Tướng Nhận Mảnh`;

    if (heroes.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Bạn chưa sở hữu anh hùng nào.</div>';
        modal.style.display = 'flex';
        return;
    }

    let selectedHeroId = heroes[0].id;
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn anh hùng nhận mảnh từ ${escapeHtml(item.name)} (còn x${item.quantity})</div>
            <div class="picker-hero-grid">
                ${heroes.map(h => {
                    const isSel = h.id === selectedHeroId;
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-hid="${h.id}">
                            ${heroAvatarHtml(h, 42)}
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;font-weight:800;color:#b45309;">${h.shards}/${h.starUpShardCost} mảnh</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🎁 Xác Nhận Mở</button>
            </div>
        `;

        body.querySelectorAll('.picker-hero-tile').forEach(tile => {
            tile.onclick = () => {
                selectedHeroId = Number(tile.dataset.hid);
                render();
            };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, selectedHeroId);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.picker-hero-grid']);
    render();
    modal.style.display = 'flex';
}

const RED_EQUIP_SET_CHOICES = [
    { code: 'VALOR',    name: 'Bộ Chiến Thần',  accent: '#ef4444', bonus2: '2 món: +10% Công',              bonus4: '4 món: +12% Bạo kích' },
    { code: 'GUARDIAN', name: 'Bộ Thiết Vệ',    accent: '#38bdf8', bonus2: '2 món: +12% HP',                bonus4: '4 món: +18% Thủ' },
    { code: 'TEMPEST',  name: 'Bộ Cuồng Phong', accent: '#22d3ee', bonus2: '2 món: +10 Tốc',                bonus4: '4 món: +10% Công, +10 Tốc' },
    { code: 'ARCANE',   name: 'Bộ Huyền Bí',    accent: '#a855f7', bonus2: '2 món: +8% Công, +8% HP',       bonus4: '4 món: +14% Công, +8% Bạo' }
];

const RED_SIGIL_TYPE_CHOICES = [
    { code: 'ATTACK',  name: 'Ấn Công Kích',  stats: '+11% Công • +271 Công',          accent: '#ef4444' },
    { code: 'LIFE',    name: 'Ấn Sinh Mệnh',  stats: '+11% HP • +1.283 HP',            accent: '#22c55e' },
    { code: 'SPEED',   name: 'Ấn Tốc Độ',     stats: '+29 Tốc Độ • +7% HP',            accent: '#38bdf8' },
    { code: 'CRIT',    name: 'Ấn Bạo Kích',   stats: '+9% Bạo kích • +17% ST Bạo',     accent: '#f59e0b' },
    { code: 'GUARD',   name: 'Ấn Thủ Hộ',     stats: '+14% Thủ • +7% Miễn Thương',     accent: '#60a5fa' },
    { code: 'CONTROL', name: 'Ấn Khống Chế',  stats: '+11% CX H.Ứng • +11% Kháng H.Ứng', accent: '#a855f7' }
];

const RED_RELIC_SET_CHOICES = [
    { code: 'CRIMSON_FLAME',   name: 'Liệt Diễm Bá Vương',   accent: '#ef4444', bonus2: '2 món: +10% Công, +6% Bạo Kích',             bonus4: '4 món: +18% ST Bạo, +10% Tăng ST' },
    { code: 'VOID_AEGIS',      name: 'Bất Diệt Thánh Thuẫn', accent: '#38bdf8', bonus2: '2 món: +12% HP, +10% Thủ',                   bonus4: '4 món: +12% Miễn Thương, +12% Kháng Bạo' },
    { code: 'STORM_TEMPEST',   name: 'Cuồng Phong Cực Tốc',  accent: '#22d3ee', bonus2: '2 món: +18 Tốc Độ, +8% Công',                bonus4: '4 món: +12% Xuyên Giáp, +10% CX Hiệu Ứng' },
    { code: 'CELESTIAL_GRACE', name: 'Thiên Giới Thánh Quang', accent: '#facc15', bonus2: '2 món: +10% HP, +10% Trị Liệu',            bonus4: '4 món: +12% Kháng H.Ứng, +8% Né, +8% Miễn ST' }
];

function openRedEquipSetPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Bộ Trang Bị Đỏ`;

    let selectedSet = RED_EQUIP_SET_CHOICES[0].code;
    const slots = ['WEAPON', 'ARMOR', 'BOOTS', 'ACCESSORY'];
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 bộ để nhận nguyên 4 món Trang Bị Phẩm Đỏ (còn x${item.quantity})</div>
            <div class="hv-chest-pick-list">
                ${RED_EQUIP_SET_CHOICES.map(s => {
                    const isSel = s.code === selectedSet;
                    return `
                        <button type="button" class="hv-chest-set-card${isSel ? ' selected' : ''}" data-set="${s.code}" style="--set-accent:${s.accent};">
                            <div class="hv-chest-set-head">
                                <strong>${escapeHtml(s.name)}</strong>
                                <span class="hv-chest-red-tag">Phẩm Đỏ • 4 món</span>
                            </div>
                            <div class="hv-chest-set-icons">
                                ${slots.map(sl => `<span class="hv-chest-mini-ico">${renderEquipIcon(sl, s.code, 'RED', 34)}</span>`).join('')}
                            </div>
                            <div class="hv-chest-set-bonuses">
                                <div>${escapeHtml(s.bonus2)}</div>
                                <div>${escapeHtml(s.bonus4)}</div>
                            </div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🎁 Nhận Trọn Bộ</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-set-card').forEach(btn => {
            btn.onclick = () => { selectedSet = btn.dataset.set; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedSet);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-pick-list']);
    render();
    modal.style.display = 'flex';
}

function openRedSigilPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Ấn Ký Phẩm Đỏ`;

    let selectedType = RED_SIGIL_TYPE_CHOICES[0].code;
    const render = () => withPreservedScroll(body, () => {
        const cur = RED_SIGIL_TYPE_CHOICES.find(x => x.code === selectedType) || RED_SIGIL_TYPE_CHOICES[0];
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 Ấn Ký Phẩm Đỏ (kèm 2 kỹ năng ngẫu nhiên bậc II–III, còn x${item.quantity})</div>
            <div class="hv-chest-sigil-grid">
                ${RED_SIGIL_TYPE_CHOICES.map(s => {
                    const isSel = s.code === selectedType;
                    return `
                        <button type="button" class="hv-chest-sigil-tile${isSel ? ' selected' : ''}" data-stype="${s.code}" style="--set-accent:${s.accent};">
                            <span class="hv-chest-sigil-ico">${renderSigilIcon(s.code, 'RED', 44)}</span>
                            <div class="hv-chest-sigil-name">${escapeHtml(s.name)}</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="hv-chest-sigil-preview">
                <strong>${escapeHtml(cur.name)} • Phẩm Đỏ</strong>
                <div>${escapeHtml(cur.stats)}</div>
                <div style="font-size:10.5px;color:#b45309;font-weight:800;">✨ Nhận ngẫu nhiên 2 kỹ năng nội tại (Bậc II – III)</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🔮 Xác Nhận Nhận Ấn</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-sigil-tile').forEach(btn => {
            btn.onclick = () => { selectedType = btn.dataset.stype; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedType);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-sigil-grid']);
    render();
    modal.style.display = 'flex';
}

function openRedRelicSetPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Bộ Bảo Khí Đỏ`;

    let selectedSet = RED_RELIC_SET_CHOICES[0].code;
    const slots = ['CROWN', 'CHALICE', 'TOME', 'PENDANT'];
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 bộ để nhận nguyên 4 món Bảo Khí Phẩm Đỏ - Truyền Thuyết (còn x${item.quantity})</div>
            <div class="hv-chest-pick-list">
                ${RED_RELIC_SET_CHOICES.map(s => {
                    const isSel = s.code === selectedSet;
                    return `
                        <button type="button" class="hv-chest-set-card${isSel ? ' selected' : ''}" data-rset="${s.code}" style="--set-accent:${s.accent};">
                            <div class="hv-chest-set-head">
                                <strong>${escapeHtml(s.name)}</strong>
                                <span class="hv-chest-red-tag">Truyền Thuyết • 4 món</span>
                            </div>
                            <div class="hv-chest-set-icons">
                                ${slots.map(sl => `<span class="hv-chest-mini-ico">${renderRelicIcon(sl, s.code, 'LEGENDARY', 34)}</span>`).join('')}
                            </div>
                            <div class="hv-chest-set-bonuses">
                                <div>${escapeHtml(s.bonus2)}</div>
                                <div>${escapeHtml(s.bonus4)}</div>
                            </div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">👑 Nhận Trọn Bộ</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-set-card').forEach(btn => {
            btn.onclick = () => { selectedSet = btn.dataset.rset; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedSet);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-pick-list']);
    render();
    modal.style.display = 'flex';
}

function openHero5StarShardPickerPopup(item) {
    const allChoices = state.inventoryData?.fiveStarHeroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn 50 Mảnh Tướng 5★`;

    if (allChoices.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Không tìm thấy danh sách tướng 5★.</div>';
        modal.style.display = 'flex';
        return;
    }

    let factionFilter = 'ALL';
    let selectedCode = allChoices[0].templateCode;
    const factions = [
        { code: 'ALL', label: 'Tất cả' },
        { code: 'SCIENCE', label: 'Khoa Học' },
        { code: 'MAGIC', label: 'Phép Thuật' },
        { code: 'COMBAT', label: 'Chiến Đấu' },
        { code: 'DEMON', label: 'Ác Ma' },
        { code: 'DIVINE', label: 'Thần Minh' }
    ];

    const render = () => withPreservedScroll(body, () => {
        const filtered = factionFilter === 'ALL'
            ? allChoices
            : allChoices.filter(h => h.factionCode === factionFilter);
        if (!filtered.some(h => h.templateCode === selectedCode) && filtered.length > 0) {
            selectedCode = filtered[0].templateCode;
        }
        const curHero = allChoices.find(h => h.templateCode === selectedCode) || filtered[0];

        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:5px;">Chọn 1 tướng 5★ (SSR) để nhận ngay +50 Mảnh (còn x${item.quantity})</div>
            <div class="hv-chest-hero-filters">
                ${factions.map(f => `<button type="button" class="hv-tcat-btn${factionFilter === f.code ? ' active' : ''}" data-hf="${f.code}">${f.label}</button>`).join('')}
            </div>
            <div class="picker-hero-grid" style="max-height:260px;overflow-y:auto;">
                ${filtered.map(h => {
                    const isSel = h.templateCode === selectedCode;
                    const ava = assetLoader.getHeroAvatar(h.assetKey);
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-tcode="${h.templateCode}">
                            <div class="hv-chest-h5-ava" style="border-color:${h.factionColor || '#f59e0b'};">
                                ${ava ? `<img src="${ava.src}" alt="${escapeHtml(h.name)}">` : `<span>⭐</span>`}
                                <span class="hv-chest-h5-badge" style="background:${h.owned ? '#16a34a' : '#dc2626'};">${h.owned ? 'Đã có' : 'Mới'}</span>
                            </div>
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:9.5px;font-weight:800;color:${h.factionColor || '#b45309'};">${escapeHtml(h.factionName)} • ${h.currentShards} mảnh</div>
                        </button>
                    `;
                }).join('')}
            </div>
            ${curHero ? `
                <div class="hv-chest-sigil-preview" style="margin-top:6px;">
                    <strong>${escapeHtml(curHero.name)} • ${escapeHtml(curHero.factionName)} (${escapeHtml(curHero.roleName)})</strong>
                    <div style="font-size:10.5px;color:#b45309;font-weight:800;">⭐ Nhận ngay +50 Mảnh ${escapeHtml(curHero.name)} ${curHero.owned ? '(cộng thẳng vào tướng để Thức Tỉnh)' : '(vào Túi Mảnh — đủ 50 mảnh ghép ngay tướng 5★)'}</div>
                </div>
            ` : ''}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">⭐ Nhận 50 Mảnh</button>
            </div>
        `;
        body.querySelectorAll('[data-hf]').forEach(b => {
            b.onclick = () => { factionFilter = b.dataset.hf; render(); };
        });
        body.querySelectorAll('.picker-hero-tile[data-tcode]').forEach(tile => {
            tile.onclick = () => { selectedCode = tile.dataset.tcode; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedCode);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.picker-hero-grid']);
    render();
    modal.style.display = 'flex';
}

function openChestSelectorForItem(item) {
    const kind = item?.selectionKind || (item?.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
    if (kind === 'EQUIP_SET') { openRedEquipSetPickerPopup(item); return true; }
    if (kind === 'SIGIL_TYPE') { openRedSigilPickerPopup(item); return true; }
    if (kind === 'RELIC_SET') { openRedRelicSetPickerPopup(item); return true; }
    if (kind === 'HERO_5STAR_TEMPLATE') { openHero5StarShardPickerPopup(item); return true; }
    if (kind === 'OWNED_HERO') { openChestHeroPickerPopup(item); return true; }
    return false;
}

const TALENT_ROMAN = ['I', 'II', 'III', 'IV'];

function talentRoman(grade) {
    return TALENT_ROMAN[Math.max(0, Math.min(3, (grade || 1) - 1))];
}

function talentGradeColor(grade) {
    if (grade >= 4) return '#facc15';
    if (grade === 3) return '#c084fc';
    if (grade === 2) return '#38bdf8';
    return '#4ade80';
}

function talentCategoryBg(category, grade = 1) {
    if (grade >= 4) {
        return 'radial-gradient(circle at 50% 42%, #fff1f2 0%, #ef4444 52%, #7f1d1d 100%)';
    }
    if (category === 'OFFENSE') {
        return 'radial-gradient(circle at 50% 42%, #fff7cc 0%, #f59e0b 52%, #9a3412 100%)';
    }
    if (category === 'DEFENSE') {
        return 'radial-gradient(circle at 50% 42%, #e0f2fe 0%, #38bdf8 52%, #1e3a8a 100%)';
    }
    return 'radial-gradient(circle at 50% 42%, #f3e8ff 0%, #a855f7 52%, #3b0764 100%)';
}

export {
    closeItemSelectModal, openChestSelectorForItem, talentRoman, talentGradeColor, talentCategoryBg
};
