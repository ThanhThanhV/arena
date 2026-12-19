// Classic — Hệ thống Máy Dẫn Lực chuẩn bản gốc HVBV (UIForceMain / UIForceEquip / UIForceMosaic — TAB_OpenShow[30] Button_force).
// Kết nối 100% BE thật /api/original-heroes/expansions/{id}/orbment/** (11 Máy Dẫn Lực, 7 ô mạch, 40 Bảo Thạch, 57 mốc sao).

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playButtonClick, playLevelUpSfx, playRewardSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { refreshState, showToast, state, withActionLock } from '../core/state.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

const GEM_TYPE_LABELS = {
    1: 'Thủy',
    2: 'Hỏa',
    3: 'Phong',
    4: 'Địa',
};

const TIER_TABS = [
    { key: 1, btn: 'Button_base', equipBtn: 'Button_equip_1', label: 'Loại cũ', match: (g) => /cũ|thường|sơ|1/i.test(g) },
    { key: 2, btn: 'Button_middle', equipBtn: 'Button_equip_2', label: 'Loại mới', match: (g) => /mới|trung|cao|2/i.test(g) },
    { key: 3, btn: 'Button_high', equipBtn: 'Button_equip_3', label: 'Chiến Thuật', match: (g) => /chiến|thuật|đặc|3/i.test(g) },
];

let activeForceUi = null;

function ensureForceCss() {
    if (document.getElementById('hv-force-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-force-css';
    st.textContent = `
.hvf-bar{position:absolute;left:22px;bottom:970px;width:676px;height:64px;display:flex;align-items:center;gap:8px;overflow-x:auto;padding:4px 8px;box-sizing:border-box;
  border-radius:12px;background:rgba(15,23,42,.86);border:1.5px solid rgba(251,191,36,.65);z-index:20;pointer-events:auto;scrollbar-width:thin}
.hvf-hero-chip{flex:0 0 auto;display:flex;align-items:center;gap:6px;padding:4px 10px 4px 5px;border-radius:10px;border:1.5px solid rgba(148,163,184,.45);
  background:rgba(30,41,59,.9);color:#f8fafc;cursor:pointer;font:700 14px/1.15 'HVBV-UTM',system-ui,sans-serif;white-space:nowrap}
.hvf-hero-chip.active{border-color:#fbbf24;background:linear-gradient(180deg,#92400e,#451a03);box-shadow:0 0 10px rgba(251,191,36,.55);color:#fef08a}
.hvf-hero-chip img{width:40px;height:40px;border-radius:8px;object-fit:cover;border:1px solid rgba(255,255,255,.35)}
.hvf-hero-chip small{display:block;font:600 11.5px/1 system-ui;color:#cbd5e1;margin-top:2px}
.hvf-card{position:relative;width:676px;min-height:292px;flex:0 0 auto;border-radius:14px;border:2px solid rgba(217,119,6,.55);
  background:linear-gradient(180deg,rgba(255,248,232,.97),rgba(241,226,196,.97));box-shadow:0 4px 14px rgba(0,0,0,.35);
  padding:12px 14px;box-sizing:border-box;display:flex;gap:14px;color:#3b2313;text-shadow:none}
.hvf-card.equipped{border-color:#d97706;box-shadow:0 0 0 2px rgba(251,191,36,.65),0 6px 18px rgba(0,0,0,.4)}
.hvf-circuit{position:relative;width:214px;height:214px;flex:0 0 214px;border-radius:50%;
  background:radial-gradient(circle,rgba(56,189,248,.22),rgba(15,23,42,.88) 72%);border:2px solid rgba(125,211,252,.55);
  display:flex;align-items:center;justify-content:center}
.hvf-core{width:76px;height:76px;border-radius:50%;background:#1e293b center/76% no-repeat;border:2px solid #fbbf24;
  box-shadow:0 0 14px rgba(251,191,36,.45);display:grid;place-items:center;color:#fde68a;font:800 28px system-ui}
.hvf-hole{position:absolute;width:46px;height:46px;margin:-23px 0 0 -23px;border-radius:50%;border:2px solid #38bdf8;
  background:rgba(15,23,42,.92) center/76% no-repeat;color:#e0f2fe;font:800 13px system-ui;cursor:pointer;
  display:flex;align-items:center;justify-content:center;box-shadow:0 2px 6px rgba(0,0,0,.55);padding:0}
.hvf-hole.locked{border-color:#64748b;background:rgba(30,41,59,.85);color:#94a3b8;cursor:not-allowed}
.hvf-hole.filled{border-color:#fbbf24;box-shadow:0 0 8px rgba(251,191,36,.75)}
.hvf-hole span{position:absolute;bottom:-7px;padding:0 4px;border-radius:6px;background:#0f172a;color:#fef08a;font:800 10px/1.2 system-ui;border:1px solid rgba(251,191,36,.6)}
.hvf-info{flex:1;min-width:0;display:flex;flex-direction:column;gap:6px}
.hvf-head{display:flex;align-items:center;justify-content:space-between;gap:8px}
.hvf-name{font:900 21px/1.15 'HVBV-UTM',system-ui,sans-serif;color:#4a1d06;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.hvf-badge{padding:2px 9px;border-radius:999px;font:800 12px/1.3 system-ui;white-space:nowrap}
.hvf-badge.on{background:#15803d;color:#fff}
.hvf-badge.off{background:#78716c;color:#fff}
.hvf-meta{font:700 14px/1.3 system-ui;color:#7c2d12}
.hvf-attrs{display:flex;flex-wrap:wrap;gap:5px}
.hvf-attr{padding:2px 8px;border-radius:8px;background:rgba(120,53,15,.12);border:1px solid rgba(120,53,15,.22);font:700 13px/1.25 system-ui;color:#451a03}
.hvf-costs{display:flex;flex-wrap:wrap;gap:6px;font:700 12.5px system-ui;color:#57534e}
.hvf-costs .bad{color:#b91c1c;font-weight:800}
.hvf-actions{margin-top:auto;display:flex;flex-wrap:wrap;gap:8px}
.hvf-btn{padding:7px 14px;border-radius:10px;border:1.5px solid #92400e;background:linear-gradient(180deg,#fde047,#eab308);
  color:#422006;font:800 15px/1.1 'HVBV-UTM',system-ui,sans-serif;cursor:pointer;white-space:nowrap}
.hvf-btn.green{border-color:#14532d;background:linear-gradient(180deg,#4ade80,#16a34a);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn.blue{border-color:#1e3a8a;background:linear-gradient(180deg,#60a5fa,#2563eb);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn.gray{border-color:#475569;background:linear-gradient(180deg,#94a3b8,#64748b);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn:disabled{opacity:.48;cursor:not-allowed}
.hvf-modal{position:fixed;inset:0;z-index:1650;background:rgba(0,0,0,.72);display:flex;align-items:center;justify-content:center;padding:16px}
.hvf-sheet{width:min(640px,94vw);max-height:82vh;overflow:hidden;display:flex;flex-direction:column;border-radius:16px;
  border:2px solid #f59e0b;background:linear-gradient(180deg,#fffbeb,#fef3c7);color:#3b2313;box-shadow:0 16px 40px rgba(0,0,0,.6)}
.hvf-sheet-hd{display:flex;align-items:center;justify-content:space-between;padding:12px 16px;background:linear-gradient(180deg,#92400e,#78350f);color:#fef3c7;font:900 20px 'HVBV-UTM',system-ui,sans-serif}
.hvf-sheet-bd{padding:12px 14px;overflow-y:auto;display:flex;flex-direction:column;gap:8px}
.hvf-gem-row{display:flex;align-items:center;gap:10px;padding:8px 10px;border-radius:10px;background:#fff;border:1px solid rgba(180,83,9,.28)}
.hvf-gem-row img{width:46px;height:46px;border-radius:8px;object-fit:contain;background:#0f172a;padding:3px}
`;
    document.head.appendChild(st);
}

function escapeHtml(s) {
    return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

function fmtAttrText(a) {
    const val = a.percent ? `${(Number(a.value || 0) / 100).toFixed(1)}%` : fmt(a.value);
    return `${a.name} +${val}`;
}

function tierOfChoice(choice, idx, total) {
    const g = String(choice?.groupName || '');
    for (const t of TIER_TABS) {
        if (t.match(g)) return t.key;
    }
    if (total <= 3) return idx + 1;
    if (idx < Math.ceil(total / 3)) return 1;
    if (idx < Math.ceil((total * 2) / 3)) return 2;
    return 3;
}

function resolveHeroModelId(hero) {
    if (!hero) return '';
    const mid = hero.selectedModelId || hero.modelId || hero.assetKey || '';
    const clean = String(mid).replace(/^sanim_/, '');
    if (/^\d{5,6}/.test(clean)) return clean;
    const m = String(hero.templateCode || '').match(/\d{5}/);
    return m ? `${m[0]}1` : '';
}

function holeCoords(count) {
    // Sắp xếp 3..7 lỗ mạch quanh vòng tròn tâm (107, 107) bán kính 78px khớp panel_force_1/2/3
    const cx = 107;
    const cy = 107;
    const r = 78;
    const n = Math.max(1, count);
    const out = [];
    for (let i = 0; i < n; i++) {
        const ang = (-Math.PI / 2) + (2 * Math.PI * i) / n;
        out.push([Math.round(cx + Math.cos(ang) * r), Math.round(cy + Math.sin(ang) * r)]);
    }
    return out;
}

function openInfoSheet(title, buildBody) {
    const wrap = document.createElement('div');
    wrap.className = 'hvf-modal';
    wrap.innerHTML = `<div class="hvf-sheet"><div class="hvf-sheet-hd"><span>${escapeHtml(title)}</span><button type="button" class="hvf-btn gray" style="padding:4px 12px;font-size:14px">Đóng</button></div><div class="hvf-sheet-bd"></div></div>`;
    const close = () => wrap.remove();
    wrap.onclick = (ev) => { if (ev.target === wrap) close(); };
    wrap.querySelector('button').onclick = close;
    const bd = wrap.querySelector('.hvf-sheet-bd');
    buildBody(bd, close);
    document.body.appendChild(wrap);
    return { close };
}

/** Popup CSB gốc UIForceMosaic — Khảm / Gỡ / Đổi / Ghép Bảo Thạch vào 1 lỗ mạch cụ thể. */
export async function openForceMosaic({ instanceId, holePosition, overview, onUpdated } = {}) {
    ensureForceCss();
    let data = overview || await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UIForceMosaic', { touchClose: true });
    let typeFilter = 0; // 0=all, 1..4
    let selectedGemId = null;

    ['Panel_basic_att', 'Panel_item'].forEach(n => ui.hide(n));
    const render = () => {
        const orb = data?.orbment || {};
        const hole = (orb.holes || []).find(h => h.position === holePosition);
        const equippedGem = hole?.equippedGem || null;
        const allowed = hole?.allowedTypes || [];
        const allGems = (orb.gems || []).filter(g => !allowed.length || allowed.includes(g.type));
        const filtered = typeFilter === 0 ? allGems : allGems.filter(g => g.type === typeFilter);
        if (!selectedGemId || !filtered.some(g => g.id === selectedGemId)) {
            selectedGemId = equippedGem?.id || filtered.find(g => g.owned > 0)?.id || filtered[0]?.id || null;
        }
        const selected = filtered.find(g => g.id === selectedGemId) || equippedGem || null;

        // Nút lọc hệ Bảo Thạch (hiện đẹp & rõ ràng)
        const filterBtns = [
            ['Button_type_all', 0, 'Tất cả'],
            ['Button_type_1', 1, 'Thủy'],
            ['Button_type_2', 2, 'Hỏa'],
            ['Button_type_3', 3, 'Phong'],
            ['Button_type_4', 4, 'Địa'],
        ];
        filterBtns.forEach(([bn, key, lbl]) => {
            const b = ui.el(bn);
            if (!b) return;
            b.title = lbl;
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) ui.show(sel, typeFilter === key);
            b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); typeFilter = key; render(); };
        });

        const lv = ui.el('ListView_hero');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'grid';
            lv.style.gridTemplateColumns = 'repeat(4, minmax(0, 1fr))';
            lv.style.gap = '8px';
            lv.style.padding = '8px';
            lv.style.alignContent = 'start';
            lv.style.overflowY = 'auto';
            filtered.forEach(g => {
                const isEq = equippedGem && equippedGem.id === g.id;
                const isSel = selected && selected.id === g.id;
                const cell = document.createElement('button');
                cell.type = 'button';
                cell.style.cssText = `display:flex;flex-direction:column;align-items:center;gap:4px;padding:6px 4px;border-radius:10px;cursor:pointer;`
                    + `border:2px solid ${isSel ? '#f59e0b' : (isEq ? '#22c55e' : 'rgba(148,163,184,.4)')};`
                    + `background:${isSel ? 'rgba(254,243,199,.96)' : 'rgba(255,251,235,.88)'};color:#3b2313;text-shadow:none;position:relative`;
                const icBox = document.createElement('div');
                icBox.style.cssText = 'width:68px;height:68px;position:relative';
                mountItem(icBox, itemCell({
                    icon: `${ICON_ITEM}${g.itemId}.png`,
                    quality: Math.min(5, Math.max(2, g.level + 1)),
                    count: g.owned,
                    size: 68,
                }));
                const nm = document.createElement('div');
                nm.style.cssText = 'font:800 12.5px/1.15 HVBV-UTM,sans-serif;text-align:center;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap';
                nm.textContent = g.name.replace(/^Bảo Thạch\s+/i, '');
                const sub = document.createElement('div');
                sub.style.cssText = `font:700 11px/1 system-ui;color:${isEq ? '#15803d' : '#78716c'}`;
                sub.textContent = isEq ? 'Đang khảm' : `Lv.${g.level} • ${GEM_TYPE_LABELS[g.type] || 'Hệ ' + g.type}`;
                cell.append(icBox, nm, sub);
                cell.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); selectedGemId = g.id; render(); };
                lv.appendChild(cell);
            });
        }

        const hasList = filtered.length > 0;
        ui.show('Image_no_list', !hasList);
        ui.text('Text_no_list_des', 'Không có Bảo Thạch phù hợp cho ô mạch này');
        ui.show('Panel_no', false);

        // Panel_cost: chi tiết Bảo Thạch đang chọn
        ui.show('Panel_cost', Boolean(selected));
        if (selected) {
            const nameEl = ui.el('Text_name');
            if (nameEl) {
                ui.text(nameEl, `${selected.name} (Ô #${holePosition})`);
                nameEl.style.width = '340px';
                nameEl.style.color = '#4a1d06';
                nameEl.style.textShadow = 'none';
            }
            const isEq = equippedGem && equippedGem.id === selected.id;
            ui.show('Text_set', isEq);
            ui.show('Text_noset', false);
            ui.text('Text_set', 'Đang khảm');
            const icHost = ui.el('panel_crystal');
            if (icHost) {
                mountItem(icHost, itemCell({
                    icon: `${ICON_ITEM}${selected.itemId}.png`,
                    quality: Math.min(5, Math.max(2, selected.level + 1)),
                    count: selected.owned,
                    size: 92,
                }));
            }
            const basicList = ui.el('ListView_basic');
            if (basicList) {
                basicList.innerHTML = '';
                basicList.style.display = 'flex';
                basicList.style.flexWrap = 'wrap';
                basicList.style.gap = '6px';
                basicList.style.alignItems = 'center';
                (selected.attributes || []).forEach(a => {
                    const chip = document.createElement('span');
                    chip.className = 'hvf-attr';
                    chip.textContent = fmtAttrText(a);
                    basicList.appendChild(chip);
                });
            }
            const goBtn = ui.el('Button_go');
            if (goBtn) {
                const canComp = Boolean(selected.composeTargetId && selected.owned >= selected.composeNeed);
                ui.show(goBtn, Boolean(selected.composeTargetId));
                ui.text('Text_look_hurtText', selected.composeTargetId ? `Ghép ${selected.composeNeed}→1` : 'Ghép');
                ui.enable(goBtn, canComp);
                goBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!canComp) { showToast(`Cần ${selected.composeNeed} ${selected.name} để ghép.`, true); return; }
                    runAction(() => GameApi.composeHeroOrbmentGem(instanceId, selected.id), true);
                };
            }
        }

        // Các nút hành động gốc: Khảm / Gỡ / Đổi / Tăng cấp nhanh
        const isEquippedSelected = Boolean(equippedGem && selected && equippedGem.id === selected.id);
        const canEquipSelected = Boolean(selected && selected.owned > 0 && !isEquippedSelected);
        ui.show('Button_set', !equippedGem);
        ui.show('Button_unload', Boolean(equippedGem));
        ui.show('Button_change', Boolean(equippedGem && selected && !isEquippedSelected));
        ui.show('Button_lvup', Boolean(selected && selected.composeTargetId && (!equippedGem || isEquippedSelected)));
        ui.text('Text_setdes', 'Khảm');
        ui.text('Text_unload', 'Gỡ');
        ui.text('Text_change', 'Đổi');
        ui.text('Text_lvup', selected?.composeNeed ? `Ghép ${selected.composeNeed}→1` : 'Tăng cấp');
        ui.enable('Button_set', canEquipSelected);
        ui.enable('Button_change', canEquipSelected);
        ui.enable('Button_lvup', Boolean(selected?.composeTargetId && selected.owned >= selected.composeNeed));

        const runAction = (fn, isUpgrade = false) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                if (isUpgrade) playLevelUpSfx(false); else playRewardSfx();
                showToast(res.message || 'Cập nhật Bảo Thạch thành công!');
                render();
                await refreshState();
                if (onUpdated) await onUpdated(data);
            } catch (e) {
                showToast(e.message || 'Không thể cập nhật Bảo Thạch', true);
            }
        });

        ui.click('Button_set', () => {
            if (!canEquipSelected) { showToast('Không đủ Bảo Thạch này trong túi.', true); return; }
            runAction(() => GameApi.socketHeroOrbmentGem(instanceId, holePosition, selected.id));
        });
        ui.click('Button_change', () => {
            if (!canEquipSelected) { showToast('Không đủ Bảo Thạch này để đổi.', true); return; }
            runAction(() => GameApi.socketHeroOrbmentGem(instanceId, holePosition, selected.id));
        });
        ui.click('Button_unload', () => runAction(() => GameApi.socketHeroOrbmentGem(instanceId, holePosition, 0)));
        ui.click('Button_lvup', () => {
            if (!selected?.composeTargetId || selected.owned < selected.composeNeed) {
                showToast(`Cần ${selected?.composeNeed || 3} viên cùng loại để ghép.`, true);
                return;
            }
            runAction(() => GameApi.composeHeroOrbmentGem(instanceId, selected.id), true);
        });
    };

    render();
    return ui;
}

/** Popup CSB gốc UIForceEquip — Chọn / Đổi Máy Dẫn Lực trực tiếp trên màn chi tiết tướng. */
export async function openForceEquip(instanceId, onChanged = null) {
    ensureForceCss();
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UIForceEquip', { touchClose: true });
    let activeTier = 1;

    ['Panel_equip', 'Panel_hero', 'Panel_skill_des'].forEach(n => ui.hide(n));
    const render = () => {
        const orb = data?.orbment || {};
        const catalog = orb.catalog || [];
        const filtered = catalog.filter((c, idx) => tierOfChoice(c, idx, catalog.length) === activeTier);
        const listItems = filtered.length ? filtered : catalog;

        TIER_TABS.forEach(t => {
            const b = ui.el(t.equipBtn);
            if (!b) return;
            const txt = b.querySelector('[data-n="Text_btn"]');
            if (txt) ui.text(txt, t.label);
            b.style.filter = activeTier === t.key ? 'brightness(1.2) drop-shadow(0 0 6px #fbbf24)' : 'brightness(.82)';
            b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); activeTier = t.key; render(); };
        });

        ui.text('Text_1', 'Đến dưỡng');
        ui.click('Button_go', () => {
            ui.close();
            openForceMain(instanceId, onChanged);
        });

        const lv = ui.el('ListView_equip');
        ui.show('Image_no_list', listItems.length === 0);
        ui.text('Text_no_list_des', 'Chưa có Máy Dẫn Lực ở mục này');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'flex';
            lv.style.flexDirection = 'column';
            lv.style.gap = '10px';
            lv.style.padding = '8px 4px';
            lv.style.overflowY = 'auto';
            listItems.forEach(c => {
                const isEq = orb.equipped && orb.orbmentId === c.id;
                const card = document.createElement('div');
                card.style.cssText = `display:flex;align-items:center;gap:12px;padding:12px;border-radius:12px;border:2px solid ${isEq ? '#d97706' : 'rgba(180,83,9,.35)'};`
                    + `background:${isEq ? 'linear-gradient(180deg,#fffbeb,#fde68a)' : 'rgba(255,250,238,.94)'};color:#3b2313;text-shadow:none`;
                const ic = document.createElement('div');
                ic.style.cssText = 'width:76px;height:76px;flex:0 0 76px';
                mountItem(ic, itemCell({ icon: `${ICON_ITEM}${c.icon}.png`, quality: Math.min(5, activeTier + 2), count: c.owned > 0 ? c.owned : null, size: 76 }));
                const mid = document.createElement('div');
                mid.style.cssText = 'flex:1;min-width:0';
                mid.innerHTML = `<div style="font:900 18px/1.2 HVBV-UTM,sans-serif;color:#4a1d06">${escapeHtml(c.name)} ${isEq ? `<span style="color:#15803d;font-size:14px">(${orb.star}★/${orb.maxStar}★)</span>` : ''}</div>`
                    + `<div style="font:700 13.5px/1.3 system-ui;color:#7c2d12;margin-top:3px">${escapeHtml(c.groupName)} • Sở hữu: ${fmt(c.owned)}</div>`
                    + `<div style="font:600 12.5px/1.3 system-ui;color:#57534e;margin-top:3px">${isEq ? ((orb.totalAttributes || []).map(fmtAttrText).join(' • ') || 'Đã kích hoạt mạch dẫn lực') : 'Cài đặt lên tướng để mở 7 lỗ khảm Bảo Thạch'}</div>`;
                const right = document.createElement('div');
                right.style.cssText = 'display:flex;flex-direction:column;gap:6px;flex:0 0 auto';
                const btn = document.createElement('button');
                btn.type = 'button';
                btn.className = isEq ? 'hvf-btn gray' : 'hvf-btn green';
                btn.textContent = isEq ? 'Tháo' : 'Cài đặt';
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.equipHeroOrbment(instanceId, isEq ? 0 : c.id);
                            data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                            playRewardSfx();
                            showToast(res.message || (isEq ? 'Đã tháo Máy Dẫn Lực.' : `Đã cài đặt ${c.name}!`));
                            render();
                            await refreshState();
                            if (onChanged) await onChanged();
                        } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
                    });
                };
                right.appendChild(btn);
                if (isEq) {
                    const stBtn = document.createElement('button');
                    stBtn.type = 'button';
                    stBtn.className = 'hvf-btn';
                    stBtn.disabled = !orb.canStarUp;
                    stBtn.textContent = `Nâng ${orb.star}★→${Math.min(orb.maxStar, orb.star + 1)}★`;
                    stBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                const res = await GameApi.starUpHeroOrbment(instanceId);
                                data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                                playLevelUpSfx(true);
                                showToast(res.message || 'Nâng sao Máy Dẫn Lực thành công!');
                                render();
                                await refreshState();
                                if (onChanged) await onChanged();
                            } catch (e) { showToast(e.message || 'Chưa đủ nguyên liệu nâng sao', true); }
                        });
                    };
                    right.appendChild(stBtn);
                }
                card.append(ic, mid, right);
                lv.appendChild(card);
            });
        }
    };

    render();
    return ui;
}

/** Nạp toàn bộ bản thể tướng gốc đang sở hữu từ /api/original-heroes/collection + đội hình ra trận. */
async function loadOwnedOriginalHeroInstances() {
    const [col, formation] = await Promise.all([
        GameApi.getOriginalHeroCollection(),
        GameApi.getOriginalHeroFormation().catch(() => ({ slots: [] })),
    ]);
    const deployedIds = new Set(
        (formation?.slots || []).map(s => Number(s.originalHeroInstanceId || s.heroInstanceId || 0)).filter(Boolean),
    );
    const list = [];
    for (const entry of (col?.heroes || [])) {
        const src = entry?.source || {};
        for (const inst of (entry?.instances || [])) {
            const instanceId = Number(inst.instanceId ?? inst.id);
            if (!Number.isSafeInteger(instanceId) || instanceId <= 0) continue;
            list.push({
                id: instanceId,
                instanceId,
                originalHeroId: entry.originalHeroId || src.id,
                name: src.originalName || src.name || `#${entry.originalHeroId || instanceId}`,
                level: Number(inst.level || 1),
                stars: Number(inst.stars || src.initialStar || 5),
                selectedModelId: inst.selectedModelId || src.modelId || '',
                modelId: src.modelId || '',
                deployed: deployedIds.has(instanceId),
            });
        }
    }
    list.sort((a, b) => (Number(b.deployed) - Number(a.deployed))
        || (b.stars - a.stars)
        || (b.level - a.level)
        || (a.instanceId - b.instanceId));
    return list;
}

/** Màn chính CSB gốc UIForceMain (mở từ nút Máy Dẫn Lực Button_force ở Thành Chính hoặc nút Đến dưỡng từ UIForceEquip). */
export async function openForceMain(initialHeroInstanceId = null, onChanged = null) {
    ensureForceCss();
    closeForceMain();
    const heroes = await loadOwnedOriginalHeroInstances();
    if (!heroes.length) {
        showToast('Bạn chưa sở hữu anh hùng nào để lắp Máy Dẫn Lực.', true);
        return null;
    }

    const explicitId = Number(initialHeroInstanceId || 0);
    let selectedHeroId = (explicitId > 0 && heroes.some(h => h.instanceId === explicitId))
        ? explicitId
        : heroes[0].instanceId;
    let activeTier = 1;
    let data = await GameApi.getOriginalHeroExpansions(selectedHeroId);

    const ui = await openHvbvScreen('UIForceMain', { touchClose: false, zIndex: 1320 });
    activeForceUi = ui;
    ['Panel_show', 'Panel_hero'].forEach(n => ui.hide(n));

    // Đặt chữ tiếng Việt sạch cho các nút điều khiển gốc
    ui.text('Text_see', 'Xem Bảo Thạch');
    ui.text('Text_cpd', 'Ghép Bảo Thạch');
    ui.text('Text_resonance', 'Buff Cộng Hưởng');
    ui.text('Text_base', 'Loại cũ');
    ui.text('Text_middle', 'Loại mới');
    ui.text('Text_high', 'Chiến Thuật');

    // Thanh chọn Anh Hùng sở hữu gọn phía trên ListView_show (ưu tiên đội hình ra trận lên đầu, tối đa 40 tướng mượt)
    const heroBar = document.createElement('div');
    heroBar.className = 'hvf-bar';
    (ui.el('Panel_root1') || ui.root).appendChild(heroBar);

    const renderHeroBar = () => {
        heroBar.innerHTML = '';
        const visibleHeroes = heroes.slice(0, 40);
        if (!visibleHeroes.some(h => h.instanceId === Number(selectedHeroId))) {
            const cur = heroes.find(h => h.instanceId === Number(selectedHeroId));
            if (cur) visibleHeroes.unshift(cur);
        }
        visibleHeroes.forEach(h => {
            const active = Number(h.instanceId) === Number(selectedHeroId);
            const chip = document.createElement('button');
            chip.type = 'button';
            chip.className = `hvf-hero-chip${active ? ' active' : ''}`;
            const mid = resolveHeroModelId(h);
            chip.innerHTML = `${mid ? `<img src="${ICON_HEAD}${mid}.png" alt="">` : ''}`
                + `<span>${escapeHtml(h.name)}<small>Lv.${h.level} • ${h.stars}★${h.deployed ? ' • Ra trận' : ''}</small></span>`;
            chip.onclick = (ev) => {
                ev.stopPropagation();
                if (active) return;
                playButtonClick();
                selectedHeroId = h.instanceId;
                withActionLock(async () => {
                    data = await GameApi.getOriginalHeroExpansions(selectedHeroId);
                    render();
                });
            };
            heroBar.appendChild(chip);
        });
    };

    const runAction = (fn, isStarUp = false) => withActionLock(async () => {
        try {
            const res = await fn();
            data = res.overview || await GameApi.getOriginalHeroExpansions(selectedHeroId);
            if (isStarUp) playLevelUpSfx(true); else playRewardSfx();
            showToast(res.message || 'Cập nhật Máy Dẫn Lực thành công!');
            render();
            await refreshState();
            if (onChanged) await onChanged();
        } catch (e) {
            showToast(e.message || 'Không thực hiện được', true);
        }
    });

    const render = () => {
        renderHeroBar();
        const orb = data?.orbment || {};
        const catalog = orb.catalog || [];
        const holes = orb.holes || [];
        const gems = orb.gems || [];
        const hero = heroes.find(h => Number(h.id) === Number(selectedHeroId)) || {};

        TIER_TABS.forEach(t => {
            const b = ui.el(t.btn);
            if (!b) return;
            b.style.filter = activeTier === t.key ? 'brightness(1.22) drop-shadow(0 0 8px #fbbf24)' : 'brightness(.82)';
            b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); activeTier = t.key; render(); };
        });

        const filtered = catalog.filter((c, idx) => tierOfChoice(c, idx, catalog.length) === activeTier);
        const listItems = filtered.length ? filtered : catalog;
        const lv = ui.el('ListView_show');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'flex';
            lv.style.flexDirection = 'column';
            lv.style.gap = '12px';
            lv.style.padding = '6px 8px 16px';
            lv.style.bottom = '224px';
            lv.style.height = '738px';
            lv.style.overflowY = 'auto';

            listItems.forEach(c => {
                const isEq = orb.equipped && orb.orbmentId === c.id;
                const card = document.createElement('div');
                card.className = `hvf-card${isEq ? ' equipped' : ''}`;

                // Bên trái: sơ đồ mạch Máy Dẫn Lực + các ô Bảo Thạch tương tác trực tiếp -> mở UIForceMosaic
                const circuit = document.createElement('div');
                circuit.className = 'hvf-circuit';
                const core = document.createElement('div');
                core.className = 'hvf-core';
                if (c.icon) core.style.backgroundImage = `url('${ICON_ITEM}${c.icon}.png')`;
                else core.textContent = '⚙';
                circuit.appendChild(core);

                const slotCount = isEq ? holes.length : (activeTier === 1 ? 3 : activeTier === 2 ? 4 : 6);
                const coords = holeCoords(slotCount);
                coords.forEach(([hx, hy], idx) => {
                    const hole = isEq ? holes[idx] : null;
                    const hBtn = document.createElement('button');
                    hBtn.type = 'button';
                    const unlocked = Boolean(hole?.unlocked);
                    const gem = hole?.equippedGem || null;
                    hBtn.className = `hvf-hole${!isEq || !unlocked ? ' locked' : (gem ? ' filled' : '')}`;
                    hBtn.style.left = `${hx}px`;
                    hBtn.style.top = `${hy}px`;
                    if (gem) {
                        hBtn.style.backgroundImage = `url('${ICON_ITEM}${gem.itemId}.png')`;
                        hBtn.innerHTML = `<span>Lv.${gem.level}</span>`;
                        hBtn.title = `Ô #${hole.position}: ${gem.name} — bấm để đổi / gỡ / ghép`;
                    } else if (isEq && unlocked) {
                        hBtn.textContent = '+';
                        hBtn.innerHTML = `+<span>#${hole.position}</span>`;
                        hBtn.title = `Ô mạch #${hole.position} (trống) — bấm để khảm Bảo Thạch`;
                    } else {
                        hBtn.textContent = '🔒';
                        hBtn.title = isEq ? `Ô #${hole?.position || idx + 1}: Nâng sao Máy Dẫn Lực để mở khóa` : 'Trang bị Máy Dẫn Lực này để mở mạch Bảo Thạch';
                    }
                    hBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!isEq) { showToast(`Hãy trang bị "${c.name}" cho ${hero.name || 'tướng'} trước khi khảm Bảo Thạch.`, true); return; }
                        if (!unlocked) { showToast(`Nâng sao Máy Dẫn Lực để mở khóa Ô mạch #${hole?.position || idx + 1}.`, true); return; }
                        playButtonClick();
                        openForceMosaic({
                            instanceId: selectedHeroId,
                            holePosition: hole.position,
                            overview: data,
                            onUpdated: (nextData) => { data = nextData; render(); if (onChanged) onChanged(); },
                        });
                    };
                    circuit.appendChild(hBtn);
                });

                // Bên phải: thông tin Máy Dẫn Lực, cấp Bảo Thạch, chỉ số, nguyên liệu nâng sao & nút thao tác
                const info = document.createElement('div');
                info.className = 'hvf-info';
                const totalGemLv = isEq ? holes.reduce((s, h) => s + Number(h.equippedGem?.level || 0), 0) : 0;
                const unlockedCount = isEq ? holes.filter(h => h.unlocked).length : 0;
                const starText = isEq ? `${'★'.repeat(Math.min(7, orb.star || 0))} (${orb.star || 0}/${orb.maxStar || 7}★)` : 'Chưa lắp';
                info.innerHTML = `
                    <div class="hvf-head">
                        <div class="hvf-name">${escapeHtml(c.name)}</div>
                        <span class="hvf-badge ${isEq ? 'on' : 'off'}">${isEq ? 'Đang dùng' : escapeHtml(c.groupName || 'Sẵn sàng')}</span>
                    </div>
                    <div class="hvf-meta">Tướng: <b>${escapeHtml(hero.name || hero.originalName || '')}</b> • ${starText}${isEq ? ` • Mạch mở: ${unlockedCount}/${holes.length} • Cấp Bảo Thạch: Lv.${totalGemLv}` : ` • Sở hữu: ${fmt(c.owned)}`}</div>
                    <div class="hvf-attrs">
                        ${isEq && (orb.totalAttributes || []).length
                            ? orb.totalAttributes.map(a => `<span class="hvf-attr">${escapeHtml(fmtAttrText(a))}</span>`).join('')
                            : `<span class="hvf-attr">${isEq ? 'Bấm vào các ô mạch (+) bên trái để khảm Bảo Thạch' : 'Trang bị Máy Dẫn Lực để kích hoạt chỉ số & mở ô mạch Bảo Thạch'}</span>`}
                    </div>
                    ${isEq && (orb.starUpCost || []).length ? `<div class="hvf-costs">Nâng sao: ${orb.starUpCost.map(k => `<span class="${k.owned < k.need ? 'bad' : ''}">${escapeHtml(k.name)} ${fmt(k.owned)}/${fmt(k.need)}</span>`).join(' · ')}</div>` : ''}
                `;

                const acts = document.createElement('div');
                acts.className = 'hvf-actions';
                if (isEq) {
                    const starBtn = document.createElement('button');
                    starBtn.type = 'button';
                    starBtn.className = 'hvf-btn green';
                    starBtn.disabled = !orb.canStarUp;
                    starBtn.textContent = orb.star >= orb.maxStar ? 'Đã tối đa sao' : `Nâng Sao (${orb.star}★→${orb.star + 1}★)`;
                    starBtn.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.starUpHeroOrbment(selectedHeroId), true); };

                    const firstUnlocked = holes.find(h => h.unlocked);
                    const mosaicBtn = document.createElement('button');
                    mosaicBtn.type = 'button';
                    mosaicBtn.className = 'hvf-btn blue';
                    mosaicBtn.disabled = !firstUnlocked;
                    mosaicBtn.textContent = 'Khảm Bảo Thạch';
                    mosaicBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!firstUnlocked) return;
                        playButtonClick();
                        openForceMosaic({
                            instanceId: selectedHeroId,
                            holePosition: firstUnlocked.position,
                            overview: data,
                            onUpdated: (nextData) => { data = nextData; render(); if (onChanged) onChanged(); },
                        });
                    };

                    const unBtn = document.createElement('button');
                    unBtn.type = 'button';
                    unBtn.className = 'hvf-btn gray';
                    unBtn.textContent = 'Tháo';
                    unBtn.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.equipHeroOrbment(selectedHeroId, 0)); };

                    acts.append(starBtn, mosaicBtn, unBtn);
                } else {
                    const eqBtn = document.createElement('button');
                    eqBtn.type = 'button';
                    eqBtn.className = 'hvf-btn';
                    eqBtn.textContent = orb.equipped ? 'Đổi Máy Này' : 'Trang Bị';
                    eqBtn.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.equipHeroOrbment(selectedHeroId, c.id)); };
                    acts.appendChild(eqBtn);
                }
                info.appendChild(acts);
                card.append(circuit, info);
                lv.appendChild(card);
            });
        }

        // 3 nút tròn chức năng gốc + hướng dẫn + quay lại
        ui.click('Button_preview', () => {
            openInfoSheet(`Kho Bảo Thạch (${gems.length} loại)`, (bd) => {
                gems.forEach(g => {
                    const row = document.createElement('div');
                    row.className = 'hvf-gem-row';
                    row.innerHTML = `<img src="${ICON_ITEM}${g.itemId}.png" alt="">`
                        + `<div style="flex:1;min-width:0"><div style="font:800 15px HVBV-UTM,sans-serif;color:#4a1d06">${escapeHtml(g.name)} <span style="color:#b45309">(Lv.${g.level} · Hệ ${GEM_TYPE_LABELS[g.type] || g.type})</span></div>`
                        + `<div style="font:600 13px system-ui;color:#57534e;margin-top:2px">${(g.attributes || []).map(fmtAttrText).join(' • ') || 'Tăng lực chiến mạch dẫn lực'}</div></div>`
                        + `<div style="font:800 14px system-ui;color:${g.owned > 0 ? '#15803d' : '#9ca3af'};white-space:nowrap">Có: ${fmt(g.owned)}</div>`;
                    bd.appendChild(row);
                });
            });
        });

        ui.click('Button_synthetic', () => {
            openInfoSheet('Ghép Bảo Thạch (3→1)', (bd, closeSheet) => {
                const craftable = gems.filter(g => g.composeTargetId);
                if (!craftable.length) {
                    bd.innerHTML = '<div style="padding:24px;text-align:center;color:#78716c;font:700 16px HVBV-UTM,sans-serif">Chưa có công thức ghép Bảo Thạch.</div>';
                    return;
                }
                craftable.forEach(g => {
                    const ok = g.owned >= g.composeNeed;
                    const row = document.createElement('div');
                    row.className = 'hvf-gem-row';
                    row.innerHTML = `<img src="${ICON_ITEM}${g.itemId}.png" alt="">`
                        + `<div style="flex:1;min-width:0"><div style="font:800 15px HVBV-UTM,sans-serif;color:#4a1d06">${escapeHtml(g.name)} (Lv.${g.level} → Lv.${g.level + 1})</div>`
                        + `<div style="font:600 13px system-ui;color:${ok ? '#15803d' : '#78716c'};margin-top:2px">Nguyên liệu: ${fmt(g.owned)} / ${g.composeNeed}</div></div>`;
                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.className = 'hvf-btn green';
                    btn.disabled = !ok;
                    btn.textContent = `Ghép ${g.composeNeed}→1`;
                    btn.onclick = () => {
                        runAction(async () => {
                            const res = await GameApi.composeHeroOrbmentGem(selectedHeroId, g.id);
                            closeSheet();
                            return res;
                        }, true);
                    };
                    row.appendChild(btn);
                    bd.appendChild(row);
                });
            });
        });

        ui.click('Button_bonus', () => {
            const totalGemLv = holes.reduce((s, h) => s + Number(h.equippedGem?.level || 0), 0);
            const filled = holes.filter(h => h.equippedGem).length;
            openInfoSheet(`Buff Cộng Hưởng — ${hero.name || 'Anh Hùng'}`, (bd) => {
                bd.innerHTML = `<div style="padding:10px 12px;border-radius:10px;background:#fff;border:1px solid rgba(180,83,9,.3);font:700 15px/1.45 system-ui">`
                    + `<div><b>Máy Dẫn Lực đang lắp:</b> ${escapeHtml(orb.equipped ? `${orb.name} (${orb.star}★/${orb.maxStar}★)` : 'Chưa lắp')}</div>`
                    + `<div><b>Ô mạch đã khảm:</b> ${filled} / ${holes.length} ô • <b>Tổng cấp Bảo Thạch:</b> Lv.${totalGemLv}</div>`
                    + `<div style="margin-top:8px"><b>Tổng thuộc tính cộng thêm:</b></div>`
                    + `<div class="hvf-attrs" style="margin-top:6px">${(orb.totalAttributes || []).length ? orb.totalAttributes.map(a => `<span class="hvf-attr">${escapeHtml(fmtAttrText(a))}</span>`).join('') : '<span style="color:#78716c">Hãy lắp Máy Dẫn Lực & khảm Bảo Thạch để kích hoạt thuộc tính.</span>'}</div>`
                    + `</div>`;
            });
        });

        ui.click('Button_ques', () => {
            openInfoSheet('Hướng Dẫn Máy Dẫn Lực', (bd) => {
                bd.innerHTML = `<div style="padding:10px 12px;border-radius:10px;background:#fff;font:600 14.5px/1.55 system-ui;color:#3b2313">`
                    + `<p style="margin:0 0 8px">• <b>11 Máy Dẫn Lực</b> chia 3 nhóm: <b>Loại cũ</b>, <b>Loại mới</b>, <b>Chiến Thuật</b> — trang bị trực tiếp lên từng anh hùng để tăng lực chiến và cộng chỉ số vào trận đấu.</p>`
                    + `<p style="margin:0 0 8px">• <b>Nâng Sao Máy Dẫn Lực</b> để mở thêm tới <b>7 ô mạch</b> trên vòng dẫn lực.</p>`
                    + `<p style="margin:0">• <b>40 Bảo Thạch</b> (4 hệ Thủy/Hỏa/Phong/Địa): bấm vào ô mạch (+) để khảm/đổi/gỡ, hoặc dùng <b>Ghép Bảo Thạch (3→1)</b> nâng bậc cao hơn.</p>`
                    + `</div>`;
            });
        });

        ui.click('Button_back', () => {
            closeForceMain();
            document.dispatchEvent(new CustomEvent('classic:city-visible'));
        });
    };

    render();
    return ui;
}

export function closeForceMain() {
    if (activeForceUi) {
        const ref = activeForceUi;
        activeForceUi = null;
        ref.close();
    }
}
