// Module app/core.js — State toàn cục, asset loader, tiện ích định dạng, toast, khóa hành động, refreshState

import { AssetLoader } from '../asset-loader.js?v=hvbv144';
import { GameApi } from '../api.js?v=hvbv125';
import { renderAll } from './shell.js';
import { closeItemSelectModal, talentRoman } from './pickers.js';


const state = {
    data: null,
    activeTab: 'lobby',
    heroSubTab: 'heroes',
    duelDiskSubTab: 'disk',
    duelAppraiseDrops: [],
    duelHelpOpen: false,
    pveSubTab: 'campaign',
    shopTab: 'general',
    inventoryTab: 'items',
    selectedEquipId: null,
    selectedInvItemCode: null,
    heroFactionFilter: 'ALL',
    codexFactionFilter: 'ALL',
    formationFactionFilter: 'ALL',
    equipSlotFilter: 'ALL',
    awakenLabTab: 'awaken',
    awakenLabFaction: 'ALL',
    awakenLabHeroId: null,
    awakenLabHelpOpen: false,
    awakenLabReturnIds: [],
    selectedHeroId: null,
    selectedCodexCode: null,
    heroModalTab: 'stats',
    heroStageView: 'art',
    codexModalTab: 'stats',
    codexStatMode: 'max',
    pickerSlotType: null,
    draftPattern: 'BALANCED',
    draftSlots: new Array(5).fill(null),
    formationDirty: false,
    actionBusy: false,
    selectedSlotIndex: 0,
    afkLoadedAt: Date.now(),
    currentBattleStage: null,
    battleContext: null,
    pveData: null,
    inventoryData: null,
    shopData: null,
    pvpTab: 'opponents',
    pvpData: null,
    pvpDefenseDraft: new Array(5).fill(null),
    guildTab: 'hall',
    guildData: null,
    authStatus: null,
    questTab: 'daily',
    questData: null,
    welfareTab: 'newbie',
    welfareData: null,
    accountMode: 'login',
    speedMultiplier: 1,
    lastReport: null
};

const assetLoader = new AssetLoader();

function withPreservedScroll(rootEl, fn, childSelectors = []) {
    if (!rootEl) {
        fn();
        return;
    }
    const rootTop = rootEl.scrollTop || 0;
    const childTops = childSelectors.map(sel => ({
        sel,
        top: rootEl.querySelector(sel)?.scrollTop || 0
    }));
    fn();
    if (rootTop > 0) rootEl.scrollTop = rootTop;
    for (const c of childTops) {
        if (c.top <= 0) continue;
        const target = rootEl.querySelector(c.sel);
        if (target) target.scrollTop = c.top;
    }
}

function fmtPct(v, decimals = 1) {
    const pct = (Number(v) || 0) * 100;
    const rounded = decimals > 0 ? Math.round(pct * 10) / 10 : Math.round(pct);
    return Number.isInteger(rounded) ? `${rounded}%` : `${rounded.toFixed(1)}%`;
}

function openHeroStatsDetailModal(heroLike, customStats = null, subtitle = '') {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    if (!modal || !body || !heroLike) return;

    const s = customStats || heroLike.stats || {};
    const fc = heroLike.factionColor || '#38bdf8';
    const equippedTalents = (heroLike.talents || []).filter(t => t.equipped);
    const setBonuses = (heroLike.activeSetBonuses || []).filter(b => b.twoPieceActive);

    const basicRows = [
        { ico: '❤️', label: 'HP', val: fmtNum(s.hp || 0) },
        { ico: '⚔️', label: 'Công', val: fmtNum(s.atk || 0) },
        { ico: '🛡️', label: 'Thủ', val: fmtNum(s.def || 0) },
        { ico: '⚡', label: 'Tốc Độ', val: fmtNum(s.spd || 0) }
    ];

    const advRows = [
        { ico: '💥', label: 'Bạo kích', val: fmtPct(s.critRate ?? 0), desc: 'Xác suất đánh chí mạng' },
        { ico: '🛡️', label: 'Kháng Bạo', val: fmtPct(s.critResist ?? 0), desc: 'Giảm tỉ lệ bị địch đánh chí mạng' },
        { ico: '🔥', label: 'ST Bạo kích', val: fmtPct(s.critDamage ?? 1.50), desc: 'Hệ số sát thương khi ra đòn chí mạng' },
        { ico: '🎯', label: 'Chính xác', val: fmtPct(s.accuracy ?? 1.00), desc: 'Triệt tiêu tỉ lệ Né tránh của mục tiêu' },
        { ico: '💨', label: 'Né tránh', val: fmtPct(s.dodge ?? 0), desc: 'Xác suất né hoàn toàn đòn đánh thường' },
        { ico: '🗡️', label: 'Xuyên Giáp', val: fmtPct(s.armorPierce ?? 0), desc: 'Bỏ qua một phần Phòng Thủ mục tiêu' },
        { ico: '🔰', label: 'Tăng Sát Thương', val: fmtPct(s.damageBonus ?? 0), desc: 'Tăng trực tiếp sát thương gây ra' },
        { ico: '🧱', label: 'Miễn Thương', val: fmtPct(s.damageReduction ?? 0), desc: 'Giảm trực tiếp sát thương nhận vào' },
        { ico: '✨', label: 'CX Hiệu ứng', val: fmtPct(s.effectHit ?? 0), desc: 'Tăng tỉ lệ gây Choáng/Thiêu/Độc/Phá Giáp' },
        { ico: '💠', label: 'Kháng Hiệu ứng', val: fmtPct(s.effectResist ?? 0), desc: 'Giảm tỉ lệ dính hiệu ứng bất lợi từ địch' },
        { ico: '🩸', label: 'Hút Máu', val: fmtPct(s.lifeSteal ?? 0), desc: 'Hồi HP theo % sát thương trực tiếp gây ra' },
        { ico: '💚', label: 'Hiệu suất Hồi', val: fmtPct(s.healBonus ?? 0), desc: 'Tăng % lượng HP trị liệu & hồi phục' }
    ];

    titleEl.textContent = `Chi Tiết Thuộc Tính • ${heroLike.name}`;
    body.innerHTML = `
        <div class="hv-stat-modal-head">
            ${heroAvatarHtml(heroLike, 44)}
            <div style="flex:1;min-width:0;">
                <div class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(heroLike.name)} <span style="font-size:11px;color:${fc};">(${escapeHtml(heroLike.factionName || '')})</span></div>
                <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(heroLike.roleName || '')}${subtitle ? ` • ${escapeHtml(subtitle)}` : ''}</div>
            </div>
            <div class="hv-stat-modal-pwr">
                <small>LỰC CHIẾN</small>
                <strong>${fmtNum(s.combatPower || 0)}</strong>
            </div>
        </div>

        <div class="hv-upg-sec-head" style="margin:6px 0;">Thuộc tính cơ bản</div>
        <div class="hv-stat-detail-grid basic">
            ${basicRows.map(r => `
                <div class="hv-stat-detail-cell">
                    <span class="hv-sdc-lbl">${r.ico} ${r.label}</span>
                    <strong class="hv-sdc-val">${r.val}</strong>
                </div>
            `).join('')}
        </div>

        <div class="hv-upg-sec-head" style="margin:8px 0 6px;">Thuộc tính nâng cao (Chiến đấu)</div>
        <div class="hv-stat-detail-grid adv">
            ${advRows.map(r => `
                <div class="hv-stat-detail-cell" title="${escapeHtml(r.desc)}">
                    <span class="hv-sdc-lbl">${r.ico} ${r.label}</span>
                    <strong class="hv-sdc-val${r.val !== '0%' ? ' active' : ''}">${r.val}</strong>
                </div>
            `).join('')}
        </div>

        ${setBonuses.length > 0 ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">Hiệu ứng Bộ Trang Bị</div>
            <div class="hv-stat-extra-list">
                ${setBonuses.map(b => `<div class="hv-stat-extra-row">⚔️ <strong>${escapeHtml(b.setName)} (${b.equippedPieces} món):</strong> ${escapeHtml(b.twoPieceDesc)}${b.fourPieceActive ? ` • ${escapeHtml(b.fourPieceDesc)}` : ''}</div>`).join('')}
            </div>
        ` : ''}

        ${equippedTalents.length > 0 ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">Thiên Phú đang kích hoạt</div>
            <div class="hv-stat-extra-list">
                ${equippedTalents.map(t => `<div class="hv-stat-extra-row">${t.icon} <strong>${escapeHtml(t.name)} ${talentRoman(t.grade)}:</strong> ${escapeHtml(t.description)}</div>`).join('')}
            </div>
        ` : ''}

        ${(heroLike?.sigils || []).some(s => s.equipped && s.sigil) ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">🔮 Ấn Ký đang trang bị</div>
            <div class="hv-stat-extra-list">
                ${(heroLike.sigils || []).filter(s => s.equipped && s.sigil).map(s => {
                    const sg = s.sigil;
                    const skTxt = `${sg.skill1Icon} ${sg.skill1Name} ${talentRoman(sg.skill1Grade)}`
                        + (sg.skill2Code ? ` • ${sg.skill2Icon} ${sg.skill2Name} ${talentRoman(sg.skill2Grade)}` : '');
                    return `<div class="hv-stat-extra-row">${sg.icon} <strong>${escapeHtml(sg.typeName)} [${escapeHtml(sg.gradeName)}]:</strong> ${escapeHtml(sg.statSummary)} (${escapeHtml(skTxt)})</div>`;
                }).join('')}
            </div>
        ` : ''}

        <div class="picker-footer" style="margin-top:10px;">
            <button type="button" class="btn btn-gold btn-sm" id="btnCloseStatsDetail">Đóng</button>
        </div>
    `;

    const btnClose = document.getElementById('btnCloseStatsDetail');
    if (btnClose) btnClose.onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
}

function fmtCompact(n) {
    const val = Number(n || 0);
    const abs = Math.abs(val);
    if (abs >= 999_500_000_000) return `${(val / 1e12).toFixed(2).replace(/\.?0+$/, '')}T`;
    if (abs >= 999_500_000) return `${(val / 1e9).toFixed(2).replace(/\.?0+$/, '')}B`;
    if (abs >= 999_500) return `${(val / 1e6).toFixed(2).replace(/\.?0+$/, '')}M`;
    if (abs >= 100_000) return `${(val / 1e3).toFixed(1).replace(/\.0$/, '')}K`;
    return fmtNum(val);
}

function escapeHtml(value) {
    return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function fmtDuration(sec) {
    const s = Math.max(0, Math.floor(sec));
    const h = String(Math.floor(s / 3600)).padStart(2, '0');
    const m = String(Math.floor((s % 3600) / 60)).padStart(2, '0');
    const ss = String(s % 60).padStart(2, '0');
    return `${h}:${m}:${ss}`;
}

let activeToastTimer = null;
let activeToastRemoveTimer = null;

function showToast(message, isError = false) {
    const text = String(message || '').trim();
    if (!text) return;
    const container = document.getElementById('toastContainer');
    if (!container) return;

    if (activeToastTimer) {
        clearTimeout(activeToastTimer);
        activeToastTimer = null;
    }
    if (activeToastRemoveTimer) {
        clearTimeout(activeToastRemoveTimer);
        activeToastRemoveTimer = null;
    }

    const existing = container.firstElementChild;
    const sameKey = `${isError ? 'E' : 'I'}:${text}`;
    let el;
    if (existing && existing.dataset.toastKey === sameKey) {
        const count = (Number(existing.dataset.repeatCount) || 1) + 1;
        existing.dataset.repeatCount = String(count);
        existing.textContent = count > 1 ? `${text} (×${count})` : text;
        existing.classList.remove('is-leaving', 'is-pulse');
        void existing.offsetWidth;
        existing.classList.add('is-pulse');
        el = existing;
    } else {
        container.innerHTML = '';
        el = document.createElement('div');
        el.className = `toast${isError ? ' error' : ''}`;
        el.dataset.toastKey = sameKey;
        el.dataset.repeatCount = '1';
        el.textContent = text;
        container.appendChild(el);
    }

    const duration = isError ? 2800 : 1900;
    activeToastTimer = setTimeout(() => {
        el.classList.add('is-leaving');
        activeToastRemoveTimer = setTimeout(() => {
            if (el.parentNode) el.remove();
        }, 200);
    }, duration);
}

function heroAvatarHtml(hero, size = 54) {
    const img = assetLoader.getHeroAvatar(hero.assetKey);
    if (img) {
        return `<div class="hero-avatar" style="width:${size}px;height:${size}px;"><img src="${img.src}" alt="${hero.name}"></div>`;
    }
    const initials = hero.name.slice(0, 2).toUpperCase();
    return `<div class="hero-avatar" style="width:${size}px;height:${size}px;background:linear-gradient(135deg,${hero.primaryColor},${hero.accentColor});">${initials}</div>`;
}

function findHero(id) {
    return state.data?.heroes.find(h => h.id === id) || null;
}

function formatEqStats(eq) {
    const parts = [];
    if (eq.hpBonus > 0) parts.push(`+${fmtNum(eq.hpBonus)} HP`);
    if (eq.atkBonus > 0) parts.push(`+${fmtNum(eq.atkBonus)} Công`);
    if (eq.defBonus > 0) parts.push(`+${fmtNum(eq.defBonus)} Thủ`);
    if (eq.spdBonus > 0) parts.push(`+${eq.spdBonus} Tốc`);
    if (eq.critBonus > 0) parts.push(`+${Math.round(eq.critBonus * 100)}% Bạo`);
    return parts.join(' • ');
}

async function withActionLock(fn) {
    if (state.actionBusy) {
        return;
    }
    state.actionBusy = true;
    try {
        await fn();
    } finally {
        state.actionBusy = false;
    }
}

async function refreshState() {
    state.data = await GameApi.getState();
    state.afkLoadedAt = Date.now();
    if (!state.formationDirty) {
        state.draftPattern = state.data.profile.formationPattern;
        const rawSlots = state.data.formationSlots || [];
        state.draftSlots = Array.from({ length: 5 }, (_, i) => rawSlots.find(s => s.slotIndex === i)?.heroInstanceId ?? null);
    } else {
        const validIds = new Set(state.data.heroes.map(h => h.id));
        state.draftSlots = Array.from({ length: 5 }, (_, i) => {
            const id = state.draftSlots[i];
            return id && validIds.has(id) ? id : null;
        });
    }
    renderAll();
    document.dispatchEvent(new CustomEvent('hv:state-refreshed'));
}

export {
    state, assetLoader, withPreservedScroll, openHeroStatsDetailModal, fmtNum, fmtCompact, escapeHtml,
    fmtDuration, showToast, heroAvatarHtml, findHero, formatEqStats, withActionLock, refreshState
};
