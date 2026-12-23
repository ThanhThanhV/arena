// Classic — ba nguồn Bảo Khí của bản gốc:
//  - Trận Chiến Chén Thánh: UIWar (chương), UIWarMain (10 ải), UIWarReward (rương sao), UIWarEnd (kết quả)
//  - Kho Báu Đế Vương: UITreasureFete, UITreasureFeteReward, UIITreasureRecord
//  - Cửa Hàng Bảo Khí: UITreasureShop; Sổ tay: UITreasureList

import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal, openShopBuyModal, showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openRankDetail } from './rank.js';

const ICON = '/classic-game/res/icon/';
const itemIcon = (id) => `${ICON}Item/item_${id}.png`;
const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
/** Màu chữ phẩm trên nền tối / nền sáng (TAB_Color theo Quality + 1). */
const QUALITY_COLOR = { 2: '#2f7fd6', 3: '#a03fd8', 4: '#d9581c', 5: '#c81e1e' };

/** TAB_Rule 72 (TAB_Describe 2608..2614). */
const WAR_RULES = [{
    heading: 'Trận Chiến Chén Thánh',
    lines: [
        '1. Mỗi lần khiêu chiến đều tốn 1 lượt khiêu chiến, khiêu chiến thất bại không mất lượt.',
        '2. Sau khi hoàn thành mục tiêu 3 sao ở mỗi ải sẽ mở tính năng càn quét tương ứng, mỗi lần càn quét tốn 1 lượt khiêu chiến.',
        '3. Lượt khiêu chiến được cài lại vào 0h mỗi ngày. Mỗi ngày có thể dùng Kim Cương mua 2 lượt khiêu chiến.',
        '4. Cần vượt tất cả ải chương trước mới mở chương tiếp theo.',
        '5. Ải thứ 10 mỗi chương là ải Boss. Ải Boss có 2 đội địch, cần tiêu diệt tất cả mới có thể vượt ải.',
        '6. Một số chương cần các chương khác đạt số lượng mục tiêu cấp sao chỉ định để mở.',
        '7. Hoàn thành mục tiêu cấp sao ở mỗi chương được nhận thưởng Bảo Khí chỉ định.',
    ],
}];

let warUi = null;
let mainUi = null;
let war = null;
let busy = false;
let disposeMainFx = null;

export function closeGrail() {
    mainUi?.close();
    warUi?.close();
}

function cellOf(it, size = 110) {
    return itemCell({ icon: itemIcon(it.icon), quality: it.quality, count: it.count > 1 ? fmtCompact(it.count) : '', size });
}

function fillItems(list, items, size) {
    if (!list) return;
    css(list, { display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', gap: '8px', alignItems: 'center', overflowX: 'auto', overflowY: 'hidden' });
    list.replaceChildren(...items.map((it) => {
        const c = cellOf(it, size);
        css(c, { position: 'relative', flex: '0 0 auto' });
        c.title = `${it.name} ×${it.count}`;
        return c;
    }));
}

function addDot(el, on, right = -4, top = -4) {
    el?.querySelector(':scope > .gr-dot')?.remove();
    if (!el || !on) return;
    const d = document.createElement('i');
    d.className = 'gr-dot';
    d.style.cssText = `position:absolute;right:${right}px;top:${top}px;width:18px;height:18px;border-radius:50%;background:#e11d48;border:2px solid #fff;box-sizing:border-box;pointer-events:none;z-index:6`;
    el.appendChild(d);
}

const award = (list, title, subtitle = '') => showRewardPopup(null, {
    title, subtitle, items: list.map(a => ({ itemId: a.itemId, name: a.name, quality: a.quality, icon: itemIcon(a.icon), count: a.count })),
});

/** Chạy một thao tác có khóa; trả về true nếu thành công. */
async function act(fn, fallback) {
    let ok = false;
    await withActionLock(async () => {
        try { await fn(); ok = true; } catch (e) { showToast(e.message || fallback, true); }
    });
    return ok;
}

// =====================================================================
// UIWar — danh sách chương
// =====================================================================
export async function openWar() {
    closeGrail();
    try {
        war = await GameApi.getGrailWar();
    } catch (e) {
        showToast(e.message || 'Không tải được Trận Chiến Chén Thánh', true);
        return null;
    }
    if (!war.open) { showToast(war.openText, true); return null; }
    const ui = await openHvbvScreen('UIWar', { touchClose: false, onClose: () => { if (warUi === ui) warUi = null; } });
    warUi = ui;
    ui.hide('Panel_list');
    ui.hide('Button_fund'); // Chiến Lệnh Chén Thánh là gói nạp theo sự kiện, bản này không có
    css(ui.el('Panel_bonus'), { left: '470px', bottom: '62px' });
    ui.click('Button_back', () => ui.close());
    ui.click('Button_tips', () => openRuleModal({ title: 'Quy tắc', sections: WAR_RULES }));
    ui.click('Button_atlas', openRelicBook);
    ui.click('Button_shop', () => openRelicShop());
    ui.click('Button_sacrifice', () => openTreasureFete());
    ui.click('Button_rank', () => openRankDetail('GRAIL', 'Trận Chiến Chén Thánh'));
    ui.click('Button_add', buyFight);
    drawWar();
    const list = ui.el('ListView_list');
    const current = war.stages.filter(s => s.unlocked).length;
    list.children[Math.max(0, current - 1)]?.scrollIntoView({ block: 'center' });
    GameApi.getGrailFete().then(f => addDot(ui.el('Button_sacrifice'), f.free || f.boxes.some(b => b.claimable))).catch(() => {});
    return ui;
}

function drawCounts(ui) {
    ui.text('Text_num', String(war.buyLeft));
    ui.text('Text_item_num', `${war.count}/${war.maxCount}`);
}

function drawWar() {
    const ui = warUi;
    if (!ui) return;
    drawCounts(ui);
    const list = css(ui.el('ListView_list'), { overflowY: 'auto' });
    const top = list.scrollTop;
    list.replaceChildren(...war.stages.map((s) => {
        const row = ui.clone('Panel_list');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.img('Image_bg', `${ICON}UIWar/war_${s.banner}.png`);
        css(row.el('Image_bg'), { backgroundSize: '100% 100%' });
        row.text('Text_chapter_num', s.name);
        row.show('Image_perfect', s.unlocked && s.stars >= s.maxStars);
        row.show('Image_mask', !s.unlocked);
        row.hide('Button_reward_mask');
        const need = s.clearedPrevious ? `Tổng cấp sao đạt ${s.progress} sao mở khóa`
            : `Mở khóa khi vượt toàn bộ ải chương trước và tổng cấp sao đạt ${s.progress}`;
        css(row.text('Text_notice', need), { fontSize: '19px', whiteSpace: 'nowrap', justifyContent: 'flex-end' });
        row.text('Text_ten_tips', s.name);
        const box = css(row.el('Button_reward'), { bottom: '60px' });
        row.show(box, s.unlocked);
        addDot(box, s.boxes.some(b => b.claimable));
        row.click(box, () => openStarBoxes(s.stage));
        row.click(row.root, () => { if (s.unlocked) openWarMain(s.stage); else showToast(need, true); });
        return row.root;
    }));
    list.scrollTop = top;
}

const stageOf = (id) => war.stages.find(s => s.stage === id);

function applyWar(next) {
    war = next;
    drawWar();
    if (mainUi) drawMain();
}

async function buyFight() {
    if (war.count >= war.maxCount) { showToast('Lượt khiêu chiến hiện tại đã đầy', true); return false; }
    if (war.buyLeft <= 0) { showToast('Lượt mua không đủ', true); return false; }
    const ok = await openComicConfirmModal({
        title: 'Mua lượt khiêu chiến', desc: `Tốn ${war.buyPrice} Kim Cương mua 1 lượt khiêu chiến?`,
        confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
    });
    if (!ok) return false;
    return act(async () => { applyWar(await GameApi.buyGrailFight()); await refreshState(); }, 'Không mua được lượt');
}

/** Còn lượt thì đi tiếp, hết lượt thì hỏi mua như bản gốc. */
const ensureFight = async () => war.count > 0 || (war.buyLeft > 0 ? buyFight() : (showToast('Lượt mua không đủ', true), false));

// =====================================================================
// UIWarReward — rương sao của chương
// =====================================================================
async function openStarBoxes(stageId) {
    const ui = await openHvbvScreen('UIWarReward');
    ui.hide('Panel_list');
    ui.hide('Panel_item');
    const draw = () => {
        const s = stageOf(stageId);
        css(ui.el('ListView_list'), { overflowY: 'auto' }).replaceChildren(...s.boxes.map((b) => {
            const row = ui.clone('Panel_list');
            css(row.root, { position: 'relative', flex: '0 0 auto', height: '142px' });
            css(row.text('Text_target', `Đạt ${b.star} mục tiêu cấp sao (${Math.min(s.stars, b.star)}/${b.star})`), { whiteSpace: 'nowrap', justifyContent: 'flex-start' });
            fillItems(css(row.el('ListView_item'), { width: '410px', height: '84px' }), b.reward, 80);
            row.show('Image_get', b.claimed);
            row.show('Button_complete', b.claimable);
            row.show('Button_no', !b.claimed && !b.claimable);
            row.click('Button_complete', () => claimBox(stageId, b.pos, draw));
            row.click('Button_no', () => { ui.close(); if (!mainUi) openWarMain(stageId); });
            return row.root;
        }));
    };
    draw();
}

const claimBox = (stageId, pos, after) => act(async () => {
    const r = await GameApi.claimGrailStarBox(stageId, pos);
    applyWar(r.war);
    after?.();
    await refreshState();
    award(r.award, 'PHẦN THƯỞNG');
}, 'Không nhận được thưởng');

// =====================================================================
// UIWarMain — bản đồ 10 ải của một chương
// =====================================================================
let stageId = 1;
let levelId = 1;

async function openWarMain(stage) {
    mainUi?.close();
    const ui = await openHvbvScreen('UIWarMain', {
        touchClose: false,
        onClose: () => { disposeMainFx?.(); disposeMainFx = null; if (mainUi === ui) mainUi = null; },
    });
    mainUi = ui;
    ['Panel_inform_reward', 'Panel_reward_item', 'Panel_item'].forEach(n => ui.hide(n));
    css(ui.el('Panel_bonus'), { left: '470px', bottom: '140px' });
    css(ui.el('Button_right'), { transform: 'scaleX(-1)' });
    ui.click('Button_back', () => ui.close());
    ui.click('Button_details', () => openRuleModal({ title: 'Quy tắc', sections: WAR_RULES }));
    ui.click('Button_left', () => selectStage(stageId - 1));
    ui.click('Button_right', () => selectStage(stageId + 1));
    ui.click('Button_add', buyFight);
    ui.click('Panel_reward_touch', () => ui.hide('Panel_inform_reward'));
    ui.click('Button_challenge', () => prepareFight(stageId, levelId));
    ui.click('Button_mop', sweep);
    selectStage(stage);
}

function selectStage(stage) {
    const s = stageOf(stage);
    if (!s?.unlocked) return;
    stageId = stage;
    levelId = (s.levels.find(l => !l.cleared) || s.levels[s.levels.length - 1]).level;
    drawMain();
}

function drawMain() {
    const ui = mainUi;
    const s = stageOf(stageId);
    if (!ui || !s) return;
    ui.text('Text_chapter', s.name);
    drawCounts(ui);
    ui.show('Button_left', stageId > 1);
    ui.show('Button_right', Boolean(stageOf(stageId + 1)?.unlocked));
    for (const l of s.levels) {
        const p = ui.el(`Panel_forts_${l.level}`);
        const q = (n) => p.querySelector(`[data-n="${n}"]`);
        p.classList.toggle('hvu-hide', !(l.cleared || l.unlocked));
        const num = q('Text_num');
        if (num) css(num, { fontSize: '20px' }).textContent = l.name;
        for (let i = 1; i <= 3; i++) q(`Image_star_light_${i}`).classList.toggle('hvu-hide', i > l.stars);
        q('Image_arrow').classList.toggle('hvu-hide', l.level !== levelId);
        ui.click(p, () => {
            if (levelId !== l.level) { levelId = l.level; drawMain(); return; }
            if (l.stars >= l.conditions.length) showToast('Đã vượt ải hoàn mỹ');
            else prepareFight(stageId, l.level);
        });
    }
    // thông tin ải đang chọn
    const l = s.levels[levelId - 1];
    ui.text('Text_level', `Ải ${l.level}`);
    css(ui.text('Text_fight', `Đề xuất lực chiến: ${l.recommend.toLocaleString('vi-VN')}`), { left: '405px', width: '290px', fontSize: '20px', justifyContent: 'flex-end', whiteSpace: 'nowrap' });
    ui.img('Image_character', `${ICON}UIWarMain/warmain_${l.picture}.png`);
    for (let i = 1; i <= 3; i++) {
        const c = l.conditions[i - 1];
        css(ui.text(`Text_condition_${i}`, c ? c.text : ''), { whiteSpace: 'nowrap', justifyContent: 'flex-start' });
        ui.show(`Image_star_${i}`, Boolean(c?.done));
        ui.show(`Image_star_dark_${i}`, Boolean(c && !c.done));
    }
    const perfect = l.stars >= l.conditions.length;
    css(ui.text('Text_first', l.cleared ? 'Thưởng' : 'Vượt lần đầu'), { fontSize: '17px', bottom: '268px', whiteSpace: 'nowrap' });
    fillItems(css(ui.el('ListView_first'), { bottom: '190px' }), l.cleared ? l.sweepReward : l.firstReward, 74);
    ui.show('Button_mop', perfect);
    ui.show('Button_challenge', !perfect);
    // rương sao trên cùng
    const last = s.boxes[s.boxes.length - 1].star;
    ui.text('Text_star_num', `${s.stars}/${last}`);
    css(ui.el('LoadingBar_5').querySelector('.hvu-bar'), { width: `${Math.min(100, s.stars / last * 100)}%` });
    disposeMainFx?.();
    disposeMainFx = null;
    const ready = s.boxes.filter(b => b.claimable);
    s.boxes.forEach((b) => {
        const p = ui.el(`Panel_box_${b.pos}`);
        const q = (n) => p.querySelector(`[data-n="${n}"]`);
        css(p, { left: `${20 + 320 * b.star / last - 30}px` });
        q('Text_num').textContent = b.star;
        ui.img(q('Image_box'), `${ICON}Box/box_${b.claimed ? 'open_' : ''}${b.pos}.png`);
        q('Image_box').classList.toggle('hvu-hide', b.claimable);
        ui.click(p, () => { if (b.claimable) claimBox(stageId, b.pos); else previewBox(b); });
    });
    if (ready.length) {
        const fx = createUiSpineOverlay(ui.root, 5, 1, { band: [1010, 200] });
        ready.forEach(b => fx?.play(94, 33.6 + 20 + 320 * b.star / last, 1060.4 + 28, { anim: `box_${b.pos}`, loop: true, scale: 0.6 }));
        disposeMainFx = () => fx?.dispose();
        // hiệu ứng rương không nạp được thì vẫn phải thấy rương
        if (!fx) ready.forEach(b => ui.el(`Panel_box_${b.pos}`).querySelector('[data-n="Image_box"]').classList.remove('hvu-hide'));
    }
}

function previewBox(b) {
    const ui = mainUi;
    const list = ui.el('ListView_reward');
    css(ui.show('Panel_inform_reward'), { left: `${20 + (b.pos - 1) * 60}px`, bottom: '956px', zIndex: 8 });
    const w = b.reward.length * 100 + 12;
    css(ui.el('Image_reward_bg'), { width: `${w}px` });
    css(list, { display: 'flex', flexDirection: 'row', width: `${w - 10}px` });
    list.replaceChildren(...b.reward.map((it) => {
        const c = ui.clone('Panel_reward_item');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        const cell = cellOf(it, 74);
        css(cell, { position: 'absolute', left: '13px', top: '0' });
        c.el('Panel_item').replaceWith(cell);
        css(c.text('Text_item_name', it.name), { fontSize: '13px', whiteSpace: 'nowrap', overflow: 'hidden', width: '98px', left: '1px' });
        c.root.title = it.name;
        return c.root;
    }));
}

async function sweep() {
    if (!await ensureFight()) return;
    await act(async () => {
        const r = await GameApi.sweepGrailWar(stageId, levelId);
        applyWar(r.war);
        await refreshState();
        award(r.award, 'CÀN QUÉT', stageOf(stageId).levels[levelId - 1].name);
    }, 'Không càn quét được');
}

/** Bản gốc mở màn bày trận trước để người chơi chọn đội theo mục tiêu sao. */
async function prepareFight(stage, level) {
    if (busy || !await ensureFight()) return;
    const l = stageOf(stage).levels[level - 1];
    try {
        await openLine({ onBattle: () => fight(stage, level) });
        const todo = l.conditions.filter(c => !c.done).map(c => c.text);
        if (todo.length) showToast(`Mục tiêu: ${todo.join(' • ')}`);
    } catch (e) {
        showToast(e.message || 'Không mở được đội hình', true);
    }
}

async function fight(stage, level) {
    if (busy) return;
    busy = true;
    try {
        const res = await GameApi.challengeGrailWar(stage, level);
        const opts = {
            host: document.getElementById('classicRoot'), ground: 12000, playerName: state.data?.profile?.username || 'Bạn',
        };
        const finish = async () => { busy = false; applyWar(res.war); await refreshState(); };
        const last = res.battles.length - 1;
        const show = (i) => playBattle({ ...res.battles[i], originalAward: res.award }, {
            ...opts,
            title: res.battles[i].stageTitle,
            // thắng đội đầu của ải Boss thì vào thẳng đội thứ hai
            customWin: async (close) => {
                if (i < last) { nextWave = true; close(); await show(i + 1); return; }
                await openWarEnd(res, close);
            },
            onClose: () => { if (nextWave) { nextWave = false; return; } finish(); },
            onReplay: async () => { await finish(); await fight(stage, level); },
        });
        let nextWave = false;
        await show(0);
    } catch (e) {
        busy = false;
        if (String(e?.message || '').includes('Chưa bày trận')) {
            showToast('Chưa bày trận — hãy xếp đội hình trước khi chiến đấu.', true);
            await openLine({ onBattle: () => fight(stage, level) });
        } else showToast(e.message || 'Không thể khiêu chiến', true);
    }
}

async function openWarEnd(res, closeBattle) {
    let fx = null;
    const ui = await openHvbvScreen('UIWarEnd', { zIndex: 1500, onClose: () => { fx?.dispose(); closeBattle(); } });
    ui.hide('Panel_goods');
    ui.hide('Button_data');
    ui.click('Button_sure', () => ui.close());
    ui.click('Button_back', () => ui.close());
    for (let i = 1; i <= 3; i++) {
        const c = res.conditions[i - 1];
        css(ui.text(`Text_cond_${i}`, c ? c.text : ''), { whiteSpace: 'nowrap', justifyContent: 'flex-start' });
        ui.show(`Image_star_light_${i}`, Boolean(c?.done));
        ui.show(`Image_star_dark_${i}`, Boolean(c));
    }
    css(ui.el('ListView_reward'), { display: 'flex', flexDirection: 'row', justifyContent: 'center' }).replaceChildren(...res.award.map((a) => {
        const c = ui.clone('Panel_goods');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        mountItem(c.el('Panel_item'), cellOf(a));
        c.show('Image_21', res.firstClear);
        c.show('Text_name');
        css(c.text('Text_name', a.name), { fontSize: '16px', whiteSpace: 'nowrap', width: '116px', left: '0', overflow: 'hidden', justifyContent: 'center' });
        return c.root;
    }));
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [700, 260] });
    fx?.play(7, 351, 829, { anim: 'animation_2', hold: true });
}

// =====================================================================
// UITreasureFete — Kho Báu Đế Vương
// =====================================================================
export async function openTreasureFete() {
    let d;
    try { d = await GameApi.getGrailFete(); } catch (e) { showToast(e.message || 'Không tải được Kho Báu Đế Vương', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    let fx = null;
    let playing = false;
    const ui = await openHvbvScreen('UITreasureFete', { onClose: () => { fx?.dispose(); fx = null; drawWar(); } });
    ui.img('Image_title', uiTex('icon_uititle_title_151.png'));
    ui.hide('Panel_thing');
    const panel = ui.el('Panel_action');
    // chén nằm sau tên và rương nên canvas chèn ngay trước Panel_cup_effect
    fx = createUiSpineOverlay(panel, 'auto', 1, { band: [560, 480] });
    if (fx) panel.insertBefore(fx.canvas, ui.el('Panel_cup_effect'));
    const idle = () => fx?.play(169, 360, 810, { anim: 'animation_1', loop: true, tag: 'cup' });
    idle();

    const draw = () => {
        ui.text('Text_num', String(d.total));
        const icon = ui.el('Panel_icon');
        ui.img(icon.querySelector('[data-n="Image_icon"]'), itemIcon(1060));
        icon.querySelector('[data-n="Text_num_1"]').textContent = fmtCompact(d.keys);
        css(ui.text('Text_must', `#C(#FFFFFF)Rút thêm #C(#07F407)${d.luckyLeft}#C(#FFFFFF) lần sẽ nhận được #C(#FFA500)Ưu Tú#C(#FFFFFF) trở lên`), { whiteSpace: 'nowrap', fontSize: '19px' });
        css(ui.text('Text_tips', `Thám hiểm sẽ ưu tiên dùng Chìa Khóa Kho Báu, Thám hiểm Kim Cương giới hạn mỗi ngày ${d.gemLimit} lần, dùng Kim Cương ưu đãi 10 lần giảm 10%`),
            { width: '500px', height: '44px', bottom: '-10px', whiteSpace: 'normal', fontSize: '16px', lineHeight: '1.25', justifyContent: 'flex-start' });
        ui.text('Text_num_times', `#C(#00D300)${d.gemUsed}/${d.gemLimit}`);
        ui.show('Text_free', d.free);
        ui.show('Image_use_1', !d.free);
        addDot(ui.el('Button_one'), d.free);
        ui.img('Icon_use_1', itemIcon(d.costOne.icon));
        // Text_num_2/3 trùng tên với số mốc của thanh tích lũy nên phải tìm trong đúng khung
        ui.text(ui.el('Image_use_1').querySelector('[data-n="Text_num_2"]'), String(d.costOne.amount));
        ui.img('Icon_use_2', itemIcon(d.costTen.icon));
        ui.text(ui.el('Image_use_2').querySelector('[data-n="Text_num_3"]'), String(d.costTen.amount));
        ui.show('Image_discount', d.costTen.gems);
        ui.text('Text_discount', '-10%');
        [1, 2].forEach((i) => {
            const log = d.serverLog[i - 1];
            css(ui.text(`Text_svr_log_${i}`, log ? `#C(#1A954A)${log.player}#C(#FFF4C1) nhận được #C(${QUALITY_COLOR[log.quality] || '#fff4c1'})${log.item}×${log.count}` : ''),
                { whiteSpace: 'nowrap', fontSize: '18px' });
        });
        fillItems(ui.el('ListView_reward'), d.showItems, 96);
        // thanh tích lũy: LoadingBar trong CSB nằm ngang rồi xoay đứng
        const max = d.boxes[d.boxes.length - 1].num;
        css(ui.el('LoadingBar_1').querySelector('.hvu-bar'), { width: `${Math.min(100, d.total / max * 100)}%` });
        d.boxes.forEach((b) => {
            const box = ui.el(`Image_box_${b.pos}`);
            const q = (n) => box.querySelector(`[data-n="${n}"]`);
            ui.el(`Image_gun_${b.pos}`).querySelector('.hvu-text').textContent = b.num;
            q('Image_box_open').classList.toggle('hvu-hide', !b.claimed);
            q('Image_box_close').classList.toggle('hvu-hide', b.claimed);
            css(q('Image_box_close'), { filter: b.claimable ? 'drop-shadow(0 0 6px #ffd84a) brightness(1.2)' : '' });
            addDot(box, b.claimable, 0, 0);
            ui.click(box, () => {
                if (!b.claimable) { award(b.reward, b.claimed ? 'ĐÃ NHẬN' : `TÍCH LŨY ${b.num} LƯỢT`, `Hiện có ${d.total} lượt`); return; }
                act(async () => {
                    const r = await GameApi.claimGrailFeteBox(b.pos);
                    d = r.fete;
                    draw();
                    award(r.award, 'PHẦN THƯỞNG');
                }, 'Không nhận được thưởng');
            });
        });
    };

    const explore = async (count) => {
        if (playing) return;
        playing = true;
        const ok = await act(async () => {
            const r = await GameApi.drawGrailFete(count);
            d = r.fete;
            draw();
            refreshState();
            await new Promise((resolve) => {
                const timer = setTimeout(resolve, 2500); // hiệu ứng lỗi hoặc máy chậm vẫn ra thưởng
                if (!fx) { clearTimeout(timer); resolve(); return; }
                fx.play(169, 360, 810, { anim: 'animation_2', tag: 'cup', hold: true, onComplete: () => { clearTimeout(timer); resolve(); } });
            });
            idle();
            openFeteReward(r, () => explore(count));
        }, 'Không thám hiểm được');
        playing = false;
        return ok;
    };
    ui.click('Button_one', () => explore(1));
    ui.click('Button_ten', () => explore(10));
    ui.click('Button_add', () => showToast('Chìa Khóa Bảo Khố nhận từ hoạt động và quà; thiếu Chìa Khóa sẽ dùng Kim Cương.'));
    ui.click('Button_click', () => openFeteRecord(d));
    ui.click('Button_details', () => openRuleModal({
        title: 'Kho Báu Đế Vương',
        sections: [{
            heading: 'Xem thưởng',
            lines: ['Mảnh Bảo Khí', 'Đá Tẩy Luyện Bảo Khí', '[Thường] Bảo Khí 1 sao toàn hệ', '[Ưu Tú] Bảo Khí 1 sao toàn hệ', '[Hoàn Mỹ] Bảo Khí 1 sao toàn hệ', 'Linh Hồn Bảo Khí']
                .map((n, i) => `${n}: ${d.showRates[i]}%`),
        }],
    }));
    draw();
    return ui;
}

async function openFeteReward(res, again) {
    let fx = null;
    const ui = await openHvbvScreen('UITreasureFeteReward', { onClose: () => fx?.dispose() });
    ui.hide('Panel_goods');
    ui.click('Button_1', () => ui.close());
    ui.text('Text_again', res.count === 10 ? 'Thám Hiểm 10 lần' : 'Thám Hiểm 1 lần');
    ui.click('Button_1_0', () => { ui.close(); again(); });
    css(ui.el('ListView_reward'), {
        display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '4px 10px', alignContent: 'flex-start', justifyContent: 'center', overflowY: 'auto',
    }).replaceChildren(...res.award.map((a) => {
        const c = ui.clone('Panel_goods');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        mountItem(c.el('Panel_item'), cellOf(a));
        css(c.text('Text_name', a.name), { fontSize: '15px', whiteSpace: 'normal', lineHeight: '1.1', textAlign: 'center', width: '116px', left: '-15px', color: '#fff' });
        c.root.title = a.name;
        return c.root;
    }));
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [740, 280] });
    fx?.play(6, 360, 872, { anim: 'animation_1', hold: true });
}

async function openFeteRecord(d) {
    const ui = await openHvbvScreen('UIITreasureRecord');
    ui.img('Image_title', uiTex('icon_uititle_title_153.png'));
    ui.text('Text_title', 'Ghi chép cá nhân');
    ui.text('Text_title_1', 'Ghi chép toàn server');
    ui.hide('Panel_explain');
    const fill = (list, rows, text) => css(ui.el(list), { overflowY: 'auto' }).replaceChildren(...rows.map((r) => {
        const c = ui.clone('Panel_explain');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        css(c.text('Text_explain', text(r)), { fontSize: '15px', whiteSpace: 'nowrap', justifyContent: 'flex-start' });
        return c.root;
    }));
    const item = (r) => `#C(${QUALITY_COLOR[r.quality] || '#2B2B34'})${r.item}×${r.count}`;
    fill('ListView_personal', d.myLog, r => `#C(#2B2B34)Nhận ${item(r)}`);
    fill('ListView_all', d.serverLog, r => `#C(#2B2B34)Chúc mừng #C(#1A954A)${r.player} #C(#2B2B34)nhận được ${item(r)}`);
}

// =====================================================================
// UITreasureShop — Cửa Hàng Bảo Khí (12 bộ, đổi bằng Mảnh Bảo Khí)
// =====================================================================
const SUITS = ['Mộ Quang', 'Hỏa Diệm', 'Khởi Nguyên', 'Ma Thuật', 'Phản Bội', 'Ma Nữ', 'Ảo Số', 'Thánh Đường', 'Linh Cốt', 'Song Nhẫn', 'Bảo Thạch', 'Cứu Thục'];
const PERIOD = { 1: 'ngày', 2: 'tuần', 3: 'tháng' };

function drawTabs(ui, labels, selected, onPick) {
    const list = css(ui.el('ListView_star_level'), { display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', overflowX: 'auto', overflowY: 'hidden' });
    const left = list.scrollLeft;
    list.replaceChildren(...labels.map((name, i) => {
        const t = ui.clone('Panel_star_level');
        css(t.root, { position: 'relative', flex: '0 0 auto' });
        const b = css(t.el('Button_week'), { filter: i === selected ? 'brightness(1.3) saturate(1.3)' : 'brightness(.85)' });
        t.text('Text_week', name);
        t.click(b, () => onPick(i));
        return t.root;
    }));
    list.scrollLeft = left;
}

export async function openRelicShop(suit = 1) {
    let d;
    const load = async (n) => { d = await GameApi.getGrailShop(n); };
    try { await load(suit); } catch (e) { showToast(e.message || 'Không tải được Cửa Hàng Bảo Khí', true); return null; }
    const ui = await openHvbvScreen('UITreasureShop');
    ui.img('Image_title', `${ICON}UITitle/title_136.png`);
    ui.hide('Panel_star_level');
    ui.hide('Panel_content');
    ui.hide('Button_add');
    ui.img(ui.all('Image_diamond').find(e => !e.closest('[data-n="Panel_content"]')), itemIcon(1058));
    css(ui.text('Text_tips', '#C(#4D4D4D)Mua được Bảo Khí cùng loại có #C(#1A954A)phẩm ngẫu nhiên'), { whiteSpace: 'nowrap', fontSize: '18px', justifyContent: 'flex-end' });
    const draw = () => {
        ui.text('Text_deposit', fmtCompact(d.shards));
        drawTabs(ui, SUITS, d.suit - 1, (i) => act(async () => { await load(i + 1); draw(); ui.el('ListView_commodity').scrollTop = 0; }, 'Không tải được cửa hàng'));
        const list = css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto' });
        list.replaceChildren(...d.goods.map((g) => {
            const c = ui.clone('Panel_content');
            css(c.root, { position: 'relative', flex: '0 0 auto', height: '156px' });
            mountItem(c.el('Panel_commodity'), cellOf(g.item));
            css(c.text('Text_name', g.random ? g.item.name.replace(/^\[[^\]]*\] /, '') : g.item.name),
                { fontSize: '17px', width: '150px', whiteSpace: 'normal', lineHeight: '1.1', justifyContent: 'flex-start', textAlign: 'left' });
            c.img('Image_diamond', itemIcon(1058));
            css(c.text('Text_race', String(g.price)), { color: d.shards < g.price ? '#c81e1e' : '' });
            const sold = g.buyLimit > 0 && g.bought >= g.buyLimit;
            ['Image_mask', 'Image_discount', 'Text_discount'].forEach(n => c.show(n, sold));
            c.show('Text_lock', g.buyLimit > 0);
            if (g.buyLimit > 0) css(c.text('Text_lock', `Mỗi ${PERIOD[g.limitType] || 'lượt'}: ${g.bought}/${g.buyLimit}`), { fontSize: '15px', whiteSpace: 'nowrap', left: '150px', bottom: '64px', justifyContent: 'flex-start', width: '140px' });
            c.click(c.root, () => {
                if (sold) { showToast('Bán hết', true); return; }
                if (d.shards < g.price) { showToast('Mảnh Bảo Khí không đủ', true); return; }
                openShopBuyModal({
                    name: g.item.name, icon: itemIcon(g.item.icon), quality: g.item.quality, unitPrice: g.price,
                    currencyIcon: itemIcon(1058), currencyName: 'Mảnh Bảo Khí', balance: d.shards, minLimit: 1,
                    maxLimit: Math.min(99, g.buyLimit > 0 ? g.buyLimit - g.bought : 99), confirmLabel: 'Mua',
                    onBuy: (n) => act(async () => {
                        const r = await GameApi.buyGrailGoods(g.id, n);
                        d = r.shop;
                        draw();
                        await refreshState();
                        award(r.award, 'CỬA HÀNG BẢO KHÍ');
                    }, 'Không mua được'),
                });
            });
            return c.root;
        }));
    };
    draw();
    return ui;
}

// =====================================================================
// UITreasureList — Sổ tay Bảo Khí Hoàn Mỹ theo sao
// =====================================================================
let bookData = null;
async function openRelicBook() {
    if (!bookData) {
        const r = await fetch('/classic/data/original-c10.json').then(x => x.json()).catch(() => null);
        if (!r) { showToast('Không tải được Sổ tay', true); return; }
        bookData = { relics: r.treasures.filter(t => t.grade === 3), suits: r.treasureSuitAtts, skills: new Map(r.treasureSkills.map(s => [s.id, s])) };
    }
    const ui = await openHvbvScreen('UITreasureList');
    ui.img('Image_title', `${ICON}UITitle/title_133.png`);
    ui.hide('Panel_star_level');
    ui.hide('Panel_content');
    let star = 1;
    const draw = () => {
        drawTabs(ui, [1, 2, 3, 4].map(n => `Bảo Khí ${n} sao`), star - 1, (i) => { star = i + 1; draw(); });
        const list = css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto' });
        list.replaceChildren(...bookData.relics.filter(t => t.star === star).map((t) => {
            const c = ui.clone('Panel_content');
            css(c.root, { position: 'relative', flex: '0 0 auto', height: '156px' });
            c.hide('Image_mask');
            mountItem(c.el('Panel_commodity'), itemCell({ icon: itemIcon(t.icon), quality: t.quality, count: '★'.repeat(t.star) }));
            css(c.text('Text_name', t.name), { fontSize: '17px', width: '150px', whiteSpace: 'normal', lineHeight: '1.1', justifyContent: 'flex-start', textAlign: 'left' });
            c.img('Image_diamond', `${ICON}UITreasureSuit/treasuresuit_${t.setType}.png`);
            css(c.el('Image_diamond'), { backgroundSize: 'contain', backgroundRepeat: 'no-repeat' });
            css(c.text('Text_race', `${t.setName} Bộ Đồ`), { fontSize: '16px', whiteSpace: 'nowrap', justifyContent: 'flex-start' });
            c.click(c.root, () => openRuleModal({ title: t.name, sections: [{ heading: `Hiệu quả bộ ${t.setName} ${t.star} sao`, lines: suitLines(t) }] }));
            return c.root;
        }));
        list.scrollTop = 0;
    };
    draw();
}

const ATTR = { 11: 'Công', 12: 'Thủ', 102: 'Bạo kích', 111: 'Trị liệu' };
const suitLines = (t) => bookData.suits.find(s => s.setType === t.setType && s.star === t.star).bonuses.map(([n, kind, id, value]) => {
    const sk = bookData.skills.get(id);
    return `${n} món: ${kind === 1 ? `${ATTR[id] || 'Thuộc tính'} +${value / 100}%` : `${sk.name} — ${sk.desc}`}`;
});
