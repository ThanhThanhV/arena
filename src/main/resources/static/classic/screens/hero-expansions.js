// Classic — 6 hệ thống mở rộng trên màn tướng gốc UIMyHero:
//  - E7a Vũ Khí Độc Quyền (Panel_hero_unique → UIHeroUniqueRaise)
//  - E7b Bổ Hoàn Nhân Loại (Button_aidproject → UIAidProject)
//  - E7c Tùy Tùng / Quan Vị Tòng Giả (Button_follow → UIMyHeroFollower)
//  - E6  Stand / Thế Thân (Panel_stand → UIStand)
//  - E5  Máy Dẫn Lực (Panel_force → UIForceEquip)
//  - E3  Totem / Thẻ Bài (Panel_card → UICardRaise)

import { GameApi } from '../core/api.js';
import { escapeHtml, refreshState, showToast, withActionLock } from '../core/state.js';
import { openHvbvScreen } from '../engine/csb-ui.js';

const ICON = '/classic-game/res/icon/';
const CJK_RE = /[\u4e00-\u9fff]/;
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function ensureCss() {
    if (document.getElementById('hv-hero-exp-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-hero-exp-css';
    st.textContent = `
        .hve-panel {
            position: absolute; left: 28px; right: 28px; top: 96px; max-height: 1090px;
            background: linear-gradient(180deg, #131c36 0%, #0b1020 100%);
            border: 2px solid #d4a653; border-radius: 16px; padding: 16px 18px;
            color: #f8fafc; display: flex; flex-direction: column; gap: 10px;
            overflow-y: auto; z-index: 60; box-shadow: 0 14px 40px rgba(0,0,0,.85);
            font-family: 'HVBV-UTM', system-ui, -apple-system, sans-serif;
        }
        .hve-backdrop {
            position: absolute; inset: 0; background: rgba(5, 8, 18, .78); z-index: 50;
        }
        .hve-head { display: flex; align-items: center; gap: 12px; border-bottom: 1px solid rgba(212,166,83,.35); padding-bottom: 10px; padding-right: 42px; }
        .hve-icon {
            width: 72px; height: 72px; border-radius: 12px; border: 2px solid #f0c56e;
            background: #1e293b center/contain no-repeat; flex-shrink: 0;
            display: flex; align-items: center; justify-content: center; font-size: 32px; color: #fde68a;
        }
        .hve-title { font-size: 20px; font-weight: 800; color: #fde68a; line-height: 1.2; }
        .hve-sub { font-size: 13px; color: #cbd5e1; margin-top: 3px; line-height: 1.3; }
        .hve-close {
            position: absolute; top: 10px; right: 12px; width: 38px; height: 38px;
            border-radius: 50%; border: 2px solid #fbbf24; background: #7f1d1d; color: #fff;
            font-size: 18px; font-weight: 900; cursor: pointer; z-index: 45;
        }
        .hve-sec { background: rgba(30,41,59,.78); border: 1px solid rgba(148,163,184,.28); border-radius: 10px; padding: 10px 12px; }
        .hve-sec-title { font-size: 13px; font-weight: 700; color: #93c5fd; margin-bottom: 6px; text-transform: uppercase; letter-spacing: .4px; }
        .hve-attrs { display: flex; flex-wrap: wrap; gap: 6px; }
        .hve-chip {
            display: inline-flex; align-items: center; gap: 5px; padding: 4px 9px;
            background: rgba(15,23,42,.85); border: 1px solid rgba(251,191,36,.35);
            border-radius: 8px; font-size: 13px; font-weight: 700; color: #fef3c7;
        }
        .hve-costs { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
        .hve-cost {
            display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px;
            border-radius: 8px; background: rgba(15,23,42,.9); border: 1px solid rgba(148,163,184,.35);
            font-size: 13px; font-weight: 700;
        }
        .hve-cost img { width: 22px; height: 22px; object-fit: contain; }
        .hve-cost.ok { color: #86efac; border-color: rgba(134,239,172,.45); }
        .hve-cost.short { color: #fca5a5; border-color: rgba(252,165,165,.45); }
        .hve-actions { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 4px; }
        .hve-btn {
            flex: 1 1 120px; padding: 10px 14px; border-radius: 10px; border: 2px solid #f59e0b;
            background: linear-gradient(180deg, #d97706, #92400e); color: #fff;
            font-size: 14px; font-weight: 800; cursor: pointer; text-align: center;
        }
        .hve-btn.blue { border-color: #38bdf8; background: linear-gradient(180deg, #0284c7, #075985); }
        .hve-btn.green { border-color: #4ade80; background: linear-gradient(180deg, #16a34a, #166534); }
        .hve-btn.gray { border-color: #64748b; background: #334155; color: #cbd5e1; }
        .hve-btn:disabled { opacity: .45; cursor: not-allowed; }
        .hve-list { display: flex; flex-direction: column; gap: 6px; max-height: 280px; overflow-y: auto; }
        .hve-row {
            display: flex; align-items: center; justify-content: space-between; gap: 8px;
            padding: 8px 10px; border-radius: 8px; background: rgba(15,23,42,.78);
            border: 1px solid rgba(148,163,184,.25); font-size: 13px;
        }
        .hve-row.active { border-color: #facc15; background: rgba(120,53,15,.35); }
        .hve-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; }
        .hve-bar { width: 100%; height: 10px; background: #0f172a; border-radius: 99px; overflow: hidden; border: 1px solid rgba(148,163,184,.35); }
        .hve-bar > i { display: block; height: 100%; background: linear-gradient(90deg, #f59e0b, #facc15); }
        .hve-slot-badge {
            position: absolute; left: 0; right: 0; bottom: -2px; text-align: center;
            font-size: 11px; font-weight: 800; color: #fef08a;
            background: rgba(15,23,42,.82); border-radius: 4px; padding: 1px 2px;
            pointer-events: none; line-height: 1.1; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
        }
    `;
    document.head.appendChild(st);
}

function scrubCjk(ui) {
    if (!ui?.root) return;
    ui.root.querySelectorAll('.hvu-text').forEach((el) => {
        if (CJK_RE.test(el.textContent || '')) {
            el.textContent = '';
        }
    });
}

function fmtAttr(a) {
    const val = a.percent ? `+${(Number(a.value || 0) / 100).toFixed(1)}%` : `+${fmt(a.value)}`;
    return `<span class="hve-chip">${escapeHtml(a.name)} <b>${val}</b></span>`;
}

function fmtCosts(costs) {
    if (!costs || !costs.length) return '<span style="color:#94a3b8;font-size:13px">Không tốn thêm nguyên liệu</span>';
    return costs.map((c) => {
        const ok = Number(c.owned || 0) >= Number(c.need || 0);
        const iconUrl = `${ICON}Item/item_${c.icon || c.itemId}.png`;
        return `<span class="hve-cost ${ok ? 'ok' : 'short'}">
            <img src="${iconUrl}" alt="" onerror="this.style.display='none'">
            <span>${escapeHtml(c.name)}: ${fmt(c.owned)}/${fmt(c.need)}</span>
        </span>`;
    }).join('');
}

function mountPanel(ui) {
    ensureCss();
    scrubCjk(ui);
    // Ẩn toàn bộ template CSB mẫu chưa dùng bên dưới để KHÔNG bao giờ lộ chữ mẫu "99999/9999" / "Phẩm: Cấp:" / "Xếp hạng Grand"
    if (ui?.root) {
        Array.from(ui.root.children).forEach((ch) => {
            if (!ch.classList.contains('hve-panel') && !ch.classList.contains('hve-backdrop')) {
                ch.classList.add('hvu-hide');
            }
        });
    }
    let bd = ui.root.querySelector('.hve-backdrop');
    if (!bd) {
        bd = document.createElement('div');
        bd.className = 'hve-backdrop';
        bd.onclick = () => ui.close();
        ui.root.appendChild(bd);
    }
    const old = ui.root.querySelector('.hve-panel');
    if (old) old.remove();
    const box = document.createElement('div');
    box.className = 'hve-panel';
    const closeBtn = document.createElement('button');
    closeBtn.type = 'button';
    closeBtn.className = 'hve-close';
    closeBtn.textContent = '✕';
    closeBtn.onclick = () => ui.close();
    box.appendChild(closeBtn);
    ui.root.appendChild(box);
    return box;
}

// =====================================================================
// E7a — VŨ KHÍ ĐỘC QUYỀN (UIHeroUniqueRaise)
// =====================================================================
export async function openHeroExclusiveModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UIHeroUniqueRaise', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);

    const render = () => {
        const box = mountPanel(ui);
        const ex = data.exclusive || {};
        const iconUrl = ex.icon ? `${ICON}UIHeroUnique/herounique_${ex.icon}.png` : '';
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div class="hve-icon" style="background-image:url('${iconUrl}')"></div>
                <div>
                    <div class="hve-title">${escapeHtml(ex.name || 'Vũ Khí Độc Quyền')}</div>
                    <div class="hve-sub">${ex.activated
                        ? `Bậc ${ex.grade}/${ex.maxGrade} · Cấp ${ex.level}/${ex.maxLevel}`
                        : 'Chưa kích hoạt — Kích hoạt để mở khóa sức mạnh độc quyền'}</div>
                    <div class="hve-sub">${escapeHtml(ex.desc || '')}</div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Thuộc tính cộng thêm</div>
                <div class="hve-attrs">${(ex.attributes || []).length ? ex.attributes.map(fmtAttr).join('') : '<span style="color:#94a3b8">Kích hoạt để nhận thuộc tính</span>'}</div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Nguyên liệu yêu cầu</div>
                <div class="hve-costs">${fmtCosts(!ex.activated ? ex.activateCost : (ex.canGradeUp ? ex.gradeUpCost : ex.levelUpCost))}</div>
                <div class="hve-actions">
                    ${!ex.activated
                        ? `<button type="button" class="hve-btn green" data-act="activate">Kích Hoạt Vũ Khí</button>`
                        : `<button type="button" class="hve-btn" data-act="lv1" ${ex.canLevelUp ? '' : 'disabled'}>Cường Hóa +1</button>
                           <button type="button" class="hve-btn blue" data-act="lv5" ${ex.canLevelUp ? '' : 'disabled'}>Cường Hóa +5</button>
                           <button type="button" class="hve-btn green" data-act="grade" ${ex.canGradeUp ? '' : 'disabled'}>Tiến Bậc (${ex.grade}→${ex.grade + 1})</button>`}
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Kỹ năng tiến bậc Vũ Khí Độc Quyền</div>
                <div class="hve-list">
                    ${(ex.grades || []).map((g) => `
                        <div class="hve-row ${g.unlocked ? 'active' : ''}">
                            <span><b>Bậc ${g.grade}</b> (Max Lv.${g.maxLevel}): ${escapeHtml(g.desc)}</span>
                            <span style="color:${g.unlocked ? '#86efac' : '#94a3b8'};font-weight:700;flex-shrink:0">${g.unlocked ? 'Đã mở' : 'Khóa'}</span>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Thao tác thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelector('[data-act="activate"]')?.addEventListener('click', () => run(() => GameApi.activateHeroExclusive(instanceId)));
        wrap.querySelector('[data-act="lv1"]')?.addEventListener('click', () => run(() => GameApi.levelUpHeroExclusive(instanceId, 1)));
        wrap.querySelector('[data-act="lv5"]')?.addEventListener('click', () => run(() => GameApi.levelUpHeroExclusive(instanceId, 5)));
        wrap.querySelector('[data-act="grade"]')?.addEventListener('click', () => run(() => GameApi.gradeUpHeroExclusive(instanceId)));
    };
    render();
}

// =====================================================================
// E7b — BỔ HOÀN NHÂN LOẠI (UIAidProject)
// =====================================================================
export async function openHeroAidProjectModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UIAidProject', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);

    const render = () => {
        const box = mountPanel(ui);
        const aid = data.aidProject || {};
        const nextNode = (aid.nodes || []).find((n) => n.next);
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div>
                    <div class="hve-title">Kế Hoạch Bổ Hoàn · ${escapeHtml(data.heroName || '')}</div>
                    <div class="hve-sub">Tiến độ: ${aid.currentStarId || 0}/${aid.maxStarId || 0} nút · Đồng bộ ${aid.completionRate || 0}% · Mốc gốc: ${aid.unlockStar || 13}★</div>
                </div>
            </div>
            <div class="hve-actions">
                <button type="button" class="hve-btn ${aid.tree === 1 ? '' : 'gray'}" data-tree="1">Nhánh 1 (Tấn Công / Sức Mạnh)</button>
                <button type="button" class="hve-btn ${aid.tree === 2 ? 'blue' : 'gray'}" data-tree="2">Nhánh 2 (Sinh Tồn / Tinh Thần)</button>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Tổng thuộc tính Bổ Hoàn</div>
                <div class="hve-attrs">${(aid.totalAttributes || []).length ? aid.totalAttributes.map(fmtAttr).join('') : '<span style="color:#94a3b8">Chưa thắp sáng nút nào</span>'}</div>
            </div>
            ${nextNode ? `
            <div class="hve-sec">
                <div class="hve-sec-title">Nút kế tiếp: #${nextNode.starId} ${escapeHtml(nextNode.name)} (${nextNode.rate}%)</div>
                <div class="hve-sub" style="margin-bottom:6px">${escapeHtml(nextNode.desc || '')}</div>
                <div class="hve-attrs" style="margin-bottom:8px">${(nextNode.attributes || []).map(fmtAttr).join('')}</div>
                <div class="hve-costs">${fmtCosts(nextNode.cost)}</div>
                <div class="hve-actions"><button type="button" class="hve-btn green" data-act="activate">Thắp Sáng Nút #${nextNode.starId}</button></div>
            </div>` : `<div class="hve-sec"><b style="color:#86efac">Đã hoàn thành toàn bộ nhánh Bổ Hoàn!</b></div>`}
            <div class="hve-sec">
                <div class="hve-sec-title">Sơ đồ nút Bổ Hoàn Nhân Loại</div>
                <div class="hve-list">
                    ${(aid.nodes || []).map((n) => `
                        <div class="hve-row ${n.unlocked ? 'active' : ''}">
                            <span><b>#${n.starId} ${escapeHtml(n.name)}</b> (${n.rate}%) ${(n.attributes || []).map((a) => `${a.name} +${fmt(a.value)}`).join(', ')}</span>
                            <span style="color:${n.unlocked ? '#86efac' : n.next ? '#fde047' : '#94a3b8'};font-weight:700">${n.unlocked ? 'Đã mở' : n.next ? 'Kế tiếp' : 'Khóa'}</span>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Đã cập nhật Bổ Hoàn!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelectorAll('[data-tree]').forEach((btn) => btn.addEventListener('click', () => {
            const t = Number(btn.dataset.tree);
            if (t !== aid.tree) run(() => GameApi.selectHeroAidTree(instanceId, t));
        }));
        wrap.querySelector('[data-act="activate"]')?.addEventListener('click', () => run(() => GameApi.activateHeroAidNode(instanceId)));
    };
    render();
}

// =====================================================================
// E7c — TÙY TÙNG / QUAN VỊ TÒNG GIẢ (UIMyHeroFollower)
// =====================================================================
export async function openHeroFollowerModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UIMyHeroFollower', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    const locked = new Set();

    const render = () => {
        const box = mountPanel(ui);
        const f = data.follower || {};
        const badgeUrl = `${ICON}UIMyHeroFollower/myherofollower_btn_${Math.min(7, (f.grade || 0) + 1)}.png`;
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div class="hve-icon" style="background-image:url('${badgeUrl}')"></div>
                <div>
                    <div class="hve-title">${escapeHtml(f.title || 'Servant Frame')} (Bậc ${f.grade}/${f.maxGrade})</div>
                    <div class="hve-sub">Bậc kế: ${escapeHtml(f.nextTitle || '')} · Mốc gốc: Lv.150 & 18★</div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Thuộc tính nền Quan Vị</div>
                <div class="hve-attrs">${(f.baseAttributes || []).length ? f.baseAttributes.map(fmtAttr).join('') : '<span style="color:#94a3b8">Nâng bậc để mở thuộc tính PVP</span>'}</div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Nâng bậc Tùy Tùng</div>
                <div class="hve-costs">${fmtCosts(f.upgradeCost)}</div>
                <div class="hve-actions">
                    <button type="button" class="hve-btn green" data-act="up" ${f.canUpgrade ? '' : 'disabled'}>Thăng Bậc (${f.grade}→${Math.min(f.maxGrade, f.grade + 1)})</button>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Dòng thuộc tính ngẫu nhiên (chạm 🔒 để khóa khi tẩy)</div>
                <div class="hve-list">
                    ${(f.randomStats || []).length ? f.randomStats.map((s) => `
                        <div class="hve-row active">
                            <span><b style="color:#${escapeHtml(s.color || 'fff')}">[${escapeHtml(s.qualityLabel)}]</b> ${escapeHtml(s.name)}: <b>+${(s.value / 100).toFixed(1)}%</b></span>
                            <button type="button" class="hve-btn ${locked.has(s.slot) ? '' : 'gray'}" style="flex:0 0 auto;padding:4px 10px;font-size:12px" data-lock="${s.slot}">${locked.has(s.slot) ? '🔒 Đã khóa' : '🔓 Khóa'}</button>
                        </div>
                    `).join('') : '<span style="color:#94a3b8;font-size:13px">Mở từ Bậc 2 trở lên (tối đa 5 dòng)</span>'}
                </div>
                ${(f.pendingStats || []).length ? `
                    <div class="hve-sec-title" style="margin-top:8px;color:#fde047">Kết quả tẩy luyện mới (chờ Lưu)</div>
                    <div class="hve-list">
                        ${f.pendingStats.map((s) => `
                            <div class="hve-row" style="border-color:#4ade80">
                                <span><b style="color:#${escapeHtml(s.color || 'fff')}">[${escapeHtml(s.qualityLabel)}]</b> ${escapeHtml(s.name)}: <b>+${(s.value / 100).toFixed(1)}%</b></span>
                            </div>
                        `).join('')}
                    </div>
                ` : ''}
                ${f.canRefresh ? `
                    <div class="hve-costs" style="margin-top:8px">${fmtCosts(f.refreshCost)}</div>
                    <div class="hve-actions">
                        <button type="button" class="hve-btn blue" data-act="roll">Tẩy Luyện Thuộc Tính</button>
                        ${(f.pendingStats || []).length ? `<button type="button" class="hve-btn green" data-act="save">Lưu Thuộc Tính Mới</button>` : ''}
                    </div>
                ` : ''}
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelectorAll('[data-lock]').forEach((b) => b.addEventListener('click', () => {
            const slot = Number(b.dataset.lock);
            if (locked.has(slot)) locked.delete(slot); else locked.add(slot);
            render();
        }));
        wrap.querySelector('[data-act="up"]')?.addEventListener('click', () => run(() => GameApi.upgradeHeroFollower(instanceId)));
        wrap.querySelector('[data-act="roll"]')?.addEventListener('click', () => run(() => GameApi.rollHeroFollower(instanceId, [...locked])));
        wrap.querySelector('[data-act="save"]')?.addEventListener('click', () => run(() => GameApi.saveHeroFollower(instanceId)));
    };
    render();
}

// =====================================================================
// E6 — STAND / THẾ THÂN (UIStand)
// =====================================================================
export async function openHeroStandModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UIStand', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);

    const render = () => {
        const box = mountPanel(ui);
        const st = data.stand || {};
        const iconUrl = st.icon ? `${ICON}Item/item_${st.icon}.png` : '';
        const hpPct = st.hpMax ? Math.min(100, Math.round((st.hpBonus / st.hpMax) * 100)) : 0;
        const atkPct = st.atkMax ? Math.min(100, Math.round((st.atkBonus / st.atkMax) * 100)) : 0;
        const crPct = st.critResMax ? Math.min(100, Math.round((st.critResBonus / st.critResMax) * 100)) : 0;
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div class="hve-icon" style="background-image:url('${iconUrl}')"></div>
                <div>
                    <div class="hve-title">Stand: ${escapeHtml(st.name || 'Thế Thân')}</div>
                    <div class="hve-sub">${st.activated
                        ? `Bậc ${st.grade}/${st.maxGrade} · Bồi dưỡng Lv.${st.level}/${st.levelLimit} (Tối đa ${st.maxLevel})`
                        : 'Chưa thức tỉnh — Thức tỉnh Stand để mở năng lực Thế Thân'}</div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">6 chỉ số Lục Giác Stand</div>
                <div class="hve-attrs">
                    ${(st.radar || []).map((r) => `<span class="hve-chip">${escapeHtml(r.name)}: <b style="color:#fde047">${escapeHtml(r.rank)}</b></span>`).join('')}
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Thuộc tính bồi dưỡng tích lũy</div>
                <div style="display:flex;flex-direction:column;gap:6px;font-size:13px">
                    <div>HP: <b>+${fmt(st.hpBonus)}</b> / ${fmt(st.hpMax)} <div class="hve-bar"><i style="width:${hpPct}%"></i></div></div>
                    <div>Công: <b>+${fmt(st.atkBonus)}</b> / ${fmt(st.atkMax)} <div class="hve-bar"><i style="width:${atkPct}%"></i></div></div>
                    <div>Miễn giảm bạo thương: <b>+${(Number(st.critResBonus || 0) / 100).toFixed(1)}%</b> / ${(Number(st.critResMax || 0) / 100).toFixed(1)}% <div class="hve-bar"><i style="width:${crPct}%"></i></div></div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Nguyên liệu</div>
                <div class="hve-costs">${fmtCosts(!st.activated ? st.activateCost : (st.canGradeUp ? st.gradeUpCost : st.trainCost))}</div>
                <div class="hve-actions">
                    ${!st.activated
                        ? `<button type="button" class="hve-btn green" data-act="activate">Thức Tỉnh Stand</button>`
                        : `<button type="button" class="hve-btn" data-act="train" ${st.canTrain ? '' : 'disabled'}>Bồi Dưỡng Stand</button>
                           <button type="button" class="hve-btn green" data-act="grade" ${st.canGradeUp ? '' : 'disabled'}>Tiến Bậc (${st.grade}→${st.grade + 1})</button>`}
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Năng lực Thế Thân theo Bậc</div>
                <div class="hve-list">
                    ${(st.grades || []).map((g) => `
                        <div class="hve-row ${g.unlocked ? 'active' : ''}">
                            <span><b>Bậc ${g.grade}</b> (Trần Lv.${g.levelLimit}): ${escapeHtml(g.desc)}</span>
                            <span style="color:${g.unlocked ? '#86efac' : '#94a3b8'};font-weight:700;flex-shrink:0">${g.unlocked ? 'Đã mở' : 'Khóa'}</span>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelector('[data-act="activate"]')?.addEventListener('click', () => run(() => GameApi.activateHeroStand(instanceId)));
        wrap.querySelector('[data-act="train"]')?.addEventListener('click', () => run(() => GameApi.trainHeroStand(instanceId)));
        wrap.querySelector('[data-act="grade"]')?.addEventListener('click', () => run(() => GameApi.gradeUpHeroStand(instanceId)));
    };
    render();
}

// =====================================================================
// E5 — MÁY DẪN LỰC (UIForceEquip)
// =====================================================================
export async function openHeroOrbmentModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UIForceEquip', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    let selectedHole = 1;

    const render = () => {
        const box = mountPanel(ui);
        const orb = data.orbment || {};
        const iconUrl = orb.icon ? `${ICON}Item/item_${orb.icon}.png` : '';
        const holeObj = (orb.holes || []).find((h) => h.position === selectedHole) || (orb.holes || [])[0];
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div class="hve-icon" style="${iconUrl ? `background-image:url('${iconUrl}')` : ''}">${iconUrl ? '' : '⚙'}</div>
                <div>
                    <div class="hve-title">${escapeHtml(orb.name || 'Máy Dẫn Lực')} ${orb.equipped ? `(${orb.star}★/${orb.maxStar}★)` : ''}</div>
                    <div class="hve-sub">${orb.equipped ? `${escapeHtml(orb.groupName)} · Nâng sao để mở thêm lỗ khảm Bảo Thạch` : 'Chọn 1 Máy Dẫn Lực bên dưới để trang bị cho tướng'}</div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Thuộc tính Máy Dẫn Lực + Bảo Thạch</div>
                <div class="hve-attrs">${(orb.totalAttributes || []).length ? orb.totalAttributes.map(fmtAttr).join('') : '<span style="color:#94a3b8">Chưa có thuộc tính</span>'}</div>
                ${orb.equipped ? `
                    <div class="hve-costs" style="margin-top:8px">${fmtCosts(orb.starUpCost)}</div>
                    <div class="hve-actions">
                        <button type="button" class="hve-btn green" data-act="star" ${orb.canStarUp ? '' : 'disabled'}>Nâng Sao (${orb.star}★→${Math.min(orb.maxStar, orb.star + 1)}★)</button>
                        <button type="button" class="hve-btn gray" data-act="unequip">Tháo Máy Dẫn Lực</button>
                    </div>
                ` : ''}
            </div>
            ${orb.equipped ? `
            <div class="hve-sec">
                <div class="hve-sec-title">7 Ô Mạch Dẫn Lực (chọn ô để khảm / tháo Bảo Thạch)</div>
                <div class="hve-actions">
                    ${(orb.holes || []).map((h) => `
                        <button type="button" class="hve-btn ${h.position === selectedHole ? '' : h.unlocked ? 'blue' : 'gray'}" style="flex:1 1 82px;padding:6px;font-size:12px" data-hole="${h.position}" ${h.unlocked ? '' : 'disabled'}>
                            Ô #${h.position}<br>${h.equippedGem ? escapeHtml(h.equippedGem.name.replace('Bảo Thạch ', '')) : (h.unlocked ? 'Trống' : 'Khóa')}
                        </button>
                    `).join('')}
                </div>
                ${holeObj && holeObj.unlocked ? `
                    <div class="hve-sec-title" style="margin-top:8px">Bảo Thạch cho Ô #${holeObj.position} ${holeObj.equippedGem ? `(Đang khảm: ${escapeHtml(holeObj.equippedGem.name)})` : ''}</div>
                    ${holeObj.equippedGem ? `<div class="hve-actions" style="margin-bottom:6px"><button type="button" class="hve-btn gray" data-socket="0">Tháo Bảo Thạch Ô #${holeObj.position}</button></div>` : ''}
                    <div class="hve-list">
                        ${(orb.gems || []).filter((g) => !holeObj.allowedTypes?.length || holeObj.allowedTypes.includes(g.type)).map((g) => `
                            <div class="hve-row">
                                <span><b>${escapeHtml(g.name)}</b> (Có: ${fmt(g.owned)}) · ${(g.attributes || []).map((a) => `${a.name} +${a.percent ? (a.value / 100).toFixed(1) + '%' : fmt(a.value)}`).join(', ')}</span>
                                <span style="display:flex;gap:4px;flex-shrink:0">
                                    <button type="button" class="hve-btn blue" style="flex:0 0 auto;padding:4px 8px;font-size:12px" data-socket="${g.id}" ${g.owned > 0 ? '' : 'disabled'}>Khảm</button>
                                    ${g.composeTargetId ? `<button type="button" class="hve-btn green" style="flex:0 0 auto;padding:4px 8px;font-size:12px" data-comp="${g.id}" ${g.owned >= g.composeNeed ? '' : 'disabled'}>Ghép ${g.composeNeed}→1</button>` : ''}
                                </span>
                            </div>
                        `).join('')}
                    </div>
                ` : ''}
            </div>` : ''}
            <div class="hve-sec">
                <div class="hve-sec-title">Danh sách Máy Dẫn Lực</div>
                <div class="hve-list">
                    ${(orb.catalog || []).map((c) => `
                        <div class="hve-row ${c.id === orb.orbmentId ? 'active' : ''}">
                            <span><b>${escapeHtml(c.name)}</b> (${escapeHtml(c.groupName)}) · Có: ${fmt(c.owned)}</span>
                            <button type="button" class="hve-btn" style="flex:0 0 auto;padding:5px 10px;font-size:12px" data-equip="${c.id}" ${c.id === orb.orbmentId ? 'disabled' : ''}>${c.id === orb.orbmentId ? 'Đang dùng' : 'Trang bị'}</button>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelector('[data-act="star"]')?.addEventListener('click', () => run(() => GameApi.starUpHeroOrbment(instanceId)));
        wrap.querySelector('[data-act="unequip"]')?.addEventListener('click', () => run(() => GameApi.equipHeroOrbment(instanceId, 0)));
        wrap.querySelectorAll('[data-equip]').forEach((b) => b.addEventListener('click', () => run(() => GameApi.equipHeroOrbment(instanceId, Number(b.dataset.equip)))));
        wrap.querySelectorAll('[data-hole]').forEach((b) => b.addEventListener('click', () => { selectedHole = Number(b.dataset.hole); render(); }));
        wrap.querySelectorAll('[data-socket]').forEach((b) => b.addEventListener('click', () => run(() => GameApi.socketHeroOrbmentGem(instanceId, selectedHole, Number(b.dataset.socket)))));
        wrap.querySelectorAll('[data-comp]').forEach((b) => b.addEventListener('click', () => run(() => GameApi.composeHeroOrbmentGem(instanceId, Number(b.dataset.comp)))));
    };
    render();
}

// =====================================================================
// E3 — TOTEM / THẺ BÀI TAROT (UICardRaise)
// =====================================================================
export async function openHeroTotemModal(instanceId, onChanged) {
    const ui = await openHvbvScreen('UICardRaise', { touchClose: true });
    let data = await GameApi.getOriginalHeroExpansions(instanceId);

    const render = () => {
        const box = mountPanel(ui);
        const t = data.totem || {};
        const iconUrl = t.icon ? `${ICON}Item/item_${t.icon}.png` : '';
        const wrap = document.createElement('div');
        wrap.innerHTML = `
            <div class="hve-head">
                <div class="hve-icon" style="${iconUrl ? `background-image:url('${iconUrl}')` : ''}">${iconUrl ? '' : '🃏'}</div>
                <div>
                    <div class="hve-title">${escapeHtml(t.name || 'Totem')} ${t.equipped ? `(${escapeHtml(t.qualityName)} · Lv.${t.level}/${t.maxLevel})` : ''}</div>
                    <div class="hve-sub">${escapeHtml(t.desc || 'Trang bị 1 Totem Tarot để nhận thuộc tính và nội tại chiến đấu')}</div>
                </div>
            </div>
            <div class="hve-sec">
                <div class="hve-sec-title">Thuộc tính Totem</div>
                <div class="hve-attrs">${(t.attributes || []).length ? t.attributes.map(fmtAttr).join('') : '<span style="color:#94a3b8">Chưa trang bị Totem</span>'}</div>
                ${t.equipped ? `
                    <div class="hve-costs" style="margin-top:8px">${fmtCosts(t.canGradeUp ? t.gradeUpCost : t.levelUpCost)}</div>
                    <div class="hve-actions">
                        <button type="button" class="hve-btn" data-act="lv1" ${t.canLevelUp ? '' : 'disabled'}>Cường Hóa +1</button>
                        <button type="button" class="hve-btn blue" data-act="lv5" ${t.canLevelUp ? '' : 'disabled'}>Cường Hóa +5</button>
                        <button type="button" class="hve-btn green" data-act="grade" ${t.canGradeUp ? '' : 'disabled'}>Tiến Bậc (${t.grade}→${Math.min(t.maxGrade, t.grade + 1)})</button>
                        <button type="button" class="hve-btn gray" data-act="unequip">Tháo</button>
                    </div>
                ` : ''}
            </div>
            ${(t.grades || []).length ? `
            <div class="hve-sec">
                <div class="hve-sec-title">Hiệu quả phẩm chất Totem</div>
                <div class="hve-list">
                    ${t.grades.map((g) => `
                        <div class="hve-row ${g.unlocked ? 'active' : ''}">
                            <span><b>${escapeHtml(g.qualityName)}</b> (Max Lv.${g.maxLevel}): ${escapeHtml(g.desc)}</span>
                            <span style="color:${g.unlocked ? '#86efac' : '#94a3b8'};font-weight:700;flex-shrink:0">${g.unlocked ? 'Đã mở' : 'Khóa'}</span>
                        </div>
                    `).join('')}
                </div>
            </div>` : ''}
            <div class="hve-sec">
                <div class="hve-sec-title">16 Totem Tarot</div>
                <div class="hve-list">
                    ${(t.catalog || []).map((c) => `
                        <div class="hve-row ${c.id === t.totemId ? 'active' : ''}">
                            <span><b>${escapeHtml(c.name)}</b></span>
                            <button type="button" class="hve-btn" style="flex:0 0 auto;padding:5px 10px;font-size:12px" data-equip="${c.id}" ${c.id === t.totemId ? 'disabled' : ''}>${c.id === t.totemId ? 'Đang dùng' : 'Trang bị'}</button>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
        box.appendChild(wrap);
        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                showToast(res.message || 'Thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });
        wrap.querySelector('[data-act="lv1"]')?.addEventListener('click', () => run(() => GameApi.levelUpHeroTotem(instanceId, 1)));
        wrap.querySelector('[data-act="lv5"]')?.addEventListener('click', () => run(() => GameApi.levelUpHeroTotem(instanceId, 5)));
        wrap.querySelector('[data-act="grade"]')?.addEventListener('click', () => run(() => GameApi.gradeUpHeroTotem(instanceId)));
        wrap.querySelector('[data-act="unequip"]')?.addEventListener('click', () => run(() => GameApi.equipHeroTotem(instanceId, 0)));
        wrap.querySelectorAll('[data-equip]').forEach((b) => b.addEventListener('click', () => run(() => GameApi.equipHeroTotem(instanceId, Number(b.dataset.equip)))));
    };
    render();
}

// =====================================================================
// GẮN 6 Ô NATIVE TRÊN UIMyHero (UIMyHero.lua)
// =====================================================================
function setSlotBadge(el, text) {
    if (!el) return;
    let b = el.querySelector('.hve-slot-badge');
    if (!text) { if (b) b.remove(); return; }
    if (!b) {
        b = document.createElement('div');
        b.className = 'hve-slot-badge';
        el.appendChild(b);
    }
    b.textContent = text;
}

export async function bindOriginalHeroExpansions(ui, instanceId, tab, onChanged) {
    if (!ui || !Number.isSafeInteger(instanceId) || instanceId <= 0) {
        ['Panel_hero_unique', 'Button_aidproject', 'Button_follow', 'Panel_stand', 'Panel_force', 'Panel_card']
            .forEach((n) => ui?.hide?.(n));
        return;
    }
    let data;
    try {
        data = await GameApi.getOriginalHeroExpansions(instanceId);
    } catch {
        return;
    }
    ensureCss();

    const showOnEquip = tab === 'equip';
    const showOnCulture = tab === 'culture';
    const showOnGift = tab === 'gift';

    // E7a — Vũ Khí Độc Quyền (Panel_hero_unique: hiện trên tab Thông Tin & Trang Bị nếu tướng có trong TAB_Exclusive)
    const ex = data.exclusive || {};
    const pUniq = ui.el('Panel_hero_unique');
    if (pUniq) {
        const vis = !!ex.supported && (showOnCulture || showOnEquip);
        ui.show(pUniq, vis);
        if (vis) {
            const img = ui.el('Image_unique_item') || pUniq.querySelector('[data-n="Image_unique_item"]');
            if (img && ex.icon) {
                img.style.backgroundImage = `url('${ICON}UIHeroUnique/herounique_r_${ex.icon}.png')`;
                img.style.filter = ex.activated ? '' : 'grayscale(1) brightness(.85)';
            }
            ui.show('Image_unique_lock', !ex.activated);
            ui.show('Image_unique_lock_bg', !ex.activated);
            ui.show('Image_unique_level', !!ex.activated);
            ui.text('Text_level_num', ex.activated ? `Lv.${ex.level}` : '');
            ui.show('Image_unique_class', !!ex.activated && ex.grade > 0);
            ui.text('Text_class_num', ex.grade > 0 ? String(ex.grade) : '');
            pUniq.style.pointerEvents = 'auto';
            pUniq.classList.add('hv-click');
            pUniq.title = ex.name || 'Vũ Khí Độc Quyền';
            pUniq.onclick = (ev) => { ev.stopPropagation(); openHeroExclusiveModal(instanceId, onChanged); };
        }
    }

    // E7c — Tùy Tùng (Button_follow: đặt gọn gàng ở cột trái dưới Button_left, ẩn nền banner 345px gốc để chỉ hiện huy hiệu 76x76 sắc nét)
    const fol = data.follower || {};
    const btnFol = ui.el('Button_follow');
    if (btnFol) {
        ui.show(btnFol, showOnCulture);
        if (showOnCulture) {
            btnFol.style.left = '18px';
            btnFol.style.bottom = '954px';
            btnFol.style.width = '76px';
            btnFol.style.height = '76px';
            btnFol.style.transform = 'none';
            btnFol.style.backgroundImage = 'none';
            btnFol.style.backgroundColor = 'transparent';
            btnFol.style.overflow = 'visible';
            const imgFol = ui.el('Image_follow_level') || btnFol.querySelector('[data-n="Image_follow_level"]');
            for (const ch of btnFol.children) {
                if (ch !== imgFol && !ch.classList.contains('hve-slot-badge')) {
                    ch.style.display = 'none';
                }
            }
            const idx = Math.min(7, Math.max(1, (fol.grade || 0) + 1));
            if (imgFol) {
                imgFol.style.display = '';
                imgFol.style.backgroundImage = `url('${ICON}UIMyHeroFollower/myherofollower_btn_${idx}.png')`;
                imgFol.style.backgroundSize = 'contain';
                imgFol.style.backgroundRepeat = 'no-repeat';
                imgFol.style.backgroundPosition = 'center';
                imgFol.style.left = '0px';
                imgFol.style.bottom = '0px';
                imgFol.style.width = '76px';
                imgFol.style.height = '76px';
            }
            setSlotBadge(btnFol, `Tùy Tùng`);
            btnFol.style.pointerEvents = 'auto';
            btnFol.title = `Tùy Tùng: ${fol.title || 'Servant Frame'} (Bậc ${fol.grade || 0}/6)`;
            btnFol.onclick = (ev) => { ev.stopPropagation(); openHeroFollowerModal(instanceId, onChanged); };
        }
    }

    // E7b — Bổ Hoàn (Button_aidproject: trên tab Dưỡng đặt PHÍA TRÊN Button_rebirth ở bottom=952px — nằm gọn giữa ổ khóa và Tái sinh, KHÔNG đè tab Dưỡng hay Tái sinh!)
    const aid = data.aidProject || {};
    const btnAid = ui.el('Button_aidproject');
    if (btnAid) {
        const vis = !!aid.supported && (showOnGift || showOnCulture);
        ui.show(btnAid, vis);
        if (vis) {
            btnAid.style.left = '638px';
            btnAid.style.bottom = showOnCulture ? '952px' : '858px';
            btnAid.style.width = '56px';
            btnAid.style.height = '56px';
            btnAid.style.zIndex = '24';
            btnAid.style.pointerEvents = 'auto';
            btnAid.querySelectorAll('.hvu-text').forEach((t) => {
                if (!t.classList.contains('hve-slot-badge')) t.style.display = 'none';
            });
            btnAid.title = `Kế Hoạch Bổ Hoàn (${aid.completionRate || 0}%)`;
            setSlotBadge(btnAid, aid.completionRate ? `${aid.completionRate}%` : 'Bổ Hoàn');
            btnAid.onclick = (ev) => { ev.stopPropagation(); openHeroAidProjectModal(instanceId, onChanged); };
        }
    }

    // E6 — Stand (Panel_stand: hiện trên tab Trang Bị khi tướng có Stand trong TAB_Stand)
    const st = data.stand || {};
    const pStand = ui.el('Panel_stand');
    if (pStand) {
        const vis = !!st.supported && showOnEquip;
        ui.show(pStand, vis);
        if (vis) {
            const itemBox = pStand.querySelector('[data-n="Panel_item"]');
            if (itemBox && st.icon) {
                itemBox.style.backgroundImage = `url('${ICON}Item/item_${st.icon}.png')`;
                itemBox.style.backgroundSize = 'contain';
                itemBox.style.backgroundRepeat = 'no-repeat';
                itemBox.style.backgroundPosition = 'center';
                itemBox.style.filter = st.activated ? '' : 'grayscale(1) brightness(.8)';
            }
            const tOpen = pStand.querySelector('[data-n="Text_stand_open"]');
            if (tOpen) tOpen.textContent = '';
            setSlotBadge(pStand, st.activated ? `Stand B.${st.grade}` : 'Stand');
            pStand.style.pointerEvents = 'auto';
            pStand.classList.add('hv-click');
            pStand.title = `Stand: ${st.name}`;
            pStand.onclick = (ev) => { ev.stopPropagation(); openHeroStandModal(instanceId, onChanged); };
        }
    }

    // E5 — Máy Dẫn Lực (Panel_force: đặt đúng cột 2 hàng 4 ngay bên cạnh Panel_card tại (123.8, 349) hoàn thiện lưới 2×4, KHÔNG đè Rune 1!)
    const orb = data.orbment || {};
    const pForce = ui.el('Panel_force');
    if (pForce) {
        ui.show(pForce, showOnEquip);
        if (showOnEquip) {
            pForce.style.left = '123.8px';
            pForce.style.bottom = '349px';
            pForce.style.width = '96px';
            pForce.style.height = '96px';
            ['Text_mosaic_num', 'Image_force_level_bg', 'Text_force_level', 'Panel_force_star', 'Image_force_mask', 'Text_force_open'].forEach((n) => {
                const el = pForce.querySelector(`[data-n="${n}"]`);
                if (el) el.classList.add('hvu-hide');
            });
            const itemBox = pForce.querySelector('[data-n="Panel_item"]');
            if (itemBox) {
                itemBox.style.backgroundImage = orb.equipped && orb.icon ? `url('${ICON}Item/item_${orb.icon}.png')` : '';
                itemBox.style.backgroundSize = 'contain';
                itemBox.style.backgroundRepeat = 'no-repeat';
                itemBox.style.backgroundPosition = 'center';
            }
            setSlotBadge(pForce, orb.equipped ? `Dẫn Lực ${orb.star}★` : 'Dẫn Lực');
            pForce.style.pointerEvents = 'auto';
            pForce.classList.add('hv-click');
            pForce.title = orb.equipped ? `${orb.name} (${orb.star}★)` : 'Máy Dẫn Lực';
            pForce.onclick = (ev) => { ev.stopPropagation(); openHeroOrbmentModal(instanceId, onChanged); };
        }
    }

    // E3 — Totem (Panel_card: hiện trên tab Trang Bị)
    const tot = data.totem || {};
    const pCard = ui.el('Panel_card');
    if (pCard) {
        ui.show(pCard, showOnEquip);
        if (showOnEquip) {
            ['Image_level_bg', 'Text_level', 'Image_card_mask'].forEach((n) => {
                const el = pCard.querySelector(`[data-n="${n}"]`);
                if (el) el.classList.add('hvu-hide');
            });
            const itemBox = pCard.querySelector('[data-n="Panel_item"]');
            if (itemBox) {
                itemBox.style.backgroundImage = tot.equipped && tot.icon ? `url('${ICON}Item/item_${tot.icon}.png')` : '';
                itemBox.style.backgroundSize = 'contain';
                itemBox.style.backgroundRepeat = 'no-repeat';
                itemBox.style.backgroundPosition = 'center';
            }
            setSlotBadge(pCard, tot.equipped ? `Totem Lv.${tot.level}` : 'Totem');
            pCard.style.pointerEvents = 'auto';
            pCard.classList.add('hv-click');
            pCard.title = tot.equipped ? `Totem ${tot.name} Lv.${tot.level}` : 'Totem Tarot (E3)';
            pCard.onclick = (ev) => { ev.stopPropagation(); openHeroTotemModal(instanceId, onChanged); };
        }
    }
}
