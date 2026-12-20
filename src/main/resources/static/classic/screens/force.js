// Classic — Hệ thống Máy Dẫn Lực chuẩn CSB gốc HVBV (UIForceMain / UIForceEquip / UIForceMosaic — TAB_OpenShow[30] Button_force).
// Kết nối 100% BE thật /api/original-heroes/expansions/{id}/orbment/** (11 Máy Dẫn Lực, 7 ô mạch, 40 Bảo Thạch, 57 mốc sao).

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playButtonClick, playLevelUpSfx, playRewardSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { openRuleModal, showRewardPopup } from '../core/confirm.js';
import { escapeHtml, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ICON_ATTR = '/classic-game/res/icon/UIAttribute/attribute_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

const FORCE_RULE_114_SECTIONS = [
    {
        heading: 'Quy tắc Máy Dẫn Lực (Luật 114)',
        lines: [
            '1. Có 11 Máy Dẫn Lực chia làm 3 nhóm: Loại cũ (3 ô mạch), Loại mới (4 ô mạch) và Chiến Thuật (6 ô mạch) — trang bị trực tiếp lên Anh Hùng để tăng thuộc tính và lực chiến trong trận.',
            '2. Nâng Sao Máy Dẫn Lực bằng bản sao cùng loại để mở khóa thêm các ô mạch trên vòng dẫn lực và tăng thuộc tính nền.',
            '3. Có 40 Bảo Thạch chia làm 4 hệ: Bạo Kích, Khống Chế, Né Tránh, Được Trị Liệu (Lv.1 đến Lv.10). Chạm trực tiếp vào ô mạch (+) để khảm, đổi hoặc gỡ Bảo Thạch.',
            '4. Dùng tính năng Ghép Bảo Thạch (UIForceSynthetic) để hợp nhất Bảo Thạch cùng loại lên cấp cao hơn (tối đa Lv.10).',
        ],
    },
];

// Chuẩn TAB_OrbmentGem: 1=Bạo Kích, 2=Khống Chế, 3=Né, 4=Được Trị Liệu
const GEM_TYPE_LABELS = {
    1: 'Bạo Kích',
    2: 'Khống Chế',
    3: 'Né Tránh',
    4: 'Trị Liệu',
};

const TIER_TABS = [
    { key: 1, btn: 'Button_base', text: 'Text_base', equipBtn: 'Button_equip_1', label: 'Loại cũ', gemLimit: 3, maxStar: 3, match: (g) => /cũ|thường|sơ|1/i.test(g) },
    { key: 2, btn: 'Button_middle', text: 'Text_middle', equipBtn: 'Button_equip_2', label: 'Loại mới', gemLimit: 4, maxStar: 5, match: (g) => /mới|trung|cao|2/i.test(g) },
    { key: 3, btn: 'Button_high', text: 'Text_high', equipBtn: 'Button_equip_3', label: 'Chiến Thuật', gemLimit: 6, maxStar: 7, match: (g) => /chiến|thuật|đặc|3/i.test(g) },
];

const TIER_BG = { 1: 'ui_forcemain_04.png', 2: 'ui_forcemain_05.png', 3: 'ui_forcemain_06.png' };
const TIER_UP = { 1: 'ui_forcemain_14.png', 2: 'ui_forcemain_15.png', 3: 'ui_forcemain_16.png' };
const TIER_DIBAN = { 1: 'ui_forcemain_01.png', 2: 'ui_forcemain_02.png', 3: 'ui_forcemain_03.png' };
const TIER_DOWN = { 1: 'ui_forcemain_09.png', 2: 'ui_forcemain_10.png', 3: 'ui_forcemain_11.png' };

let activeForceUi = null;

function ensureForceCss() {
    if (document.getElementById('hv-force-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-force-css';
    st.textContent = `
.hvf-bar{position:absolute;left:20px;bottom:972px;width:680px;height:62px;display:flex;align-items:center;gap:8px;overflow-x:auto;padding:4px 8px;box-sizing:border-box;
  border-radius:12px;background:rgba(15,23,42,.86);border:1.5px solid rgba(251,191,36,.68);z-index:22;pointer-events:auto;scrollbar-width:thin}
.hvf-hero-chip{flex:0 0 auto;display:flex;align-items:center;gap:6px;padding:4px 10px 4px 5px;border-radius:10px;border:1.5px solid rgba(148,163,184,.45);
  background:rgba(30,41,59,.92);color:#f8fafc;cursor:pointer;font:700 13.5px/1.15 'HVBV-UTM',system-ui,sans-serif;white-space:nowrap}
.hvf-hero-chip.active{border-color:#fbbf24;background:linear-gradient(180deg,#92400e,#451a03);box-shadow:0 0 10px rgba(251,191,36,.55);color:#fef08a}
.hvf-hero-chip img{width:38px;height:38px;border-radius:8px;object-fit:cover;border:1px solid rgba(255,255,255,.35)}
.hvf-hero-chip small{display:block;font:600 11px/1 system-ui;color:#cbd5e1;margin-top:2px}
.hvf-csb-row{position:relative !important;left:0 !important;bottom:auto !important;top:auto !important;flex:0 0 auto;pointer-events:auto !important}
.hvf-csb-row.equipped{filter:drop-shadow(0 0 8px rgba(251,191,36,.75))}
.hvf-row-actions{position:absolute;left:264px;bottom:76px;display:flex;align-items:center;gap:6px;z-index:20;pointer-events:auto}
.hvf-btn{padding:6px 12px;border-radius:9px;border:1.5px solid #92400e;background:linear-gradient(180deg,#fde047,#eab308);
  color:#422006;font:800 13.5px/1.1 'HVBV-UTM',system-ui,sans-serif;cursor:pointer;white-space:nowrap;box-shadow:0 2px 5px rgba(0,0,0,.3)}
.hvf-btn.green{border-color:#14532d;background:linear-gradient(180deg,#4ade80,#16a34a);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn.blue{border-color:#1e3a8a;background:linear-gradient(180deg,#60a5fa,#2563eb);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn.gray{border-color:#475569;background:linear-gradient(180deg,#94a3b8,#64748b);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5)}
.hvf-btn:disabled{opacity:.48;cursor:not-allowed}
.hvf-attr{padding:2px 8px;border-radius:8px;background:rgba(120,53,15,.14);border:1px solid rgba(120,53,15,.26);font:700 12.5px/1.25 system-ui;color:#451a03}
.hvf-gem-lv{position:absolute;left:50%;bottom:-4px;transform:translateX(-50%);padding:0 5px;border-radius:6px;background:rgba(15,23,42,.92);
  color:#fef08a;font:800 10.5px/1.25 system-ui;border:1px solid rgba(251,191,36,.75);pointer-events:none;white-space:nowrap;z-index:12}
`;
    document.head.appendChild(st);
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

/** Popup CSB gốc UIForcePreview — Xem kho Bảo Thạch theo 4 hệ. */
async function openForcePreviewModal(gems) {
    const ui = await openHvbvScreen('UIForcePreview', { touchClose: true, zIndex: 1450 });
    ui.hide('Panel_skill_icon');
    let activeType = 1;

    const typeBg = ui.el('Image_type_bg');
    if (typeBg) {
        typeBg.style.left = '58px';
        typeBg.style.bottom = '866px';
        typeBg.style.width = '604px';
        typeBg.style.height = '68px';
        typeBg.style.transform = 'none';
        typeBg.style.overflow = 'visible';
        typeBg.style.backgroundSize = '100% 34px';
        typeBg.style.backgroundPosition = 'center bottom';
        [1, 2, 3, 4].forEach((k, idx) => {
            const b = ui.el(`Button_type_${k}`);
            if (!b) return;
            b.style.left = `${88 + idx * 124}px`;
            b.style.bottom = '2px';
            b.style.width = '74px';
            b.style.height = '74px';
            b.style.transform = 'none';
            b.style.pointerEvents = 'auto';
        });
    }

    const render = () => {
        [1, 2, 3, 4].forEach((k) => {
            const b = ui.el(`Button_type_${k}`);
            if (!b) return;
            b.title = GEM_TYPE_LABELS[k];
            b.style.filter = activeType === k ? 'drop-shadow(0 0 8px #fbbf24) brightness(1.18)' : 'brightness(.82)';
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) ui.show(sel, activeType === k);
            b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); activeType = k; render(); };
        });

        const list = (gems || []).filter((g) => g.type === activeType);
        const lv = ui.el('ListView_hero');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'grid';
            lv.style.gridTemplateColumns = 'repeat(4, minmax(0, 1fr))';
            lv.style.gap = '10px 6px';
            lv.style.padding = '8px 6px';
            lv.style.alignContent = 'start';
            lv.style.overflowY = 'auto';
            list.forEach((g) => {
                const cell = ui.clone('Panel_skill_icon');
                if (!cell) return;
                const wrap = cell.root;
                wrap.classList.add('hvf-csb-row');
                wrap.style.width = '140px';
                wrap.style.height = '150px';
                const ic = cell.el('Panel_item');
                if (ic) {
                    mountItem(ic, itemCell({
                        icon: `${ICON_ITEM}${g.itemId}.png`,
                        quality: Math.min(6, Math.max(2, Math.ceil(g.level / 2) + 1)),
                        count: g.owned,
                        size: 104,
                    }));
                }
                const p1 = cell.el('Panel_1');
                if (p1) {
                    p1.innerHTML = '';
                    const lbl = document.createElement('div');
                    lbl.style.cssText = 'width:136px;text-align:center;font:800 13px/1.15 HVBV-UTM,sans-serif;color:#4a1d06;text-shadow:none;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
                    lbl.textContent = `Lv.${g.level} ${g.name.replace(/^Bảo Thạch\s+/i, '').replace(/\s*Cấp\s*\d+$/i, '')}`;
                    p1.appendChild(lbl);
                }
                wrap.title = `${g.name} (${(g.attributes || []).map(fmtAttrText).join(' · ')})`;
                lv.appendChild(wrap);
            });
        }
    };

    render();
    return ui;
}

/** Popup CSB gốc UIForceSynthetic — Ghép Bảo Thạch chuẩn bản gốc. */
async function openForceSyntheticModal({ instanceId, overview, onUpdated }) {
    let data = overview;
    const ui = await openHvbvScreen('UIForceSynthetic', { touchClose: true, zIndex: 1450 });
    ['Panel_line', 'Panel_item', 'Panel_pro'].forEach((n) => ui.hide(n));
    let typeFilter = 0;
    let selectedId = null;

    const typeBg = ui.el('Image_type_bg');
    if (typeBg) {
        typeBg.style.left = '58px';
        typeBg.style.bottom = '922px';
        typeBg.style.width = '604px';
        typeBg.style.height = '68px';
        typeBg.style.transform = 'none';
        typeBg.style.overflow = 'visible';
        typeBg.style.backgroundSize = '100% 34px';
        typeBg.style.backgroundPosition = 'center bottom';
        ['Button_type_all', 'Button_type_1', 'Button_type_2', 'Button_type_3', 'Button_type_4'].forEach((bn, idx) => {
            const b = ui.el(bn);
            if (!b) return;
            b.style.left = `${44 + idx * 112}px`;
            b.style.bottom = '2px';
            b.style.width = '72px';
            b.style.height = '72px';
            b.style.transform = 'none';
            b.style.pointerEvents = 'auto';
        });
    }

    const render = () => {
        const gems = data?.orbment?.gems || [];
        const craftable = gems.filter((g) => g.composeTargetId && (typeFilter === 0 || g.type === typeFilter));
        if (!selectedId || !craftable.some((g) => g.id === selectedId)) {
            selectedId = craftable.find((g) => g.owned >= g.composeNeed)?.id || craftable[0]?.id || null;
        }
        const selected = craftable.find((g) => g.id === selectedId) || null;

        [
            ['Button_type_all', 0, 'Tất cả'],
            ['Button_type_1', 1, GEM_TYPE_LABELS[1]],
            ['Button_type_2', 2, GEM_TYPE_LABELS[2]],
            ['Button_type_3', 3, GEM_TYPE_LABELS[3]],
            ['Button_type_4', 4, GEM_TYPE_LABELS[4]],
        ].forEach(([bn, key, lbl]) => {
            const b = ui.el(bn);
            if (!b) return;
            b.title = lbl;
            b.style.filter = typeFilter === key ? 'drop-shadow(0 0 8px #fbbf24) brightness(1.18)' : 'brightness(.82)';
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) ui.show(sel, typeFilter === key);
            b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); typeFilter = key; render(); };
        });

        ui.show('Image_no_list', craftable.length === 0);
        ui.show('Panel_no', craftable.length === 0);
        ui.show('Panel_to', Boolean(selected));

        const lv = ui.el('ListView_item');
        if (lv) {
            lv.innerHTML = '';
            lv.style.display = 'grid';
            lv.style.gridTemplateColumns = 'repeat(5, minmax(0, 1fr))';
            lv.style.gap = '8px';
            lv.style.padding = '8px';
            lv.style.alignContent = 'start';
            lv.style.overflowY = 'auto';
            craftable.forEach((g) => {
                const isSel = selected && selected.id === g.id;
                const slot = document.createElement('button');
                slot.type = 'button';
                slot.style.cssText = `position:relative;width:102px;height:102px;padding:0;border:none;background:transparent;cursor:pointer;`
                    + (isSel ? 'filter:drop-shadow(0 0 8px #fbbf24);transform:scale(1.04)' : '');
                mountItem(slot, itemCell({
                    icon: `${ICON_ITEM}${g.itemId}.png`,
                    quality: Math.min(6, Math.max(2, Math.ceil(g.level / 2) + 1)),
                    count: `${g.owned}/${g.composeNeed}`,
                    size: 100,
                }));
                slot.title = `${g.name} (Có ${g.owned}/${g.composeNeed})`;
                slot.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); selectedId = g.id; render(); };
                lv.appendChild(slot);
            });
        }

        if (selected) {
            const nextItemId = selected.itemId + 1;
            const curHost = ui.el('panel_crystal');
            const nxtHost = ui.el('panel_crystal_next');
            if (curHost) {
                mountItem(curHost, itemCell({
                    icon: `${ICON_ITEM}${selected.itemId}.png`,
                    quality: Math.min(6, Math.max(2, Math.ceil(selected.level / 2) + 1)),
                    count: `${selected.owned}/${selected.composeNeed}`,
                    size: 106,
                }));
            }
            if (nxtHost) {
                mountItem(nxtHost, itemCell({
                    icon: `${ICON_ITEM}${nextItemId}.png`,
                    quality: Math.min(6, Math.max(2, Math.ceil((selected.level + 1) / 2) + 1)),
                    count: '1',
                    size: 106,
                }));
            }
        }

        const canCraft = Boolean(selected && selected.owned >= selected.composeNeed);
        ui.text('Text_close', 'Ghép ×1');
        ui.text('Text_sure', 'Ghép nhanh');
        ui.enable('Button_Close', canCraft);
        ui.enable('Button_Sure', canCraft);

        const doCraft = (all) => withActionLock(async () => {
            if (!selected || selected.owned < selected.composeNeed) {
                showToast(`Cần ${selected?.composeNeed || 3} viên cùng loại để ghép.`, true);
                return;
            }
            try {
                let loops = all ? Math.min(10, Math.floor(selected.owned / selected.composeNeed)) : 1;
                let lastRes = null;
                for (let i = 0; i < loops; i++) {
                    lastRes = await GameApi.composeHeroOrbmentGem(instanceId, selected.id);
                    data = lastRes.overview || data;
                }
                playLevelUpSfx(true);
                showToast(lastRes?.message || 'Ghép Bảo Thạch thành công!');
                render();
                await refreshState();
                if (onUpdated) await onUpdated(data);
                await showRewardPopup(lastRes, { title: 'GHÉP BẢO THẠCH THÀNH CÔNG', subtitle: lastRes?.message || '' });
            } catch (e) {
                showToast(e.message || 'Không thể ghép Bảo Thạch', true);
            }
        });

        ui.click('Button_Close', () => doCraft(false));
        ui.click('Button_Sure', () => doCraft(true));
    };

    render();
    return ui;
}

/** Popup CSB gốc UIForceTipsAtt — Buff Cộng Hưởng Máy Dẫn Lực chuẩn bản gốc. */
async function openForceBonusModal(orb, holes, hero) {
    const ui = await openHvbvScreen('UIForceTipsAtt', { touchClose: true, zIndex: 1450 });
    ['Panel_crystal_att', 'Panel_property', 'Image_title', 'Text_holes'].forEach((n) => ui.hide(n));

    const totalGemLv = (holes || []).reduce((s, h) => s + Number(h.equippedGem?.level || 0), 0);
    const filled = (holes || []).filter((h) => h.equippedGem).length;
    const allAttrs = orb?.totalAttributes || [];

    const allPanel = ui.el('Panel_crystal_all');
    if (allPanel) {
        const lockTxt = allPanel.querySelector('[data-n="Text_lock"]');
        if (lockTxt) {
            ui.text(lockTxt, `Tổng Buff Máy Dẫn Lực — ${hero?.name || 'Anh Hùng'}`);
            lockTxt.style.width = '520px';
            lockTxt.style.textAlign = 'left';
            lockTxt.style.justifyContent = 'flex-start';
        }
        const noAtt = allPanel.querySelector('[data-n="Text_noatt"]');
        if (noAtt) ui.show(noAtt, allAttrs.length === 0);
        const attLv = allPanel.querySelector('[data-n="ListView_att_all"]');
        if (attLv) {
            attLv.innerHTML = '';
            attLv.style.display = 'flex';
            attLv.style.flexWrap = 'wrap';
            attLv.style.gap = '6px 12px';
            attLv.style.alignItems = 'center';
            allAttrs.forEach((a) => {
                const p = ui.clone('Panel_property');
                if (!p) return;
                const r = p.root;
                r.classList.add('hvf-csb-row');
                r.style.width = '240px';
                r.style.height = '34px';
                const ic = p.el('Image_attribute');
                if (ic && a.icon) ic.style.backgroundImage = `url('${ICON_ATTR}${a.icon}.png')`;
                const val = p.el('Text_valu');
                if (val) {
                    p.text(val, fmtAttrText(a));
                    val.style.width = '200px';
                    val.style.textAlign = 'left';
                    val.style.justifyContent = 'flex-start';
                    val.style.color = '#4a1d06';
                    val.style.textShadow = 'none';
                    val.style.fontSize = '18px';
                }
                attLv.appendChild(r);
            });
        }
    }

    const lv = ui.el('ListView_crystal');
    if (lv) {
        lv.innerHTML = '';
        lv.style.display = 'flex';
        lv.style.flexDirection = 'column';
        lv.style.gap = '8px';
        lv.style.overflowY = 'auto';
        const rows = [
            {
                title: orb?.equipped ? `Đang lắp: ${orb.name} (${orb.star}★/${orb.maxStar}★)` : 'Chưa lắp Máy Dẫn Lực',
                lines: [`Ô mạch đã khảm: ${filled}/${(holes || []).length} ô`, `Tổng cấp Bảo Thạch: Lv.${totalGemLv}`],
            },
            { title: 'Cộng hưởng Máy Dẫn Lực Loại Cũ (3/6/9★)', lines: ['HP +900..1.800', 'Công +90..180'] },
            { title: 'Cộng hưởng Máy Dẫn Lực Loại Mới (5/10/15/20★)', lines: ['HP +4.320..10.800', 'Công +432..1.080'] },
            { title: 'Cộng hưởng Máy Dẫn Lực Chiến Thuật (7★+)', lines: ['Mở tới 6 ô mạch Bảo Thạch', 'Cộng dồn toàn bộ chỉ số Bảo Thạch Lv.1–Lv.10'] },
        ];
        rows.forEach((info) => {
            const cell = ui.clone('Panel_crystal_att');
            if (!cell) return;
            const r = cell.root;
            r.classList.add('hvf-csb-row');
            r.style.width = '566px';
            r.style.height = '112px';
            cell.hide('Image_select');
            cell.hide('Image_diban_0');
            const tl = cell.el('Text_lock');
            if (tl) {
                cell.text(tl, info.title);
                tl.style.width = '530px';
                tl.style.textAlign = 'left';
                tl.style.justifyContent = 'flex-start';
                tl.style.color = '#4a1d06';
                tl.style.textShadow = 'none';
            }
            const subLv = cell.el('ListView_att');
            if (subLv) {
                subLv.innerHTML = '';
                subLv.style.display = 'flex';
                subLv.style.flexWrap = 'wrap';
                subLv.style.gap = '6px 14px';
                subLv.style.alignItems = 'center';
                info.lines.forEach((line) => {
                    const span = document.createElement('span');
                    span.className = 'hvf-attr';
                    span.textContent = line;
                    subLv.appendChild(span);
                });
            }
            lv.appendChild(r);
        });
    }
    return ui;
}

/** Popup CSB gốc UIForcehigh — Chi tiết / Xem đủ cấp Máy Dẫn Lực chuẩn bản gốc. */
async function openForceHighModal(choice, tierSpec, orb, isEq, totalGemLv, hero) {
    const ui = await openHvbvScreen('UIForcehigh', { touchClose: true, zIndex: 1450 });
    ['Panel_attribute', 'Button_look_1', 'Button_look_2'].forEach((n) => ui.hide(n));

    for (let k = 1; k <= 3; k++) {
        ui.show(`panel_force_${k}`, k === tierSpec.key);
    }
    const forceImg = ui.el(`Image_force_${tierSpec.key}`);
    if (forceImg && choice.icon) {
        forceImg.style.backgroundImage = `url('${uiTex(`ui_forcemain_${choice.icon}.png`)}')`;
    }

    const starPanel = ui.el('Panel_star');
    if (starPanel) {
        for (let i = 1; i <= 7; i++) {
            const sEl = starPanel.querySelector(`[data-n="Image_star_${i}"]`);
            if (!sEl) continue;
            ui.show(sEl, i <= tierSpec.maxStar);
            if (i <= tierSpec.maxStar) {
                sEl.style.backgroundImage = `url('${uiTex(isEq && i <= (orb.star || 1) ? 'star_1.png' : 'star_0.png')}')`;
            }
        }
    }

    ui.text('Text_skill_max', `${choice.name} (${tierSpec.maxStar}★)`);
    const nameBg = ui.el('Image_name');
    if (nameBg) {
        nameBg.innerHTML = `<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font:900 20px HVBV-UTM,sans-serif;color:#fef08a;text-shadow:0 2px 3px #000">${escapeHtml(choice.name)}</div>`;
    }

    const skIcon = ui.el('Panel_skill_icon');
    if (skIcon) {
        mountItem(skIcon, itemCell({ icon: `${ICON_ITEM}${choice.icon}.png`, quality: Math.min(5, tierSpec.key + 2), count: choice.owned || '', size: 96 }));
    }

    const fillDiban = (name, html) => {
        const el = ui.el(name);
        if (!el) return;
        el.innerHTML = `<div style="position:absolute;inset:8px 16px;display:flex;flex-direction:column;justify-content:center;gap:4px;font:700 16px/1.35 HVBV-UTM,sans-serif;color:#4a1d06;text-shadow:none">${html}</div>`;
    };
    fillDiban('Image_diban_01',
        `<div style="padding-left:108px"><b>${escapeHtml(choice.name)}</b> · ${escapeHtml(choice.groupName)}</div>`
        + `<div style="padding-left:108px">Tối đa <b>${tierSpec.maxStar}★</b> · Mở tới <b>${tierSpec.gemLimit} ô Bảo Thạch</b> · Sở hữu: <b>${fmt(choice.owned)}</b></div>`,
    );
    fillDiban('Image_diban_03',
        `<div><b>Trạng thái trên ${escapeHtml(hero?.name || 'Anh Hùng')}:</b> ${isEq ? `Đang dùng (${orb.star}★/${orb.maxStar}★ · Tổng Lv Bảo Thạch: ${totalGemLv})` : 'Chưa trang bị'}</div>`,
    );
    fillDiban('Image_diban_02',
        `<div><b>Thuộc tính cộng thêm:</b> ${isEq && (orb.totalAttributes || []).length ? orb.totalAttributes.map(fmtAttrText).join(' · ') : 'Trang bị & khảm Bảo Thạch để kích hoạt thuộc tính'}</div>`,
    );

    ui.click('Button_ques', () => {
        playButtonClick();
        openRuleModal({ title: 'Quy tắc Máy Dẫn Lực', sections: FORCE_RULE_114_SECTIONS });
    });
    return ui;
}

/** Popup CSB gốc UIForceMosaic — Khảm / Gỡ / Đổi / Ghép Bảo Thạch vào 1 lỗ mạch cụ thể. */
export async function openForceMosaic({ instanceId, holePosition, overview, onUpdated } = {}) {
    ensureForceCss();
    let data = overview || await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UIForceMosaic', { touchClose: true, zIndex: 1450 });
    let typeFilter = 0; // 0=all, 1..4
    let selectedGemId = null;

    ['Panel_basic_att', 'Panel_item'].forEach((n) => ui.hide(n));

    // Chuẩn hóa vị trí thanh lọc hệ Bảo Thạch (trong CSB gốc Image_type_bg nằm lệch tọa độ âm con -> đưa về chính giữa trên ListView_hero)
    const typeBg = ui.el('Image_type_bg');
    if (typeBg) {
        typeBg.style.left = '58px';
        typeBg.style.bottom = '862px';
        typeBg.style.width = '604px';
        typeBg.style.height = '68px';
        typeBg.style.transform = 'none';
        typeBg.style.overflow = 'visible';
        typeBg.style.backgroundSize = '100% 34px';
        typeBg.style.backgroundPosition = 'center bottom';
        const btnOrder = ['Button_type_all', 'Button_type_1', 'Button_type_2', 'Button_type_3', 'Button_type_4'];
        btnOrder.forEach((bn, idx) => {
            const b = ui.el(bn);
            if (!b) return;
            b.style.left = `${44 + idx * 112}px`;
            b.style.bottom = '2px';
            b.style.width = '72px';
            b.style.height = '72px';
            b.style.transform = 'none';
            b.style.pointerEvents = 'auto';
        });
    }

    const render = () => {
        const orb = data?.orbment || {};
        const hole = (orb.holes || []).find((h) => h.position === holePosition);
        const equippedGem = hole?.equippedGem || null;
        const allowed = hole?.allowedTypes || [];
        const allGems = (orb.gems || []).filter((g) => !allowed.length || allowed.includes(g.type));
        const filtered = typeFilter === 0 ? allGems : allGems.filter((g) => g.type === typeFilter);
        if (!selectedGemId || !filtered.some((g) => g.id === selectedGemId)) {
            selectedGemId = equippedGem?.id || filtered.find((g) => g.owned > 0)?.id || filtered[0]?.id || null;
        }
        const selected = filtered.find((g) => g.id === selectedGemId) || equippedGem || null;

        const filterBtns = [
            ['Button_type_all', 0, 'Tất cả'],
            ['Button_type_1', 1, GEM_TYPE_LABELS[1]],
            ['Button_type_2', 2, GEM_TYPE_LABELS[2]],
            ['Button_type_3', 3, GEM_TYPE_LABELS[3]],
            ['Button_type_4', 4, GEM_TYPE_LABELS[4]],
        ];
        filterBtns.forEach(([bn, key, lbl]) => {
            const b = ui.el(bn);
            if (!b) return;
            b.title = lbl;
            const dis = key !== 0 && allowed.length > 0 && !allowed.includes(key);
            b.style.filter = dis ? 'grayscale(1) opacity(.45)' : (typeFilter === key ? 'drop-shadow(0 0 8px #fbbf24) brightness(1.15)' : '');
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) ui.show(sel, typeFilter === key);
            b.onclick = (ev) => {
                ev.stopPropagation();
                if (dis) { showToast(`Ô mạch #${holePosition} không khảm được Bảo Thạch ${lbl}.`, true); return; }
                playButtonClick();
                typeFilter = key;
                render();
            };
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
            filtered.forEach((g) => {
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
                    quality: Math.min(6, Math.max(2, Math.ceil(g.level / 2) + 1)),
                    count: g.owned,
                    size: 68,
                }));
                const nm = document.createElement('div');
                nm.style.cssText = 'font:800 12px/1.15 HVBV-UTM,sans-serif;text-align:center;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap';
                nm.textContent = g.name.replace(/^Bảo Thạch\s+/i, '');
                const sub = document.createElement('div');
                sub.style.cssText = `font:700 11px/1 system-ui;color:${isEq ? '#15803d' : '#78716c'}`;
                sub.textContent = isEq ? 'Đang khảm' : `Lv.${g.level} · ${GEM_TYPE_LABELS[g.type] || 'Hệ ' + g.type}`;
                cell.append(icBox, nm, sub);
                cell.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); selectedGemId = g.id; render(); };
                lv.appendChild(cell);
            });
        }

        const hasList = filtered.length > 0;
        ui.show('Image_no_list', !hasList);
        ui.text('Text_no_list_des', 'Không có Bảo Thạch phù hợp cho ô mạch này');
        ui.show('Panel_no', false);

        ui.show('Panel_cost', Boolean(selected));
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

        if (selected) {
            const nameEl = ui.el('Text_name');
            if (nameEl) {
                ui.text(nameEl, `${selected.name} (Ô #${holePosition})`);
                nameEl.style.width = '360px';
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
                    quality: Math.min(6, Math.max(2, Math.ceil(selected.level / 2) + 1)),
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
                (selected.attributes || []).forEach((a) => {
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

        const isEquippedSelected = Boolean(equippedGem && selected && equippedGem.id === selected.id);
        const canEquipSelected = Boolean(selected && selected.owned > 0 && !isEquippedSelected);
        const showChange = Boolean(equippedGem && selected && !isEquippedSelected);
        const showLvup = Boolean(!showChange && selected && selected.composeTargetId && (!equippedGem || isEquippedSelected));

        ui.show('Button_set', !equippedGem);
        ui.show('Button_unload', Boolean(equippedGem));
        ui.show('Button_change', showChange);
        ui.show('Button_lvup', showLvup);
        ui.text('Text_setdes', 'Khảm');
        ui.text('Text_unload', 'Gỡ');
        ui.text('Text_change', 'Đổi');
        ui.text('Text_lvup', selected?.composeNeed ? `Ghép ${selected.composeNeed}→1` : 'Tăng cấp');
        ui.enable('Button_set', canEquipSelected);
        ui.enable('Button_change', canEquipSelected);
        ui.enable('Button_lvup', Boolean(selected?.composeTargetId && selected.owned >= selected.composeNeed));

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

/** Popup CSB gốc UIForceEquip — Chọn / Đổi Máy Dẫn Lực trực tiếp trên màn chi tiết tướng (dùng template Panel_equip gốc). */
export async function openForceEquip(instanceId, onChanged = null) {
    ensureForceCss();
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UIForceEquip', { touchClose: true, zIndex: 1380 });
    let activeTier = 1;

    // Tự chọn đúng tab chứa Máy Dẫn Lực đang trang bị (UIForceEquip.lua:33-36)
    const initOrb = data?.orbment;
    if (initOrb?.equipped) {
        const cat = initOrb.catalog || [];
        const idx = cat.findIndex((c) => c.id === initOrb.orbmentId);
        if (idx >= 0) activeTier = tierOfChoice(cat[idx], idx, cat.length);
    }

    ['Panel_equip', 'Panel_hero', 'Panel_skill_des'].forEach((n) => ui.hide(n));

    const render = () => {
        const orb = data?.orbment || {};
        const catalog = orb.catalog || [];
        const filtered = catalog.filter((c, idx) => tierOfChoice(c, idx, catalog.length) === activeTier);
        const listItems = filtered.length ? filtered : catalog;
        const tierSpec = TIER_TABS.find((t) => t.key === activeTier) || TIER_TABS[0];

        TIER_TABS.forEach((t) => {
            const b = ui.el(t.equipBtn);
            if (!b) return;
            const txt = b.querySelector('[data-n="Text_btn"]');
            if (txt) {
                ui.text(txt, t.label);
                txt.style.color = activeTier === t.key ? '#fde047' : '#e2d4b0';
            }
            b.style.filter = activeTier === t.key ? 'brightness(1.22) drop-shadow(0 0 6px #fbbf24)' : 'brightness(.82)';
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
            lv.style.padding = '4px 0 12px';
            lv.style.overflowY = 'auto';

            const runAct = (fn, isStar = false) => withActionLock(async () => {
                try {
                    const res = await fn();
                    data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
                    if (isStar) playLevelUpSfx(true); else playRewardSfx();
                    showToast(res.message || 'Cập nhật Máy Dẫn Lực thành công!');
                    render();
                    await refreshState();
                    if (onChanged) await onChanged();
                } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
            });

            listItems.forEach((c) => {
                const cell = ui.clone('Panel_equip');
                if (!cell) return;
                const row = cell.root;
                row.classList.add('hvf-csb-row');
                row.style.width = '610px';
                row.style.height = '229px';

                const isEq = Boolean(orb.equipped && orb.orbmentId === c.id);
                const locked = !isEq && Number(c.owned || 0) <= 0;
                if (isEq) row.classList.add('equipped');

                // Icon vật phẩm Máy Dẫn Lực trong Panel_equip_item
                const itemHost = cell.el('Panel_equip_item');
                if (itemHost) {
                    mountItem(itemHost, itemCell({
                        icon: `${ICON_ITEM}${c.icon}.png`,
                        quality: Math.min(5, activeTier + 2),
                        count: c.owned > 0 ? c.owned : null,
                        size: 104,
                    }));
                }

                // Tên Máy Dẫn Lực (thay chữ Hoa mẫu "导力器")
                const nameEl = cell.el('Text_equip_name');
                if (nameEl) {
                    cell.text(nameEl, c.name);
                    nameEl.style.width = '390px';
                    nameEl.style.textAlign = 'left';
                    nameEl.style.justifyContent = 'flex-start';
                    nameEl.style.color = '#4a1d06';
                    nameEl.style.textShadow = 'none';
                }

                // Huy hiệu cấp / sao
                const lvBg = cell.el('Image_force_level_bg');
                const lvTxt = cell.el('Text_force_level');
                cell.show(lvBg, isEq);
                if (lvTxt) cell.text(lvTxt, isEq ? `${orb.star}★` : '');

                // 1..7 Sao trong Panel_force_star
                const starPanel = cell.el('Panel_force_star');
                if (starPanel) {
                    const maxS = isEq ? Number(orb.maxStar || tierSpec.maxStar) : tierSpec.maxStar;
                    const curS = isEq ? Number(orb.star || 1) : 0;
                    cell.show(starPanel, true);
                    for (let i = 1; i <= 7; i++) {
                        const sEl = starPanel.querySelector(`[data-n="Image_star_${i}"]`);
                        if (!sEl) continue;
                        cell.show(sEl, i <= maxS);
                        if (i <= maxS) {
                            sEl.style.backgroundImage = `url('${uiTex(i <= curS ? 'star_1.png' : 'star_0.png')}')`;
                        }
                    }
                }

                // Khóa khi chưa sở hữu
                cell.show('Image_lock', locked);
                cell.show('Text_lock', false);

                // Mô tả thuộc tính trong ListView_skill_des
                const descLv = cell.el('ListView_skill_des');
                if (descLv) {
                    descLv.innerHTML = '';
                    descLv.style.display = 'flex';
                    descLv.style.flexDirection = 'column';
                    descLv.style.gap = '4px';
                    descLv.style.overflowY = 'auto';
                    const line1 = document.createElement('div');
                    line1.style.cssText = 'font:700 15px/1.3 HVBV-UTM,sans-serif;color:#5c2d0c;text-shadow:none';
                    line1.textContent = isEq
                        ? ((orb.totalAttributes || []).map(fmtAttrText).join(' · ') || 'Đã kích hoạt mạch dẫn lực')
                        : `${c.groupName} · Sở hữu: ${fmt(c.owned)} · Tối đa ${tierSpec.gemLimit} ô Bảo Thạch`;
                    const line2 = document.createElement('div');
                    line2.style.cssText = 'font:600 13px/1.25 system-ui;color:#78350f;text-shadow:none';
                    if (isEq && (orb.starUpCost || []).length) {
                        line2.textContent = 'Nâng sao: ' + orb.starUpCost.map((k) => `${k.name} ${fmt(k.owned)}/${fmt(k.need)}`).join(' · ');
                    } else if (isEq) {
                        const filled = (orb.holes || []).filter((h) => h.equippedGem).length;
                        line2.textContent = `Ô mạch khảm: ${filled}/${(orb.holes || []).length} · Bấm "Đến dưỡng" để khảm Bảo Thạch`;
                    } else {
                        line2.textContent = locked ? 'Mua tại Shop Đặc Biệt để sở hữu Máy Dẫn Lực này.' : 'Bấm "Cài đặt" để trang bị cho Anh Hùng.';
                    }
                    descLv.append(line1, line2);
                }

                // Nhãn dưới trái: trạng thái trang bị
                const scoreDes = cell.el('Text_score_des');
                if (scoreDes) {
                    cell.text(scoreDes, isEq ? `Đang gắn: ${data.heroName || 'Anh Hùng'}` : `Sở hữu: ${fmt(c.owned)}`);
                    scoreDes.style.width = '300px';
                    scoreDes.style.textAlign = 'left';
                    scoreDes.style.justifyContent = 'flex-start';
                    scoreDes.style.color = isEq ? '#15803d' : '#7c2d12';
                    scoreDes.style.textShadow = 'none';
                }
                cell.hide('ListView_hero');

                // Nút Cài đặt / Tháo / Nâng sao gốc CSB
                const btnOn = cell.el('Button_puton');
                const btnOff = cell.el('Button_putoff');
                const txtUse = cell.el('Text_use_now');
                cell.show(txtUse, isEq && !orb.canStarUp);
                if (txtUse) {
                    cell.text(txtUse, 'Đang dùng');
                    txtUse.style.left = '345px';
                    txtUse.style.width = '110px';
                }

                if (isEq) {
                    // Khi đang dùng: Button_puton = Nâng sao (nếu chưa max), Button_putoff = Tháo — căn gọn trong 610px không cắt mép phải
                    if (btnOn) {
                        cell.show(btnOn, orb.canStarUp);
                        btnOn.style.left = '262px';
                        const t = btnOn.querySelector('[data-n="Text_puton"]');
                        if (t) cell.text(t, `Lên ${orb.star + 1}★`);
                        btnOn.onclick = (ev) => { ev.stopPropagation(); runAct(() => GameApi.starUpHeroOrbment(instanceId), true); };
                    }
                    if (btnOff) {
                        cell.show(btnOff, true);
                        btnOff.style.left = '432px';
                        const t = btnOff.querySelector('[data-n="Text_putoff"]');
                        if (t) cell.text(t, 'Tháo');
                        btnOff.onclick = (ev) => { ev.stopPropagation(); runAct(() => GameApi.equipHeroOrbment(instanceId, 0)); };
                    }
                } else {
                    cell.show(btnOff, false);
                    if (btnOn) {
                        cell.show(btnOn, true);
                        btnOn.style.left = '432px';
                        cell.enable(btnOn, !locked);
                        const t = btnOn.querySelector('[data-n="Text_puton"]');
                        if (t) cell.text(t, orb.equipped ? 'Đổi' : 'Cài đặt');
                        btnOn.onclick = (ev) => {
                            ev.stopPropagation();
                            if (locked) { showToast(`Bạn chưa sở hữu ${c.name}.`, true); return; }
                            runAct(() => GameApi.equipHeroOrbment(instanceId, c.id));
                        };
                    }
                }

                lv.appendChild(row);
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
        (formation?.slots || []).map((s) => Number(s.originalHeroInstanceId || s.heroInstanceId || 0)).filter(Boolean),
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

/** Màn chính CSB gốc UIForceMain (dùng đúng template Panel_show + panel_force_1/2/3 + Panel_hero của APK). */
export async function openForceMain(initialHeroInstanceId = null, onChanged = null) {
    ensureForceCss();
    closeForceMain();
    const heroes = await loadOwnedOriginalHeroInstances();
    if (!heroes.length) {
        showToast('Bạn chưa sở hữu anh hùng nào để lắp Máy Dẫn Lực.', true);
        return null;
    }

    const explicitId = Number(initialHeroInstanceId || 0);
    let selectedHeroId = (explicitId > 0 && heroes.some((h) => h.instanceId === explicitId))
        ? explicitId
        : heroes[0].instanceId;
    let activeTier = 1;
    let data = await GameApi.getOriginalHeroExpansions(selectedHeroId);

    const initOrb = data?.orbment;
    if (initOrb?.equipped) {
        const cat = initOrb.catalog || [];
        const idx = cat.findIndex((c) => c.id === initOrb.orbmentId);
        if (idx >= 0) activeTier = tierOfChoice(cat[idx], idx, cat.length);
    }

    const ui = await openHvbvScreen('UIForceMain', { touchClose: false, zIndex: 1320 });
    activeForceUi = ui;
    ['Panel_show', 'Panel_hero'].forEach((n) => ui.hide(n));

    ui.text('Text_see', 'Xem Bảo Thạch');
    ui.text('Text_cpd', 'Ghép Bảo Thạch');
    ui.text('Text_resonance', 'Buff Cộng Hưởng');
    ui.text('Text_base', 'Loại cũ');
    ui.text('Text_middle', 'Loại mới');
    ui.text('Text_high', 'Chiến Thuật');

    // Thanh chọn Anh Hùng gọn gàng phía trên ListView_show
    const heroBar = document.createElement('div');
    heroBar.className = 'hvf-bar';
    (ui.el('Panel_root1') || ui.root).appendChild(heroBar);

    const renderHeroBar = () => {
        heroBar.innerHTML = '';
        const visibleHeroes = heroes.slice(0, 40);
        if (!visibleHeroes.some((h) => h.instanceId === Number(selectedHeroId))) {
            const cur = heroes.find((h) => h.instanceId === Number(selectedHeroId));
            if (cur) visibleHeroes.unshift(cur);
        }
        visibleHeroes.forEach((h) => {
            const active = Number(h.instanceId) === Number(selectedHeroId);
            const chip = document.createElement('button');
            chip.type = 'button';
            chip.className = `hvf-hero-chip${active ? ' active' : ''}`;
            const mid = resolveHeroModelId(h);
            chip.innerHTML = `${mid ? `<img src="${ICON_HEAD}${mid}.png" alt="">` : ''}`
                + `<span>${escapeHtml(h.name)}<small>Lv.${h.level} · ${h.stars}★${h.deployed ? ' · Ra trận' : ''}</small></span>`;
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
        const hero = heroes.find((h) => Number(h.id) === Number(selectedHeroId)) || {};
        const tierSpec = TIER_TABS.find((t) => t.key === activeTier) || TIER_TABS[0];

        // 3 tab Loại cũ / Loại mới / Chiến Thuật rõ nét trên nền tối
        TIER_TABS.forEach((t) => {
            const b = ui.el(t.btn);
            const tx = ui.el(t.text);
            if (tx) tx.style.color = activeTier === t.key ? '#fde047' : '#e2d4b0';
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
            lv.style.alignItems = 'center';
            lv.style.gap = '10px';
            lv.style.padding = '6px 0 18px';
            lv.style.left = '10px';
            lv.style.width = '700px';
            lv.style.bottom = '220px';
            lv.style.height = '744px';
            lv.style.overflowY = 'auto';

            listItems.forEach((c) => {
                const cell = ui.clone('Panel_show');
                if (!cell) return;
                const row = cell.root;
                row.classList.add('hvf-csb-row');
                row.style.width = '680px';
                row.style.height = '306px';

                const isEq = Boolean(orb.equipped && orb.orbmentId === c.id);
                const locked = !isEq && Number(c.owned || 0) <= 0;
                if (isEq) row.classList.add('equipped');

                // Texture khung nền đúng nhóm Loại cũ / Loại mới / Chiến Thuật (UIForceMain.lua:190-195)
                const setTex = (name, file) => {
                    const el = cell.el(name);
                    if (el) el.style.backgroundImage = `url('${uiTex(file)}')`;
                };
                setTex('Image_mission_bg', TIER_BG[activeTier] || 'ui_forcemain_04.png');
                setTex('Image_up', TIER_UP[activeTier] || 'ui_forcemain_14.png');
                setTex('Image_diban', TIER_DIBAN[activeTier] || 'ui_forcemain_01.png');
                setTex('Image_down', TIER_DOWN[activeTier] || 'ui_forcemain_09.png');
                setTex('Image_xiahua', activeTier === 3 ? 'ui_forcemain_08.png' : 'ui_forcemain_07.png');

                // Hiển thị đúng vòng mạch panel_force_1 (3 lỗ) / panel_force_2 (4 lỗ) / panel_force_3 (6 lỗ)
                for (let k = 1; k <= 3; k++) {
                    cell.show(`panel_force_${k}`, k === activeTier);
                }
                const pf = cell.el(`panel_force_${activeTier}`);
                const forceImg = cell.el(`Image_force_${activeTier}`);
                if (forceImg && c.icon) {
                    forceImg.style.backgroundImage = `url('${uiTex(`ui_forcemain_${c.icon}.png`)}')`;
                }

                // Khảm Bảo Thạch trực tiếp trên các ô panel_crystal_1..N gốc CSB
                const gemLimit = tierSpec.gemLimit;
                let totalGemLv = 0;
                if (pf) {
                    for (let i = 1; i <= gemLimit; i++) {
                        const pc = pf.querySelector(`[data-n="panel_crystal_${i}"]`);
                        if (!pc) continue;
                        const hole = isEq ? (holes[i - 1] || null) : null;
                        const unlocked = Boolean(isEq && hole?.unlocked);
                        const gem = hole?.equippedGem || null;
                        if (gem) totalGemLv += Number(gem.level || 0);

                        const imgGem = pc.querySelector('[data-n="Image_crystal_item"]');
                        const btnAdd = pc.querySelector('[data-n="Button_add"]');
                        const imgLock = pc.querySelector('[data-n="Image_lock"]');
                        pc.querySelectorAll('.hvf-gem-lv').forEach((x) => x.remove());

                        pc.style.pointerEvents = 'auto';
                        pc.style.cursor = unlocked ? 'pointer' : 'not-allowed';

                        if (unlocked && gem) {
                            cell.show(imgGem, true);
                            cell.show(btnAdd, false);
                            cell.show(imgLock, false);
                            if (imgGem) {
                                imgGem.style.backgroundImage = `url('${ICON_ITEM}${gem.itemId}.png')`;
                                imgGem.style.backgroundSize = 'contain';
                                imgGem.style.pointerEvents = 'auto';
                            }
                            const lvTag = document.createElement('span');
                            lvTag.className = 'hvf-gem-lv';
                            lvTag.textContent = `Lv.${gem.level}`;
                            pc.appendChild(lvTag);
                            pc.title = `Ô #${hole.position}: ${gem.name} — bấm để đổi / gỡ / ghép`;
                        } else if (unlocked) {
                            cell.show(imgGem, false);
                            cell.show(btnAdd, true);
                            cell.show(imgLock, false);
                            if (btnAdd) btnAdd.style.pointerEvents = 'auto';
                            pc.title = `Ô mạch #${hole.position} (trống) — bấm để khảm Bảo Thạch`;
                        } else {
                            cell.show(imgGem, false);
                            cell.show(btnAdd, false);
                            cell.show(imgLock, true);
                            pc.title = isEq
                                ? `Ô #${hole?.position || i}: Nâng sao Máy Dẫn Lực để mở khóa`
                                : 'Trang bị Máy Dẫn Lực này để mở mạch Bảo Thạch';
                        }

                        const openHole = (ev) => {
                            ev.stopPropagation();
                            if (!isEq) { showToast(`Hãy trang bị "${c.name}" cho ${hero.name || 'tướng'} trước khi khảm Bảo Thạch.`, true); return; }
                            if (!unlocked) { showToast(`Nâng sao Máy Dẫn Lực để mở khóa Ô mạch #${hole?.position || i}.`, true); return; }
                            playButtonClick();
                            openForceMosaic({
                                instanceId: selectedHeroId,
                                holePosition: hole.position,
                                overview: data,
                                onUpdated: (nextData) => { data = nextData; render(); if (onChanged) onChanged(); },
                            });
                        };
                        pc.onclick = openHole;
                        if (btnAdd) btnAdd.onclick = openHole;
                        if (imgGem) imgGem.onclick = openHole;
                    }
                }

                // Lớp khóa & huy hiệu max kỹ năng
                cell.show('Image_mission_mask', locked);
                const maxBg = cell.el('Image_skill_maxbg');
                const maxTxt = cell.el('Text_skill_max');
                cell.show(maxBg, isEq);
                if (maxTxt && isEq) {
                    const skillLv = Math.min(tierSpec.key === 1 ? 4 : 5, Math.floor(totalGemLv / 10) + 1);
                    cell.text(maxTxt, `Kỹ năng Lv.${skillLv}`);
                }

                // Sao trên Panel_star (Image_star_1..7 + Image_light)
                const starPanel = cell.el('Panel_star');
                if (starPanel) {
                    const maxS = isEq ? Number(orb.maxStar || tierSpec.maxStar) : tierSpec.maxStar;
                    const curS = isEq ? Number(orb.star || 1) : 0;
                    for (let i = 1; i <= 7; i++) {
                        const sEl = starPanel.querySelector(`[data-n="Image_star_${i}"]`);
                        if (!sEl) continue;
                        cell.show(sEl, i <= maxS);
                        const lit = sEl.querySelector('[data-n="Image_light"]');
                        if (lit) cell.show(lit, isEq && i <= curS);
                    }
                }

                // Tên Máy Dẫn Lực, cấp Bảo Thạch & mô tả thuộc tính
                const nameEl = cell.el('Text_name');
                if (nameEl) {
                    cell.text(nameEl, c.name);
                    nameEl.style.width = '280px';
                    nameEl.style.textAlign = 'left';
                    nameEl.style.justifyContent = 'flex-start';
                    nameEl.style.color = activeTier === 3 ? '#fff3a1' : '#ffffff';
                }

                const textColor = activeTier === 3 ? '#6b2c00' : '#f1f7ff';
                const textShadow = activeTier === 3 ? 'none' : '0 1px 2px rgba(7,15,35,.85)';
                const cryLvEl = cell.el('Text_crystal_lv');
                if (cryLvEl) {
                    cell.show(cryLvEl, true);
                    cell.text(cryLvEl, isEq ? `Cấp Bảo Thạch: Lv.${totalGemLv}` : `Sở hữu: ${fmt(c.owned)}`);
                    cryLvEl.style.width = '210px';
                    cryLvEl.style.textAlign = 'left';
                    cryLvEl.style.justifyContent = 'flex-start';
                    cryLvEl.style.color = textColor;
                    cryLvEl.style.textShadow = textShadow;
                }

                const skillDes = cell.el('Text_skill_des');
                if (skillDes) {
                    const attrLine = isEq && (orb.totalAttributes || []).length
                        ? orb.totalAttributes.map(fmtAttrText).join(' · ')
                        : (isEq ? 'Bấm các ô (+) trên vòng mạch bên trái để khảm Bảo Thạch.' : 'Bấm "Trang Bị" để kích hoạt chỉ số & mở mạch Bảo Thạch.');
                    const costLine = isEq && (orb.starUpCost || []).length
                        ? '\nNâng sao: ' + orb.starUpCost.map((k) => `${k.name} ${fmt(k.owned)}/${fmt(k.need)}`).join(' · ')
                        : '';
                    cell.text(skillDes, attrLine + costLine);
                    skillDes.style.width = '396px';
                    skillDes.style.height = '104px';
                    skillDes.style.whiteSpace = 'pre-line';
                    skillDes.style.alignItems = 'flex-start';
                    skillDes.style.justifyContent = 'flex-start';
                    skillDes.style.textAlign = 'left';
                    skillDes.style.fontSize = '17px';
                    skillDes.style.lineHeight = '1.3';
                    skillDes.style.color = textColor;
                    skillDes.style.textShadow = textShadow;
                }

                const seeTxt = cell.el('Text_see');
                if (seeTxt) {
                    cell.text(seeTxt, 'Chi tiết');
                    seeTxt.style.color = activeTier === 3 ? '#6b2c00' : '#fde68a';
                    seeTxt.style.textShadow = textShadow;
                    seeTxt.style.pointerEvents = 'auto';
                    seeTxt.style.cursor = 'pointer';
                }
                const openDetail = (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    openForceHighModal(c, tierSpec, orb, isEq, totalGemLv, hero);
                };
                const seeBtn = cell.el('Button_see');
                if (seeBtn) seeBtn.onclick = openDetail;
                if (seeTxt) seeTxt.onclick = openDetail;

                // Ô tướng gắn Máy Dẫn Lực trên ListView_hero (dùng Panel_hero gốc CSB)
                const heroLv = cell.el('ListView_hero');
                if (heroLv) {
                    heroLv.innerHTML = '';
                    heroLv.style.display = 'flex';
                    heroLv.style.alignItems = 'center';
                    heroLv.style.justifyContent = 'flex-end';
                    heroLv.style.gap = '6px';
                    heroLv.style.overflow = 'visible';
                    const hCell = ui.clone('Panel_hero');
                    if (hCell) {
                        const hWrap = hCell.root;
                        hWrap.classList.add('hvf-csb-row');
                        hWrap.style.width = '88px';
                        hWrap.style.height = '88px';
                        hWrap.style.transform = 'scale(.8)';
                        hWrap.style.transformOrigin = 'bottom right';
                        if (isEq) {
                            hCell.show('Panel_root', true);
                            hCell.show('Button_add', false);
                            hCell.show('Image_lock', false);
                            const mid = resolveHeroModelId(hero);
                            const ic = hCell.el('Image_icon');
                            if (ic && mid) ic.style.backgroundImage = `url('${ICON_HEAD}${mid}.png')`;
                            hCell.text('Text_lv', String(hero.level || 1));
                            hCell.hide('Image_race_type');
                            hCell.hide('Panel_star');
                            hCell.hide('Panel_star_high');
                            hWrap.title = `${hero.name} đang dùng ${c.name}`;
                        } else {
                            hCell.show('Panel_root', false);
                            hCell.show('Button_add', !locked);
                            hCell.show('Image_lock', locked);
                            const addB = hCell.el('Button_add');
                            if (addB) {
                                addB.title = `Trang bị ${c.name} cho ${hero.name}`;
                                addB.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.equipHeroOrbment(selectedHeroId, c.id)); };
                            }
                        }
                        heroLv.appendChild(hWrap);
                    }
                }

                // Hàng nút hành động gọn ngay bên trái ô tướng (không đè sơ đồ mạch)
                const acts = document.createElement('div');
                acts.className = 'hvf-row-actions';
                if (isEq) {
                    const starBtn = document.createElement('button');
                    starBtn.type = 'button';
                    starBtn.className = 'hvf-btn green';
                    starBtn.disabled = !orb.canStarUp;
                    starBtn.textContent = orb.star >= orb.maxStar ? 'Tối đa sao' : `Nâng ${orb.star}★→${orb.star + 1}★`;
                    starBtn.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.starUpHeroOrbment(selectedHeroId), true); };

                    const firstUnlocked = holes.find((h) => h.unlocked);
                    const mosaicBtn = document.createElement('button');
                    mosaicBtn.type = 'button';
                    mosaicBtn.className = 'hvf-btn blue';
                    mosaicBtn.disabled = !firstUnlocked;
                    mosaicBtn.textContent = 'Khảm Đá';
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
                    eqBtn.disabled = locked;
                    eqBtn.textContent = locked ? 'Chưa sở hữu' : (orb.equipped ? 'Đổi Máy Này' : 'Trang Bị');
                    eqBtn.onclick = (ev) => { ev.stopPropagation(); runAction(() => GameApi.equipHeroOrbment(selectedHeroId, c.id)); };
                    acts.appendChild(eqBtn);
                }
                row.appendChild(acts);
                lv.appendChild(row);
            });
        }

        // 3 nút tròn chức năng gốc + hướng dẫn + quay lại — 100% CSB gốc (UIForcePreview / UIForceSynthetic / UIForceTipsAtt / UIRule)
        ui.click('Button_preview', () => {
            playButtonClick();
            openForcePreviewModal(gems);
        });

        ui.click('Button_synthetic', () => {
            playButtonClick();
            openForceSyntheticModal({
                instanceId: selectedHeroId,
                overview: data,
                onUpdated: (nextData) => { data = nextData; render(); if (onChanged) onChanged(); },
            });
        });

        ui.click('Button_bonus', () => {
            playButtonClick();
            openForceBonusModal(orb, holes, hero);
        });

        ui.click('Button_ques', () => {
            playButtonClick();
            openRuleModal({
                title: 'Quy tắc Máy Dẫn Lực',
                sections: FORCE_RULE_114_SECTIONS,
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
