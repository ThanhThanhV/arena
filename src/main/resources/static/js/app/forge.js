// Module app/forge.js — Epic 12 / BL-57: màn "Đúc" riêng như bản gốc Học Viện Bá Vương.
// Tab Trang Bị / Ấn Ký; buồng ghép lục giác 3 → 1 (1 món chính + 2 nguyên liệu cùng phẩm → phẩm kế tiếp),
// tỉ lệ thành công 100%, chi phí Vàng, chọn số lần ghép (−/+), "Thêm nhanh", "Ghép", "Tái luyện Ấn Ký".
// Dùng lại API có sẵn: POST /api/equipment/{id}/forge và POST /api/sigils/{id}/synthesize.

import { GameApi } from '../api.js?v=hvbv125';
import { renderEquipIcon, renderSigilIcon } from '../item-icons.js?v=hvbv148';
import { escapeHtml, fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { dockScreen, undockScreen } from './shell.js';
import { openInventoryModal } from './inventory.js';

const GRADE_NEXT = { GREEN: 'BLUE', BLUE: 'PURPLE', PURPLE: 'RED', RED: 'GOLD', GOLD: null };
const GRADE_NAME = { GREEN: 'Lục', BLUE: 'Lam', PURPLE: 'Tím', RED: 'Đỏ', GOLD: 'Vàng' };
const GRADE_COLOR = { GREEN: '#22c55e', BLUE: '#38bdf8', PURPLE: '#c084fc', RED: '#ef4444', GOLD: '#facc15' };

const forge = { tab: 'equip', targetId: null, times: 1 };

function ensureScreen() {
    let el = document.getElementById('forgeScreen');
    if (!el) {
        el = document.createElement('div');
        el.id = 'forgeScreen';
        el.className = 'modal-backdrop hv-forge-screen';
        el.style.display = 'none';
        document.body.appendChild(el);
    }
    return el;
}

/** Danh sách món chính có thể ghép (chưa mặc, đủ 2 nguyên liệu cùng phẩm). */
function candidates() {
    if (forge.tab === 'equip') {
        const free = (state.data.equipments || []).filter(e => !e.equippedHeroId && GRADE_NEXT[e.grade]);
        const countByGrade = {};
        free.forEach(e => { countByGrade[e.grade] = (countByGrade[e.grade] || 0) + 1; });
        return free
            .filter(e => countByGrade[e.grade] >= 3)
            .sort((a, b) => b.enhanceLevel - a.enhanceLevel || a.id - b.id)
            .map(e => ({
                id: e.id, grade: e.grade, name: `${e.slotName} ${e.setName || ''}`.trim(),
                cost: e.forgeGoldCost, available: countByGrade[e.grade] - 1,
                icon: (size) => renderEquipIcon(e.slotType, e.setType, e.grade, size),
                nextIcon: (size) => renderEquipIcon(e.slotType, e.setType, GRADE_NEXT[e.grade], size),
                fodderKey: e.grade
            }));
    }
    return (state.data.sigils || [])
        .filter(s => !s.equippedHeroId && s.canSynthesize)
        .map(s => ({
            id: s.id, grade: s.grade, name: s.typeName,
            cost: s.synthesizeGoldCost, available: s.availableFodderCount,
            icon: (size) => renderSigilIcon(s.sigilType, s.grade, size),
            nextIcon: (size) => renderSigilIcon(s.sigilType, GRADE_NEXT[s.grade] || s.grade, size),
            fodderKey: `${s.sigilType}|${s.grade}`
        }));
}

function hex(cls, inner, color, label) {
    return `<div class="hv-forge-hex ${cls}" style="--hex-col:${color || '#64748b'};">
        <div class="hv-forge-hex-in">${inner || '<span class="hv-forge-plus">+</span>'}</div>
        ${label ? `<small>${escapeHtml(label)}</small>` : ''}
    </div>`;
}

function render() {
    const el = ensureScreen();
    const list = candidates();
    let target = list.find(c => c.id === forge.targetId) || null;
    if (!target) forge.targetId = null;
    // Số lần ghép tối đa với cùng nhóm nguyên liệu: mỗi lần dùng 3 món
    const sameGroup = target ? list.filter(c => c.fodderKey === target.fodderKey).length : 0;
    const maxTimes = target ? Math.max(1, Math.floor((sameGroup + 0) / 3) || 1) : 1;
    forge.times = Math.max(1, Math.min(forge.times, maxTimes));
    const gold = state.data.profile.gold;
    const totalCost = target ? target.cost * forge.times : 0;
    const col = target ? GRADE_COLOR[target.grade] : null;
    const nextGrade = target ? GRADE_NEXT[target.grade] : null;

    el.innerHTML = `
        <div class="hv-forge-sheet">
            <div class="hv-forge-tabs">
                <button type="button" class="hv-forge-tab ${forge.tab === 'equip' ? 'active' : ''}" data-forge-tab="equip">Trang Bị</button>
                <button type="button" class="hv-forge-tab ${forge.tab === 'sigil' ? 'active' : ''}" data-forge-tab="sigil">Ấn Ký</button>
                <span class="hv-forge-help" title="Ghép 3 món cùng phẩm chất (chưa trang bị) thành 1 món phẩm cao hơn. Món chính giữ nguyên loại/bộ, cấp cường hóa của nguyên liệu được hoàn Vàng.">?</span>
            </div>
            <div class="hv-forge-chamber">
                <div class="hv-forge-ring"></div>
                ${hex('in a', target ? target.icon(46) : '', col, target ? 'Chính' : '')}
                ${hex('in b', target ? target.icon(46) : '', col, target ? 'Nguyên liệu' : '')}
                ${hex('in c', target ? target.icon(46) : '', col, target ? 'Nguyên liệu' : '')}
                ${hex('out', target ? target.nextIcon(54) : '<span class="hv-forge-q">?</span>', nextGrade ? GRADE_COLOR[nextGrade] : '#38bdf8', '')}
                <div class="hv-forge-rate">${target ? `Tỉ lệ thành công <b>100%</b><br>Tiêu hao 🪙 <b class="${gold < totalCost ? 'lack' : ''}">${fmtNum(totalCost)}</b>` : 'Chọn món ở dưới hoặc bấm <b>Thêm nhanh</b>'}</div>
                <div class="hv-forge-points">Có thể ghép<br><b>${list.length}</b></div>
            </div>
            <div class="hv-forge-note">${forge.tab === 'equip'
                ? 'Trang bị cấp thấp cùng phẩm chất có thể ghép trang bị cấp cao'
                : 'Ấn Ký cấp thấp cùng loại có thể ghép Ấn Ký cấp cao'}${target ? ` — <b style="color:${col}">${GRADE_NAME[target.grade]}</b> → <b style="color:${GRADE_COLOR[nextGrade]}">${GRADE_NAME[nextGrade]}</b>` : ''}</div>
            <div class="hv-forge-actions">
                <button type="button" class="hv-upg-btn green" id="forgeQuickAdd">Thêm nhanh</button>
                <div class="hv-forge-qty">
                    <button type="button" id="forgeMinus">−</button><span>${forge.times}</span><button type="button" id="forgePlus">+</button>
                </div>
                <button type="button" class="hv-upg-btn yellow" id="forgeGo" ${target ? '' : 'disabled'}>Ghép</button>
            </div>
            <div class="hv-forge-list">
                ${list.length ? list.map(c => `
                    <button type="button" class="hv-forge-cand ${c.id === forge.targetId ? 'sel' : ''}" data-forge-id="${c.id}" title="${escapeHtml(c.name)} (${GRADE_NAME[c.grade]})">
                        ${c.icon(40)}<small>${escapeHtml(c.name)}</small>
                    </button>`).join('')
                : `<div class="hv-forge-empty">Chưa có ${forge.tab === 'equip' ? 'trang bị' : 'Ấn Ký'} nào đủ 3 món cùng phẩm chất (chưa mặc).</div>`}
            </div>
            <div class="hv-forge-foot">
                <button type="button" class="hv-bag-back-btn" id="forgeBack" title="Quay lại">
                    <svg viewBox="0 0 46 28" width="44" height="26" aria-hidden="true"><path d="M44 16 C31 12 22 12 16 14 L20 22 L3 12 L22 3 L17 9 C26 8 36 10 44 16 Z" fill="#facc15" stroke="#181209" stroke-width="2.4" stroke-linejoin="round"/></svg>
                </button>
                ${forge.tab === 'sigil' ? '<button type="button" class="hv-upg-btn blue" id="forgeReforge">Tái luyện Ấn Ký</button>' : `<span class="hv-forge-gold">🪙 ${fmtCompact(gold)}</span>`}
            </div>
        </div>`;

    el.querySelectorAll('[data-forge-tab]').forEach(b => { b.onclick = () => { forge.tab = b.dataset.forgeTab; forge.targetId = null; forge.times = 1; render(); }; });
    el.querySelectorAll('[data-forge-id]').forEach(b => { b.onclick = () => { forge.targetId = Number(b.dataset.forgeId); forge.times = 1; render(); }; });
    el.querySelector('#forgeQuickAdd').onclick = () => {
        if (!list.length) { showToast('Chưa đủ nguyên liệu cùng phẩm chất để ghép.', true); return; }
        forge.targetId = list[0].id; render();
    };
    el.querySelector('#forgeMinus').onclick = () => { forge.times = Math.max(1, forge.times - 1); render(); };
    el.querySelector('#forgePlus').onclick = () => { forge.times = Math.min(maxTimes, forge.times + 1); render(); };
    el.querySelector('#forgeBack').onclick = () => undockScreen('forge');
    const reforgeBtn = el.querySelector('#forgeReforge');
    if (reforgeBtn) reforgeBtn.onclick = () => openInventoryModal('sigils').catch(e => showToast(e.message, true));
    el.querySelector('#forgeGo').onclick = () => withActionLock(async () => {
        if (!target) return;
        let done = 0;
        try {
            let curId = target.id;
            const key = target.fodderKey;
            for (let i = 0; i < forge.times; i++) {
                if (forge.tab === 'equip') await GameApi.forgeGear(curId);
                else await GameApi.synthesizeSigil(curId);
                done++;
                await refreshState();
                const next = candidates().find(c => c.fodderKey === key && c.id !== curId);
                if (!next) break;
                curId = next.id;
            }
            showToast(`🔨 Ghép thành công ${done} lần!`);
        } catch (e) {
            showToast(done ? `Đã ghép ${done} lần. ${e.message}` : e.message, true);
            await refreshState().catch(() => {});
        }
        forge.targetId = null;
        forge.times = 1;
        render();
    });
}

function openForgeScreen(tab) {
    if (tab) forge.tab = tab;
    forge.targetId = null;
    forge.times = 1;
    ensureScreen();
    render();
    dockScreen('forge');
}

export { openForgeScreen };
