// Classic — hai màn nâng cấp của tướng, dựng trên bố cục CSB gốc:
//  - Vũ Khí Độc Quyền: UIHeroUniqueRaise, UIHeroUniqueUp, UIHeroUniqueOpen, UIHeroUniqueRaiseSuc, UIHeroUniqueSell, UIHeroUniqueDataList
//  - Tùy Tùng (Grand Servant): UIMyHeroFollower, UIMyHeroFollowerUp, UIMyHeroFollowerResolve
// Chữ lấy theo TAB_Describe (số trong ghi chú là ID).

import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playLevelUpSfx } from '../engine/audio.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { openFollowerRank } from './follower-rank.js';
import { openGetAway } from './get-away.js';
import { fitText } from './rank.js';

const ICON = '/classic-game/res/icon/';
const BODY_DIR = '/classic-game/res/sbody/';
const OK_COLOR = '#00ff05';
const SHORT_COLOR = '#ff221d';
const itemIcon = (c) => `${ICON}Item/item_${c.icon || c.itemId}.png`;
const child = (root, name) => root?.querySelector(`[data-n="${name}"]`);
const px = (el, key) => parseFloat(el?.style[key] || '0');
const enough = (c) => Number(c.owned || 0) >= Number(c.need || 0);
const lacking = (costs) => (costs || []).find(c => !enough(c));
const num = (a, value = a.value) => (a.percent ? `${Number(value) / 100}%` : String(value));

/** g_showItemNotEnough: thiếu vật phẩm nào thì mở "Cách nhận" của vật phẩm đó. */
function openLack(cost) {
    showToast(`${cost.name} không đủ`, true);
    openGetAway(cost.itemId);
}

const loadBody = (fx, model) => fx.stage.loadData(`sbody_${model}`, BODY_DIR).catch(() => fx.stage.loadData(`sanim_${model}`));

/** Tâm của một node trong khung 720×1280, dùng đặt hiệu ứng Spine. */
function centerOf(el, root) {
    let x = px(el, 'width') / 2;
    let y = px(el, 'height') / 2;
    for (let e = el; e && e !== root; e = e.parentElement) { x += px(e, 'left'); y += px(e, 'bottom'); }
    return [x, y];
}

function listColumn(list, gap = 0) {
    list.replaceChildren();
    Object.assign(list.style, { display: 'flex', flexDirection: 'column', flexWrap: 'nowrap', gap: `${gap}px`, overflowX: 'hidden', overflowY: 'auto', pointerEvents: 'auto' });
    return list;
}

function setAttrIcon(el, icon) {
    if (el) el.style.backgroundImage = `url('${ICON}UIAttribute/attribute_${icon}.png')`;
}

const weaponCell = (ex, quality) => itemCell({ icon: `${ICON}UIHeroUnique/herounique_${ex.icon}.png`, quality });
const gradeOf = (ex, grade) => (ex.grades || []).find(g => g.grade === grade);

/** Khung ô vũ khí dùng chung: cấp ở góc trên, bậc ở đáy. */
function paintWeapon(panel, ex, { level, grade, quality }) {
    mountItem(child(panel, 'Panel_unique_item'), weaponCell(ex, quality));
    child(panel, 'Panel_unique_item').style.zIndex = '0';
    ['Image_title_level_bg', 'Image_class', 'Image_black'].forEach((n) => { const e = child(panel, n); if (e) e.style.zIndex = '1'; });
    child(panel, 'Text_title_level').textContent = `Lv ${level}`;
    child(panel, 'Text_class').textContent = String(grade);
}

/** Danh sách thuộc tính cơ bản: số hiện tại, mũi tên và phần tăng thêm. */
function fillAttrs(ui, attrs, gains) {
    const list = listColumn(ui.el('ListView_datas'), 2);
    attrs.forEach((a) => {
        const row = ui.clone('Panel_skill');
        row.root.classList.remove('hvu-hide');
        setAttrIcon(row.el('Image_attribute'), a.icon);
        row.text('Text_data_head', a.name);
        row.text('Text_num_1', `+${num(a)}`);
        const gain = gains?.find(g => g.attrId === a.attrId);
        row.show('Image_go', Boolean(gain));
        row.show('Text_num_2', Boolean(gain));
        if (gain) row.text('Text_num_2', `+${num(gain)}`);
        list.appendChild(row.root);
    });
}

/** Popup cài lại dùng chung của Vũ Khí Độc Quyền và Thẻ Tarot (UIHeroUniqueSell / UICardRaiseSell cùng bố cục). */
export async function openRefundPopup({ csb, text = '', items, waitSeconds = 0, onSure }) {
    let timer = 0;
    const ui = await openHvbvScreen(csb, { touchClose: true, zIndex: 1400, onClose: () => clearInterval(timer) });
    ui.hide('Panel_item');
    if (text) ui.text('Text_5', text);
    const list = ui.el('ListView_reward');
    list.replaceChildren();
    Object.assign(list.style, { display: 'flex', flexWrap: 'wrap', gap: '8px', justifyContent: 'center', alignContent: 'flex-start' });
    items.forEach((c) => {
        const cell = itemCell({ icon: itemIcon(c), quality: c.quality, count: fmtCompact(c.need) });
        cell.style.position = 'relative';
        cell.title = c.name;
        list.appendChild(cell);
    });
    ui.click('Button_back', () => ui.close());
    let left = waitSeconds;
    const tick = () => {
        ui.enable('Button_sure_get', left <= 0);
        ui.text('Text_sure_get', left > 0 ? `Cài lại(${left})` : 'Cài lại');
        if (left <= 0) clearInterval(timer);
        left -= 1;
    };
    tick();
    if (waitSeconds > 0) timer = setInterval(tick, 1000);
    ui.click('Button_sure_get', async () => { if (await onSure()) ui.close(); });
    return ui;
}

export async function showRefund(res, title) {
    const list = res?.extra?.rewards;
    if (!Array.isArray(list) || !list.length) return;
    await openRewardModal({
        title,
        items: list.map(it => ({ itemId: it.itemId, name: it.name, icon: itemIcon(it), quality: it.quality, count: it.count })),
    });
}

/** Gọi API rồi vẽ lại; trả về kết quả, null nếu lỗi hoặc đang bận. */
async function act(call, after) {
    let out = null;
    await withActionLock(async () => {
        try {
            const res = await call();
            await after(res);
            await refreshState();
            out = res;
        } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
    });
    return out;
}

// =====================================================================
// VŨ KHÍ ĐỘC QUYỀN
// =====================================================================
const UNIQUE_RULE = [
    { heading: 'Quy tắc', lines: [ // TAB_Rule[92]: 3586–3590
        '1. Người chơi đạt Lv70, cấp anh hùng đạt 9 sao mở vũ khí chuyên thuộc.',
        '2. Đa số anh hùng chính đều có vũ khí chuyên thuộc, vũ khí chuyên thuộc có thể cường hóa đặc sắc và năng lực anh hùng.',
        '3. Vũ khí chuyên thuộc tăng cho anh hùng thuộc tính cơ bản, thuộc tính này có thể mở rộng tỉ lệ tham gia dưỡng thành khác.',
        '4. Có thể cài lại vũ khí chuyên thuộc, 100% hoàn trả toàn bộ vật liệu dùng để kích hoạt, tăng cấp và tăng bậc.',
        '5. Lúc anh hùng bị thôn tính, đổi Khế Ước, chuyển đổi cao cấp cũng sẽ 100% hoàn trả toàn bộ vật liệu dưỡng của vũ khí chuyên thuộc.',
    ] },
    { heading: 'Giới hạn cấp mỗi tầng chuyên thuộc', lines: [ // 3564, 3565
        'Vũ khí chuyên thuộc chia thành bậc 0-6, giới hạn cấp mỗi bậc lần lượt là: 20, 50, 80, 110, 130, 150.',
    ] },
];

export async function openHeroExclusiveModal(instanceId, onChanged, ctx = {}) {
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    let fx = null;
    let held = false;
    const ui = await openHvbvScreen('UIHeroUniqueRaise', { touchClose: true, onClose: () => { held = false; fx?.dispose(); } });
    ['Panel_skill', 'Panel_better_data', 'Panel_use', 'Panel_level', 'Image_67', 'Image_line_bg', 'Button_overview'].forEach(n => ui.hide(n));
    fx = createUiSpineOverlay(ui.el('Panel_effect'), 1);
    if (fx) {
        // Panel_effect nằm giữa băng nền, canvas phủ cả khung nên kéo ngược về gốc 0,0
        const [cx, cy] = centerOf(ui.el('Panel_effect'), ui.root);
        const [w, h] = [px(ui.el('Panel_effect'), 'width'), px(ui.el('Panel_effect'), 'height')];
        Object.assign(fx.canvas.style, { left: `${w / 2 - cx}px`, bottom: `${h / 2 - cy}px` });
        fx.play(209, cx, cy, { anim: 'animation', loop: true });
    }
    ui.el('Panel_unique').style.zIndex = '2';
    ui.click('Button_ques', () => openRuleModal({ title: 'Vũ khí chuyên thuộc', sections: UNIQUE_RULE }));

    const update = async (res) => {
        data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
        render();
    };
    const levelOnce = async () => {
        const lack = lacking(data.exclusive.levelUpCost);
        if (lack) { held = false; openLack(lack); return false; }
        const res = await GameApi.levelUpHeroExclusive(instanceId, 1);
        playLevelUpSfx(true);
        await update(res);
        return true;
    };
    // Bấm = tăng 1 cấp; giữ quá 0,2 giây = tăng liên tục (UIHeroUniqueRaise:update)
    const levelButton = child(ui.el('Panel_cost'), 'Button_up');
    levelButton.classList.add('hvu-clickable');
    levelButton.style.touchAction = 'none';
    const release = () => { held = false; levelButton.style.transform = levelButton.style.transform.replace(/ ?scale\(1\.1\)/, ''); };
    levelButton.addEventListener('pointerdown', () => {
        held = true;
        levelButton.style.transform += ' scale(1.1)';
        withActionLock(async () => {
            try {
                if (!await levelOnce()) return;
                await new Promise(r => setTimeout(r, 200));
                while (held && data.exclusive.canLevelUp && await levelOnce()) await new Promise(r => setTimeout(r, 50));
            } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
            await refreshState();
            await onChanged?.();
        });
    });
    ['pointerup', 'pointercancel', 'pointerleave'].forEach(n => levelButton.addEventListener(n, release));

    function render() {
        const ex = data.exclusive;
        const on = ex.activated;
        const cur = gradeOf(ex, ex.grade) || {};
        const unique = ui.el('Panel_unique');
        paintWeapon(unique, ex, { level: ex.level, grade: ex.grade, quality: cur.quality ?? 3 });
        ui.show('Image_title_level_bg', on);
        ui.show('Image_class', on && ex.grade > 0);
        ui.show('Image_black', !on);
        ui.show('Button_anew', on);
        ui.text('Text_unique_name', on ? `${ex.name}${ex.grade > 0 ? ` Bậc ${ex.grade}` : ''}` : `${ex.name}(Chưa kích hoạt)`); // 1699, 689
        ui.all('Text_jihuo').forEach(e => ui.show(e, !on));
        fillAttrs(ui, on ? ex.attributes : ex.finalAttributes, !on ? null : ex.canGradeUp ? ex.gradeGain : ex.canLevelUp ? ex.levelGain : null);

        const list = listColumn(ui.el('ListView_better'));
        (ex.grades || []).forEach((g) => {
            const row = ui.clone('Panel_better_data');
            row.root.classList.remove('hvu-hide');
            row.hide('Image_3');
            const reached = !on || g.grade <= ex.grade;
            row.show('Image_light', reached);
            const text = row.text('Text_better', g.desc);
            text.style.color = reached ? '#822f19' : g.grade === ex.grade + 1 && ex.canGradeUp ? '#008000' : '#7f7f7f';
            list.appendChild(row.root);
            // Chữ dài thì nền và hàng cao theo chữ
            text.style.height = 'auto';
            const high = Math.max(44, text.offsetHeight);
            row.root.style.height = `${high + 12}px`;
            Object.assign(text.style, { bottom: 'auto', top: `${(high + 12 - text.offsetHeight) / 2}px` });
            Object.assign(row.el('Image_318').style, { height: `${high + 8}px`, bottom: '2px' });
            ['Image_no', 'Image_light'].forEach((n) => { const e = row.el(n); e.style.bottom = `${(high + 12 - px(e, 'height')) / 2}px`; });
        });

        const maxed = on && !ex.canLevelUp && !ex.canGradeUp;
        const needStar = ex.canGradeUp && Number(data.heroStars) < Number(cur.heroStar || 0);
        ui.show('Panel_cost', on && ex.canLevelUp);
        ui.show('Panel_up_star', needStar);
        ui.show('Panel_jihuo', !on || (ex.canGradeUp && !needStar));
        ui.show('Panel_max', maxed);
        ui.text('Text_max', on ? 'Tăng giới hạn cấp, nhận hiệu quả chuyên thuộc mới' : 'Hiển thị ở trên là thuộc tính cuối cùng đầy cấp'); // 3557, 3562
        ui.text('Text_save', on ? 'Tăng bậc' : 'Kích hoạt'); // 3110, 231
        ui.text('Text_use_2', `Cần anh hùng đạt ${cur.heroStar} sao`); // 3558
        (ex.levelUpCost || []).slice(0, 2).forEach((c, i) => {
            const box = child(ui.el('Panel_cost'), `Image_use_${i + 1}`);
            const icon = child(box, `Image_item_${i + 1}`);
            icon.style.backgroundImage = `url('${itemIcon(c)}')`;
            ui.click(icon, () => openGetAway(c.itemId));
            const t = child(box, `Text_num_${i + 1}`);
            t.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.need)}`;
            t.style.color = enough(c) ? OK_COLOR : SHORT_COLOR;
        });
    }

    ui.click('Button_save', () => openUniqueUp(instanceId, data, ctx, async (res) => { await update(res); await onChanged?.(); }));
    ui.click(child(ui.el('Panel_up_star'), 'Button_up'), () => { ui.close(); ctx.showStar?.(); });
    ui.click('Button_anew', () => {
        const ex = data.exclusive;
        openRefundPopup({
            csb: 'UIHeroUniqueSell', items: ex.resetRefund || [], waitSeconds: 3,
            text: `#C(#2B2B34)Muốn dùng #C(#1A954A)${ex.resetCost} Kim Cương#C(#2B2B34) cài lại không, 100% hoàn trả vật liệu dưỡng, cụ thể như sau:`, // 3559
            onSure: async () => {
                const res = await act(() => GameApi.resetHeroExclusive(instanceId), update);
                if (res) { await onChanged?.(); showRefund(res, 'CÀI LẠI VŨ KHÍ'); }
                return Boolean(res);
            },
        });
    });
    render();
    return ui;
}

/** UIHeroUniqueUp: xác nhận kích hoạt hoặc tăng bậc. */
async function openUniqueUp(instanceId, data, ctx, onDone) {
    const ex = data.exclusive;
    const on = ex.activated;
    const cur = gradeOf(ex, on ? ex.grade : 0) || {};
    const next = gradeOf(ex, ex.grade + 1) || {};
    let fx = null;
    const ui = await openHvbvScreen('UIHeroUniqueUp', { touchClose: true, onClose: () => fx?.dispose() });
    ui.hide('Panel_skill');
    ui.img('Image_title', `${ICON}UITitle/title_${on ? 189 : 186}.png`);
    ui.show('Panel_unique', !on);
    ui.show('Panel_unique_two', true);
    ui.all('Image_black').forEach(e => ui.hide(e));
    if (on) {
        paintWeapon(ui.el('Panel_unique_0'), ex, { level: ex.level, grade: ex.grade, quality: cur.quality });
        paintWeapon(ui.el('Panel_unique_1'), ex, { level: ex.level, grade: ex.grade + 1, quality: next.quality });
        ui.text('Text_up_num_1', String(cur.maxLevel));
        ui.text('Text_up_num_2', String(next.maxLevel));
    } else {
        ui.hide('Panel_unique_two');
        paintWeapon(ui.el('Panel_unique'), ex, { level: 1, grade: 0, quality: cur.quality });
        ui.hide(child(ui.el('Panel_unique'), 'Image_class'));
        ui.text('Text_up_name', ex.name);
    }
    fillAttrs(ui, on ? ex.attributes : ex.startAttributes, on ? ex.gradeGain : null);
    const better = ui.text('Text_better', on ? next.desc : cur.desc);
    if (better) better.style.whiteSpace = 'pre-wrap';
    ui.click('Button_overview', () => openUniqueDataList(ex));

    const costs = on ? ex.gradeUpCost : ex.activateCost;
    const panel = ui.el('Panel_cost');
    for (let i = 1; i <= 2; i++) {
        const c = costs[i - 1];
        const slot = child(panel, `Panel_use_item_${i}`);
        const text = child(panel, `Text_num_${i}`);
        ui.show(slot, Boolean(c));
        ui.show(text, Boolean(c));
        if (!c) continue;
        if (costs.length === 1) [slot, text].forEach((e) => { e.style.left = `${px(e, 'left') + 115}px`; });
        mountItem(slot, itemCell({ icon: itemIcon(c), quality: c.quality }));
        slot.title = c.name;
        ui.click(slot, () => openGetAway(c.itemId));
        text.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.need)}`;
        text.style.color = enough(c) ? OK_COLOR : SHORT_COLOR;
    }
    const button = child(panel, 'Button_up');
    child(button, 'Text_1').textContent = on ? 'Tăng bậc' : 'Kích hoạt';
    ui.click(button, async () => {
        const lack = lacking(costs);
        if (lack) { openLack(lack); return; }
        ui.enable(button, false);
        if (on) {
            fx = createUiSpineOverlay(ui.root, 30);
            const [x, y] = centerOf(ui.el('Panel_up_effect'), ui.root);
            await Promise.race([
                new Promise((done) => { fx?.play(210, x, y, { anim: 'animation', onComplete: done }).then((e) => { if (e) e.st.timeScale = 2; else done(); }); if (!fx) done(); }),
                new Promise(done => setTimeout(done, 2500)),
            ]);
        }
        const res = await act(() => (on ? GameApi.gradeUpHeroExclusive(instanceId) : GameApi.activateHeroExclusive(instanceId)), onDone);
        if (!res) { ui.enable(button, true); return; }
        ui.close();
        const after = res.overview?.exclusive;
        if (!after) return;
        playLevelUpSfx(true);
        if (on) openUniqueRaiseSuccess(ex, after, res.overview.heroName); else openUniqueOpen(after, ctx);
    });
}

/** UIHeroUniqueDataList: xem hiệu quả của mọi bậc. */
async function openUniqueDataList(ex) {
    const ui = await openHvbvScreen('UIHeroUniqueDataList', { touchClose: true });
    ui.hide('Panel_unique_data');
    const list = listColumn(ui.el('ListView_data'), 4);
    (ex.grades || []).forEach((g) => {
        const row = ui.clone('Panel_unique_data');
        row.root.classList.remove('hvu-hide');
        const reached = ex.activated && g.grade <= ex.grade;
        row.show('Image_now', ex.activated && g.grade === ex.grade);
        row.show('Image_light', reached);
        fitText(row, 'Text_class', `${ex.name} {Bậc ${g.grade}}`, 280); // 3540
        row.text('Text_level', `Cấp tối đa: Lv${g.maxLevel}`); // 3541
        row.text('Text_describe', g.desc).style.color = reached ? '#822f19' : '#7f7f7f';
        list.appendChild(row.root);
    });
}

/** UIHeroUniqueRaiseSuc: tăng bậc thành công. */
async function openUniqueRaiseSuccess(before, after, heroName) {
    let fx = null;
    const ui = await openHvbvScreen('UIHeroUniqueRaiseSuc', { touchClose: true, onClose: () => fx?.dispose() });
    fx = createUiSpineOverlay(ui.root, 5);
    fx?.play(11, ...centerOf(ui.el('Panel_advup_effect'), ui.root), { anim: 'animation', hold: true });
    ui.text('Text_unique_name', after.name);
    ui.text('Text_data_plus', `Tăng thuộc tính cơ bản ${heroName || ''}`.trim());
    ui.text('Text_special', gradeOf(after, after.grade)?.desc || '');
    for (let i = 1; i <= 4; i++) {
        const a = after.attributes[i - 1];
        const row = ui.el(`Panel_att_${i}`);
        const arrow = ui.el(`Image_skill_later_${i}`);
        ui.show(row, Boolean(a));
        ui.show(arrow, Boolean(a));
        if (!a) continue;
        setAttrIcon(child(row, 'Image_att_type'), a.icon);
        child(row, 'Text_basic_name').textContent = a.name;
        const old = before.attributes.find(b => b.attrId === a.attrId);
        child(arrow, 'Text_before').textContent = `+${num(a, old?.value || 0)}`;
        child(arrow, 'Text_after').textContent = `+${num(a)}`;
    }
}

/** UIHeroUniqueOpen: vũ khí rơi xuống tay tướng, rồi hiện tên và thuộc tính. */
async function openUniqueOpen(ex, ctx) {
    let fx = null;
    let closed = false;
    const ui = await openHvbvScreen('UIHeroUniqueOpen', { touchClose: false, onClose: () => { closed = true; fx?.dispose(); } });
    const icon = weaponCell(ex, 0);
    icon.querySelector('.hvu-item-bg')?.remove();
    const item = ui.el('Panel_item');
    mountItem(item, icon);
    ui.text('Text_unique_name', ex.name);
    ui.text('Text_get_skill', gradeOf(ex, 0)?.desc || '');
    for (let i = 1; i <= 4; i++) {
        const a = ex.attributes[i - 1];
        const row = ui.el(`Panel_att_${i}`);
        ui.show(row, Boolean(a));
        if (!a) continue;
        setAttrIcon(child(row, 'Image_att_type'), a.icon);
        child(row, 'Text_basic_name').textContent = a.name;
        child(row, 'Text_basic_num').textContent = `+${num(a)}`;
    }
    const pops = [ui.el('Image_title'), ui.el('Panel_down')];
    pops.forEach((e) => { e.style.opacity = '0'; });
    item.style.zIndex = '3';
    fx = createUiSpineOverlay(ui.root, 2);
    const body = ui.el('Panel_hero_effect');
    const [hx] = centerOf(body, ui.root);
    if (fx && ctx.modelId) {
        const hy = centerOf(body, ui.root)[1] - px(body, 'height') * 0.4;
        loadBody(fx, ctx.modelId).then((d) => { if (!closed) fx.stage.addEffect(d, 'holdon', hx, hy, { scale: 0.64, loop: true, z: 1 }); }).catch(() => {});
    }
    item.style.opacity = '1';
    await item.animate([{ transform: 'translateY(-405px)' }, { transform: 'none' }], { duration: 220, easing: 'ease-in' }).finished.catch(() => {});
    item.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 90, fill: 'forwards' });
    const [ex0, ey0] = centerOf(ui.el('Panel_effect'), ui.root);
    await Promise.race([
        new Promise((done) => { if (!fx) done(); else fx.play(208, ex0, ey0, { anim: 'animation', onComplete: done }).then((e) => { if (!e) done(); }); }),
        new Promise(done => setTimeout(done, 3000)),
    ]);
    if (closed) return;
    pops.forEach((e) => {
        e.style.opacity = '1';
        e.animate([{ transform: 'scale(.1)', opacity: 0 }, { transform: 'scale(1.2)', opacity: 1, offset: 0.67 }, { transform: 'none', opacity: 1 }], { duration: 160 });
    });
    ui.overlay.addEventListener('click', () => ui.close());
}

// =====================================================================
// TÙY TÙNG (GRAND SERVANT)
// =====================================================================
const FOLLOWER_RULE = [
    { heading: 'Quy tắc', lines: [ // TAB_Rule[106]: 4252–4257, 4268
        '1. Cấp người chơi đạt 150 mở tính năng Servant, khi anh hùng đạt đến cảnh giới Linh Nguyệt có thể tiến hành dưỡng Servant.',
        '2. Kích hoạt Servant được nhận Buff thuộc tính thường quy, hơn nữa sẽ nhận Buff thuộc tính PVP, Buff sinh hiệu lực cho tất cả anh hùng cùng tên.',
        '3. Servant có thể tiến hành tăng thứ hạng, sau khi tăng thứ hạng được nhận thêm Buff thuộc tính, tối đa có thể nhận thêm 5 Buff thuộc tính.',
        '4. Khi nhận thêm Buff thuộc tính loại thuộc tính nhận ngẫu nhiên, theo thứ tự mở khóa, loại thuộc tính đến ngẫu nhiên của mỗi dòng thuộc tính có chỗ khác nhau.',
        '5. Số lượng Buff mỗi loại thuộc tính quyết định bởi phẩm chất ngẫu nhiên, phẩm chất càng cao Buff càng cao, phẩm chất từ cao đến thấp: SS, S, A, B, C, D, E.',
        '6. Buff thuộc tính thêm có thể thông qua Xây dựng khế ước làm lại phẩm chất Buff và loại thuộc tính ngẫu nhiên, tốn thêm vật phẩm có thể tiến hành khóa. Sau khi làm lại được chọn lưu hay không, lưu xong thuộc tính mới sẽ thay thuộc tính ban đầu.',
        '7. Servant có thể tiến hành thu hồi thứ hạng, thu hồi xong tất cả Buff bị xóa sạch, thứ hạng Servant ở trạng thái chưa kích hoạt, đồng thời chỉ hoàn trả kích hoạt và tiêu hao tăng, không hoàn trả tiêu hao xây dựng khế ước.',
    ] },
    { heading: 'Loại thuộc tính', lines: [ // 4270–4276
        'Theo thứ tự mở khóa, chi tiết thuộc tính có thể ngẫu nhiên đến của mỗi dòng thuộc tính như sau:',
        'Dòng 1: PVP tăng ST, PVP bạo kích, PVP khống chế, tấn công, trị liệu',
        'Dòng 2: PVP giảm ST, PVP kháng khống, PVP kháng bạo, HP, được trị liệu',
        'Dòng 3: PVP tăng ST, tốc độ, tấn công, ST vật lý, ST ma pháp',
        'Dòng 4: PVP giảm ST, tốc độ, HP, miễn vật lý, miễn ma pháp',
        'Dòng 5: tốc độ, HP, tấn công, trị liệu, được trị liệu, PVP tăng ST, PVP giảm ST, PVP bạo kích, PVP kháng bạo',
    ] },
];
const FOLLOWER_NAMES = ['Servant Frame', 'Servant Count', 'Servant Cause', 'Servant Fes', 'Servant Pride', 'Servant Brand', 'Grand Servant']; // TAB_Follower.s_Name
const RANDOM_FROM = 2; // bậc đầu tiên có dòng thuộc tính ngẫu nhiên
const BETTER_QUALITY = 6; // từ phẩm S trở lên thì hỏi lại trước khi xây dựng tiếp
const followerBadge = (grade) => `${ICON}UIMyHeroFollower/myherofollower_btn_${grade + 1}.png`;

/** Vị trí cuối của hoạt cảnh mở màn (windows_action): bố cục CSB chỉ lưu vị trí lúc bắt đầu. */
function settleFollower(ui) {
    ui.el('Panel_action').style.bottom = '0px';
    [['Image_pvp_bg', 521, 750.1, 0.5], ['Image_star_up_bg', 521, 510.1, 0]].forEach(([n, x, y, ay]) => {
        const e = ui.el(n);
        Object.assign(e.style, { left: `${x - px(e, 'width') / 2}px`, bottom: `${y - px(e, 'height') * ay}px`, opacity: '1' });
        e.animate([{ opacity: 0, transform: 'translate(38px,150px)' }, { opacity: 1, transform: 'none' }], { duration: 170, easing: 'ease-out' });
    });
    const badge = ui.el('Image_follow_level');
    Object.assign(badge.style, { bottom: `${871.96 - px(badge, 'height') * 0.487}px`, opacity: '1', transform: 'none' });
    badge.animate([{ opacity: 0, transform: 'scale(4)' }, { opacity: 1, transform: 'scale(.92)', offset: 0.7 }, { opacity: 1, transform: 'none' }], { duration: 170 });
}

function paintStars(panel, grade) {
    for (let i = 1; i <= 6; i++) child(panel, `Image_star_${i}`).style.backgroundImage = `url('${uiTex(`ui_myherofollower_${i <= grade ? 10 : 11}.png`)}')`;
}

export async function openHeroFollowerModal(instanceId, onChanged, ctx = {}) {
    let data = await GameApi.getOriginalHeroExpansions(instanceId);
    let fx = null;
    let closed = false;
    const ui = await openHvbvScreen('UIMyHeroFollower', { touchClose: true, animate: false, onClose: () => { closed = true; fx?.dispose(); } });
    settleFollower(ui);
    const all = ui.el('Panel_all');
    const raise = ui.el('Panel_raise');
    const locks = new Set();
    let page = 'all';
    let fresh = false; // vừa xây dựng xong thì chạy hiệu ứng dòng mới
    let bodyModel = '';
    ['Text_add_num', 'Text_minus_num'].forEach(n => ui.hide(n));
    ui.img('Image_hero', `${ICON}HeroRewardHead/herorewardhead_${ctx.baseModelId || ctx.modelId}.png`);
    ui.text('Text_tips', 'Anh hùng cùng tên\nThứ hạng tổng có'); // 4073
    ui.click('Button_ques', () => openRuleModal({ title: 'Grand Servant', sections: FOLLOWER_RULE }));
    ui.click('Button_rank', () => openFollowerRank().catch(e => showToast(e.message || 'Không mở được bảng xếp hạng', true)));

    const update = async (res) => {
        data = res.overview || await GameApi.getOriginalHeroExpansions(instanceId);
        render();
    };
    const costText = (el, c) => {
        el.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.need)}`;
        el.style.color = enough(c) ? '#00ff00' : '#ff0000';
    };

    function renderAll() {
        const f = data.follower;
        const ready = f.grade > 0 || (Number(data.playerLevel) >= 150 && Number(data.heroStars) >= 18);
        const maxed = f.grade >= f.maxGrade;
        child(all, 'Text_follower').textContent = f.title;
        paintStars(child(all, 'Panel_star'), f.grade);
        ui.img('Image_follow_level', followerBadge(f.grade));
        ui.show('Button_recycle', f.grade > 0);
        // 4262 / 4263 khi đầy bậc, 4067 / 4068 khi còn bậc sau
        [['Text_add', 'PVP tăng ST', 0], ['Text_minus', 'PVP giảm ST', 1]].forEach(([n, label, i]) => {
            const now = f.baseAttributes[i] ? num(f.baseAttributes[i]) : '0';
            const next = f.nextAttributes?.[i];
            ui.text(n, maxed || !next ? `#C(#40404B)${label}: #C(#008000)${now}` : `#C(#40404B)${label}: ${now}→#C(#008000)${num(next)}`);
        });
        ['Image_up_1', 'Image_up_2'].forEach(n => ui.show(n, !maxed));

        const panel = ui.el('Panel_jihuo');
        ui.show(panel, !maxed && ready);
        ui.show('Text_have', maxed || !ready);
        ui.text('Text_have', maxed ? 'Đang tăng đến thứ hạng cao nhất' : 'Đạt đến cảnh giới Linh Nguyệt kích hoạt thứ hạng'); // 4258, 4282
        if (!maxed && ready) {
            ui.text('Text_jihuo', f.grade === 0 ? 'Kích hoạt' : 'Truyền vào'); // 231, 4082
            f.upgradeCost.slice(0, 2).forEach((c, i) => {
                const slot = child(panel, `Panel_item_${i + 1}`);
                mountItem(slot, itemCell({ icon: itemIcon(c), quality: c.quality }));
                slot.title = c.name;
                ui.click(slot, () => openGetAway(c.itemId));
                const t = child(panel, `Text_num_${i + 1}`);
                t.style.zIndex = '2';
                costText(t, c);
            });
        }
        for (let i = 1; i <= 5; i++) {
            const s = f.randomStats[i - 1];
            const meta = f.randomMeta?.[i - 1];
            ui.show(child(ui.el(`Image_up_bg_${i}`), 'Image_up_star'), Boolean(s));
            const t = fitText(ui, `Text_describe_${i}`, s ? `${s.name} + ${num({ value: s.value, percent: meta?.percent })}` : `${FOLLOWER_NAMES[RANDOM_FROM + i - 1]} kích hoạt`, 255); // 4076
            t.style.color = s ? `#${s.color}` : '#fff';
        }
    }

    function paintLine(row, i, s, meta) {
        ['LoadingBar_1', 'LoadingBar_2'].forEach(n => ui.hide(child(row, n)));
        const bar = child(row, 'LoadingBar_3');
        ui.show(bar, Boolean(s));
        if (s) bar.querySelector('.hvu-bar').style.width = `${Math.min(100, (s.value / Math.max(1, meta?.max || s.value)) * 100)}%`;
        setAttrIcon(child(row, 'Image_camp'), s ? meta?.icon : 0);
        const grade = child(row, 'Text_att');
        grade.textContent = s ? s.qualityLabel : '???';
        grade.style.color = s ? `#${s.color}` : '#fff';
        fitText({ text: (_n, v) => { const e = child(row, 'Text_load_num'); e.textContent = v; e.style.fontSize = '18px'; return e; } }, '',
            s ? `${s.name} + ${num({ value: s.value, percent: meta?.percent })}` : 'Thuộc tính ngẫu nhiên???', 140); // 382 + 3692
        const text = child(row, 'Text_load_num');
        Object.assign(text.style, { left: '4.2px', width: '140px', justifyContent: 'flex-start' });
    }

    function renderRaise() {
        const f = data.follower;
        const pending = f.pendingStats.length > 0;
        child(raise, 'Text_follower').textContent = f.title;
        paintStars(child(raise, 'Panel_star'), f.grade);
        if (fx && ctx.modelId && bodyModel !== ctx.modelId) {
            bodyModel = ctx.modelId;
            const body = ui.el('Panel_hero_effect');
            loadBody(fx, ctx.modelId)
                .then((d) => { if (!closed) fx.stage.addEffect(d, 'holdon', px(body, 'left') + px(body, 'width') / 2, px(body, 'bottom'), { scale: 0.45, loop: true, z: 1 }); })
                .catch(() => { /* thiếu file Spine: chỉ còn khung nền */ });
        }
        const before = ui.el('Panel_before');
        const after = ui.el('Panel_after');
        for (let i = 1; i <= 5; i++) {
            const s = f.randomStats[i - 1];
            const [b, a] = [child(before, `Panel_att_${i}`), child(after, `Panel_att_${i}`)];
            [b, a, ui.el(i === 1 ? 'Image_go' : `Image_go_${i - 2}`)].forEach(e => ui.show(e, Boolean(s)));
            if (!s) continue;
            paintLine(b, i, s, f.randomMeta?.[i - 1]);
            paintLine(a, i, pending ? f.pendingStats[i - 1] : null, f.pendingMeta?.[i - 1]);
            const lock = child(b, 'Button_lock');
            ui.show(lock, f.randomStats.length > 1);
            lock.style.backgroundImage = `url('${uiTex(`ui_myherofollower_${locks.has(i) ? 16 : 17}.png`)}')`;
            ui.click(lock, () => {
                if (locks.has(i)) locks.delete(i);
                else if (locks.size >= f.randomStats.length - 1) { showToast(`Tối đa chỉ có thể khóa ${locks.size} dòng`, true); return; } // 4128
                else locks.add(i);
                renderRaise();
            });
            if (fresh && pending && !locks.has(i)) {
                const [x, y] = centerOf(a, raise);
                fx?.play(108, x, y, { anim: f.pendingStats[i - 1].quality >= BETTER_QUALITY ? 'animation_1' : 'animation', scale: 0.36, z: 9 });
            }
        }
        fresh = false;

        // Nút Lưu chỉ có khi đang chờ lưu; không khóa dòng nào thì bỏ ô nguyên liệu giữa, dồn hai ô còn lại vào giữa
        const panel = ui.el('Panel_cost');
        const build = child(panel, 'Button_out');
        ui.show(child(panel, 'Button_up'), pending);
        build.style.left = `${(pending ? 158.2 : px(panel, 'width') / 2) - px(build, 'width') / 2}px`;
        const lockCost = locks.size ? (f.lockCosts?.[locks.size - 1] || []) : [];
        const shift = locks.size ? 0 : 80;
        child(panel, 'Text_use').style.left = `${31 - 70 + shift}px`;
        const slots = locks.size ? [f.refreshCost[0], f.refreshCost[1], lockCost[0]] : [f.refreshCost[0], null, f.refreshCost[1]];
        [128, 323, 518].forEach((x, k) => {
            const box = child(panel, `Image_use_${k + 1}`);
            const c = slots[k];
            ui.show(box, Boolean(c));
            box.style.left = `${x - 82 + (k === 0 ? shift : k === 2 ? -shift : 0)}px`;
            if (!c) return;
            const icon = child(box, `Image_item_${k + 1}`);
            icon.style.backgroundImage = `url('${itemIcon(c)}')`;
            icon.title = c.name;
            ui.click(icon, () => openGetAway(c.itemId));
            costText(child(box, `Text_num_${k + 1}`), c);
        });
        ui.click(build, async () => {
            const lack = lacking([...f.refreshCost, ...lockCost]);
            if (lack) { openLack(lack); return; }
            const better = pending && f.pendingStats.some((s, k) => s.quality >= BETTER_QUALITY && s.quality > f.randomStats[k].quality);
            if (better && !await openComicConfirmModal({ title: 'Xây dựng', desc: 'Thuộc tính phẩm chất khá cao chưa lưu, xác nhận tiếp tục xây dựng?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return; // 4129
            await act(() => GameApi.rollHeroFollower(instanceId, [...locks]), async (res) => { fresh = true; await update(res); });
        });
        ui.click(child(panel, 'Button_up'), async () => {
            if (await act(() => GameApi.saveHeroFollower(instanceId), update)) await onChanged?.();
        });
    }

    function render() {
        ui.show(all, page === 'all');
        ui.show(raise, page === 'raise');
        ui.img('Button_all', uiTex(`ui_myherofollower_${page === 'all' ? 2 : 1}.png`));
        ui.img('Button_raise', uiTex(`ui_myherofollower_${page === 'raise' ? 4 : 3}.png`));
        if (page === 'all') renderAll(); else renderRaise();
    }
    ui.click('Button_all', () => { page = 'all'; render(); });
    ui.click('Button_raise', () => {
        if (data.follower.grade < RANDOM_FROM) { showToast('Servant Cause mở tính năng Xây dựng khế ước', true); return; } // 4136
        page = 'raise';
        if (!fx) {
            // Vẽ ngay trên khung nền tướng, dưới tên và sao
            fx = createUiSpineOverlay(raise, 1);
            ['Image_line_1', 'Text_follower', 'Panel_star', 'Image_bg_7', 'Image_bg_8', 'Panel_before', 'Panel_after', 'Panel_cost'].forEach((n) => { child(raise, n).style.zIndex = '1'; });
            raise.append(...['Image_line_1', 'Text_follower', 'Panel_star'].map(n => child(raise, n)));
        }
        render();
    });
    ui.click('Button_jihuo', async () => {
        const before = data.follower;
        const lack = lacking(before.upgradeCost);
        if (lack) { openLack(lack); return; }
        const res = await act(() => GameApi.upgradeHeroFollower(instanceId), update);
        if (!res) return;
        locks.clear();
        playLevelUpSfx(true);
        document.dispatchEvent(new Event('classic:follower-rank')); // danh sách tướng nạp lại nhãn hạng
        openFollowerUp(before, data.follower, data.heroName);
        await onChanged?.();
    });
    ui.click('Button_recycle', () => openFollowerResolve(data, async () => {
        const res = await act(() => GameApi.recycleHeroFollower(instanceId), update);
        if (!res) return false;
        locks.clear();
        document.dispatchEvent(new Event('classic:follower-rank'));
        await onChanged?.();
        showRefund(res, 'THU HỒI THỨ HẠNG');
        return true;
    }));
    render();
    return ui;
}

/** UIMyHeroFollowerUp: tăng thứ hạng thành công. */
async function openFollowerUp(before, after, heroName) {
    let fx = null;
    const ui = await openHvbvScreen('UIMyHeroFollowerUp', { touchClose: true, onClose: () => fx?.dispose() });
    ui.hide('Panel_att');
    ui.hide('Panel_skill_allup');
    fx = createUiSpineOverlay(ui.root, 5);
    const [x, y] = centerOf(ui.el('Panel_starup_effect'), ui.root);
    fx?.play(after.grade === 1 ? 183 : 255, x, y, { anim: after.grade === 1 ? 'animation_1' : 'animation', hold: true });
    ui.text('Text_name', heroName || '');
    ui.text('Text_fight_now', before.title);
    ui.text('Text_fight_next', after.title);
    ui.img('Image_follow_now', followerBadge(before.grade));
    ui.img('Image_follow_after', followerBadge(after.grade));
    const list = listColumn(ui.el('ListView_att'));
    const addRow = (name, now, next, icon) => {
        const row = ui.clone('Panel_att');
        row.root.classList.remove('hvu-hide');
        row.show('Image_att_icon', icon != null);
        if (icon != null) setAttrIcon(row.el('Image_att_icon'), icon);
        fitText(row, 'Text_att', name, 190);
        row.text('Text_att_now', now);
        row.text('Text_att_next', next);
        list.appendChild(row.root);
    };
    after.baseAttributes.forEach((a) => {
        const old = before.baseAttributes.find(b => b.attrId === a.attrId);
        addRow(a.name, old ? num(old) : '0', num(a), a.icon);
    });
    if (after.randomStats.length) addRow('Số lượng thuộc tính ngẫu nhiên', String(before.randomStats.length), String(after.randomStats.length), null); // 4127
}

/** UIMyHeroFollowerResolve: thu hồi thứ hạng, chờ 3 giây mới bấm được. */
async function openFollowerResolve(data, onSure) {
    const f = data.follower;
    let timer = 0;
    const ui = await openHvbvScreen('UIMyHeroFollowerResolve', { touchClose: true, onClose: () => clearInterval(timer) });
    ['ListView_3', 'Panel_item_show'].forEach(n => ui.hide(n));
    ui.text('Text_tips', `#C(#2B2B34)Sau khi thu hồi thứ hạng #C(#008000)${data.heroName}#C(#2B2B34) mọi buff sẽ bị xóa, thứ hạng trở thành trạng thái chưa kích hoạt, `
        + 'đồng thời chỉ trả lại tiêu tốn tăng thứ hạng kích hoạt, #C(#A52A2A)không trả lại tiêu tốn xây dựng khế ước.'); // 4083
    const list = ui.el('ListView_1');
    list.replaceChildren();
    Object.assign(list.style, { display: 'flex', justifyContent: 'center', alignContent: 'center', alignItems: 'center', gap: '12px' });
    f.recycleRefund.forEach((c) => {
        const cell = itemCell({ icon: itemIcon(c), quality: c.quality, count: fmtCompact(c.need) });
        cell.style.position = 'relative';
        cell.title = c.name;
        list.appendChild(cell);
    });
    ui.img('Image_cost_item', `${ICON}Item/item_8002.png`);
    ui.text('Text_num', String(f.recycleCost));
    let left = 3;
    const tick = () => {
        const wait = left > 0;
        ui.enable('Button_Sure', !wait);
        ui.show('Text_sure_again', wait);
        ui.text('Text_sure_again', `Xác nhận (${left})`); // 4277
        ['Image_cost_item', 'Text_sure', 'Text_num'].forEach(n => ui.show(n, !wait));
        if (!wait) clearInterval(timer);
        left -= 1;
    };
    tick();
    timer = setInterval(tick, 1000);
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', async () => { if (await onSure()) ui.close(); });
}
