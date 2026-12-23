// Classic — Kế Hoạch Hoàn Thiện Nhân Loại (TAB_AidProject), dựng đúng bố cục CSB gốc:
//  - UIAidProject        màn chính: Kế hoạch / Cây Sự Sống / Cây Tà Ác
//  - UIAidProjectSkill   chọn 1 kỹ năng cho mỗi nhóm
//  - UIAidProjectWin     kích hoạt nút thường (tăng trưởng)
//  - UIAidProjectSuccess đủ một chặng (nhận nhóm kỹ năng)
//  - drawGiftAid         cột "Hoàn thiện +N" ở trang Thiên Phú (UIMyHero.lua:3364)

import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, setOriginalStars, uiTex, wrapUi } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { openNativeFodderPicker } from './original-hero-popups.js';

const ICON = '/classic-game/res/icon/';
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
// TAB_Describe 3304..3307 (thuộc tính 22..25) và 3315..3318
const GROWTH = {
    22: { name: 'HP', base: 'HP cơ bản', grow: 'Tăng trưởng HP' },
    23: { name: 'Tấn công', base: 'Tấn công cơ bản', grow: 'Tăng trưởng tấn công' },
    24: { name: 'Phòng thủ', base: 'Phòng thủ cơ bản', grow: 'Tăng trưởng phòng thủ' },
    25: { name: 'Tốc độ', base: 'Tốc độ cơ bản', grow: 'Tăng trưởng tốc độ' },
};
// TAB_Describe[3324]
const RULE_3324 = [{
    heading: 'Kế hoạch hoàn thiện nhân loại',
    lines: [
        '1. Anh hùng đạt 13 sao mở kế hoạch hoàn thiện nhân loại.',
        '2. Thông qua kế hoạch này anh hùng sẽ nâng cao tăng trưởng 4 thuộc tính lớn là HP, tấn công, phòng thủ, tốc độ, còn nhận được kỹ năng hoàn thiện mới.',
        '3. Khi tăng trưởng được nâng cao, thuộc tính cơ bản tương ứng của anh hùng sẽ nâng cao; thuộc tính cơ bản không tương đương với thuộc tính cuối cùng, nó còn có thể tăng thêm nhờ Buff như tăng sao, Ấn Ký.',
        '4. Khi 13 sao có thể tiến hành hoàn thiện ở Cây Sự Sống, mỗi lần tỉ lệ đồng bộ đạt 100%, cấp hoàn thiện tăng, anh hùng nhận thêm 3 kỹ năng hoàn thiện, bạn chọn 1 kỹ năng để sử dụng.',
        '5. Khi anh hùng tiến vào cảnh giới Linh Nhật, có thể tiến hành hoàn thiện cho Cây Tà Ác; số kỹ năng dùng được không đổi nhưng mỗi nhóm có thêm 1 kỹ năng để chọn.',
        '6. Tất cả tiêu hao dưỡng của kế hoạch này được hoàn trả toàn bộ khi anh hùng được chuyển đổi, hủy hiệp ước, điều trả...',
    ],
}];

const skillNodes = (aid) => (aid.allNodes || []).filter(n => (n.skills || []).length).sort((a, b) => a.starId - b.starId);
const roundOf = (aid) => Number(aid.round || 0);
/** isChangePageType: đã xong Cây Sự Sống và đủ sao mở Cây Tà Ác (TAB_GlobleValue 10388). */
const onEvilTree = (data) => data.aidProject.currentStarId >= 14 && data.heroStars >= Number(data.aidProject.evilUnlockStar || 23);
const rich = (color, text) => `#C(${color})${text}`;

function skillCell(skill, { level = 0, dim = false } = {}) {
    const cell = itemCell({ icon: `${ICON}Skill/skill_${skill.icon}.png`, quality: 4, lv: level || undefined });
    if (dim) {
        const mask = document.createElement('div');
        mask.style.cssText = `position:absolute;inset:0;background:url('${uiTex('common_38.png')}') center/100% 100% no-repeat;pointer-events:none`;
        const lock = document.createElement('div');
        lock.style.cssText = `position:absolute;left:36px;top:37px;width:37px;height:36px;background:url('${uiTex('common_194.png')}') center/100% 100% no-repeat`;
        mask.appendChild(lock);
        cell.appendChild(mask);
    }
    cell.title = `${skill.name} — ${skill.desc}`;
    return cell;
}

function mountSkill(panel, skill, opts) {
    if (!panel) return;
    [...panel.children].forEach(c => { if (c.dataset.n !== 'Image_new') c.remove(); });
    if (!skill) return;
    panel.insertBefore(skillCell(skill, opts), panel.firstChild);
    panel.style.pointerEvents = 'auto';
    panel.style.cursor = 'pointer';
    panel.onclick = (ev) => {
        ev.stopPropagation();
        openRuleModal({ title: skill.name, sections: [{ heading: skill.name, lines: [skill.desc] }] });
    };
}

/** Đặt Panel_action về vị trí cuối của windows_action (y = 0). */
function settle(ui) {
    const act = ui.el('Panel_action');
    if (act) act.style.bottom = '0px';
}

async function playHeroModel(fx, modelId, x, y, z = 6) {
    if (!fx || !modelId) return;
    try {
        const data = await fx.stage.loadData(`sanim_${modelId}`);
        if (fx.stage.running) fx.stage.addEffect(data, 'holdon', x, y, { loop: true, scale: 0.5, z });
    } catch { /* tướng không có Spine thì bỏ qua */ }
}

const wingFx = (round) => ({ id: round > 3 ? 246 : 187, level: round > 3 ? round - 3 : round });

// ===================================================================== UIMyHero:drawGiftAid
export function drawGiftAid(ui, instanceId, data, ctx = {}) {
    const aid = data.aidProject;
    const nodes = skillNodes(aid);
    const slots = nodes.filter(n => n.unlocked).slice(0, 3);
    nodes.filter(n => n.unlocked).forEach((n, i) => { if (i >= 3 && n.skills.some(s => s.selected)) slots[i - 3] = n; });
    ui.text('Text_aid_level', `Hoàn thiện +${roundOf(aid)}`); // TAB_Describe[3298]
    for (let i = 0; i < 3; i++) {
        const p = ui.el(`Panel_aid_${i + 1}`);
        if (!p) continue;
        const q = (n) => p.querySelector(`[data-n="${n}"]`);
        const toggle = (n, on) => q(n)?.classList.toggle('hvu-hide', !on);
        const node = slots[i];
        const picked = node?.skills.find(s => s.selected);
        toggle('Image_aid_icon', Boolean(picked));
        toggle('Text_choose', Boolean(node) && !picked);
        toggle('Image_aid_mask', !node);
        toggle('Image_aid_name_bg', !node);
        const des = q('Text_aid_name_des');
        if (des) des.textContent = `Mở khóa +${nodes[i]?.round ?? i + 1}`; // TAB_Describe[3311]
        if (picked) q('Image_aid_icon').style.backgroundImage = `url('${ICON}Skill/skill_${picked.icon}.png')`;
        p.title = picked ? `${picked.name} — ${picked.desc}` : '';
        p.classList.add('hv-click');
        p.style.pointerEvents = 'auto';
        p.onclick = (ev) => {
            ev.stopPropagation();
            if (node) openAidSkill(instanceId, i, ctx).catch(e => showToast(e.message, true));
            else showToast(`Kế hoạch hoàn thiện nhân loại cần đạt +${nodes[i]?.round ?? i + 1}`); // TAB_Describe[3313]
        };
    }
}

// ===================================================================== UIAidProject
export async function openAidProject(instanceId, ctx = {}) {
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    const ui = await openHvbvScreen('UIAidProject', { touchClose: true, onClose: () => fx?.dispose() });
    const fx = createUiSpineOverlay(ui.root, 18);
    const heroLayout = await loadLayout('ItemHero').catch(() => null);
    settle(ui);
    const plan = wrapUi(ui.el('Panel_aid_project'));
    const trees = { life: wrapUi(ui.el('Panel_life_tree')), hell: wrapUi(ui.el('Panel_hell_tree')) };
    const TREE_BASE = { life: ['ui_aidproject_48.png', 'ui_aidproject_46.png', 'ui_aidproject_47.png'], hell: ['ui_aidproject_53.png', 'ui_aidproject_52.png', 'ui_aidproject_54.png'] };
    const PLAY_INDEX = [1, 2, 3, 4, 5, 1, 6, 7, 8, 5, 1, 9, 10, 5];
    let tab = 'plan';
    let picked = new Set();
    const homeX = Object.fromEntries(['Panel_item_2', 'Text_num_2'].map(n => [n, parseFloat(plan.el(n).style.left)]));
    // Tên, sao, hệ nằm trên lớp Spine
    ['Image_head', 'Image_camp', 'Text_name', 'Panel_star', 'Panel_star_high'].forEach(n => { const e = plan.el(n); if (e) e.style.zIndex = '20'; });
    ui.hide(plan.el('Panel_basic_att'));
    ui.text(plan.el('Text_name'), data.heroName);
    ui.img(plan.el('Image_camp'), uiTex(RACE_TEX[ctx.race] || 'common_32.png'));
    setOriginalStars(plan.el('Panel_star'), plan.el('Panel_star_high'), data.heroStars);

    const growthFlat = (attrId, value) => Math.floor(value * Number(data.aidProject.growthFactors?.[attrId - 22] || 0));
    const growthText = (attrId, value) => {
        const g = GROWTH[attrId];
        return rich('#2D2D2B', `${g.name}: `) + rich('#008000', `+${Math.floor(value)}`) + rich('#4D4D4D', `(${g.base} +${growthFlat(attrId, value)})`);
    };
    const linesOf = (tree) => {
        const out = {};
        (data.aidProject.allNodes || []).filter(n => n.tree === tree).forEach(n => { (out[n.lineId] = out[n.lineId] || []).push(n); });
        Object.values(out).forEach(l => l.sort((a, b) => a.rate - b.rate));
        return out;
    };

    const setTab = (next) => {
        tab = next;
        ui.show('Panel_aid_project', tab === 'plan');
        ui.show('Panel_life_tree', tab === 'life');
        ui.show('Panel_hell_tree', tab === 'hell');
        ui.img('Button_aid', uiTex(tab === 'plan' ? 'ui_aidproject_1.png' : 'ui_aidproject_21.png'));
        ui.img('Button_tree', uiTex(tab === 'life' ? 'ui_aidproject_34.png' : 'ui_aidproject_33.png'));
        ui.img('Button_hell', uiTex(tab === 'hell' ? 'ui_aidproject_50.png' : 'ui_aidproject_49.png'));
        ui.show('Button_hell', onEvilTree(data));
        fx?.clearPrefix('aid:');
        if (heroFx) heroFx.done = tab !== 'plan' ? true : heroFx.done;
        if (tab === 'plan') drawPlan(); else drawTree(tab);
    };

    // ---------------------------------------------------------------- Kế hoạch (openAid + onLine)
    let heroFx = null;
    const drawHero = async () => {
        heroFx = null;
        const model = ctx.modelId;
        if (!fx || !model) return;
        try {
            const d = await fx.stage.loadData(`sanim_${model}`);
            if (tab === 'plan' && fx.stage.running && !heroFx) heroFx = fx.stage.addEffect(d, 'holdon', 367, 759, { loop: true, scale: 0.5, z: 6 });
        } catch { /* bỏ qua */ }
    };

    const drawPlan = (selectIdx = null) => {
        const aid = data.aidProject;
        const a = aid.currentStarId;
        const evil = onEvilTree(data);
        const lines = linesOf(evil ? 2 : 1);
        const cur = (aid.allNodes || []).find(n => n.starId === a);
        const curRate = cur?.rate || 0;
        const stage = a < 14 ? a : a - 14;
        const change = a < 14 ? (a !== 0 && a % 5 === 0) : (stage % 5 === 0);
        let lineId = cur?.lineId || 0;
        if (a === 14 && evil) lineId = 0;
        lineId = lineId === 0 ? 1 : lineId + (change ? 1 : 0);
        if (a === 14 && !evil) lineId = 3;
        const nodes = lines[lineId] || [];
        plan.text('Text_level', `+${roundOf(aid)}`);
        plan.text('Text_sync_num', `${curRate}%`);
        for (let i = 1; i <= 3; i++) ui.show(plan.el(`Panel_line_${i}`), i === lineId);
        const lineUi = wrapUi(plan.el(`Panel_line_${lineId}`));
        const boxes = nodes.map((n, i) => lineUi.el(`Panel_p_${i + 1}`));
        nodes.forEach((n, i) => {
            const box = wrapUi(boxes[i]);
            const lit = n.unlocked;
            box.img('Button_tag', uiTex(!lit ? 'ui_aidproject_8.png' : (n.tree === 2 ? 'ui_aidproject_56.png' : 'ui_aidproject_9.png')));
            box.show('Image_dark', !lit);
            box.show('Image_hell', lit && n.tree === 2);
            box.hide('Image_choose');
            box.text('Text_tag', n.name);
            box.click('Button_tag', () => pickNode(i));
        });
        const nextIdx = nodes.findIndex(n => n.next);
        const pickNode = (i) => { boxes.forEach((b, k) => wrapUi(b).show('Image_choose', k === i)); drawNode(nodes[i], nodes); };
        pickNode(selectIdx ?? (nextIdx >= 0 ? nextIdx : nodes.length - 1));
        if (!heroFx || heroFx.done) drawHero();
        const round = roundOf(aid);
        if (round) {
            const w = wingFx(round);
            fx?.play(w.id, 370, 876, { anim: `level${w.level}_loop`, loop: true, scale: 0.5, z: 4, tag: 'aid:wing' });
        } else fx?.clearTag('aid:wing');
    };

    const drawNode = (node) => {
        const aid = data.aidProject;
        plan.text('Text_tips', `—Kích hoạt '${node.name}', anh hùng nhận được tăng cường như sau—`); // TAB_Describe[3312]
        const hasSkill = node.skills.length > 0;
        plan.show('ListView_atts', !hasSkill);
        plan.show('Panel_skills', hasSkill && node.tree === 1);
        plan.show('Panel_hell_skills', hasSkill && node.tree === 2);
        if (hasSkill) {
            const box = wrapUi(plan.el(node.tree === 2 ? 'Panel_hell_skills' : 'Panel_skills'));
            node.skills.forEach((s, i) => {
                const cell = box.el(`Panel_skill_${i + 1}`);
                mountSkill(cell, s, { level: node.tree, dim: !node.unlocked && !(node.tree === 2 && i < 3) });
                cell.querySelectorAll('[data-n="Image_new"]').forEach(e => { e.classList.toggle('hvu-hide', i !== 3); e.style.zIndex = '9'; });
            });
            box.show('Text_go', node.unlocked);
            box.show('Text_use_tips', !node.unlocked);
            if (node.unlocked) box.click('Text_go', () => openAidSkill(instanceId, node.lineId - 1, { ...ctx, onChanged: reload }).catch(e => showToast(e.message, true)));
        } else {
            const list = plan.el('ListView_atts');
            list.innerHTML = '';
            list.style.overflow = 'visible';
            node.attributes.forEach(at => {
                const row = wrapUi(plan.el('Panel_basic_att').cloneNode(true));
                row.root.dataset.clone = '1';
                row.root.classList.remove('hvu-hide');
                row.root.style.cssText = 'position:relative;width:594px;height:41px';
                row.img('Image_att_type', `${ICON}UIAttribute/attribute_${at.icon}.png`);
                row.text('Text_basic_name', growthText(at.attrId, at.value));
                row.hide('Text_basic_num');
                list.appendChild(row.root);
            });
        }
        // Phần dưới: nút kế tiếp → vật liệu + Kích hoạt; nút đã sáng → lời dẫn; nút xa hơn → nhắc thứ tự
        const canNext = node.next && (node.tree === 1 || onEvilTree(data));
        plan.show('Panel_jihuo', canNext);
        plan.show('Panel_yijihuo', node.unlocked);
        plan.show('Text_notice', !canNext && !node.unlocked);
        if (node.unlocked) plan.text('Text_words', node.desc);
        if (canNext) drawCost(node);
    };

    const drawCost = (node) => {
        const need = Number(node.heroCostCount || 0);
        if (picked.size > need) picked = new Set();
        const cost = node.cost[0];
        const box1 = plan.el('Panel_item_1');
        const box2 = plan.el('Panel_item_2');
        const shift = need ? 0 : -parseFloat(box2.style.width) / 2;
        Object.entries(homeX).forEach(([n, x]) => { plan.el(n).style.left = `${x + shift}px`; });
        plan.show('Panel_item_1', need > 0);
        plan.show('Text_num_1', need > 0);
        if (need) {
            box1.innerHTML = '';
            const cell = heroItemCell(heroLayout, {
                icon: `${ICON}HeroHead/herohead_${ctx.baseModelId || ctx.modelId}.png`, quality: 5,
                raceTex: RACE_TEX[ctx.race], stars: node.heroCostStar,
            });
            cell.style.filter = picked.size >= need ? '' : 'grayscale(1)';
            box1.appendChild(cell);
            box1.classList.add('hvu-clickable');
            box1.style.pointerEvents = 'auto';
            box1.onclick = (ev) => { ev.stopPropagation(); chooseCopies(node); };
            const n1 = plan.text('Text_num_1', `${picked.size}/${need}`);
            n1.style.color = picked.size >= need ? '#fff' : '#f00';
            n1.style.zIndex = '4';
        }
        const enough = Number(cost.owned) >= Number(cost.need);
        mountItem(box2, itemCell({ icon: `${ICON}Item/item_${cost.icon}.png`, quality: cost.quality }));
        box2.title = cost.name;
        const n2 = plan.text('Text_num_2', `${fmtCompact(cost.owned)}/${fmtCompact(cost.need)}`);
        n2.style.color = enough ? '#fff' : '#f00';
        n2.style.zIndex = '4';
        const btn = plan.el('Button_jihuo');
        const ready = enough && picked.size >= need;
        btn.style.filter = ready ? '' : 'grayscale(1)';
        plan.click('Button_jihuo', () => {
            if (picked.size < need) { chooseCopies(node); return; }
            if (!enough) { showToast(`Không đủ ${cost.name}`, true); return; }
            activate(node);
        });
    };

    /** u_Consume1 {0, 6, n}: n bản thể 6★ của chính tướng này (UIMyHeroUp, needRace = 0). */
    const chooseCopies = (node) => withActionLock(async () => {
        try {
            const preview = await GameApi.getOriginalAwakenPreview(instanceId);
            const same = (preview.candidates || [])
                .filter(c => Number(c.originalHeroId) === Number(data.originalHeroId) && c.stars === node.heroCostStar)
                .sort((x, y) => (Number(x.locked) - Number(y.locked)) || (x.level - y.level) || (x.instanceId - y.instanceId));
            await openNativeFodderPicker({ matchKind: 'SELF', requiredStars: node.heroCostStar, count: node.heroCostCount, targetValue: 0 },
                same, picked, () => drawCost(node), { allCandidates: preview.candidates || [], sourceHeroId: data.originalHeroId });
        } catch (e) { showToast(e.message || 'Không tải được danh sách bản thể', true); }
    });

    const activate = (node) => withActionLock(async () => {
        try {
            const before = data;
            const res = await GameApi.activateHeroAidNode(instanceId, [...picked]);
            data = res.overview;
            picked = new Set();
            await refreshState();
            const changed = ctx.onChanged ? ctx.onChanged() : null;
            if (node.skills.length) {
                await openAidSuccess(node, ctx);
            } else {
                await new Promise(done => {
                    const timer = setTimeout(done, 2200);
                    if (!fx) { clearTimeout(timer); done(); return; }
                    fx.play(184, 370, 901, { anim: 'animation', scale: 1.2, z: 9, onComplete: () => { clearTimeout(timer); done(); } });
                });
                await openAidWin(node, before, ctx);
            }
            await changed;
            if (tab === 'plan') drawPlan(); else setTab(tab);
            ui.show('Button_hell', onEvilTree(data));
        } catch (e) { showToast(e.message || 'Không kích hoạt được', true); }
    });

    const reload = async () => {
        data = await GameApi.getOriginalHeroExpansions(instanceId);
        if (ctx.onChanged) await ctx.onChanged();
    };

    // ---------------------------------------------------------------- Cây Sự Sống / Cây Tà Ác (openTree + drawTree)
    const drawTree = (kind) => {
        const t = trees[kind];
        const treeNo = kind === 'hell' ? 2 : 1;
        const lines = linesOf(treeNo);
        const all = Object.values(lines).flat();
        const lit = all.filter(n => n.unlocked);
        const last = lit.reduce((m, n) => (n.starId > (m?.starId || 0) ? n : m), null)
            || (kind === 'hell' ? (data.aidProject.allNodes || []).find(n => n.starId === 14) : null);
        const head = wrapUi(t.el('Panel_text'));
        head.text('Text_level', `+${last?.round || 0}`);
        head.text('Text_sync_num', `${last?.rate || 0}%`);
        const treeUi = wrapUi(t.el('Panel_tree'));
        for (let i = 1; i <= 3; i++) {
            const line = treeUi.el(`Panel_line_${i}`);
            const nodes = lines[i] || [];
            const on = nodes.some(n => n.unlocked);
            ui.show(line, on);
            if (!on) continue;
            const lineUi = wrapUi(line);
            lineUi.img('Image_base', uiTex(TREE_BASE[kind][i - 1]));
            nodes.slice(1).forEach((n, k) => {
                const p = lineUi.el(`Panel_jihuo_${k + 1}`);
                ui.show(p, n.unlocked);
                if (n.unlocked && k === nodes.length - 2) wrapUi(p).img('Image_light', uiTex(TREE_BASE[kind][i - 1]));
            });
        }
        // Tổng tăng trưởng của cây
        const sum = {};
        lit.forEach(n => n.attributes.forEach(at => { sum[at.attrId] = (sum[at.attrId] || 0) + Number(at.value); }));
        for (let i = 1; i <= 4; i++) t.text(`Text_num_${i}`, growthText(21 + i, sum[21 + i] || 0));
        // Ba nhóm kỹ năng
        all.filter(n => n.skills.length).sort((x, y) => x.starId - y.starId).forEach((n, i) => {
            const g = wrapUi(t.el(`Panel_aid_skill_${i + 1}`));
            g.show('Text_aid_no', !n.unlocked);
            g.show('Text_aid_skill', n.unlocked);
            g.text('Text_aid_no', `Hoàn thiện nhóm kỹ năng ${i + 1} (Chưa kích hoạt)`);
            g.text('Text_aid_skill', `Hoàn thiện nhóm kỹ năng ${i + 1} (Đã kích hoạt)`);
            n.skills.forEach((s, k) => mountSkill(g.el(`Panel_skill_${k + 1}`), s, { level: treeNo, dim: !n.unlocked && !(treeNo === 2 && k < 3) }));
        });
        // Cây lớn bên phải + quầng sáng ở nút kế tiếp
        const big = t.el('Image_a_tree');
        if (big) { ui.show(big, true); big.style.transform = kind === 'hell' ? 'scaleY(-1)' : ''; }
        const nextIdx = all.sort((x, y) => x.starId - y.starId).findIndex(n => n.next);
        if (nextIdx >= 0) {
            const spot = treeUi.el(`Panel_get_effect_${PLAY_INDEX[nextIdx]}`);
            const x = 64 + 10 + parseFloat(spot.style.left) + 40;
            const y = 537 - 10 + parseFloat(spot.style.bottom) + 40;
            fx?.play(185, x, y, { anim: 'animation', loop: true, z: 5, tag: 'aid:next' });
        }
    };

    ui.click('Button_aid', () => setTab('plan'));
    ui.click('Button_tree', () => setTab('life'));
    ui.click('Button_hell', () => setTab('hell'));
    ui.click('Button_ques', () => openRuleModal({ sections: RULE_3324 }));
    setTab(ctx.tab || 'plan');
    return ui;
}

// ===================================================================== UIAidProjectSkill
export async function openAidSkill(instanceId, groupIndex = 0, ctx = {}) {
    const data = await GameApi.getOriginalHeroExpansions(instanceId);
    const aid = data.aidProject;
    const nodes = skillNodes(aid);
    // Mỗi nhóm (mốc 5/19, 10/24, 14/28) dùng mốc cao nhất đã mở; từ 23★ hiện thêm ô thứ 4 của Cây Tà Ác
    const groups = [0, 1, 2].map(i => (nodes[i + 3]?.unlocked ? nodes[i + 3] : (nodes[i]?.unlocked ? nodes[i] : null))).filter(Boolean);
    if (!groups.length) { showToast(`Kế hoạch hoàn thiện nhân loại cần đạt +${nodes[0]?.round || 1}`); return null; }
    const ui = await openHvbvScreen('UIAidProjectSkill', { touchClose: true, onClose: () => fx?.dispose() });
    const fx = createUiSpineOverlay(ui.root, 18);
    settle(ui);
    const wide = data.heroStars >= Number(aid.evilUnlockStar || 23);
    const saved = new Map(groups.map(n => [n.starId, n.skills.find(s => s.selected)?.index || 0]));
    const nothingSaved = ![...saved.values()].some(Boolean);
    const choice = new Map([...saved].map(([k, v]) => [k, v || (nothingSaved ? 1 : 0)]));
    const tpl = ui.el('Panel_choose_skill');
    const list = ui.el('ListView_skills');
    ui.hide(tpl);
    list.innerHTML = '';
    list.style.overflow = 'visible';
    const rows = [];

    const show = (skill) => {
        ui.show('Image_skill', Boolean(skill));
        if (!skill) { ui.text('Text_skill_name', ''); ui.text('Text_des', ''); return; }
        ui.img(wrapUi(ui.el('Panel_skill')).el('Image_skill'), `${ICON}Skill/skill_${skill.icon}.png`);
        ui.text('Text_skill_name', skill.name);
        ui.text('Text_des', skill.desc);
    };
    const paint = () => {
        rows.forEach(({ node, cells }) => cells.forEach(({ cell, skill }) => cell.show('Image_choose', Boolean(skill) && choice.get(node.starId) === skill.index)));
        const dirty = [...choice].some(([k, v]) => v && v !== saved.get(k));
        ui.el('Button_save').style.filter = dirty ? '' : 'grayscale(1)';
        return dirty;
    };

    groups.forEach((node, i) => {
        const rowEl = tpl.cloneNode(true);
        rowEl.dataset.clone = '1';
        rowEl.classList.remove('hvu-hide');
        rowEl.style.cssText = 'position:relative;left:0;bottom:0;width:608px;height:125px';
        const row = wrapUi(rowEl);
        row.text('Text_level', `Hoàn thiện +${i + 1}`);
        const cells = [];
        for (let k = 1; k <= 4; k++) {
            const box = row.el(`Panel_skill_${k}`);
            if (k === 4 && !wide) { row.hide(box); continue; }
            const cell = wrapUi(box);
            const skill = node.skills[k - 1] || null;
            const locked = skill ? null : nodes[i + 3]?.skills[k - 1];
            const shown = skill || locked;
            cell.show('Image_black', !skill);
            cell.hide('Image_choose');
            if (shown) cell.img('Image_skill', `${ICON}Skill/skill_${shown.icon}.png`);
            if (!skill) cell.text('Text_4', `Hoàn thiện +${i + 4}`);
            box.style.pointerEvents = 'auto';
            box.style.cursor = 'pointer';
            box.onclick = (ev) => {
                ev.stopPropagation();
                if (!skill) { showToast(`Bù xong + mở khóa ${i + 4}`); return; } // TAB_Describe[4040]
                choice.set(node.starId, skill.index);
                show(skill);
                paint();
            };
            cells.push({ cell, skill });
            // uieffect_26: viền sáng quanh kỹ năng đang dùng
            if (skill && saved.get(node.starId) === skill.index) {
                fx?.play(26, 54 + parseFloat(box.style.left) + 47, 759 - 125 * (i + 1) + parseFloat(box.style.bottom) + 47,
                    { anim: 'animation', loop: true, scale: 0.86, z: 5, tag: `aid:on${i}` });
            }
        }
        const more = row.el('Text_tips');
        row.show(more, groups.length < 3 && i === groups.length - 1);
        if (more) row.click(more, () => { ui.close(); openAidProject(instanceId, ctx).catch(e => showToast(e.message, true)); });
        rows.push({ node, cells });
        list.appendChild(rowEl);
    });

    const first = groups[Math.min(groupIndex, groups.length - 1)];
    show(first.skills.find(s => s.index === choice.get(first.starId)) || first.skills[0]);
    paint();
    ui.click('Button_save', () => withActionLock(async () => {
        if (!paint()) return;
        try {
            for (const [starId, index] of choice) {
                if (index && index !== saved.get(starId)) await GameApi.selectHeroAidSkill(instanceId, starId, index);
            }
            showToast('Kỹ năng hoàn thiện đã cài lại'); // TAB_Describe[3322]
            ui.close();
            await refreshState();
            if (ctx.onChanged) await ctx.onChanged();
        } catch (e) { showToast(e.message || 'Không lưu được', true); }
    }));
    return ui;
}

// ===================================================================== UIAidProjectWin
function openAidWin(node, before) {
    return new Promise((resolve) => {
        let fx = null;
        openHvbvScreen('UIAidProjectWin', { touchClose: true, onClose: () => { fx?.dispose(); resolve(); } }).then(ui => {
            fx = createUiSpineOverlay(ui.root, 18);
            fx?.play(183, 358, 829, { anim: 'animation_1', hold: true, z: 5 });
            ui.show('Image_po', node.starId <= 14);
            ui.show('Image_ne', node.starId > 14);
            const aid = before.aidProject;
            const old = Object.fromEntries((aid.totalAttributes || []).map(a => [a.attrId, Number(a.value)]));
            ui.text('Text_grow_1', rich('#FFFFFF', 'Đồng bộ:  ') + rich('#00D300', `${aid.completionRate || 0}% -> ${node.rate}%`));
            [2, 3].forEach((k, i) => {
                const at = node.attributes[i];
                ui.show(`Text_grow_${k}`, Boolean(at));
                if (at) ui.text(`Text_grow_${k}`, rich('#FFFFFF', `${GROWTH[at.attrId].grow}: `) + rich('#00D300', `${old[at.attrId] || 0} -> ${(old[at.attrId] || 0) + Number(at.value)}`));
            });
        }).catch(() => resolve());
    });
}

// ===================================================================== UIAidProjectSuccess
function openAidSuccess(node, ctx) {
    return new Promise((resolve) => {
        let fx = null;
        openHvbvScreen('UIAidProjectSuccess', { touchClose: true, onClose: () => { fx?.dispose(); resolve(); } }).then(ui => {
            fx = createUiSpineOverlay(ui.root, 18);
            const evil = node.tree === 2;
            const down = ui.el('Panel_down');
            ui.hide(down);
            ui.show('Panel_four_skill', evil);
            ui.show('Panel_three_skill', !evil);
            ui.text('Text_1', `Hoàn thiện +${node.round}`);
            const box = wrapUi(ui.el(evil ? 'Panel_four_skill' : 'Panel_three_skill'));
            node.skills.forEach((s, i) => mountSkill(box.el(`Panel_skill_${i + 1}`), s, {}));
            const w = wingFx(node.round);
            const reveal = () => {
                fx?.play(w.id, 360, 731, { anim: `level${w.level}_loop`, loop: true, scale: 0.5, z: 4, tag: 'aid:wing' });
                if (!down.classList.contains('hvu-hide')) return;
                fx?.play(188, 360, 1089, { anim: 'animation_2', hold: true, z: 9 });
                ui.show(down, true);
                down.classList.add('hvu-pop-in');
            };
            playHeroModel(fx, ctx.modelId, 360, 623);
            fx?.play(188, 360, 756, { anim: 'animation_1', scale: 0.9, z: 3, onComplete: () => {
                fx?.play(w.id, 360, 731, { anim: `level${w.level}_start`, scale: 0.5, z: 4, tag: 'aid:wing', onComplete: reveal });
            } });
            setTimeout(() => { if (ui.overlay.isConnected) reveal(); }, fx ? 6000 : 0);
        }).catch(() => resolve());
    });
}
