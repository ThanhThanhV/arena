// Classic — Chi tiết tướng của người chơi khác (UISpaceHeroMessage.csb / UISpaceHeroMessage.lua), mở từ "Chi tiết người chơi".
// Dữ liệu: GET /api/original/players/{playerId}/heroes/{instanceId}. Chỉ xem, không thao tác.

import { itemCell, mountItem, openHvbvScreen, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { showToast } from '../core/state.js';
import { openInfoTips } from './itemtips.js';
import { openNativeAttributePopup, openNativeSkillTips } from './original-hero-popups.js';
import { openOriginalEquipTipsPopup, origEquipCell, relicCell, runeCell } from './original-hero-tabs.js';
import { talentQuality, talentSkillIconUrl } from './talent.js';

const ICON = '/classic-game/res/icon/';
const TYPE_TEX = { 1: 'common_28.png', 2: 'common_29.png', 3: 'common_30.png', 4: 'common_31.png' };
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const RELIC_SLOTS = ['CROWN', 'PENDANT', 'TOME', 'CHALICE'];
const itemIcon = (id) => `${ICON}Item/item_${id}.png`;
const child = (root, name) => root?.querySelector(`[data-n="${name}"]`);
const toggle = (el, on) => el?.classList.toggle('hvu-hide', !on);
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : 'none'; };
const attrText = (list) => (list || []).map(a => `${a.name} +${a.percent ? `${(a.value / 100).toFixed(1).replace(/\.0$/, '')}%` : Number(a.value).toLocaleString('vi-VN')}`).join(' • ');

function onTap(el, fn) {
    if (!el) return;
    el.classList.add('hvu-clickable');
    Object.assign(el.style, { pointerEvents: 'auto', cursor: 'pointer' });
    el.onclick = (ev) => { ev.stopPropagation(); fn(); };
}

function starRow(count) {
    const row = document.createElement('div');
    row.style.cssText = 'position:absolute;left:0;right:0;bottom:3px;display:flex;justify-content:center;pointer-events:none;z-index:4';
    for (let i = 0; i < Math.min(7, count); i++) {
        const s = document.createElement('i');
        s.style.cssText = `width:24px;height:24px;margin:0 -3px;background:url('${uiTex('star_1.png')}') center/100% 100% no-repeat`;
        row.appendChild(s);
    }
    return row;
}

export async function openPlayerHero(playerId, instanceId) {
    let h;
    try {
        h = await GameApi.getPlayerHeroView(playerId, instanceId);
    } catch (e) {
        showToast(e?.message || 'Không tải được chi tiết tướng này.', true);
        return null;
    }
    let fx = null;
    const ui = await openHvbvScreen('UISpaceHeroMessage', { touchClose: true, onClose: () => fx?.dispose() });
    ['Image_Sure_Gg_0', 'Image_frame', 'Image_icon', 'Panel_102', 'Text_advanced_des', 'Button_comment', 'Panel_1',
        'Panel_main_star_high', 'Panel_skill', 'Panel_line', 'Text_aptitude_des', 'Text_aptitude_num'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    // Khuôn của danh sách nằm ngoài màn hình: lấy bản sao xong thì ẩn
    const templates = ['Panel_equip', 'Panel_skill_1', 'Panel_treasure', 'Panel_aid'];
    const sections = Object.fromEntries(templates.map(n => [n, ui.clone(n)]));
    templates.forEach(n => ui.hide(n));

    // ---- khung trên
    ui.el('Panel_hero_bg').style.overflow = 'hidden'; // tranh cao 1088, khung chỉ lộ 350
    setBg(child(ui.el('Panel_hero_bg'), 'Image_3'), `${ICON}HeroDraw/herodraw_${h.modelId}.png`);
    ui.text('Text_hero_name', h.name);
    ui.img('Image_culture_attribute', uiTex(TYPE_TEX[h.heroType] || TYPE_TEX[2]));
    ui.img('Image_att', uiTex(RACE_TEX[h.race] || RACE_TEX[1]));
    ui.text('Text_level_num', String(h.level));
    ui.show('Image_follow_level', h.followerRank > 0); // hạng 1..10 của bảng Xếp hạng Grand
    if (h.followerRank > 0) ui.text('Text_follow_level_num', `Grand No.${h.followerRank}`); // TAB_Describe[4339]
    for (let i = 1; i <= 6; i++) {
        ui.show(`Image_step_bg_${i}`, i <= h.maxBreakthrough);
        ui.show(`Image_step_${i}`, i <= h.maxBreakthrough && i <= h.breakthrough);
    }
    const s = h.stats || {};
    ui.text('Text_culture_power', String(Math.round(s.combatPower || 0)));
    [[2, 'HP', s.hp], [3, 'Công', s.atk], [4, 'Thủ', s.def], [5, 'Tốc Độ', s.spd]].forEach(([i, name, val]) => {
        const p = ui.el(`Panel_att_${i}`);
        const nameEl = child(p, 'Text_att_name');
        if (nameEl) { nameEl.textContent = name; nameEl.style.whiteSpace = 'nowrap'; }
        const numEl = child(p, 'Text_att_num');
        if (numEl) numEl.textContent = String(Math.round(val || 0));
    });
    ui.click('Button_culture_mark', () => openNativeAttributePopup({ name: h.name }, {
        computedStats: s,
    }));

    for (let i = 1; i <= 4; i++) {
        const box = child(ui.el('Panel_skill_show'), `Image_skill_bg_${i}`);
        const k = h.skills[i - 1];
        toggle(box, Boolean(k));
        if (!k) continue;
        setBg(box, qualityFrame(k.quality));
        setBg(child(box, 'Image_skill_icon'), `${ICON}Skill/skill_${k.icon}.png`);
        child(box, 'Text_skill_lv').textContent = String(k.level);
        box.style.filter = k.unlocked ? '' : 'grayscale(1)';
        box.title = k.name;
        onTap(box, () => openNativeSkillTips(k, k.level));
    }

    // Vũ Khí Độc Quyền (drawEeleExclusive)
    const ex = h.exclusive;
    ui.show('Panel_hero_unique', Boolean(ex));
    if (ex) {
        ui.img('Image_unique_item', `${ICON}UIHeroUnique/herounique_r_${ex.icon}.png`);
        ui.el('Image_unique_item').style.filter = ex.active ? '' : 'grayscale(1)';
        ['Image_unique_lock_bg', 'Image_unique_lock'].forEach(n => ui.show(n, !ex.active));
        ui.show('Image_unique_level', ex.active);
        ui.show('Image_unique_class', ex.active && ex.grade > 0);
        ui.text('Text_unique_num', `Lv ${ex.level}`);
        ui.text('Text_class_num', String(ex.grade));
        if (ex.active) {
            fx = createUiSpineOverlay(ui.el('Panel_action'), 2);
            ui.el('Panel_hero_unique').style.zIndex = '3';
            fx?.play(212, 599.6, 1048.4, { anim: 'animation_1', loop: true, scale: 0.6, z: 1 });
        }
        onTap(ui.el('Panel_hero_unique'), () => openInfoTips({
            cell: itemCell({ icon: `${ICON}UIHeroUnique/herounique_r_${ex.icon}.png`, quality: ex.quality }), name: ex.name,
            sub: ex.active ? `Lv.${ex.level} • Bậc ${ex.grade}` : 'Chưa kích hoạt',
            blocks: [['Thuộc tính:', attrText(ex.attributes)], ['Mô tả:', ex.description]],
        }));
    }
    const stand = h.stand;
    ui.show('Panel_stand', Boolean(stand));
    if (stand) {
        ['Panel_item', 'Image_stand_icon', 'Image_stand_mask'].forEach(n => toggle(child(ui.el('Panel_stand'), n), false));
        ui.img('Button_stand_add', itemIcon(stand.icon));
        onTap(ui.el('Panel_stand'), () => openInfoTips({
            cell: itemCell({ icon: itemIcon(stand.icon), quality: 5 }), name: stand.name, sub: `Lv.${stand.level} • Bậc ${stand.grade}`,
        }));
    }

    // ---- Trang bị, Ấn Ký, Totem, Máy Dẫn Lực
    const eqRoot = sections.Panel_equip.root;
    const fill = (panel, addName, cell, tap) => {
        toggle(child(panel, addName), !cell);
        const holder = child(panel, 'Panel_item');
        if (cell) mountItem(holder, cell);
        if (tap) onTap(panel, tap);
    };
    for (let i = 0; i < 4; i++) {
        const panel = child(eqRoot, `Panel_equip_${i + 1}`);
        const slot = h.equips[i];
        const eq = slot?.equipped;
        const cell = eq ? origEquipCell(eq) : null;
        if (cell) {
            cell.appendChild(starRow(eq.star));
            if (Number(h.soulLevels?.[i] ?? -1) >= 0) {
                const tag = document.createElement('div');
                tag.className = 'hvu hvu-text';
                tag.textContent = `Phụ Linh cấp ${h.soulLevels[i]}`;
// Item.csb Image_soul_bg: nền 91×36, chữ 18 viền nâu, dài hơn nền thì tràn đều hai bên
                tag.style.cssText = 'left:-1px;bottom:73.4px;width:91px;height:36px;justify-content:center;font-size:18px;white-space:nowrap;color:#fff;z-index:5;'
                    + `text-shadow:-2px 0 #77380e,2px 0 #77380e,0 -2px #77380e,0 2px #77380e;background:url('${uiTex('common_277.png')}') center/100% 100% no-repeat`;
                cell.appendChild(tag);
            }
            panel.title = eq.name;
        }
        fill(panel, 'Button_equ_add', cell, eq && (() => openOriginalEquipTipsPopup(null, slot, h.equipSuites || [], null)));
    }
    for (let i = 0; i < 2; i++) {
        const panel = child(eqRoot, `Panel_equip_sp_${i + 1}`);
        const rune = h.runes[i]?.equipped;
        toggle(child(panel, 'Image_sp_icon'), false);
        fill(panel, 'Button_sp_add', rune ? runeCell(rune) : null, rune && (() => openInfoTips({
            cell: runeCell(rune), name: `${rune.typeName} ${rune.gradeName}`, sub: rune.refineLevel > 0 ? `Tinh luyện +${rune.refineLevel}` : '',
            blocks: [['Thuộc tính:', (rune.statLines || []).map(l => `${l.label} ${l.value}`).join(' • ')],
                [rune.skill1Name, rune.skill1Desc], [rune.skill2Name, rune.skill2Desc]],
        })));
    }
    const totem = h.totem;
    const cardPanel = child(eqRoot, 'Panel_card_1');
    toggle(child(cardPanel, 'Image_level_bg'), Boolean(totem));
    if (totem) {
        child(cardPanel, 'Text_level').textContent = `Lv ${totem.level}`;
        child(cardPanel, 'Image_level_bg').style.zIndex = '3';
    }
    const totemCell = () => itemCell({ icon: itemIcon(totem.icon), quality: Math.max(3, Math.min(6, totem.quality || 3)) });
    fill(cardPanel, 'Button_equ_add', totem ? totemCell() : null, totem && (() => openInfoTips({
        cell: totemCell(), name: totem.name, sub: `Lv.${totem.level} • Bậc ${totem.grade}`,
        blocks: [['Thuộc tính:', attrText(totem.attributes)], ['Mô tả:', totem.description]],
    })));
    const orb = h.orbment;
    const orbPanel = child(eqRoot, 'Panel_unique_1');
    ['Image_level_bg', 'Image_4', 'Panel_force_star'].forEach(n => toggle(child(orbPanel, n), false));
    const orbCell = () => { const c = itemCell({ icon: itemIcon(orb.icon), quality: 5 }); c.appendChild(starRow(orb.star)); return c; };
    fill(orbPanel, 'Button_equ_add', orb ? orbCell() : null, orb && (() => openInfoTips({
        cell: orbCell(), name: orb.name, sub: `${orb.star}/${orb.maxStar} sao`, blocks: [['Thuộc tính:', attrText(orb.attributes)]],
    })));

    // ---- Thiên Phú / Hoàn thiện: 3 ô kỹ năng cùng kiểu
    const fillSkills = (root, prefix, list, iconOf, qualityOf, levelOf, tap) => {
        for (let i = 0; i < 3; i++) {
            const box = child(root, `Image_${prefix}_bg_${i + 1}`);
            const it = list[i];
            toggle(child(box, 'Image_frame'), false);
            toggle(child(box, `Button_${prefix}`), !it);
            toggle(child(box, `Image_${prefix}_icon`), Boolean(it));
            setBg(box, qualityFrame(it ? qualityOf(it) : 0));
            const lv = child(box, `Text_${prefix}_lv`);
            if (lv) lv.textContent = it ? levelOf(it) : '';
            if (!it) continue;
            setBg(child(box, `Image_${prefix}_icon`), iconOf(it));
            box.title = it.name;
            onTap(box, () => tap(it));
        }
    };
    const talentRoot = sections.Panel_skill_1.root;
    const hasTalent = h.talents.some(Boolean);
    toggle(child(talentRoot, 'Text_296'), !hasTalent);
    if (hasTalent) {
        fillSkills(talentRoot, 'gifskill', h.talents, t => talentSkillIconUrl(t.code, t.grade), t => talentQuality(t.grade), t => String(t.grade),
            t => openNativeSkillTips({ name: t.name, description: t.description, type: 3, iconUrl: talentSkillIconUrl(t.code, t.grade) }, t.grade));
    } else {
        [1, 2, 3].forEach(i => toggle(child(talentRoot, `Image_gifskill_bg_${i}`), false));
    }

    // ---- Bảo Khí và Hoàn thiện chỉ có từ 6★ (hoặc đã mặc Bảo Khí)
    const shown = [eqRoot, talentRoot];
    if (h.stars >= 6 || h.relics.length) {
        const tre = sections.Panel_treasure.root;
        toggle(child(tre, 'Panel_suit_tips'), false);
        const tip = child(tre, 'Text_nothing');
        if (tip && h.relicBonuses.length) {
            Object.assign(tip.style, { width: '440px', left: '160px', justifyContent: 'flex-start', whiteSpace: 'nowrap', overflow: 'hidden', fontSize: '16px' });
            tip.textContent = h.relicBonuses.map(b => b.split(':')[0]).join(' • ');
            tip.title = h.relicBonuses.join('\n');
        }
        RELIC_SLOTS.forEach((slotType, i) => {
            const r = h.relics.find(x => x.slotType === slotType);
            const box = child(tre, `Image_equ_${i + 1}`);
            if (!r || !box) return;
            toggle(child(box, `Button_equ_${i + 1}`), false);
            const cell = relicCell(r);
            Object.assign(cell.style, { position: 'absolute', left: '0', top: '0' });
            box.appendChild(cell);
            box.title = r.originalName || r.setName;
            onTap(box, () => openInfoTips({
                cell: relicCell(r), name: r.originalName || `${r.setName} • ${r.slotName}`, sub: `${r.gradeName} • ${r.stars} sao`,
                blocks: [['Cơ bản:', r.baseStatText], ['Phụ:', r.subStatText], ['Bộ:', h.relicBonuses.join('\n')]],
            }));
        });
        const aid = sections.Panel_aid.root;
        fillSkills(aid, 'aid', h.aidSkills, k => `${ICON}Skill/skill_${k.icon}.png`, () => 0, () => '',
            k => openNativeSkillTips({ name: k.name, description: k.description, type: 3, iconUrl: `${ICON}Skill/skill_${k.icon}.png` }, 1));
        shown.push(tre, aid);
    }
    const list = ui.el('ListView_1');
    if (list) {
        list.innerHTML = '';
        Object.assign(list.style, { display: 'flex', flexDirection: 'column', flexWrap: 'nowrap', gap: '0', overflowX: 'hidden', overflowY: 'auto', pointerEvents: 'auto' });
        shown.forEach((el) => {
            el.classList.remove('hvu-hide');
            Object.assign(el.style, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', transform: 'none' });
            list.appendChild(el);
        });
    }
    return ui;
}
