// Classic — Thợ Săn × Thí Luyện. Dựng theo UIHookHunter.lua (sân chạy), UIHookHunterFight, UIHookHunterSweep, UIHookHunterShop, UIHookHunterRank.
// Nối /api/original/hunter và tiệm #40.
import { GameApi } from '../core/api.js';
import { openShopBuyModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, addDot, column, css, gray, itemOf, midText, num, itemIcon, rowClone, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createField, loadTeam, runField } from '../engine/run-field.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLevelRank } from './level-rank.js';
import { openLine } from './line.js';

const FIGHT_GROUND = 2003;
const SHOP = 40;
const SKIP_KEY = 'hunter-skip-line';
const NO_TRY = 'Thí luyện hôm nay kết thúc, doanh trại đang nghỉ ngơi……';
const MAP = '/classic-game/res/map/map_';

let mainUi = null;
let data = null;
let field = null;
let fx = null;
let busy = false;

const nowrap = (el, o = {}) => css(el, { whiteSpace: 'nowrap', ...o });
const resting = () => data.triesLeft === 0 || !data.floor;

export function closeHunter() { mainUi?.close(); }

export async function openHunter() {
    closeHunter();
    let d;
    try { d = await GameApi.getHunter(); } catch (e) { showToast(e.message || 'Không tải được Thợ Săn × Thí Luyện', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIHookHunter', {
        touchClose: false,
        onClose: () => {
            if (field) { field.closed = true; field.stage?.dispose(); field = null; }
            fx?.dispose();
            fx = null;
            if (mainUi === ui) mainUi = null;
        },
    });
    mainUi = ui;
    data = d;
    busy = false;
    ui.root.classList.add('rf');
    ['Image_stop', 'Button_fund', 'Panel_player_hurt', 'Image_cost_item', 'Image_item_action'].forEach(n => ui.hide(n));
    ui.img('Image_fight_front', `${MAP}front_${d.map}.png`);
    [1, 2].forEach((i) => { ui.img(`Image_fight_up_${i}`, `${MAP}up_${d.map}.png`); ui.img(`Image_fight_down_${i}`, `${MAP}down_${d.map}.png`); });
    ui.click('Button_back', () => ui.close());
    ui.click('Button_shop', openShop);
    ui.click('Button_sweep', openSweep);
    ui.click('Button_challenge', openFight);
    ui.click('Text_look_hurt', openRank);
    midText(ui, 'Text_shop', 'Tiệm Thí Luyện', 84, { fontSize: '14px' });
    midText(ui, 'Text_back', 'Rời bản đồ', 84, { fontSize: '17px' });
    midText(ui, 'Text_hurt_rank_des', 'XH vượt ải', 192, { fontSize: '18px' });
    fx = createUiSpineOverlay(ui.root, 5, 1);
    fx.play(235, 360, 640, { scale: 2.7, anim: 'animation' });
    field = { host: ui.root, running: true, foes: [], heroes: [] };
    if (createField(field, ui.el('Panel_run'))) {
        const mine = field;
        loadTeam(mine).then(() => { if (!mine.closed) void runField(mine); }).catch(() => {});
    }
    draw();
    drawRank();
    return ui;
}

function draw() {
    const ui = mainUi;
    if (!ui) return;
    const free = data.triesLeft < 0;
    midText(ui, 'Text_title', data.floor ? `Ải ${num(data.floor)}` : 'Đã vượt toàn bộ ải', 273);
    nowrap(ui.text('Text_time', free ? '' : 'Lượt vượt ải hôm nay:'), { justifyContent: 'flex-end' });
    nowrap(ui.text('Text_time_num', free ? '' : `${data.triesLeft}/${data.tries}`), { color: data.triesLeft ? '#00ff05' : '#ff221d', justifyContent: 'center' });
    nowrap(ui.text('Text_time_tips', free ? '' : `(Sau ải ${data.freeAfter} không hạn chế)`), { fontSize: '19px' });
    nowrap(ui.text('Text_challenge', data.floor ? 'Bắt đầu khiêu chiến' : 'Đã vượt hết'), { justifyContent: 'center', fontSize: '20px' });
    gray(ui.el('Button_challenge'), !data.floor);
    ui.show('Panel_sweep', data.passed > 0 && data.sweepsLeft > 0);
    nowrap(ui.el('Text_sweep'), { fontSize: '15px' });
    nowrap(ui.text('Text_buy_num', `${data.sweepsLeft}/${data.sweeps}`), { color: '#00ff05', fontSize: '15px' });
    addDot(ui.el('Button_sweep'), data.sweepsLeft > 0);
    // hết lượt: đội dừng chân cắm trại (hiệu ứng 228)
    const rest = resting();
    ui.show('Panel_run', !rest);
    if (field) {
        field.foes = data.foes.map(m => `sanim_${m.modelId}`);
        field.running = !rest;
        ui.root.classList.toggle('hk-stop', rest);
        if (field.stage) field.stage.speed = rest ? 0 : 1;
    }
    if (rest && !ui.camp) { ui.camp = true; fx?.play(228, 375, 481, { anim: 'animation', loop: true, z: 1 }); }
}

async function drawRank() {
    let board;
    try { board = await GameApi.getRankBoard('HUNTER'); } catch { return; }
    const ui = mainUi;
    if (!ui) return;
    ui.show('Text_no', !board.entries.length);
    column(ui.el('ListView_hurt_rank'), board.entries.slice(0, 3).map((e, i) => {
        const row = rowClone(ui, 'Panel_player_hurt');
        row.img('Image_rank_num', uiTex(`number_${i + 1}.png`));
        nowrap(row.text('Text_player_name', e.name));
        nowrap(row.text('Text_hurt_num', `Ải ${num(e.valueText)}`));
        return row.root;
    }));
}

const openRank = () => openLevelRank('UIHookHunterRank', 'HUNTER', v => `Ải ${num(v)}`, `Ải ${num(data.passed)}`);

// ------------------------------------------------------------------ khiêu chiến

const readSkip = () => { try { return localStorage.getItem(SKIP_KEY) === '1'; } catch { return false; } };

async function openFight() {
    if (busy || !data.floor) return;
    if (!data.triesLeft) { showToast(NO_TRY, true); return; }
    let stage = null;
    const ui = await openHvbvScreen('UIHookHunterFight', { onClose: () => stage?.dispose() });
    ['Text_level', 'Image_guan', 'Panel_hero', 'Panel_item'].forEach(n => ui.hide(n));
    nowrap(ui.text('Text_level_num', `Ải ${num(data.floor)}`), { fontSize: '26px', marginBottom: '-22px' });
    nowrap(ui.el('Text_fight'), { justifyContent: 'flex-end', fontSize: '21px' });
    nowrap(ui.text('Text_fight_num', num(data.power)), { fontSize: '21px' });
    nowrap(ui.el('Text_tips'), { justifyContent: 'center', fontSize: '19px' });
    stage = createUiSpineOverlay(ui.el('Panel_action'), 3, 1);
    // ListView_heros đặt ở (61, 781) thu 0,86; mỗi ô rộng 138, dãn đều theo số quái
    css(ui.el('ListView_heros'), { zIndex: 4, display: 'flex', flexDirection: 'row', overflow: 'visible' }).replaceChildren(...data.foes.map((m, i) => {
        const row = rowClone(ui, 'Panel_hero');
        row.hide('Image_line');
        row.img('Image_type', uiTex(RACE_TEX[m.race] || 'common_32.png'));
        nowrap(row.text('Text_hero_lv', `Lv ${m.level}`), { justifyContent: 'center' });
        standOn(stage, m.modelId, 61 + (138 * i + 67.6) * 0.86, 781 + 42 * 0.86, 0.26, () => ui.root.isConnected);
        return row.root;
    }));
    rowOf(ui.el('ListView_first_reward'), data.first, 110).style.justifyContent = 'center';
    rowOf(ui.el('ListView_sweep_reward'), data.clear, 110).style.justifyContent = 'center';
    let skip = readSkip();
    ui.check('CheckBox_skip', skip);
    nowrap(ui.el('Text_skip'));
    ui.click('CheckBox_skip', () => {
        skip = !skip;
        ui.check('CheckBox_skip', skip);
        try { localStorage.setItem(SKIP_KEY, skip ? '1' : '0'); } catch { /* chỉ mất ghi nhớ */ }
    });
    ui.click('Button_fight', () => {
        ui.close();
        if (skip) { void fight(); return; }
        openLine({ onBattle: fight }).catch(e => showToast(e.message || 'Không mở được đội hình', true));
    });
}

async function fight() {
    if (busy) return;
    busy = true;
    let r;
    try { r = await GameApi.hunterFight(); } catch (e) {
        busy = false;
        if ((e.message || '').includes('Chưa bày trận')) { void openLine({ onBattle: fight }); return; }
        showToast(e.message || 'Không thể khiêu chiến', true);
        return;
    }
    const mine = field;
    if (mine) { mine.running = false; if (mine.stage) mine.stage.speed = 0; }
    await playBattle({ ...r.battle, originalAward: r.award }, {
        host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: r.battle.stageTitle, playerName: state.data?.profile?.username || 'Bạn',
        onClose: async () => {
            busy = false;
            await refreshState();
            if (!mainUi) return;
            data = r.hunter;
            if (mine && !mine.closed) loadTeam(mine).catch(() => {});
            draw();
            drawRank();
        },
        nextLabel: r.victory && r.hunter.floor && r.hunter.triesLeft ? 'Ải tiếp' : undefined,
        onReplay: async () => {
            busy = false;
            if (mainUi) { data = r.hunter; draw(); }
            await refreshState();
            void fight();
        },
    });
}

// ------------------------------------------------------------------ càn quét

async function openSweep() {
    const ui = await openHvbvScreen('UIHookHunterSweep');
    ['Panel_item', 'Button_close'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_44.png`);
    nowrap(ui.text('Text_tips', `Càn quét ải ${num(data.passed)} nhận thưởng sau:`), { justifyContent: 'center', fontSize: '22px' });
    rowOf(ui.el('ListView_8'), data.sweepReward, 110).style.justifyContent = 'center';
    midText(ui, 'Text_sure', 'Xác nhận', 162, { fontSize: '22px' });
    ui.click('Button_sure', () => act(async () => {
        const r = await GameApi.hunterSweep();
        data = r.hunter;
        ui.close();
        draw();
        await showAward(r.award, 'CÀN QUÉT');
        await refreshState();
    }, 'Không càn quét được'));
}

// ------------------------------------------------------------------ tiệm

async function openShop() {
    const ui = await openHvbvScreen('UIHookHunterShop');
    ['Panel_content', 'Panel_rally', 'Panel_item', 'Button_gift', 'Text_tips'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_195.png`);
    css(ui.el('Button_cost'), { left: '247px' });
    midText(ui, 'Text_1', 'Kim Cương', 136, { fontSize: '20px' });
    const load = async () => {
        let shop;
        try { shop = await GameApi.getOriginalShop(SHOP); } catch (e) { showToast(e.message || 'Không tải được tiệm', true); return; }
        const list = css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', gap: '0', overflowY: 'auto', overflowX: 'hidden' });
        const top = list.scrollTop;
        list.replaceChildren(...[...shop.goods].sort((a, b) => a.soldOut - b.soldOut || a.goodsId - b.goodsId).map(g => goodsRow(ui, shop, g, load)));
        list.scrollTop = top;
    };
    await load();
}

function goodsRow(ui, shop, g, reload) {
    const row = rowClone(ui, 'Panel_content');
    const locked = !g.starUnlocked;
    const item = { itemId: g.itemId, name: g.itemName, quality: g.quality, icon: g.icon, count: g.num };
    const cell = itemOf(item);
    gray(cell, locked);
    row.el('Panel_commodity').replaceChildren(cell);
    ['Text_hunter_lock', 'Image_mask'].forEach(n => row.hide(n));
    nowrap(row.text('Text_name', g.itemName), { fontSize: g.itemName.length > 16 ? '14px' : '17px' });
    nowrap(row.text('Text_lock', locked ? `Ải #C(#823033)${g.buyStarMin}#C(#636365) mở khóa` : `Vĩnh viễn hạn mua #C(#5caf19)${g.boughtCount}/${g.buyLimit}`), { fontSize: '15px' });
    row.img('Image_diamond', `${ICON}Item/item_${g.priceItemId}.png`);
    row.text('Text_race', num(g.priceAmount));
    const off = g.soldOut ? 'Bán hết' : g.discount < 10000 ? `-${100 - g.discount / 100}%` : '';
    row.show('Image_discount', Boolean(off));
    nowrap(row.text('Text_discount', off), { justifyContent: 'center', fontSize: '13px' });
    if (g.soldOut) css(row.root, { filter: 'brightness(.6)' });
    row.click(row.root, async () => {
        if (g.soldOut) return;
        if (locked) { showToast('Mở khóa xong có thể mua', true); return; }
        const qty = await openShopBuyModal({
            itemCellOpts: { icon: itemIcon(g.icon, g.itemId), quality: g.quality, count: g.num },
            name: `${g.itemName}${g.num > 1 ? ` ×${fmtCompact(g.num)}` : ''}`, currencyIcon: `${ICON}Item/item_${g.priceItemId}.png`, currencyName: 'Kim Cương', unitPrice: g.priceAmount,
            balance: shop.playerGems, maxQty: Math.max(1, g.buyLimit - g.boughtCount), confirmLabel: 'Mua ngay',
        });
        if (!qty) return;
        act(async () => {
            await GameApi.buyOriginalShopGoods(SHOP, g.goodsId, qty);
            await reload();
            await showAward([{ ...item, count: g.num * qty }], 'MUA HÀNG THÀNH CÔNG');
            await refreshState();
        }, 'Không mua được vật phẩm');
    });
    return row.root;
}
