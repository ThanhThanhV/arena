// Classic — 6 hệ thống mở rộng trên màn tướng gốc UIMyHero:
//  - E7a Vũ Khí Độc Quyền (Panel_hero_unique → UIHeroUniqueRaise)
//  - E7b Bổ Hoàn Nhân Loại (Button_aidproject → UIAidProject)
//  - E7c Tùy Tùng / Quan Vị Tòng Giả (Button_follow → UIMyHeroFollower)
//  - E6  Stand / Thế Thân (Panel_stand → UIStand)
//  - E5  Máy Dẫn Lực (Panel_force → UIForceEquip)
//  - E3  Totem / Thẻ Bài (Panel_card → UICardRaise)

import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playButtonClick, playLevelUpSfx, playRewardSfx } from '../engine/audio.js';
import { openForceEquip } from './force.js';
import { openSpecialShop } from './special-shop.js';

const ICON = '/classic-game/res/icon/';
const CJK_RE = /[\u4e00-\u9fff]/;
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function ensureCss() {
    if (document.getElementById('hv-hero-exp-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-hero-exp-css';
    st.textContent = `
        .hve-panel {
            position: absolute; left: 26px; right: 26px; top: 120px; max-height: 980px;
            background: #f5ebd1 url('/assets/hvbv-pack/ui/tex/common_bg_common_bg_4.png') center/100% 100% no-repeat;
            border: 3px solid #2b1a0c; border-radius: 6px; padding: 24px 20px 20px;
            color: #4a2508; display: flex; flex-direction: column; gap: 10px;
            overflow-y: auto; z-index: 60; box-shadow: 0 14px 40px rgba(0,0,0,.78);
            font-family: 'HVBV-UTM', system-ui, -apple-system, sans-serif; text-shadow: none;
        }
        .hve-backdrop {
            position: absolute; inset: 0; background: rgba(5, 8, 18, .72); z-index: 50;
        }
        .hve-head { display: flex; align-items: center; gap: 12px; background: rgba(251, 244, 225, .94); border: 2px solid #c9b17b; border-radius: 6px; padding: 8px 46px 8px 8px; }
        .hve-icon {
            width: 78px; height: 78px; border-radius: 8px; border: 2px solid #92400e;
            background: #2d1b0e center/contain no-repeat; flex-shrink: 0;
            display: flex; align-items: center; justify-content: center; font-size: 32px; color: #fde68a;
        }
        .hve-title { font-size: 22px; font-weight: 900; color: #7c2d12; line-height: 1.2; }
        .hve-sub { font-size: 14px; color: #5c3a1e; margin-top: 3px; line-height: 1.3; font-weight: 700; }
        .hve-close {
            position: absolute; top: 12px; right: 12px; width: 38px; height: 38px;
            border: 2px solid #2b1a0c; border-radius: 8px;
            background: linear-gradient(180deg, #ef4444, #b91c1c);
            color: #fff; font-size: 20px; font-weight: 900; line-height: 1;
            display: grid; place-items: center; cursor: pointer; z-index: 45;
            box-shadow: 0 2px 6px rgba(0,0,0,.45);
        }
        .hve-sec { background: #fbf4e1; border: 2px solid #c9b17b; border-radius: 6px; padding: 10px 12px; }
        .hve-sec-title { font-size: 15px; font-weight: 900; color: #9a3412; margin-bottom: 6px; border-bottom: 1px solid #e3d1a5; padding-bottom: 4px; }
        .hve-attrs { display: flex; flex-wrap: wrap; gap: 6px; }
        .hve-chip {
            display: inline-flex; align-items: center; gap: 5px; padding: 4px 10px;
            background: #efe0b9; border: 1.5px solid #b89452;
            border-radius: 6px; font-size: 14px; font-weight: 800; color: #4a2508;
        }
        .hve-costs { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
        .hve-cost {
            display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px;
            border-radius: 6px; background: #2d2520; border: 1.5px solid #6b5a4b;
            font-size: 14px; font-weight: 800; color: #fff;
        }
        .hve-cost img { width: 24px; height: 24px; object-fit: contain; }
        .hve-cost.ok { color: #86efac; border-color: #22c55e; }
        .hve-cost.short { color: #fca5a5; border-color: #ef4444; }
        .hve-actions { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
        .hve-btn {
            flex: 1 1 130px; min-height: 52px; padding: 8px 14px; border: none;
            background: url('/assets/hvbv-pack/ui/tex/common_9.png') center/100% 100% no-repeat;
            color: #fff; font-size: 17px; font-weight: 900; cursor: pointer; text-align: center;
            text-shadow: -1.5px 0 #3a1904, 1.5px 0 #3a1904, 0 -1.5px #3a1904, 0 1.5px #3a1904;
        }
        .hve-btn.blue, .hve-btn.green {
            background-image: url('/assets/hvbv-pack/ui/tex/common_10.png');
        }
        .hve-btn.gray {
            background-image: url('/assets/hvbv-pack/ui/tex/common_9.png');
            filter: grayscale(1) brightness(.85);
        }
        .hve-btn:disabled { opacity: .48; cursor: not-allowed; filter: grayscale(.8); }
        .hve-list { display: flex; flex-direction: column; gap: 6px; max-height: 280px; overflow-y: auto; }
        .hve-row {
            display: flex; align-items: center; justify-content: space-between; gap: 8px;
            padding: 8px 10px; border-radius: 6px; background: #f2e4c2;
            border: 1.5px solid #cbb27c; font-size: 14px; color: #4a2508;
        }
        .hve-row.active { border-color: #d97706; background: #fde68a; }
        .hve-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; }
        .hve-bar { width: 100%; height: 10px; background: #3b2714; border-radius: 99px; overflow: hidden; border: 1px solid #92400e; }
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
// E5 — MÁY DẪN LỰC (UIForceEquip -> UIForceMain -> UIForceMosaic CSB gốc)
// =====================================================================
export async function openHeroOrbmentModal(instanceId, onChanged) {
    return openForceEquip(instanceId, onChanged);
}

// =====================================================================
// E3 — TOTEM / THẺ BÀI TAROT (UICardRaise / UICardSelect / UICardRaiseSell — Luật 86)
// =====================================================================
const TOTEM_RULE_86_SECTIONS = [
    {
        heading: 'Luật Thẻ Tarot (Quy tắc 86)',
        lines: [
            '1. Mỗi tấm Thẻ Tarot đều có thể cung cấp cho anh hùng 2 dòng tỉ lệ thuộc tính, còn có thể cung cấp 1 dòng hiệu quả Thẻ Tarot đặc biệt, tăng mạnh lực chiến của anh hùng này ở một phương diện nào đó.',
            '2. Thẻ Tarot là trang bị có tính duy nhất, nhận nhiều lần sẽ bị phân tách thành Xu Quyền Trượng. Hãy xem xét cẩn thận dựa trên đội hình và trang bị cho anh hùng cần nó nhất.',
            '3. Thẻ Tarot có thể tăng cấp, tăng cấp có thể tăng thuộc tính Thẻ Tarot.',
            '4. Sau khi tăng đến cấp nhất định còn có thể tăng bậc, tăng bậc không những có thể tăng mạnh thuộc tính Thẻ Tarot, mà còn có thể cường hóa hiệu quả Thẻ Tarot.',
            '5. Có thể cài lại Thẻ Tarot. 100% hoàn trả toàn bộ vật liệu dùng khi tăng cấp và tăng bậc.',
        ],
    },
];

function totemQualityColor(quality) {
    if (quality >= 5) return '#dc2626'; // Thần Thoại
    if (quality === 4) return '#ea580c'; // Truyền Thuyết
    return '#9333ea'; // Sử Thi
}

function fmtAttrPlain(a) {
    const val = a.percent ? `+${(Number(a.value || 0) / 100).toFixed(1)}%` : `+${fmt(a.value)}`;
    return `${a.name}: ${val}`;
}

async function showTotemRefundIfAny(res, title = 'HOÀN TRẢ VẬT LIỆU 100%') {
    const list = res?.extra?.rewards;
    if (Array.isArray(list) && list.length > 0) {
        await openRewardModal({
            title,
            subtitle: '100% vật liệu cường hóa & tiến bậc Thẻ Tarot',
            items: list.map((it) => ({
                itemId: it.itemId,
                name: it.name,
                icon: `${ICON}Item/item_${it.icon || it.itemId}.png`,
                quality: it.quality,
                count: it.count,
            })),
        });
    }
}

/** Màn chọn / đổi Thẻ Tarot chuẩn CSB gốc UICardSelect (UICardSelect.lua). */
export async function openCardSelectModal(instanceId, initialData = null, onChanged = null) {
    ensureCss();
    let data = initialData || await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UICardSelect', { touchClose: true, zIndex: 1410 });
    let activeTab = 1; // 1 = Tất cả 16 thẻ (ưu tiên đã có/chưa gắn), 2 = Đang gắn trên tướng

    ui.hide('Panel_card');
    ui.hide('ListView_list_no_have');

    const render = () => {
        const t = data?.totem || {};
        const allCards = (t.catalog || []).slice();
        const equippedCards = allCards.filter((c) => Boolean(c.equippedByHeroInstanceId));
        const list = activeTab === 1
            ? allCards.sort((a, b) => {
                const aSelf = a.id === t.totemId ? 0 : (a.equippedByHeroInstanceId ? 2 : 1);
                const bSelf = b.id === t.totemId ? 0 : (b.equippedByHeroInstanceId ? 2 : 1);
                return (aSelf - bSelf) || (a.id - b.id);
            })
            : equippedCards;

        const bHave = ui.el('Button_have');
        const bNo = ui.el('Button_no_have');
        if (bHave) {
            const tx = bHave.querySelector('[data-n="Text_1"]');
            if (tx) {
                ui.text(tx, 'Tất cả thẻ');
                tx.style.color = activeTab === 1 ? '#fde047' : '#e2d4b0';
            }
            bHave.style.filter = activeTab === 1 ? 'brightness(1.2) drop-shadow(0 0 6px #fbbf24)' : 'brightness(.82)';
            bHave.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); activeTab = 1; render(); };
        }
        if (bNo) {
            const tx = bNo.querySelector('[data-n="Text_1"]');
            if (tx) {
                ui.text(tx, `Đang gắn (${equippedCards.length})`);
                tx.style.color = activeTab === 2 ? '#fde047' : '#e2d4b0';
            }
            bNo.style.filter = activeTab === 2 ? 'brightness(1.2) drop-shadow(0 0 6px #fbbf24)' : 'brightness(.82)';
            bNo.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); activeTab = 2; render(); };
        }

        const goBtn = ui.el('Button_go');
        if (goBtn) {
            const tx = goBtn.querySelector('[data-n="Text_1"]');
            if (tx) ui.text(tx, 'Shop Đặc Biệt');
            goBtn.onclick = (ev) => {
                ev.stopPropagation();
                playButtonClick();
                openSpecialShop();
            };
        }

        ui.show('Image_no_list', list.length === 0);
        ui.text('Text_no_list_des', activeTab === 2 ? 'Chưa có Anh Hùng nào trang bị Thẻ Tarot' : 'Chưa có Thẻ Tarot');

        const lv = ui.el('ListView_list_have');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'flex';
            lv.style.flexDirection = 'column';
            lv.style.gap = '8px';
            lv.style.padding = '4px 0 12px';
            lv.style.overflowY = 'auto';

            list.forEach((c) => {
                const cell = ui.clone('Panel_card');
                if (!cell) return;
                const row = cell.root;
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = 'auto';
                row.style.top = 'auto';
                row.style.flex = '0 0 auto';
                row.style.width = '643px';
                row.style.height = '130px';
                row.style.pointerEvents = 'auto';

                const isSelf = c.id === t.totemId;
                const heldByOther = !isSelf && Boolean(c.equippedByHeroInstanceId) && Number(c.equippedByHeroInstanceId) !== Number(instanceId);

                // Icon lá Tarot trong Panel_card_item
                const icHost = cell.el('Panel_card_item');
                if (icHost) {
                    mountItem(icHost, itemCell({
                        icon: `${ICON}Item/item_${c.icon}.png`,
                        quality: 5,
                        size: 102,
                    }));
                }

                // Huy hiệu cấp nếu thẻ đang được trang bị
                const lvBg = cell.el('Image_level_bg');
                const lvTxt = cell.el('Text_level');
                cell.show(lvBg, isSelf || heldByOther);
                if (lvTxt) cell.text(lvTxt, `Lv.${c.equippedLevel || 1}`);

                // Tên, nhãn loại & mô tả ngắn (thay chữ Hoa mẫu "风牌" / "通关xxx获取")
                const nm = cell.el('Text_name');
                if (nm) {
                    cell.text(nm, c.name);
                    nm.style.width = '280px';
                    nm.style.textAlign = 'left';
                    nm.style.justifyContent = 'flex-start';
                    nm.style.color = '#4a1d06';
                    nm.style.textShadow = 'none';
                }
                const nm1 = cell.el('Text_name_1');
                if (nm1) {
                    cell.text(nm1, isSelf ? '★ Đang trang bị trên tướng này' : (heldByOther ? `Đang gắn: ${c.equippedByHeroName || 'Anh Hùng khác'}` : '{Thẻ Tarot · Luật 86}'));
                    nm1.style.width = '286px';
                    nm1.style.textAlign = 'left';
                    nm1.style.justifyContent = 'flex-start';
                    nm1.style.color = isSelf ? '#15803d' : (heldByOther ? '#b45309' : '#7c2d12');
                    nm1.style.textShadow = 'none';
                    nm1.style.fontSize = '16px';
                }
                const nm2 = cell.el('Text_name_2');
                if (nm2) {
                    cell.text(nm2, c.desc || '');
                    nm2.style.width = '286px';
                    nm2.style.height = '40px';
                    nm2.style.textAlign = 'left';
                    nm2.style.justifyContent = 'flex-start';
                    nm2.style.color = '#573014';
                    nm2.style.textShadow = 'none';
                    nm2.style.fontSize = '13px';
                    nm2.style.whiteSpace = 'normal';
                    nm2.style.overflow = 'hidden';
                }

                const pNoHero = cell.el('Panel_no_hero');
                const pHero = cell.el('Panel_hero');
                cell.show(pNoHero, !heldByOther && !isSelf);
                cell.show(pHero, heldByOther || isSelf);

                const handleEquip = async () => {
                    if (isSelf) return;
                    if (heldByOther || t.canReset) {
                        const notes = [];
                        if (heldByOther) {
                            notes.push(`Thẻ [${c.name}] đang gắn trên ${c.equippedByHeroName || 'Anh Hùng khác'} (Lv.${c.equippedLevel || 1}) sẽ được chuyển sang Anh Hùng này và giữ nguyên cấp/bậc.`);
                        }
                        if (t.canReset) {
                            notes.push(`Thẻ cũ [${t.name}] (Lv.${t.level}) sẽ được tháo và hoàn trả 100% vật liệu.`);
                        }
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Trang bị',
                            ribbonAccent: 'Thẻ Tarot',
                            title: heldByOther ? `Chuyển [${c.name}]` : 'Đổi Thẻ Tarot',
                            desc: notes.join('\n'),
                            confirmLabel: heldByOther ? 'Chuyển sang' : 'Xác nhận',
                            cancelLabel: 'Hủy',
                        });
                        if (!ok) return;
                    }
                    await withActionLock(async () => {
                        try {
                            const res = await GameApi.equipHeroTotem(instanceId, c.id);
                            data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                            playRewardSfx();
                            showToast(res.message || `Đã trang bị Thẻ Tarot [${c.name}]!`);
                            await refreshState();
                            if (onChanged) await onChanged();
                            ui.close();
                            await showTotemRefundIfAny(res, 'HOÀN TRẢ THẺ TAROT');
                            await openCardRaiseModal(instanceId, data, onChanged);
                        } catch (e) {
                            showToast(e.message || 'Không thể trang bị Thẻ Tarot', true);
                        }
                    });
                };

                if (pNoHero && !heldByOther && !isSelf) {
                    const btn = pNoHero.querySelector('[data-n="Button_dress"]');
                    if (btn) {
                        const bt = btn.querySelector('.hvu-text');
                        if (bt) cell.text(bt, 'Trang bị');
                        else btn.textContent = 'Trang bị';
                        btn.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); handleEquip(); };
                    }
                }
                if (pHero && (heldByOther || isSelf)) {
                    const tips = pHero.querySelector('[data-n="Text_tips"]');
                    const hItem = pHero.querySelector('[data-n="Panel_hero_item"]');
                    if (hItem) hItem.style.display = 'none';
                    if (tips) {
                        cell.text(tips, isSelf ? 'Đang sử dụng' : `Đang gắn: ${c.equippedByHeroName || ''}`);
                        tips.style.width = '184px';
                        tips.style.left = '86px';
                        tips.style.color = isSelf ? '#15803d' : '#9a3412';
                        tips.style.textShadow = 'none';
                    }
                    const btn = pHero.querySelector('[data-n="Button_dress"]');
                    if (btn) {
                        cell.show(btn, !isSelf);
                        if (!isSelf) {
                            const bt = btn.querySelector('.hvu-text');
                            if (bt) cell.text(bt, 'Chuyển sang');
                            else btn.textContent = 'Chuyển sang';
                            btn.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); handleEquip(); };
                        }
                    }
                }

                lv.appendChild(row);
            });
        }
    };

    render();
    return ui;
}

/** Màn dưỡng / cường hóa / tiến bậc Thẻ Tarot chuẩn CSB gốc UICardRaise (UICardRaise.lua). */
async function openCardRaiseModal(instanceId, initialData = null, onChanged = null) {
    ensureCss();
    let data = initialData || await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UICardRaise', { touchClose: true, zIndex: 1390 });
    let mode = 'view'; // 'view' (Panel_no_cost) | 'upgrade' (Panel_cost)

    ['Panel_skill', 'Panel_rule', 'Panel_up', 'Text_card'].forEach((n) => ui.hide(n));

    const openTotemRule = () => openRuleModal({
        title: 'Quy tắc Thẻ Tarot',
        sections: TOTEM_RULE_86_SECTIONS,
    });

    const render = () => {
        const t = data?.totem || {};
        if (!t.equipped) {
            ui.close();
            openCardSelectModal(instanceId, data, onChanged);
            return;
        }

        const isMaxed = !t.canLevelUp && !t.canGradeUp;
        if (isMaxed && mode === 'upgrade') mode = 'view';

        const cardArtUrl = `${ICON}UICard/card_${t.icon}.png`;
        const qNum = Math.min(5, Math.max(3, Number(t.quality || 3)));
        const qColor = totemQualityColor(qNum);
        const grades = t.grades || [];
        const nextGradeObj = grades.find((g) => g.grade === (t.grade || 1) + 1) || null;
        const showGradePreview = mode === 'upgrade' && Boolean(t.canGradeUp && nextGradeObj);

        // Chế độ đầu: Panel_head_1 (1 lá Tarot lớn) vs Panel_head_2 (so sánh trước -> sau khi Tiến Bậc)
        ui.show('Panel_head_1', !showGradePreview);
        ui.show('Panel_head_2', showGradePreview);

        if (!showGradePreview) {
            const circle = ui.el('Image_circle');
            if (circle) circle.style.backgroundImage = `url('${uiTex(`ui_cardraise_${qNum}.png`)}')`;
            const pCard = ui.el('Panel_card');
            const img1 = pCard?.querySelector('[data-n="Image_1"]');
            if (img1) {
                img1.style.backgroundImage = `url('${cardArtUrl}')`;
                img1.style.backgroundSize = 'contain';
                img1.style.backgroundRepeat = 'no-repeat';
                img1.style.backgroundPosition = 'center';
            }
            const nm = ui.el('Text_card_name');
            if (nm) {
                ui.text(nm, t.name);
                nm.style.left = '172px';
                nm.style.width = '260px';
                nm.style.transform = 'none';
                nm.style.justifyContent = 'center';
                nm.style.textAlign = 'center';
            }
            const qua = ui.el('Text_card_qua');
            if (qua) {
                ui.text(qua, t.qualityName || 'Sử Thi');
                qua.style.color = qColor;
                qua.style.width = '140px';
                qua.style.textAlign = 'left';
                qua.style.justifyContent = 'flex-start';
                qua.style.left = '210px';
            }
            const lvEl = ui.el('Text_card_level');
            if (lvEl) {
                ui.text(lvEl, `Lv.${t.level}/${t.maxLevel}`);
                lvEl.style.width = '110px';
                lvEl.style.textAlign = 'left';
                lvEl.style.justifyContent = 'flex-start';
            }
            ui.show('Image_max', isMaxed);
        } else {
            const p2 = ui.el('Panel_head_2');
            const nextQ = Math.min(5, qNum + 1);
            const c1 = p2?.querySelector('[data-n="Image_circle_1"]');
            const c2 = p2?.querySelector('[data-n="Image_circle_2"]');
            if (c1) c1.style.backgroundImage = `url('${uiTex(`ui_cardraise_${qNum}.png`)}')`;
            if (c2) c2.style.backgroundImage = `url('${uiTex(`ui_cardraise_${nextQ}.png`)}')`;
            const imgA = p2?.querySelector('[data-n="Panel_card_1"] [data-n="Image_1"]');
            const imgB = p2?.querySelector('[data-n="Panel_card_2"] [data-n="Image_1"]');
            [imgA, imgB].forEach((im) => {
                if (!im) return;
                im.style.backgroundImage = `url('${cardArtUrl}')`;
                im.style.backgroundSize = 'contain';
                im.style.backgroundRepeat = 'no-repeat';
                im.style.backgroundPosition = 'center';
            });
            const n1 = p2?.querySelector('[data-n="Text_name_1"]');
            const n2 = p2?.querySelector('[data-n="Text_name_2"]');
            if (n1) { ui.text(n1, t.name); n1.style.width = '220px'; }
            if (n2) { ui.text(n2, t.name); n2.style.width = '220px'; }
            const d1 = p2?.querySelector('[data-n="Text_data_1"]');
            const d2 = p2?.querySelector('[data-n="Text_data_2"]');
            if (d1) {
                ui.text(d1, t.qualityName || 'Sử Thi');
                d1.style.color = qColor;
                d1.style.left = '206px';
                d1.style.width = '120px';
            }
            if (d2) {
                ui.text(d2, nextGradeObj.qualityName || 'Thần Thoại');
                d2.style.color = totemQualityColor(nextQ);
                d2.style.width = '130px';
            }
        }

        // Quy tắc 86
        ui.click('Button_tips', () => { playButtonClick(); openTotemRule(); });

        // Thuộc tính cơ bản (Image_now > ListView_now_data, clone từ Panel_skill gốc CSB)
        const nowLv = ui.el('ListView_now_data');
        if (nowLv) {
            nowLv.innerHTML = '';
            nowLv.style.display = 'flex';
            nowLv.style.flexDirection = 'column';
            nowLv.style.gap = '6px';
            nowLv.style.padding = '6px 4px';
            nowLv.style.overflowY = 'auto';
            (t.attributes || []).forEach((a) => {
                const cell = ui.clone('Panel_skill');
                if (!cell) return;
                const row = cell.root;
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = 'auto';
                row.style.top = 'auto';
                row.style.width = '540px';
                row.style.height = '36px';
                row.style.flex = '0 0 auto';
                const ic = cell.el('Image_attribute');
                if (ic && a.icon) ic.style.backgroundImage = `url('${ICON}UIAttribute/attribute_${a.icon}.png')`;
                const txt = cell.el('Text_data_head');
                if (txt) {
                    cell.text(txt, fmtAttrPlain(a));
                    txt.style.width = '420px';
                    txt.style.textAlign = 'left';
                    txt.style.justifyContent = 'flex-start';
                    txt.style.color = '#4a2508';
                    txt.style.textShadow = 'none';
                    txt.style.fontSize = '21px';
                }
                cell.hide('Panel_att_up');
                nowLv.appendChild(row);
            });
        }

        // Hiệu quả Thẻ Tarot theo Phẩm (Image_after > ListView_rules, clone từ Panel_rule gốc CSB)
        const rulesLv = ui.el('ListView_rules');
        if (rulesLv) {
            rulesLv.innerHTML = '';
            rulesLv.style.display = 'flex';
            rulesLv.style.flexDirection = 'column';
            rulesLv.style.gap = '2px';
            rulesLv.style.padding = '2px 0 6px';
            rulesLv.style.overflowY = 'auto';
            grades.forEach((g) => {
                const cell = ui.clone('Panel_rule');
                if (!cell) return;
                const row = cell.root;
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = 'auto';
                row.style.top = 'auto';
                row.style.width = '625px';
                row.style.minHeight = '52px';
                row.style.height = 'auto';
                row.style.flex = '0 0 auto';

                const isNextReady = Boolean(t.canGradeUp && nextGradeObj && g.grade === nextGradeObj.grade);
                cell.show('Image_rule_1', Boolean(g.unlocked || isNextReady));
                cell.show('Image_will_1', isNextReady);
                cell.show('Image_light', isNextReady);
                cell.hide('Panel_text');

                const lv1 = cell.el('ListView_1');
                if (lv1) {
                    lv1.innerHTML = '';
                    lv1.style.overflowY = 'auto';
                    lv1.style.display = 'flex';
                    lv1.style.alignItems = 'center';
                    const p = document.createElement('div');
                    p.style.cssText = `font:700 13.5px/1.22 HVBV-UTM,sans-serif;text-shadow:none;white-space:normal;`
                        + `color:${isNextReady ? '#c2410c' : (g.unlocked ? '#5c3a1e' : '#9c8b65')}`;
                    p.textContent = `[${g.qualityName} · Max Lv.${g.maxLevel}] ${g.desc}`;
                    lv1.appendChild(p);
                }
                rulesLv.appendChild(row);
            });
        }

        const run = (fn, rewardTitle = null, isUpgrade = false) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                if (isUpgrade) playLevelUpSfx(true); else playRewardSfx();
                showToast(res.message || 'Thành công!');
                render();
                await refreshState();
                if (onChanged) await onChanged();
                if (rewardTitle) await showTotemRefundIfAny(res, rewardTitle);
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
        });

        const doReset = async () => {
            if (!t.canReset) return;
            const previewStr = (t.resetRefundPreview || [])
                .map((c) => `${c.name} ×${fmt(c.need)}`)
                .join(' · ');
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Cài lại',
                ribbonAccent: 'Thẻ Tarot',
                title: `Cài lại [${t.name}]`,
                desc: `Cài lại [${t.name}] (Lv.${t.level} · ${t.qualityName}) về Lv.1 và hoàn trả 100% vật liệu?\n${previewStr ? `Nhận lại: ${previewStr}` : ''}`,
                confirmLabel: 'Cài lại',
                cancelLabel: 'Hủy',
            });
            if (ok) await run(() => GameApi.resetHeroTotem(instanceId), 'CÀI LẠI THẺ TAROT');
        };

        // 2 thanh nút dưới gốc CSB: Panel_no_cost (Gỡ / Đổi / Tăng cấp) vs Panel_cost (Tiêu hao + Hủy / Cài lại / Tăng cấp hoặc Tăng bậc)
        const pNoCost = ui.el('Panel_no_cost');
        const pCost = ui.el('Panel_cost');
        ui.show(pNoCost, mode === 'view');
        ui.show(pCost, mode === 'upgrade');

        if (pNoCost && mode === 'view') {
            const btnOut = pNoCost.querySelector('[data-n="Button_out"]');
            const btnChg = pNoCost.querySelector('[data-n="Button_change"]');
            const btnUp = pNoCost.querySelector('[data-n="Button_up"]');
            if (btnOut) {
                const tx = btnOut.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, 'Gỡ');
                btnOut.onclick = async (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    if (t.canReset) {
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Tháo',
                            ribbonAccent: 'Thẻ Tarot',
                            title: `Tháo [${t.name}]`,
                            desc: `Tháo [${t.name}] (Lv.${t.level})? Toàn bộ 100% vật liệu đã cường hóa & tiến bậc sẽ được hoàn trả vào túi.`,
                            confirmLabel: 'Tháo & Hoàn trả',
                            cancelLabel: 'Hủy',
                        });
                        if (!ok) return;
                    }
                    await run(() => GameApi.equipHeroTotem(instanceId, 0), 'HOÀN TRẢ THẺ TAROT');
                };
            }
            if (btnChg) {
                const tx = btnChg.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, 'Đổi');
                btnChg.onclick = (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    ui.close();
                    openCardSelectModal(instanceId, data, onChanged);
                };
            }
            if (btnUp) {
                const tx = btnUp.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, isMaxed ? 'Cài lại' : (t.canGradeUp ? 'Tăng bậc' : 'Tăng cấp'));
                btnUp.onclick = (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    if (isMaxed) {
                        doReset();
                    } else {
                        mode = 'upgrade';
                        render();
                    }
                };
            }
        }

        if (pCost && mode === 'upgrade') {
            pCost.style.bottom = '166px';
            const txtUse = pCost.querySelector('[data-n="Text_use"]');
            if (txtUse) { txtUse.style.left = '24px'; txtUse.style.width = '110px'; }
            const costs = t.canGradeUp ? (t.gradeUpCost || []) : (t.levelUpCost || []);
            for (let i = 1; i <= 2; i++) {
                const uBox = pCost.querySelector(`[data-n="Image_use_${i}"]`);
                const c = costs[i - 1];
                ui.show(uBox, Boolean(c));
                if (uBox && c) {
                    uBox.style.left = i === 1 ? '176px' : '388px';
                    const ic = uBox.querySelector(`[data-n="Image_item_${i}"]`);
                    const num = uBox.querySelector(`[data-n="Text_num_${i}"]`);
                    if (ic) ic.style.backgroundImage = `url('${ICON}Item/item_${c.icon || c.itemId}.png')`;
                    if (num) {
                        const ok = Number(c.owned || 0) >= Number(c.need || 0);
                        ui.text(num, `${fmtCompact(c.owned)}/${fmtCompact(c.need)}`);
                        num.style.color = ok ? '#ffffff' : '#ff4d4d';
                    }
                }
            }
            const btnBack = pCost.querySelector('[data-n="Button_out"]');
            const btnReset = pCost.querySelector('[data-n="Button_change"]');
            const btnConfirm = pCost.querySelector('[data-n="Button_up"]');
            if (btnBack) {
                const tx = btnBack.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, 'Quay lại');
                btnBack.style.left = t.canReset ? '75px' : '164px';
                btnBack.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); mode = 'view'; render(); };
            }
            if (btnReset) {
                ui.show(btnReset, Boolean(t.canReset));
                const tx = btnReset.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, 'Cài lại');
                btnReset.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); doReset(); };
            }
            if (btnConfirm) {
                const tx = btnConfirm.querySelector('[data-n="Text_1"]');
                if (tx) ui.text(tx, t.canGradeUp ? 'Tăng bậc' : 'Tăng cấp');
                btnConfirm.style.left = t.canReset ? '487px' : '395px';
                const canDo = t.canGradeUp ? Boolean(t.canGradeUp) : Boolean(t.canLevelUp);
                ui.enable(btnConfirm, canDo);
                btnConfirm.onclick = (ev) => {
                    ev.stopPropagation();
                    if (t.canGradeUp) {
                        run(() => GameApi.gradeUpHeroTotem(instanceId), null, true);
                    } else {
                        run(() => GameApi.levelUpHeroTotem(instanceId, 1), null, true);
                    }
                };
            }
        }
    };

    render();
    return ui;
}

export async function openHeroTotemModal(instanceId, onChanged) {
    const data = await GameApi.getOriginalHeroExpansions(instanceId);
    if (data?.totem?.equipped) {
        return openCardRaiseModal(instanceId, data, onChanged);
    }
    return openCardSelectModal(instanceId, data, onChanged);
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

    // E3 — Totem (Panel_card: hiện trên tab Trang Bị đúng khung chuẩn UIMyHero.lua)
    const tot = data.totem || {};
    const pCard = ui.el('Panel_card');
    if (pCard) {
        ui.show(pCard, showOnEquip);
        if (showOnEquip) {
            const lvBg = pCard.querySelector('[data-n="Image_level_bg"]');
            const lvTxt = pCard.querySelector('[data-n="Text_level"]');
            const mask = pCard.querySelector('[data-n="Image_card_mask"]');
            if (mask) mask.classList.add('hvu-hide');
            if (lvBg) lvBg.classList.toggle('hvu-hide', !tot.equipped);
            if (lvTxt) {
                lvTxt.classList.toggle('hvu-hide', !tot.equipped);
                if (tot.equipped) lvTxt.textContent = `Lv.${tot.level || 1}`;
            }
            const itemBox = pCard.querySelector('[data-n="Panel_item"]');
            if (itemBox) {
                itemBox.innerHTML = '';
                if (tot.equipped && tot.icon) {
                    mountItem(itemBox, itemCell({
                        icon: `${ICON}Item/item_${tot.icon}.png`,
                        quality: Math.min(5, Math.max(3, Number(tot.quality || 3))),
                        size: 92,
                    }));
                } else {
                    itemBox.style.backgroundImage = '';
                }
            }
            setSlotBadge(pCard, tot.equipped ? '' : 'Thẻ Tarot');
            pCard.style.pointerEvents = 'auto';
            pCard.classList.add('hv-click');
            pCard.title = tot.equipped ? `Thẻ Tarot ${tot.name} (${tot.qualityName || 'Sử Thi'} · Lv.${tot.level})` : 'Thẻ Tarot / Totem (Luật 86)';
            pCard.onclick = (ev) => { ev.stopPropagation(); openHeroTotemModal(instanceId, onChanged); };
        }
    }
}
