// Module app/team-tools.js — Nhóm 2: Đội hình tiến cử + popup Hào Quang & Khắc Hệ (theo bản gốc).
// Bảng hào quang phải khớp StatCalculatorService.computeFactionAura.

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { FACTION_META } from './screens.js';

const TRIAD_AURA = [[0, 0], [0, 0], [7, 5], [11, 8], [16, 12], [22, 16]];
const DUAL_AURA = [[0, 0], [6, 4], [12, 8], [18, 12], [24, 16], [30, 20]];
const HARMONY = [17, 12];
// Hỗn Loạn (hệ 6, ngoài vòng khắc chế): mốc 5 theo bản gốc, 2..4 tự đặt. +3% chỉ số riêng khi đủ 5 tướng cùng hệ (demo).
const CHAOS_AURA = [[0, 0], [0, 0], [8, 6], [14, 10], [22, 16], [35, 25]];
const FULL_BONUS = { SCIENCE: ['spd', 'Tốc'], CHAOS: ['spd', 'Tốc'], MAGIC: ['atk', 'Công'], DEMON: ['atk', 'Công'], COMBAT: ['hp', 'HP'], DIVINE: ['hp', 'HP'] };
const FACTION_ORDER = ['SCIENCE', 'MAGIC', 'COMBAT', 'DEMON', 'DIVINE', 'CHAOS'];
const ROLE_ORDER = { TANK: 0, CONTROL: 1, SUPPORT: 2, DPS: 3 };

/** Tính hào quang cho danh sách hệ (mảng mã hệ). Trả về { name, hp, atk, active: {faction: n} , harmony } */
function computeAura(factions) {
    const counts = {};
    for (const f of factions) if (f) counts[f] = (counts[f] || 0) + 1;
    const distinct = Object.keys(counts).filter(f => f !== 'CHAOS').length;
    if (distinct >= 5) return { name: 'Hòa Hợp', hp: HARMONY[0], atk: HARMONY[1], spd: 0, counts, harmony: true };
    let hp = 0, atk = 0, spd = 0;
    const parts = [];
    for (const [f, c] of Object.entries(counts)) {
        const n = Math.min(5, c);
        const [h, a] = f === 'CHAOS' ? CHAOS_AURA[n] : (f === 'DEMON' || f === 'DIVINE') ? DUAL_AURA[n] : TRIAD_AURA[n];
        if (!h && !a) continue;
        hp += h; atk += a;
        if (n >= 5) { const k = FULL_BONUS[f]?.[0]; if (k === 'spd') spd += 3; else if (k === 'atk') atk += 3; else hp += 3; }
        parts.push(f);
    }
    const name = parts.length === 0 ? 'Đội Hình Tự Do'
        : parts.length === 1 ? `Sức Mạnh ${FACTION_META[parts[0]]?.name || parts[0]}` : `Hào Quang ${parts.length} Hệ`;
    return { name, hp, atk, spd, counts, harmony: false };
}

function currentTeamHeroes() {
    const byId = new Map((state.data?.heroes || []).map(h => [h.id, h]));
    return (state.draftSlots || []).map(id => byId.get(id)).filter(Boolean);
}

/** Điểm ước tính: tổng lực chiến × (1 + hào quang quy đổi). */
function scoreTeam(team) {
    const aura = computeAura(team.map(h => h.faction));
    const base = team.reduce((s, h) => s + (h.stats?.combatPower || 0), 0);
    return { aura, base, score: Math.round(base * (1 + (aura.atk * 0.6 + aura.hp * 0.4) / 100)) };
}

/** Chọn 5 tướng tốt nhất: lấy tối đa 12 tướng mạnh nhất (mỗi mẫu tướng 1 bản), thử mọi tổ hợp 5. */
function recommendTeam() {
    const bestPerTemplate = new Map();
    for (const h of state.data?.heroes || []) {
        const key = h.templateCode || `id${h.id}`;
        const cur = bestPerTemplate.get(key);
        if (!cur || (h.stats?.combatPower || 0) > (cur.stats?.combatPower || 0)) bestPerTemplate.set(key, h);
    }
    const pool = [...bestPerTemplate.values()]
        .sort((a, b) => (b.stats?.combatPower || 0) - (a.stats?.combatPower || 0))
        .slice(0, 12);
    const k = Math.min(5, pool.length);
    if (k === 0) return null;
    let best = null;
    const pick = [];
    const walk = (start) => {
        if (pick.length === k) {
            const team = pick.map(i => pool[i]);
            const s = scoreTeam(team);
            if (!best || s.score > best.score) best = { team, ...s };
            return;
        }
        for (let i = start; i <= pool.length - (k - pick.length); i++) {
            pick.push(i); walk(i + 1); pick.pop();
        }
    };
    walk(0);
    best.team.sort((a, b) => (ROLE_ORDER[a.role] ?? 9) - (ROLE_ORDER[b.role] ?? 9)
        || (b.stats?.combatPower || 0) - (a.stats?.combatPower || 0));
    return best;
}

function popup(id, ribbonA, ribbonB, inner, actions = '') {
    let el = document.getElementById(id);
    if (!el) {
        el = document.createElement('div');
        el.id = id;
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        document.body.appendChild(el);
    }
    el.innerHTML = `
        <div class="hv-upg-shell hv-afk-shell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon"><span class="hv-upg-ribbon-text">${ribbonA} <span class="hv-upg-ribbon-accent">${ribbonB}</span></span></div>
            <div class="hv-upg-card"><div class="hv-upg-inner">${inner}</div>${actions ? `<div class="hv-upg-actions">${actions}</div>` : ''}</div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
    el.onclick = (e) => { if (e.target === el) el.style.display = 'none'; };
    el.style.display = 'flex';
    return el;
}

function heroChip(h) {
    const img = assetLoader.getHeroAvatar(h.assetKey);
    const fc = h.factionColor || FACTION_META[h.faction]?.color || '#38bdf8';
    return `<div class="hv-rec-hero" style="--fc:${fc}">
        <div class="hv-rec-ava">${img ? `<img src="${img.src}" alt="">` : `<span>${escapeHtml((h.name || '?').slice(0, 2))}</span>`}
            <i>${h.roleIcon || ''}</i><b>${h.level}</b></div>
        <small>${escapeHtml(h.name)}</small>
    </div>`;
}

function openRecommendPopup() {
    const rec = recommendTeam();
    if (!rec) { showToast('Chưa có anh hùng nào để xếp đội.', true); return; }
    const cur = scoreTeam(currentTeamHeroes());
    const sameTeam = rec.team.every(h => (state.draftSlots || []).includes(h.id)) && currentTeamHeroes().length === rec.team.length;
    const gain = rec.score - cur.score;
    const inner = `
        <div class="hv-rec-sub">Gợi ý dựa trên lực chiến và Hào Quang hệ</div>
        <div class="hv-rec-row">${rec.team.map(heroChip).join('')}</div>
        <div class="hv-rec-aura"><span>✡ ${escapeHtml(rec.aura.name)}</span><small>HP +${rec.aura.hp}% · Công +${rec.aura.atk}%</small></div>
        <div class="hv-rec-cmp">
            <div><small>Hiện tại (ước tính)</small><b>${fmtNum(cur.score)}</b></div>
            <span>➜</span>
            <div class="new"><small>Tiến cử (ước tính)</small><b>${fmtNum(rec.score)}</b></div>
        </div>
        <div class="hv-rec-note">${sameTeam ? 'Đội hình hiện tại đã là đội tiến cử.' : (gain > 0 ? `Sức mạnh ước tính tăng <b>+${fmtNum(gain)}</b>` : 'Đội tiến cử có Hào Quang tốt hơn.')}</div>`;
    const actions = `<button type="button" class="hv-upg-btn yellow" id="btnRecApply" ${sameTeam ? 'disabled' : ''}>Áp dụng</button>`;
    popup('hvRecommendModal', 'Đội hình', 'tiến cử', inner, actions);
    document.getElementById('btnRecApply')?.addEventListener('click', () => withActionLock(async () => {
        try {
            const slots = rec.team.map((h, slotIndex) => ({ slotIndex, heroInstanceId: h.id }));
            for (let i = slots.length; i < 5; i++) slots.push({ slotIndex: i, heroInstanceId: null });
            await GameApi.updateFormation({ pattern: state.data.profile.formationPattern, slots });
            state.formationDirty = false;
            await refreshState();
            document.getElementById('hvRecommendModal').style.display = 'none';
            showToast('Đã áp dụng Đội hình tiến cử!');
        } catch (e) { showToast(e.message, true); }
    }));
}

function tierRow(cells, activeIdx) {
    return cells.map((c, i) => `<span class="${i === activeIdx ? 'on' : ''}">${c}</span>`).join('');
}

function openAuraPopup() {
    const team = currentTeamHeroes();
    const aura = computeAura(team.map(h => h.faction));
    const rows = FACTION_ORDER.map(f => {
        const meta = FACTION_META[f];
        const dual = f === 'DEMON' || f === 'DIVINE';
        const n = Math.min(5, aura.counts[f] || 0);
        const table = f === 'CHAOS' ? CHAOS_AURA : dual ? DUAL_AURA : TRIAD_AURA;
        const from = dual ? 1 : 2;
        const active = !aura.harmony && n >= from;
        const cells = [];
        for (let i = from; i <= 5; i++) cells.push(`${i}: +${table[i][0]}/${table[i][1]}%${i === 5 ? ` +3% ${FULL_BONUS[f][1]}` : ''}`);
        return `<div class="hv-aura-row${active ? ' active' : ''}" style="--fc:${meta.color}">
            <div class="hv-aura-row-head"><span>${meta.icon} ${meta.name}</span><em>${n} tướng</em>${active ? '<b class="hv-aura-tag">Kích hoạt</b>' : ''}</div>
            <div class="hv-aura-tiers">${tierRow(cells, active ? n - from : -1)}</div>
        </div>`;
    }).join('');
    const inner = `
        <div class="hv-aura-tabs"><button type="button" class="on" data-auratab="aura">Đội hình</button><button type="button" data-auratab="counter">Khắc chế</button></div>
        <div data-aurapane="aura">
            <div class="hv-aura-hint">Số tướng cùng hệ: HP / Công. Ác Ma, Thần Minh tính từ 1 tướng. Đủ 5 tướng cùng hệ: +3% chỉ số riêng. Hỗn Loạn không tính vào Hòa Hợp.</div>
            ${rows}
            <div class="hv-aura-row${aura.harmony ? ' active' : ''}" style="--fc:#f8fafc">
                <div class="hv-aura-row-head"><span>🌈 Hòa Hợp</span><em>đủ 5 hệ</em>${aura.harmony ? '<b class="hv-aura-tag">Kích hoạt</b>' : ''}</div>
                <div class="hv-aura-tiers"><span class="${aura.harmony ? 'on' : ''}">HP +${HARMONY[0]}% · Công +${HARMONY[1]}% (tắt buff Ác Ma/Thần Minh)</span></div>
            </div>
            <div class="hv-aura-total">Tổng hiệu quả Buff: <b>HP +${aura.hp}%</b> · <b>Công +${aura.atk}%</b>${aura.spd ? ` · <b>Tốc +${aura.spd}%</b>` : ''}</div>
        </div>
        <div data-aurapane="counter" style="display:none">
            <div class="hv-counter-tri">
                <span style="color:#38bdf8">⚙️ Khoa Học</span><i>›</i><span style="color:#22c55e">✨ Ma Pháp</span><i>›</i><span style="color:#ef4444">🔥 Chiến Đấu</span><i>›</i><span style="color:#38bdf8">⚙️</span>
            </div>
            <div class="hv-counter-tri"><span style="color:#a855f7">😈 Ác Ma</span><i>⇄</i><span style="color:#facc15">☀️ Thần Minh</span></div>
            <div class="hv-counter-tri"><span style="color:#f97316">🌀 Hỗn Loạn</span><i>—</i><span style="color:#64748b;font-weight:700">ngoài vòng khắc chế</span></div>
            <div class="hv-aura-total">Đánh hệ bị khắc: <b>+25% sát thương</b> · <b>+20% chính xác</b></div>
        </div>`;
    const el = popup('hvAuraModal', 'Hào quang', '& Khắc chế', inner);
    el.querySelectorAll('[data-auratab]').forEach(b => b.addEventListener('click', () => {
        el.querySelectorAll('[data-auratab]').forEach(x => x.classList.toggle('on', x === b));
        el.querySelectorAll('[data-aurapane]').forEach(p => { p.style.display = p.dataset.aurapane === b.dataset.auratab ? '' : 'none'; });
    }));
}

export { computeAura, recommendTeam, openRecommendPopup, openAuraPopup };
