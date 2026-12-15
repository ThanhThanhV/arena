// Classic — Anh Hùng: danh sách tướng (UIMyHeroBag) + màn tướng gốc (UIMyHero) với các trang
// Dưỡng (cấp, chỉ số, kỹ năng), Trang Bị (4 trang bị + 2 Ấn Ký, mặc nhanh), Thiên Phú (3 ô).
// Chọn trang bị: UIMyHeroEquip. Thiên Phú / Ấn Ký dùng các popup gốc đã tái hiện (talent.js, sigil.js).

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { renderEquipIcon, renderSigilIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { modelFor } from '../core/hero-map.js';
import { GameApi } from '../core/api.js';
import { findHero, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openHvbvLearnTalent, openHvbvTalentSkillUp, talentSkillIconUrl, talentQuality } from './talent.js';
import { openHvbvRuneList, sigilQuality } from './sigil.js';
import { openHvbvRuneTips } from './bag.js';

const ICON = '/classic-game/res/icon/';
const EQUIP_QUALITY = { GREEN: 1, BLUE: 2, PURPLE: 3, RED: 5, GOLD: 6 };
const RARITY_QUALITY = { R: 2, SR: 3, SSR: 4, UR: 5 };
// Panel_equip_1..4 gốc: kiếm, mũ, áo, giày
const EQUIP_SLOTS = ['WEAPON', 'ACCESSORY', 'ARMOR', 'BOOTS'];
const FACTION_RACE = { SCIENCE: 'common_33.png', MAGIC: 'common_34.png', COMBAT: 'common_35.png', DEMON: 'common_36.png', DIVINE: 'common_37.png', CHAOS: 'common_32.png' };
const RACE_BTN = { Button_type_1: 'SCIENCE', Button_type_2: 'MAGIC', Button_type_3: 'COMBAT', Button_type_4: 'DEMON', Button_type_5: 'DIVINE', Button_type_6: 'CHAOS' };
const TABS = [
    { btn: 'Button_cultrue', key: 'culture' },
    { btn: 'Button_equip', key: 'equip' },
    { btn: 'Button_star', key: 'star' },
    { btn: 'Button_gift', key: 'gift' },
    { btn: 'Button_treasure', key: 'treasure' },
    { btn: 'Button_next', key: 'next' },
];
const CSS = `
#clHeroes{z-index:3}
#clHeroes .hvu{pointer-events:none}
#clHeroes .hvu-btn,#clHeroes .hvu-list,#clHeroes .hv-cell{pointer-events:auto}
.hv-cell{cursor:pointer}
.hv-tab-on{filter:brightness(1.25) drop-shadow(0 0 8px #ffd36b)}
.hv-stat{font-weight:700}`;

function ensureCss() {
    if (document.getElementById('hv-heroes-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-heroes-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const modelId = (h) => modelFor(h.templateCode, h.role).replace('sanim_', '');
const heroIdOf = (h) => Math.floor(Number(modelId(h)) / 10);
export const heroHeadUrl = (h) => `${ICON}HeroHead/herohead_${modelId(h)}.png`;
const heroDrawUrl = (h) => `${ICON}HeroDraw/herodraw_${modelId(h)}.png`;
const skillIconUrl = (h, k) => `${ICON}Skill/skill_${heroIdOf(h)}${k}1.png`;
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };

function sortedHeroes() {
    return [...(state.data?.heroes || [])].sort((a, b) => (b.deployedInFormation - a.deployedInFormation)
        || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0)));
}

function setStars(ui, panel, n, prefix = 'Image_star_') {
    if (!panel) return;
    for (let i = 1; i <= 5; i++) {
        const s = panel.querySelector(`[data-n="${prefix}${i}"]`);
        if (s) s.classList.toggle('hvu-hide', i > Math.min(5, n));
    }
}

// ------------------------------------------------------------------ danh sách tướng (UIMyHeroBag)
let bag = null;

export async function openHeroBag() {
    ensureCss();
    if (!bag) {
        const host = document.createElement('div');
        host.id = 'clHeroes';
        host.className = 'cl-layer';
        document.getElementById('classicRoot').appendChild(host);
        const ui = await mountHvbvScreen('UIMyHeroBag', host);
        bag = { host, ui };
        ['Panel_sacristy', 'ListView_page2', 'Image_back5', 'Button_library', 'Button_fashion', 'Button_refer', 'Button_favor', 'Button_diamond_add',
            'Panel_help', 'Panel_dueldisk_unlock', 'Panel_dueldisk', 'Button_main', 'Button_add', 'Button_type_7', 'Button_left_0', 'Button_right_0',
            'Button_item', 'Button_chip', 'Button_help', 'Button_other', 'Button_explain'].forEach(n => ui.hide(n));
        // thẻ trên cùng: chỉ "Anh Hùng"
        const tab = ui.el('Button_equip');
        if (tab) {
            tab.style.backgroundImage = `url('${uiTex('common_39.png')}')`;
            const t = tab.querySelector('.hvu-text');
            if (t) { t.textContent = 'Anh Hùng'; t.style.color = '#ffe873'; }
        }
        // lọc theo hệ (Button_type_1..6 gốc)
        bag.filter = null;
        Object.entries(RACE_BTN).forEach(([btn, fac]) => ui.click(btn, () => { bag.filter = bag.filter === fac ? null : fac; renderBag(); }));
        ui.click('Button_form', () => showToast('Bày trận gốc (UILine) sẽ làm ở bước sau.'));
        const list = ui.el('ListView_page1');
        // dùng cả chiều cao màn cho lưới (bỏ trang Thánh Văn bên dưới)
        if (list) {
            list.style.bottom = '185px';
            list.style.height = '740px';
            list.style.gap = '14px';
            list.style.padding = '8px 6px';
        }
        document.addEventListener('classic:state', () => { if (bag && bag.host.style.display !== 'none') renderBag(); });
    }
    bag.host.style.display = '';
    renderBag();
}

export function closeHeroBag() {
    if (bag) bag.host.style.display = 'none';
}

function heroCell(ui, h) {
    const row = ui.clone('Panel_heroitem');
    if (!row) return null;
    const el = row.root;
    el.classList.remove('hvu-hide');
    el.classList.add('hv-cell');
    setBg(row.el('Image_bg'), qualityFrame(RARITY_QUALITY[h.rarity] ?? 3));
    setBg(row.el('Image_icon'), heroHeadUrl(h));
    setBg(row.el('Image_race_type'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    row.text('Text_lv', String(h.level));
    row.hide('Image_rank');
    row.hide('Panel_star_high');
    setStars(row, row.el('Panel_star'), h.stars);
    row.show('Image_line', !!h.deployedInFormation);
    el.title = `${h.name} • Lv.${h.level} • ${h.stars}★ • Lực chiến ${fmt(h.stats?.combatPower)}`;
    return el;
}

function renderBag() {
    const { ui } = bag;
    const list = ui.el('ListView_page1');
    if (!list) return;
    const keep = list.scrollTop;
    list.innerHTML = '';
    const heroes = sortedHeroes().filter(h => !bag.filter || h.faction === bag.filter);
    Object.entries(RACE_BTN).forEach(([btn, fac]) => { const b = ui.el(btn); if (b) b.style.filter = bag.filter && bag.filter !== fac ? 'grayscale(1) brightness(.7)' : ''; });
    heroes.forEach(h => {
        const el = heroCell(ui, h);
        if (!el) return;
        el.onclick = (ev) => { ev.stopPropagation(); openHeroDetail(h.id, heroes.map(x => x.id)); };
        list.appendChild(el);
    });
    list.scrollTop = keep;
    ui.text('Text_diamond_num', `${(state.data?.heroes || []).length}/${state.data?.profile?.maxHeroSlots || 500}`);
}

// ------------------------------------------------------------------ màn tướng (UIMyHero)
let detail = null;

export async function openHeroDetail(heroId, order = null, tab = 'culture') {
    ensureCss();
    if (detail) detail.ui.close();
    const ui = await openHvbvScreen('UIMyHero', { touchClose: false, onClose: () => { detail = null; } });
    detail = { ui, heroId, order: order || sortedHeroes().map(h => h.id), tab };
    ['Button_all', 'Button_skin_btn', 'Button_follow', 'Panel_hero_unique', 'Image_all_show', 'Panel_rare_effect',
        'Button_rebirth', 'Button_soul', 'Button_aidproject', 'Text_no_up', 'Panel_resonance', 'Panel_resonance_hero',
        'Panel_resonance_equip', 'Panel_next_btn', 'Panel_card', 'Panel_stand', 'Panel_force', 'Panel_aid',
        'Image_culture_attribute', 'Text_cul_attribute_des', 'Image_aptitude', 'Text_aptitude_des', 'Image_next_puls_bg',
        'Button_culture_mark', 'Button_gift_mark', 'Image_lv_max'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.all('Button_left').forEach(b => ui.click(b, () => step(-1)));
    ui.all('Button_right').forEach(b => ui.click(b, () => step(1)));
    TABS.forEach(t => ui.click(t.btn, () => { detail.tab = t.key; renderDetail(); }));
    const onState = () => { if (detail && detail.ui === ui) renderDetail(); };
    document.addEventListener('classic:state', onState);
    const close0 = ui.close;
    ui.close = () => { document.removeEventListener('classic:state', onState); close0(); };
    renderDetail();
}

function step(d) {
    const ids = detail.order;
    const i = ids.indexOf(detail.heroId);
    detail.heroId = ids[(i + d + ids.length) % ids.length];
    renderDetail();
}

const PANELS = { culture: 'Panel_use_1', equip: 'Panel_use_2', gift: 'Panel_use_3', star: 'Panel_use_4', treasure: 'Panel_treasure', next: 'Panel_next' };
const BOTTOM = {
    culture: ['Panel_money', 'Button_lv_up'],
    equip: ['Button_equip_up'],
    gift: ['Button_previewing', 'Button_skillshop'],
    star: [],
    treasure: [],
    next: [],
};
const ALL_BOTTOM = ['Panel_money', 'Button_lv_up', 'Button_equip_up', 'Button_previewing', 'Button_skillshop', 'Panel_star_money',
    'Button_star_lv_up', 'Button_star_lv_cost', 'Button_goto_star', 'Image_level_over', 'Button_tre_list', 'Button_tre_get', 'Button_tre_shop'];

function renderDetail() {
    if (!detail) return;
    const { ui } = detail;
    const h = findHero(detail.heroId);
    if (!h) { ui.close(); return; }
    // phần chung
    setBg(ui.el('Image_draw'), heroDrawUrl(h));
    ui.text('Text_heroname', h.name);
    setBg(ui.el('Image_camp'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    ui.hide('Panel_main_star_high');
    setStars(ui, ui.el('Panel_main_star'), h.stars);
    // trang chưa làm → báo
    if (['star', 'treasure', 'next'].includes(detail.tab)) {
        showToast({ star: 'Thức tỉnh / thăng sao', treasure: 'Bảo Khí', next: 'Giải phóng' }[detail.tab] + ' gốc sẽ làm ở bước sau.');
        detail.tab = 'culture';
    }
    TABS.forEach(t => { const b = ui.el(t.btn); if (b) b.classList.toggle('hv-tab-on', t.key === detail.tab); });
    Object.entries(PANELS).forEach(([k, p]) => ui.all(p).forEach(e => ui.show(e, k === detail.tab)));
    ALL_BOTTOM.forEach(n => ui.all(n).forEach(e => ui.show(e, (BOTTOM[detail.tab] || []).includes(n))));
    if (detail.tab === 'culture') renderCulture(ui, h);
    if (detail.tab === 'equip') renderEquip(ui, h);
    if (detail.tab === 'gift') renderGift(ui, h);
}

// ------------------------------------------------------------------ Dưỡng
function renderCulture(ui, h) {
    const st = h.stats || {};
    ui.text('Text_culture_power', fmt(st.combatPower));
    ui.text('Text_culture_level', `Cấp: ${h.level}/${h.maxLevelForTier}`);
    ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', fmt(st.hp));
    ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', fmt(st.atk));
    ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', fmt(st.def));
    ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', fmt(st.spd));
    ui.text('Text_advanced_des', 'Bậc:');
    for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= (h.tier || 0) - 1);
    // kỹ năng: đánh thường, kỹ năng, tuyệt kỹ, nội tại (icon gốc của tướng được ghép)
    const skills = [
        [h.normalSkillName, 'Đánh thường'],
        [h.activeSkill1?.name, h.activeSkill1?.description],
        [h.ultimateSkill?.name, h.ultimateSkill?.description],
        [h.passiveName, h.passiveDesc],
    ];
    skills.forEach(([name, desc], i) => {
        const box = ui.el(`Image_skill_bg_${i + 1}`);
        if (!box) return;
        box.style.backgroundImage = `url('${qualityFrame(i === 2 ? 5 : 3)}')`;
        setBg(box.querySelector('[data-n="Image_skill_icon"]'), skillIconUrl(h, i + 1));
        const lv = box.querySelector('[data-n="Text_skill_lv"]');
        if (lv) lv.textContent = String(h.skillLevel || 1);
        box.title = `${name || ''}${desc ? ' — ' + desc : ''}`;
        box.style.pointerEvents = 'auto';
        box.onclick = (ev) => { ev.stopPropagation(); showToast(`${name || ''}: ${desc || ''}`); };
    });
    // chi phí lên cấp
    const p = state.data?.profile || {};
    const icE = ui.el('Image_heroexp'); if (icE) { icE.style.backgroundImage = ''; icE.innerHTML = packIcon('cur:EXP', 60) || ''; }
    const icG = ui.el('Image_coins'); if (icG) { icG.style.backgroundImage = ''; icG.innerHTML = packIcon('cur:GOLD', 60) || ''; }
    const needBreak = h.level >= h.maxLevelForTier;
    if (needBreak) {
        ui.text('Text_heroexp_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(h.breakthroughStoneCost)}`);
        if (icE) icE.innerHTML = packIcon('cur:STONES', 60) || '';
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.breakthroughGoldCost)}`);
        ui.text('Text_lv_up', 'Đột phá');
    } else {
        ui.text('Text_heroexp_num', `${fmtCompact(p.heroExp)}/${fmtCompact(h.nextLevelExpCost)}`);
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.nextLevelGoldCost)}`);
        ui.text('Text_lv_up', 'Lên cấp');
    }
    ui.click('Button_lv_up', () => withActionLock(async () => {
        try {
            if (needBreak) await GameApi.breakthroughHero(h.id);
            else await GameApi.levelUpHero(h.id, 1);
            await refreshState();
        } catch (e) {
            showToast(e.message || 'Không thực hiện được', true);
        }
    }));
}

// ------------------------------------------------------------------ Trang Bị + Ấn Ký
const equipCell = (eq) => itemCell({
    iconHtml: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 100),
    quality: EQUIP_QUALITY[eq.grade] || 0,
    lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
});
const equipScore = (eq) => Math.round((eq.hpBonus || 0) / 5 + (eq.atkBonus || 0) * 2 + (eq.defBonus || 0) * 2 + (eq.spdBonus || 0) * 4 + (eq.critBonus || 0) * 2000);

function renderEquip(ui, h) {
    const mine = (state.data?.equipments || []).filter(e => e.equippedHeroId === h.id);
    const free = (state.data?.equipments || []).filter(e => !e.equippedHeroId);
    EQUIP_SLOTS.forEach((slot, i) => {
        const p = ui.el(`Panel_equip_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Panel_equ_star', 'Image_equ_icon'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const eq = mine.find(e => e.slotType === slot);
        const holder = q('Panel_item');
        const add = q('Button_equ_add');
        if (eq) {
            mountItem(holder, equipCell(eq));
            if (holder) holder.style.transform = 'scale(.87)';
            if (add) { add.style.opacity = '0'; }
        } else {
            if (holder) holder.innerHTML = '';
            if (add) add.style.opacity = '1';
            // còn trang bị trống cùng loại → chấm đỏ
            if (add) add.style.filter = free.some(e => e.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
        }
        if (add) add.onclick = (ev) => { ev.stopPropagation(); openEquipSelect(h, slot); };
    });
    // Ấn Ký: Panel_equip_sp_1/2
    (h.sigils || []).forEach((sl, i) => {
        const p = ui.el(`Panel_equip_sp_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Image_sp_icon', 'Text_sp_lv'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_sp_mask');
        if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const open = q('Text_sp_open');
        if (open) open.textContent = `${sl.requiredStars}★ mở`;
        const btn = q('Button_sp_add');
        let cellHost = p.querySelector('.hv-sp-cell');
        if (!cellHost) { cellHost = document.createElement('div'); cellHost.className = 'hvu hv-sp-cell'; cellHost.style.cssText = 'left:-7px;bottom:-7px;width:110px;height:110px;transform:scale(.87)'; p.insertBefore(cellHost, btn); }
        cellHost.innerHTML = '';
        if (sl.equipped && sl.sigil) {
            const c = itemCell({ iconHtml: renderSigilIcon(sl.sigil.sigilType, sl.sigil.grade, 100), quality: sigilQuality(sl.sigil.grade) });
            c.style.left = '0px'; c.style.top = '0px';
            cellHost.appendChild(c);
            if (btn) btn.style.opacity = '0';
        } else if (btn) {
            btn.style.opacity = '1';
        }
        if (btn) {
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) { showToast(`Ấn Ký ${i + 1} mở ở ${sl.requiredStars}★`); return; }
                if (sl.equipped && sl.sigil) openHvbvRuneTips(sl.sigil.id, { hero: h, slotIndex: sl.slotIndex });
                else openHvbvRuneList(h, sl.slotIndex, {});
            };
        }
    });
    ui.text('Text_equip_up', 'Mặc nhanh');
    ui.click('Button_equip_up', () => quickEquip(h));
}

/** Mặc nhanh: mỗi ô chọn trang bị trống điểm cao nhất nếu hơn món đang mặc. */
async function quickEquip(h) {
    await withActionLock(async () => {
        const all = state.data?.equipments || [];
        let n = 0;
        try {
            for (const slot of EQUIP_SLOTS) {
                const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
                const best = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => equipScore(b) - equipScore(a))[0];
                if (best && (!cur || equipScore(best) > equipScore(cur))) { await GameApi.equipGear(best.id, h.id); n++; }
            }
            await refreshState();
            showToast(n ? `Đã mặc ${n} trang bị` : 'Không có trang bị tốt hơn');
        } catch (e) {
            showToast(e.message || 'Không mặc được', true);
            await refreshState();
        }
    });
}

function equipAttrs(eq) {
    return [
        ['HP', eq.hpBonus, 'icon_uiattribute_attribute_1.png'],
        ['Công', eq.atkBonus, 'icon_uiattribute_attribute_2.png'],
        ['Thủ', eq.defBonus, 'icon_uiattribute_attribute_3.png'],
        ['Tốc', eq.spdBonus, 'icon_uiattribute_attribute_4.png'],
        ['Bạo kích', eq.critBonus ? `${Math.round(eq.critBonus * 1000) / 10}%` : 0, 'icon_uiattribute_attribute_5.png'],
    ].filter(([, v]) => v);
}

async function openEquipSelect(h, slot) {
    const ui = await openHvbvScreen('UIMyHeroEquip');
    const tpl = ui.el('Panel_equip');
    const attrTpl = ui.el('Panel_attr');
    const fill = (row, eq, worn) => {
        const r = (n) => row.querySelector(`[data-n="${n}"]`);
        mountItem(r('Panel_equip_item'), equipCell(eq));
        const name = r('Text_equip_name');
        if (name) {
            name.textContent = `${eq.slotName} ${eq.gradeName}${eq.enhanceLevel ? ' +' + eq.enhanceLevel : ''}`;
            name.style.color = eq.gradeColor || '#fff';
            row.title = `${eq.setName} • ${eq.slotName} [${eq.gradeName}]`;
        }
        const sc = r('Text_score'); if (sc) sc.textContent = `Điểm: ${fmt(equipScore(eq))}`;
        const al = r('ListView_attrs');
        if (al && attrTpl) {
            al.innerHTML = '';
            equipAttrs(eq).forEach(([k, v, ic]) => {
                const a = attrTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_attribute"]'); if (img) img.style.backgroundImage = `url('${uiTex(ic)}')`;
                const t = a.querySelector('[data-n="Text_attribute"]'); if (t) t.textContent = `${k}: +${typeof v === 'number' ? fmt(v) : v}`;
                al.appendChild(a);
            });
        }
        const on = r('Button_puton'); const off = r('Button_putoff');
        const tOn = r('Text_puton'); if (tOn) tOn.textContent = 'Mặc';
        const tOff = r('Text_putoff'); if (tOff) tOff.textContent = 'Tháo';
        if (on) on.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        const act = (fn) => (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try { await fn(); ui.close(); await refreshState(); } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
            });
        };
        if (on) on.onclick = act(() => GameApi.equipGear(eq.id, h.id));
        if (off) off.onclick = act(() => GameApi.unequipGear(eq.id));
    };
    const all = state.data?.equipments || [];
    const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (cur && tpl) {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '0px'; row.style.bottom = '0px';
            fill(row, cur, true);
            nowBox.appendChild(row);
        }
    }
    const list = ui.el('ListView_equip');
    const cands = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => equipScore(b) - equipScore(a));
    if (list && tpl) {
        list.innerHTML = '';
        if (cur) { list.style.height = '520px'; }
        cands.forEach(eq => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.marginBottom = '8px';
            fill(row, eq, false);
            list.appendChild(row);
        });
    }
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');
    ui.show('Image_no_list', !cands.length);
    ui.text('Text_no_list_des', 'Túi không có trang bị loại này');
    ui.hide('Text_title');
}

// ------------------------------------------------------------------ Thiên Phú
function renderGift(ui, h) {
    (h.talents || []).forEach((sl, i) => {
        const p = ui.el(`Panel_gift_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_gift_mask'); if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const icon = q('Image_gift_icon');
        const bg = q('Image_gift_bg');
        const lv = q('Text_gift_lv');
        const name = q('Text_gift_name_des');
        const add = q('Button_gift_add');
        if (sl.equipped) {
            setBg(icon, talentSkillIconUrl(sl.talentCode, sl.grade));
            if (icon) icon.classList.remove('hvu-hide');
            setBg(bg, qualityFrame(talentQuality(sl.grade)));
            if (lv) { lv.textContent = String(sl.grade); lv.classList.remove('hvu-hide'); }
            if (name) name.textContent = sl.name;
            if (add) add.style.opacity = '0';
        } else {
            if (icon) icon.classList.add('hvu-hide');
            setBg(bg, qualityFrame(0));
            if (lv) lv.classList.add('hvu-hide');
            if (name) name.textContent = sl.unlocked ? 'Lĩnh hội' : `${sl.requiredStars}★ mở`;
            if (add) add.style.opacity = sl.unlocked ? '1' : '0';
        }
        const tap = (ev) => {
            ev.stopPropagation();
            if (!sl.unlocked) { showToast(`Thiên Phú ${i + 1} mở ở ${sl.requiredStars}★`); return; }
            if (sl.equipped) openHvbvTalentSkillUp(h, sl, {});
            else openHvbvLearnTalent(h, sl.slotIndex);
        };
        if (add) { add.onclick = tap; add.style.pointerEvents = 'auto'; }
        p.style.pointerEvents = 'auto';
        p.onclick = tap;
    });
    ui.text('Text_previewing', 'Đồ giám');
    ui.text('Text_skillshop', 'Tiệm kỹ năng');
    ui.click('Button_previewing', () => showToast('Đồ giám Thiên Phú gốc sẽ làm ở bước sau.'));
    ui.click('Button_skillshop', async () => {
        const { openHvbvSkillShop } = await import('./bag.js');
        openHvbvSkillShop(() => refreshState());
    });
}
