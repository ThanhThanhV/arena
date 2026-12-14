// Module app/relics.js — Bảo Khí (Relic): chi tiết, gán tướng, set, codex, thám hiểm, shop

import { GameApi } from '../api.js?v=hvbv125';
import { renderRelicIcon } from '../item-icons.js?v=hvbv125';
import { escapeHtml, findHero, fmtCompact, fmtNum, heroAvatarHtml, refreshState, showToast, state, withActionLock } from './core.js';
import { closeItemSelectModal } from './pickers.js';


// ============================================================
// Bảo Khí (Relic System - Học Viện Bá Vương)
// ============================================================
const RELIC_SETS_CATALOG = [
    {
        code: 'CRIMSON_FLAME',
        name: 'Liệt Diễm Bá Vương',
        color: '#ef4444',
        twoDesc: '+10% Công, +6% Bạo Kích',
        fourDesc: '+18% ST Bạo Kích, +10% Tăng ST'
    },
    {
        code: 'VOID_AEGIS',
        name: 'Bất Diệt Thánh Thuẫn',
        color: '#38bdf8',
        twoDesc: '+12% HP, +10% Thủ',
        fourDesc: '+12% Miễn Thương, +12% Kháng Bạo'
    },
    {
        code: 'STORM_TEMPEST',
        name: 'Cuồng Phong Cực Tốc',
        color: '#22d3ee',
        twoDesc: '+18 Tốc Độ, +8% Công',
        fourDesc: '+12% Xuyên Giáp, +10% CX Hiệu Ứng'
    },
    {
        code: 'CELESTIAL_GRACE',
        name: 'Thiên Giới Thánh Quang',
        color: '#facc15',
        twoDesc: '+10% HP, +10% Trị Liệu',
        fourDesc: '+12% Kháng Hiệu Ứng, +8% Né Tránh, +8% Miễn Thương'
    }
];

const RELIC_SLOTS_CATALOG = [
    { code: 'CROWN', name: 'Vương Miện' },
    { code: 'CHALICE', name: 'Chén Thánh' },
    { code: 'TOME', name: 'Ma Điển' },
    { code: 'PENDANT', name: 'Bảo Liễn' }
];

const RELIC_SHOP_GRADES = [
    { code: 'EPIC', label: 'Sử Thi', color: '#c084fc', gold: 18000, gems: 0 },
    { code: 'LEGENDARY', label: 'Truyền Thuyết', color: '#ef4444', gold: 40000, gems: 120 },
    { code: 'PERFECT', label: 'Hoàn mỹ', color: '#facc15', gold: 80000, gems: 300 }
];

function openRelicDetailModal(relicId, ownerHero = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const r = (state.data?.relics || []).find(x => x.id === relicId);
        if (!r) {
            closeItemSelectModal();
            return;
        }
        const latestHero = ownerHero ? (findHero(ownerHero.id) || ownerHero)
            : (r.equippedHeroId ? findHero(r.equippedHeroId) : null);
        const setInfo = RELIC_SETS_CATALOG.find(s => s.code === r.setType);
        const isMaxEnh = r.enhanceLevel >= r.maxEnhanceLevel;
        const isMaxStar = r.stars >= r.maxStars;
        const starStr = '★'.repeat(Math.max(1, r.stars));

        titleEl.textContent = `${r.slotName} • ${r.setName}`;
        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:${r.gradeColor};margin-bottom:8px;">
                <div style="display:flex;align-items:center;gap:10px;">
                    <div class="hv-relic-modal-ico" style="border-color:${r.gradeColor};">
                        ${renderRelicIcon(r.slotType, r.setType, r.grade, 48)}
                    </div>
                    <div style="min-width:0;flex:1;">
                        <div class="row-between" style="gap:6px;">
                            <strong class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(r.slotName)}${r.enhanceLevel > 0 ? ` +${r.enhanceLevel}` : ''}</strong>
                            <span style="font-size:12px;color:#f59e0b;letter-spacing:1px;text-shadow:0 1px 1px #000;">${starStr}</span>
                        </div>
                        <div class="hv-comic-accent" style="font-size:12px;font-weight:900;margin-top:2px;">${escapeHtml(r.statSummary)}</div>
                        <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">Bộ: <strong style="color:${r.setColor};">${escapeHtml(r.setName)}</strong></div>
                    </div>
                </div>
            </div>

            ${setInfo ? `
                <div class="hv-upg-sec-head" style="margin:5px 0 4px;">Hiệu ứng Bộ ${escapeHtml(setInfo.name)}</div>
                <div class="hv-sigil-skill-card" style="border-left-color:${setInfo.color};margin-bottom:8px;">
                    <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(setInfo.twoDesc)}</div>
                    <div class="hv-sigil-skill-desc" style="margin-top:2px;"><strong>4 món:</strong> ${escapeHtml(setInfo.fourDesc)}</div>
                </div>
            ` : ''}

            <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:4px;">
                    <strong class="hv-comic-title" style="font-size:11.5px;">⬆ Cường hóa (${r.enhanceLevel}/${r.maxEnhanceLevel})</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${isMaxEnh ? 'Tối đa' : `${fmtCompact(r.enhanceGoldCost)}🪙`}</span>
                </div>
                <div class="row-between" style="gap:6px;">
                    <strong class="hv-comic-title" style="font-size:11.5px;">★ Tăng Sao (${r.stars}/${r.maxStars}★)</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${isMaxStar ? 'Tối đa' : `Phôi cùng loại: ${r.availableStarFodders}/1 • ${fmtCompact(r.starUpGoldCost)}🪙`}</span>
                </div>
            </div>

            <div class="picker-footer">
                ${latestHero && r.equippedHeroId === latestHero.id ? `
                    <button type="button" class="btn btn-danger btn-xs" id="btnRelicUnequip">Tháo</button>
                    <button type="button" class="btn btn-secondary btn-xs" id="btnRelicSwap">Đổi</button>
                ` : `
                    <button type="button" class="btn btn-secondary btn-xs" id="btnRelicClose">Đóng</button>
                    <button type="button" class="btn btn-primary btn-xs" id="btnRelicEquipHero">Mặc lên tướng</button>
                `}
                <button type="button" class="btn btn-primary btn-xs" id="btnRelicEnh" ${r.canEnhance ? '' : 'disabled'}>${isMaxEnh ? 'Max Lv' : 'Cường hóa'}</button>
                <button type="button" class="btn btn-gold btn-xs" id="btnRelicStar" ${r.canStarUp ? '' : 'disabled'}>${isMaxStar ? 'Max ★' : 'Tăng ★'}</button>
            </div>
        `;

        const btnClose = document.getElementById('btnRelicClose');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnRelicUnequip');
        if (btnUnequip) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipRelic(r.id);
                    closeItemSelectModal();
                    showToast(`Đã tháo ${r.slotName} trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSwap = document.getElementById('btnRelicSwap');
        if (btnSwap && latestHero) {
            btnSwap.onclick = () => openRelicPickerPopup(latestHero, r.slotType);
        }
        const btnEquipHero = document.getElementById('btnRelicEquipHero');
        if (btnEquipHero) {
            btnEquipHero.onclick = () => openRelicHeroAssignPopup(r);
        }
        const btnEnh = document.getElementById('btnRelicEnh');
        if (btnEnh && r.canEnhance) {
            btnEnh.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.enhanceRelic(r.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnStar = document.getElementById('btnRelicStar');
        if (btnStar && r.canStarUp) {
            btnStar.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.starUpRelic(r.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicHeroAssignPopup(relic) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Mặc ${relic.slotName} • ${relic.setName}`;
    let selectedHeroId = heroes[0]?.id ?? null;

    const render = () => {
        body.innerHTML = `
            <div class="picker-hero-grid">
                ${heroes.map(h => `
                    <button type="button" class="picker-hero-tile${h.id === selectedHeroId ? ' selected' : ''}" data-rhid="${h.id}">
                        ${heroAvatarHtml(h, 42)}
                        <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                        <div style="font-size:10px;font-weight:800;color:#b45309;">${(h.equippedRelics || []).length}/4 Bảo Khí</div>
                    </button>
                `).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicHero">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnOkRelicHero" ${selectedHeroId ? '' : 'disabled'}>Xác nhận mặc</button>
            </div>
        `;
        body.querySelectorAll('[data-rhid]').forEach(b => { b.onclick = () => { selectedHeroId = Number(b.dataset.rhid); render(); }; });
        document.getElementById('btnCancelRelicHero').onclick = closeItemSelectModal;
        const okBtn = document.getElementById('btnOkRelicHero');
        if (okBtn && selectedHeroId) {
            okBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipRelic(selectedHeroId, relic.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị ${relic.slotName} [${relic.setName}]!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };
    render();
    modal.style.display = 'flex';
}

function openRelicPickerPopup(hero, slotType) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const slotObj = RELIC_SLOTS_CATALOG.find(s => s.code === slotType);
    let selectedId = null;

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const candidates = (state.data?.relics || [])
            .filter(r => r.slotType === slotType && !r.equippedHeroId)
            .sort((a, b) => (b.powerScore - a.powerScore) || (b.gradeTier - a.gradeTier) || (b.stars - a.stars));
        if (!candidates.some(r => r.id === selectedId)) {
            selectedId = candidates[0]?.id ?? null;
        }
        const sel = candidates.find(r => r.id === selectedId) || null;
        titleEl.textContent = `Chọn ${slotObj?.name || slotType} • ${latestHero.name}`;

        body.innerHTML = `
            ${candidates.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có ${slotObj?.name || 'Bảo Khí'} rảnh trong túi.<br>Vào <strong>Thám hiểm</strong> hoặc <strong>Cửa Hàng</strong> để tìm thêm!</div>`
                : `<div class="hv-talent-grid">
                    ${candidates.map(r => `
                        <button type="button" class="hv-talent-tile${sel && r.id === sel.id ? ' selected' : ''}" data-rpid="${r.id}" style="--tcat-col:${r.gradeColor};">
                            ${r.enhanceLevel > 0 ? `<span class="hv-talent-tile-grade" style="background:#0f172a;color:#fde047;">+${r.enhanceLevel}</span>` : ''}
                            <span class="hv-talent-tile-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 40)}</span>
                            <span class="hv-talent-tile-name" style="color:#f59e0b;">${'★'.repeat(r.stars)}</span>
                        </button>
                    `).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:3px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderRelicIcon(sel.slotType, sel.setType, sel.grade, 24)} ${escapeHtml(sel.setName)}</strong>
                        <span style="font-size:11px;color:#f59e0b;font-weight:900;">${'★'.repeat(sel.stars)}</span>
                    </div>
                    <div class="hv-comic-accent" style="font-size:11.5px;font-weight:900;">${escapeHtml(sel.statSummary)}</div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicPick">Đóng</button>
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmRelicPick">Trang bị</button>
                    </div>
                </div>
            ` : `<div class="picker-footer"><button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicPick">Đóng</button></div>`}
        `;

        body.querySelectorAll('[data-rpid]').forEach(b => { b.onclick = () => { selectedId = Number(b.dataset.rpid); render(); }; });
        document.getElementById('btnCancelRelicPick').onclick = closeItemSelectModal;
        const okBtn = document.getElementById('btnConfirmRelicPick');
        if (okBtn && sel) {
            okBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipRelic(latestHero.id, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị ${sel.slotName} [${sel.setName}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicSetManagerModal(hero) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const eq = latestHero.equippedRelics || [];
        const sets = latestHero.activeRelicSetBonuses || [];
        const totalPower = eq.reduce((acc, r) => acc + (r.powerScore || 0), 0);
        titleEl.textContent = `Quản lý bộ đồ • ${latestHero.name}`;

        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:#facc15;margin-bottom:8px;">
                <div class="row-between" style="margin-bottom:6px;">
                    <strong class="hv-comic-title" style="font-size:12.5px;">Đang mặc (${eq.length}/4 Bảo Khí)</strong>
                    <span class="hv-comic-next" style="font-size:11px;">Điểm Bảo Khí: +${fmtNum(totalPower)}</span>
                </div>
                ${eq.length === 0
                    ? `<div class="hv-comic-muted" style="font-size:11px;">Chưa trang bị Bảo Khí nào. Bấm <strong>Mặc nhanh bộ mạnh nhất</strong> bên dưới!</div>`
                    : `<div style="display:grid;grid-template-columns:repeat(2,1fr);gap:6px;">
                        ${eq.map(r => `
                            <div style="display:flex;align-items:center;gap:6px;padding:5px;border-radius:6px;background:#f8fafc;border:1.5px solid ${r.gradeColor};">
                                ${renderRelicIcon(r.slotType, r.setType, r.grade, 32)}
                                <div style="min-width:0;">
                                    <div style="font-size:10.5px;font-weight:900;color:#181826;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(r.slotName)} ${'★'.repeat(r.stars)}</div>
                                    <div style="font-size:9.5px;font-weight:800;color:#b45309;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(r.setName)}</div>
                                </div>
                            </div>
                        `).join('')}
                    </div>`
                }
            </div>

            <div class="hv-upg-sec-head" style="margin:6px 0 4px;">Cộng Hưởng Bộ Bảo Khí</div>
            ${sets.length === 0
                ? `<div class="hv-comic-muted" style="font-size:11px;margin-bottom:8px;">Mặc 2 hoặc 4 món cùng bộ để kích hoạt hiệu ứng Cộng Hưởng!</div>`
                : sets.map(sb => `
                    <div class="hv-sigil-skill-card" style="border-left-color:${sb.colorHex};margin-bottom:6px;">
                        <div class="hv-sigil-skill-head">
                            <span style="color:${sb.colorHex};">${escapeHtml(sb.setName)} (${sb.equippedCount}/4)</span>
                        </div>
                        <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(sb.twoPieceDesc)}</div>
                        <div class="hv-sigil-skill-desc" style="opacity:${sb.fourPieceActive ? '1' : '0.45'};"><strong>4 món:</strong> ${escapeHtml(sb.fourPieceDesc)}</div>
                    </div>
                `).join('')
            }

            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-xs" id="btnCloseRelicMgr">Đóng</button>
                <button type="button" class="btn btn-danger btn-xs" id="btnRelicMgrUnequipAll" ${eq.length === 0 ? 'disabled' : ''}>Gỡ toàn bộ</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnRelicMgrQuickEquip">⚡ Mặc nhanh bộ mạnh nhất</button>
            </div>
        `;

        document.getElementById('btnCloseRelicMgr').onclick = closeItemSelectModal;
        const btnUnAll = document.getElementById('btnRelicMgrUnequipAll');
        if (btnUnAll && eq.length > 0) {
            btnUnAll.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipAllRelics(latestHero.id);
                    showToast(`Đã gỡ toàn bộ Bảo Khí của ${latestHero.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnQuick = document.getElementById('btnRelicMgrQuickEquip');
        if (btnQuick) {
            btnQuick.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.quickEquipRelics(latestHero.id);
                    showToast(`Đã mặc nhanh bộ Bảo Khí mạnh nhất cho ${latestHero.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicCodexModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const allRelics = state.data?.relics || [];

    titleEl.textContent = 'Sổ tay Bảo Khí';
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:8px;max-height:360px;overflow-y:auto;margin-bottom:8px;">
            ${RELIC_SETS_CATALOG.map(st => {
                const ownedSlots = new Set(allRelics.filter(r => r.setType === st.code).map(r => r.slotType));
                return `
                    <div class="hv-talent-detail-box" style="border-left-color:${st.color};margin-bottom:0;">
                        <div class="row-between" style="margin-bottom:6px;">
                            <strong class="hv-comic-title" style="font-size:13px;color:${st.color};">${escapeHtml(st.name)}</strong>
                            <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Sở hữu: ${ownedSlots.size}/4 vị trí</span>
                        </div>
                        <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px;margin-bottom:6px;">
                            ${RELIC_SLOTS_CATALOG.map(sl => {
                                const has = ownedSlots.has(sl.code);
                                return `
                                    <div style="display:flex;flex-direction:column;align-items:center;gap:2px;opacity:${has ? '1' : '0.45'};">
                                        ${renderRelicIcon(sl.code, st.code, 'PERFECT', 40)}
                                        <span style="font-size:9.5px;font-weight:800;color:#334155;">${sl.name}</span>
                                    </div>
                                `;
                            }).join('')}
                        </div>
                        <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(st.twoDesc)}</div>
                        <div class="hv-sigil-skill-desc" style="margin-top:2px;"><strong>4 món:</strong> ${escapeHtml(st.fourDesc)}</div>
                    </div>
                `;
            }).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicCodex">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseRelicCodex').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openRelicExploreModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let lastRewards = [];

    const zones = [
        { code: 'RUINS', name: 'Di Tích Học Viện', desc: 'Rơi Thường / Hiếm / Sử Thi', gold: 8000, gems: 0, color: '#38bdf8' },
        { code: 'TEMPLE', name: 'Đền Cổ Bóng Tối', desc: 'Rơi Hiếm / Sử Thi / Truyền Thuyết / Hoàn mỹ', gold: 15000, gems: 50, color: '#c084fc' },
        { code: 'SANCTUARY', name: 'Thánh Điện Hoàng Kim', desc: 'Tỉ lệ cao Truyền Thuyết & Hoàn mỹ (28%)', gold: 20000, gems: 120, color: '#facc15' }
    ];

    const render = () => {
        const p = state.data?.profile || { gold: 0, gems: 0 };
        titleEl.textContent = 'Thám hiểm Bảo Khí';
        body.innerHTML = `
            <div class="row-between" style="margin-bottom:8px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn vùng di tích để săn Bảo Khí:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
                    <span class="hv-talent-bal-pill">💎 <strong>${fmtCompact(p.gems)}</strong></span>
                </div>
            </div>
            <div style="display:flex;flex-direction:column;gap:7px;margin-bottom:8px;">
                ${zones.map(z => `
                    <div class="hv-talent-detail-box" style="border-left-color:${z.color};margin-bottom:0;">
                        <div class="row-between" style="gap:6px;margin-bottom:4px;">
                            <div>
                                <strong class="hv-comic-title" style="font-size:12.5px;">🧭 ${escapeHtml(z.name)}</strong>
                                <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(z.desc)}</div>
                            </div>
                        </div>
                        <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px;">
                            <button type="button" class="btn btn-primary btn-xs btn-explore-go" data-zone="${z.code}" data-cnt="1" style="white-space:nowrap;">
                                x1 (${fmtCompact(z.gold)}🪙${z.gems > 0 ? `+${z.gems}💎` : ''})
                            </button>
                            <button type="button" class="btn btn-gold btn-xs btn-explore-go" data-zone="${z.code}" data-cnt="5" style="white-space:nowrap;">
                                x5 (${fmtCompact(z.gold * 5)}🪙${z.gems > 0 ? `+${z.gems * 5}💎` : ''})
                            </button>
                        </div>
                    </div>
                `).join('')}
            </div>
            ${lastRewards.length > 0 ? `
                <div class="hv-upg-sec-head" style="margin:4px 0;">Kết quả vừa nhận (${lastRewards.length})</div>
                <div class="hv-talent-grid" style="grid-template-columns:repeat(5,1fr);max-height:110px;margin-bottom:8px;">
                    ${lastRewards.map(r => `
                        <div class="hv-talent-tile" style="--tcat-col:${r.gradeColor};cursor:default;">
                            <span class="hv-talent-tile-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 36)}</span>
                            <span class="hv-talent-tile-name" style="font-size:9px;">${escapeHtml(r.gradeName)}</span>
                        </div>
                    `).join('')}
                </div>
            ` : ''}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicExplore">Đóng</button>
            </div>
        `;

        body.querySelectorAll('.btn-explore-go').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.exploreRelics(btn.dataset.zone, Number(btn.dataset.cnt || 1));
                    lastRewards = res.rewards || [];
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        });
        document.getElementById('btnCloseRelicExplore').onclick = closeItemSelectModal;
    };

    render();
    modal.style.display = 'flex';
}

function openRelicShopModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let selectedSet = 'CRIMSON_FLAME';
    let selectedSlot = 'CROWN';
    let selectedGrade = 'PERFECT';

    const render = () => {
        const p = state.data?.profile || { gold: 0, gems: 0 };
        const stObj = RELIC_SETS_CATALOG.find(s => s.code === selectedSet) || RELIC_SETS_CATALOG[0];
        const slObj = RELIC_SLOTS_CATALOG.find(s => s.code === selectedSlot) || RELIC_SLOTS_CATALOG[0];
        const grObj = RELIC_SHOP_GRADES.find(g => g.code === selectedGrade) || RELIC_SHOP_GRADES[2];
        const canBuy = p.gold >= grObj.gold && p.gems >= grObj.gems;

        titleEl.textContent = 'Cửa Hàng Bảo Khí';
        body.innerHTML = `
            <div class="row-between" style="margin-bottom:6px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn Bộ Bảo Khí:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
                    <span class="hv-talent-bal-pill">💎 <strong>${fmtCompact(p.gems)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-cat-filters" style="margin-bottom:8px;">
                ${RELIC_SETS_CATALOG.map(s => `
                    <button type="button" class="hv-tcat-btn${s.code === selectedSet ? ' active' : ''}" data-rshopset="${s.code}">${escapeHtml(s.name.split(' ')[0])} ${escapeHtml(s.name.split(' ')[1])}</button>
                `).join('')}
            </div>

            <div class="hv-talent-grid" style="grid-template-columns:repeat(4,1fr);margin-bottom:8px;">
                ${RELIC_SLOTS_CATALOG.map(sl => `
                    <button type="button" class="hv-talent-tile${sl.code === selectedSlot ? ' selected' : ''}" data-rshopslot="${sl.code}" style="--tcat-col:${grObj.color};">
                        <span class="hv-talent-tile-ico">${renderRelicIcon(sl.code, selectedSet, selectedGrade, 40)}</span>
                        <span class="hv-talent-tile-name">${sl.name}</span>
                    </button>
                `).join('')}
            </div>

            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Phẩm chất:</span>
                <div class="hv-talent-cat-filters">
                    ${RELIC_SHOP_GRADES.map(g => `
                        <button type="button" class="hv-tcat-btn${g.code === selectedGrade ? ' active' : ''}" data-rshopgr="${g.code}">${g.label}</button>
                    `).join('')}
                </div>
            </div>

            <div class="hv-talent-detail-box" style="border-left-color:${grObj.color};margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderRelicIcon(slObj.code, stObj.code, grObj.code, 24)} ${slObj.name} • ${escapeHtml(stObj.name)}</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${fmtCompact(grObj.gold)}🪙${grObj.gems > 0 ? ` + ${grObj.gems}💎` : ''}</span>
                </div>
                <div class="hv-comic-accent" style="font-size:10.5px;">2 món: ${escapeHtml(stObj.twoDesc)} • 4 món: ${escapeHtml(stObj.fourDesc)}</div>
            </div>

            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicShop">Đóng</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecBuyRelic" ${canBuy ? '' : 'disabled'}>Mua Bảo Khí</button>
            </div>
        `;

        body.querySelectorAll('[data-rshopset]').forEach(b => { b.onclick = () => { selectedSet = b.dataset.rshopset; render(); }; });
        body.querySelectorAll('[data-rshopslot]').forEach(b => { b.onclick = () => { selectedSlot = b.dataset.rshopslot; render(); }; });
        body.querySelectorAll('[data-rshopgr]').forEach(b => { b.onclick = () => { selectedGrade = b.dataset.rshopgr; render(); }; });
        document.getElementById('btnCloseRelicShop').onclick = closeItemSelectModal;
        const btnBuy = document.getElementById('btnExecBuyRelic');
        if (btnBuy && canBuy) {
            btnBuy.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.buyRelicFromShop(selectedSet, selectedSlot, selectedGrade);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function renderInventoryRelicsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị Bảo Khí CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allRelics = (state.data?.relics || [])
        .filter(r => !r.equippedHeroId)
        .sort((a, b) => (b.gradeTier - a.gradeTier) || (b.stars - a.stars) || (b.enhanceLevel - a.enhanceLevel));
    const filter = state.invRelicGradeFilter || 'ALL';
    const filtered = filter === 'ALL' ? allRelics : allRelics.filter(r => r.grade === filter);

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;">
            <div style="display:flex;gap:3px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-rinvgr="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'PERFECT' ? ' active' : ''}" data-rinvgr="PERFECT">Hoàn mỹ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'LEGENDARY' ? ' active' : ''}" data-rinvgr="LEGENDARY">T.Thuyết</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'EPIC' ? ' active' : ''}" data-rinvgr="EPIC">Sử Thi</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'RARE' ? ' active' : ''}" data-rinvgr="RARE">Hiếm</button>
            </div>
            <button type="button" class="btn btn-gold btn-xs" id="btnBagExploreRelic">🧭 Thám hiểm</button>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có Bảo Khí chưa trang bị nào trong nhóm này. Bấm <strong>🧭 Thám hiểm</strong> để săn thêm!</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(r => `
                            <button type="button" class="hv-bag-tile inv-relic-tile" data-relicid="${r.id}"
                                style="--tile-tone:${r.gradeColor};"
                                title="${escapeHtml(r.slotName)} [${escapeHtml(r.setName)}] • ${escapeHtml(r.statSummary)}">
                                ${r.enhanceLevel > 0 ? `<span class="hv-bag-lv">+${r.enhanceLevel}</span>` : ''}
                                <span class="hv-bag-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 46)}</span>
                                <span class="hv-bag-qty" style="font-size:9px;left:2px;right:2px;text-align:center;color:#fde047;">${'★'.repeat(r.stars)}</span>
                            </button>
                        `).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-rinvgr]').forEach(btn => {
        btn.onclick = () => {
            state.invRelicGradeFilter = btn.dataset.rinvgr || 'ALL';
            renderInventoryRelicsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-relic-tile').forEach(tile => {
        tile.onclick = () => {
            openRelicDetailModal(Number(tile.dataset.relicid), null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnExplore = document.getElementById('btnBagExploreRelic');
    if (btnExplore) btnExplore.onclick = () => openRelicExploreModal();
}

export {
    openRelicDetailModal, openRelicPickerPopup, openRelicSetManagerModal, openRelicCodexModal, openRelicExploreModal,
    openRelicShopModal, renderInventoryRelicsTab
};
