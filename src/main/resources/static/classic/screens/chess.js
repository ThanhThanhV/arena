// Classic — Mê Cung Bàn Cờ. Dựng theo UIChess.lua (bàn 17 ô, xúc xắc), UIChessHero và UIChessHeroSure (vũ khí chuyên thuộc),
// UIChessResultList (buff), UIChessRank. Nối /api/original/chess.
import { GameApi } from '../core/api.js';
import { openRuleModal, openShopBuyModal } from '../core/confirm.js';
import { ICON, act, addDot, childOf, css, gray, heroCells, itemIcon, num, paintTabs, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead, paintRank } from './rank.js';

const FIGHT_GROUND = 18000;
const TYPE = { CHEST: 2, PIECE: 3, EXCLUSIVE: 666, BOSS: 999 };
const LAST = 17;
const WHITE_DICE = 1524;
/** Panel_chess: rộng 1423×1090, tỉ lệ 0.8, các ô nằm trong Panel_grids lệch (135.2, 85). */
const BOARD = { x: 711.5 - 135.2, y: 545 - 85, scale: 0.8, cy: 610 };

/** TAB_Rule 94. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Mỗi tuần Mê Cung Bàn Cờ mở từ 5:00 thứ Hai đến 23:00 Chủ Nhật. Dựa vào số tầng đạt được để xếp hạng và phát thưởng, tuần sau lùi lại một số tầng.',
        'Dùng xúc xắc để đi trên bàn cờ. Đi qua quân cờ nhận được buff trong tầng, dừng ở ô rương nhận được thưởng.',
        'Xúc xắc trắng được thêm vào 0:00 và 12:00 mỗi ngày, mỗi lần 5, lưu trữ tối đa 20. Hết xúc xắc trắng thì dùng xúc xắc đỏ.',
        'Đến ô cuối có thể khiêu chiến Thủ Vệ. Thắng thì vào tầng sau; thua thì về ô đầu, buff của các lượt trước vẫn giữ và cộng dồn.',
        'Mỗi 5 tầng có 1 ô vũ khí chuyên thuộc: chọn 1 anh hùng 10 sao trở lên để tăng cường vũ khí chuyên thuộc tới hết tuần.',
        'Từ tầng 20 có thể mở Tốc hành để tự động tiến lên.'],
}];

let mainUi = null;
let data = null;
let heroCell = null;
let fx = null;
let top = null;
let hero = null;
let boss = null;
let pos = { x: 0, y: 0 };
let busy = false;
let timer = 0;
let endAt = 0;
let tiles = [];

const autoKey = () => `chess-auto-${state.data?.profile?.id || 0}`;
const autoOn = () => { try { return Boolean(data?.canAuto) && localStorage.getItem(autoKey()) === '1'; } catch { return false; } };
const wait = (ms) => new Promise(r => setTimeout(r, ms));
const alive = () => Boolean(mainUi?.root.isConnected);

export function closeChess() { mainUi?.close(); }

export async function openChess() {
    closeChess();
    let d;
    try { [d, heroCell] = await Promise.all([GameApi.getChess(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Mê Cung Bàn Cờ', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIChess', {
        touchClose: false,
        onClose: () => { clearInterval(timer); fx?.dispose(); top?.dispose(); fx = top = hero = boss = null; if (mainUi === ui) mainUi = null; },
    });
    mainUi = ui;
    busy = false;
    ['Panel_grid', 'Panel_black', 'Panel_uni', 'Panel_icon', 'Button_fund', 'Button_recharge', 'Button_add_r', 'Image_dice', 'Panel_hero', 'Image_tend', 'Image_refrush', 'Text_no_open'].forEach(n => ui.hide(n));
    css(ui.el('Panel_root1'), { zIndex: 3, pointerEvents: 'none' });
    css(ui.el('Panel_black'), { zIndex: 5 });
    css(ui.el('Panel_uni'), { zIndex: 5 });
    css(ui.el('Panel_chess'), { overflow: 'visible' });
    ui.el('Panel_root1')?.querySelectorAll('.hvu-btn').forEach(b => css(b, { pointerEvents: 'auto' }));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Mê Cung Bàn Cờ', sections: RULES }));
    ui.click('Button_rank', openRank);
    ui.click('Button_shop', () => openShopCentre('chess'));
    ui.click('Button_unique', openHeroes);
    ui.click('Button_up_data', openBuffs);
    ui.click('Button_add', buyDice);
    ui.click('Button_role', forward);
    css(ui.el('CheckBox_more'), { pointerEvents: 'auto' });
    ui.click('CheckBox_more', () => {
        try { localStorage.setItem(autoKey(), autoOn() ? '0' : '1'); } catch { /* chế độ riêng tư */ }
        ui.check('CheckBox_more', autoOn());
    });
    [['Text_rank', 'BXH'], ['Text_unique', 'Tự chọn'], ['Text_up_data', 'Buff'], ['Text_go_die', 'Tốc hành']].forEach(([n, t]) => css(ui.text(n, t), { whiteSpace: 'nowrap' }));
    ui.img('Image_white', itemIcon(WHITE_DICE));
    for (let i = 1; i <= LAST; i++) {
        const t = ui.clone('Panel_grid');
        css(t.root, { left: '0', bottom: '0', pointerEvents: 'none' });
        const cell = css(ui.el(`Panel_grid_${i}`), { overflow: 'visible' });
        if (i < LAST) cell.replaceChildren(t.root);
        tiles[i] = t;
    }
    fx = createUiSpineOverlay(ui.root, 2, 1);
    top = createUiSpineOverlay(ui.root, 6, 1);
    apply(d);
    await drawFloor();
    timer = setInterval(tick, 1000);
    return ui;
}

// ------------------------------------------------------------------ bàn cờ

const gridAt = (n) => { const e = mainUi.el(`Panel_grid_${n}`); return { x: parseFloat(e.style.left) + 135, y: parseFloat(e.style.bottom) }; };
/** Ô 17 khi chưa hạ Thủ Vệ: đứng trước mặt ở Panel_grid_16_1. */
const standAt = (n) => (n === LAST && !data.bossDone ? gridAt('16_1') : n === LAST ? { x: 656, y: 655 } : gridAt(n));
/** UIChess:update: bàn cờ trượt ngang theo người chơi. */
const centre = () => 288 - 0.64 * (pos.x - 552.9);
const toScreen = (p) => ({ x: centre() + (p.x - BOARD.x) * BOARD.scale, y: BOARD.cy + (p.y - BOARD.y) * BOARD.scale });

function place() {
    if (!alive()) return;
    const b = mainUi.el('Panel_chess');
    if (!b.dataset.x) b.dataset.x = parseFloat(b.style.left);
    b.style.left = `${Number(b.dataset.x) + centre() - 360}px`;
    if (hero) Object.assign(hero, toScreen({ x: pos.x - 7, y: pos.y }));
    if (boss) Object.assign(boss, toScreen({ x: 660, y: 637 }));
    if (portal) Object.assign(portal, toScreen({ x: 648, y: 642 }));
}
let portal = null;

function slide(to, ms) {
    const from = { ...pos };
    const t0 = performance.now();
    return new Promise((done) => {
        const frame = (t) => {
            if (!alive()) { done(); return; }
            const k = Math.min(1, (t - t0) / ms);
            pos = { x: from.x + (to.x - from.x) * k, y: from.y + (to.y - from.y) * k };
            place();
            if (k < 1) requestAnimationFrame(frame); else done();
        };
        requestAnimationFrame(frame);
    });
}

function drawTile(i, taken) {
    const c = data.cells[i - 1];
    const t = tiles[i];
    const big = c.type === TYPE.CHEST && c.pic === 202;
    const small = c.type === TYPE.CHEST && !big;
    ui3(t, 'Image_prop', !taken && (c.type === TYPE.PIECE || big));
    ui3(t, 'Image_unique', !taken && c.type === TYPE.EXCLUSIVE);
    ui3(t, 'Image_icon_bg', !taken && small);
    if (c.type === TYPE.PIECE || big) t.img('Image_prop', `${ICON}UIChess/chess_${c.pic}.png`);
    if (small) {
        t.img('Image_icon', itemIcon(c.items[0].icon));
        t.text('Text_icon_num', String(c.items[0].count));
    }
}
const ui3 = (t, n, on) => { const e = t.el(n); css(e, { transition: '', transform: e?.dataset.tf ?? (e ? (e.dataset.tf = e.style.transform) : '') }); t.show(n, on); };

async function drawFloor() {
    for (let i = 1; i < LAST; i++) drawTile(i, data.cells[i - 1].taken);
    lights(0, 0);
    [boss, portal].forEach((e) => { if (e) e.done = true; });
    boss = portal = null;
    pos = standAt(data.cell);
    place();
    const modelId = state.data?.profile?.modelId || (await leaderModel());
    if (!hero && modelId) hero = await standOn(fx, modelId, 0, 0, 0.32, alive);
    if (!alive()) return;
    if (data.bossDone) {
        if (!data.finished) portal = await fx?.play(66, 0, 0, { loop: true, z: 3, scale: BOARD.scale });
    } else {
        boss = await standOn(fx, data.bossModel, 0, 0, 0.36, alive);
        if (boss) boss.flip = true;
    }
    place();
}

async function leaderModel() {
    const c = await GameApi.getOriginalHeroCollection().catch(() => null);
    const f = await GameApi.getOriginalHeroFormation(1).catch(() => null);
    const id = Number(f?.slots?.find(s => s.originalHeroInstanceId)?.originalHeroInstanceId);
    for (const h of c?.heroes || []) for (const i of h.instances || []) if (Number(i.instanceId ?? i.id) === id) return i.selectedModelId || h.source.modelId;
    return null;
}

function lights(from, to) {
    for (let i = 2; i <= 16; i++) mainUi.show(`Image_light_${i}`, i > from && i <= to);
}

function apply(next) {
    data = next;
    const ui = mainUi;
    if (!ui) return;
    endAt = Date.now() + data.secondsLeft * 1000;
    css(ui.text('Text_title', `Mê Cung Bàn Cờ:#C(#00D300) tầng ${data.floor}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('Text_now'), { whiteSpace: 'nowrap' });
    rowOf(ui.el('ListView_first_reward'), data.bossReward, 110);
    css(ui.el('ListView_first_reward'), { pointerEvents: 'auto' });
    drawDice();
    ui.show('Button_unique', data.picks > 0);
    addDot(ui.el('Button_unique'), data.picks > 0);
    ui.show('CheckBox_more', data.canAuto && data.running);
    ui.check('CheckBox_more', autoOn());
    ui.show('Image_refrush', !data.running);
    ui.show('Image_tend', data.running && data.finished);
    ui.show('Button_role', data.running && !data.finished);
    ui.show('Text_time_tips', data.running && !data.finished);
    const label = data.bossDone ? 'Tầng sau' : data.cell === LAST ? 'Khiêu chiến' : 'Tiến lên';
    css(ui.text('Text_role', label), { whiteSpace: 'nowrap', left: label === 'Khiêu chiến' ? '34px' : '0', width: label === 'Khiêu chiến' ? '188px' : '222px', justifyContent: 'center', transform: 'none', fontSize: '30px' });
    top?.clearTag('fight');
    if (data.running && data.cell === LAST && !data.bossDone) top?.play(127, 294, 261, { loop: true, scale: 0.7, tag: 'fight' });
    tick();
}

function drawDice() {
    ['Text_number_white', 'Text_number_red'].forEach((n, i) => css(mainUi.text(n, i ? num(data.redDice) : `${data.dice}/${data.diceMax}`), { whiteSpace: 'nowrap', left: '28px', width: '70px', justifyContent: 'center', transform: 'none' }));
}

function tick() {
    if (!alive()) return;
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    if (!data.running) {
        const t = [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
        css(mainUi.text('Text_refrush', `Mở sau ${t}`), { whiteSpace: 'nowrap', left: '0', width: '226px', justifyContent: 'center', transform: 'none', fontSize: '24px' });
    }
    if (!s && !busy) { clearInterval(timer); showToast('Lối chơi này đã được cập nhật.'); mainUi.close(); }
}

/** Chờ hiệu ứng chạy xong; có mốc chặn để không treo khi thiếu hiệu ứng. */
const once = (id, x, y, opt, limit) => Promise.race([wait(limit), new Promise((r) => { if (top) top.play(id, x, y, { ...opt, onComplete: r }).then(e => { if (!e) r(); }); else r(); })]);

async function forward() {
    if (busy) return;
    if (data.bossDone) { await nextFloor(); return; }
    if (data.cell === LAST) {
        try { await openLine({ titleOverride: 'Mê Cung Bàn Cờ', onBattle: fight }); } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
        return;
    }
    if (!data.dice && !data.redDice) {
        if (data.buyLeft > 0) await buyDice(); else showToast('Xúc xắc không đủ', true);
        return;
    }
    busy = true;
    gray(mainUi.el('Button_role'), true);
    let go = true;
    while (go && alive()) go = await roll() && autoOn() && data.cell < LAST && (data.dice > 0 || data.redDice > 0);
    busy = false;
    if (alive()) gray(mainUi.el('Button_role'), false);
}

async function roll() {
    let r;
    try { r = await GameApi.chessMove(); } catch (e) { showToast(e.message || 'Không tung được xúc xắc', true); return false; }
    const ui = mainUi;
    if (!ui) return false;
    const to = r.chess.cell;
    const old = data;
    data = { ...old, dice: r.chess.dice, redDice: r.chess.redDice };
    drawDice();
    lights(r.from, to);
    ui.show('Panel_black');
    ui.show('Image_dice_bg');
    await once(162, 358, 600, { anim: `${r.red ? 'red' : 'white'}_${r.rolled}` }, 3200);
    if (!alive()) return false;
    ui.hide('Panel_black');
    const news = [...r.gained];
    const fast = autoOn();
    for (let i = r.from + 1; i <= to && alive(); i++) {
        const p = standAt(i);
        if (hero) { hero.flip = p.x < pos.x; walk('move'); }
        await slide(p, fast ? 200 : 500);
        if (!alive()) return false;
        const c = data.cells[i - 1];
        if (c.type === TYPE.PIECE || c.type === TYPE.EXCLUSIVE) { eat(i, c.type); if (news.length) showToast(news.shift()); }
    }
    if (!alive()) return false;
    walk('holdon');
    lights(0, 0);
    if (r.award.length) {
        const c = data.cells[to - 1];
        if (c.pic === 202) {
            ui.show('Panel_black');
            ui.hide('Image_dice_bg');
            await once(69, 360, 741, { scale: 1.5 }, 3500);
            if (!alive()) return false;
            ui.hide('Panel_black');
            showAward(r.award, 'KHO BÁU');
        } else showToast(`Nhận ${r.award.map(a => `${a.name} ×${num(a.count)}`).join(', ')}`);
        drawTile(to, true);
    }
    const newPick = r.chess.picks > old.picks;
    apply(r.chess);
    if (newPick && !fast) await openHeroes();
    return true;
}

function walk(name) {
    if (hero?.data?.findAnimation(name)) { hero.st.setAnimation(0, name, true); hero.sk.setToSetupPose(); }
}

/** Quân cờ phóng to rồi thu nhỏ, kèm uieffect 211. */
function eat(i, type) {
    const t = tiles[i];
    const e = t.el(type === TYPE.PIECE ? 'Image_prop' : 'Image_unique');
    const at = toScreen({ x: gridAt(i).x + 1, y: gridAt(i).y + 122 });
    fx?.play(211, at.x, at.y, { anim: 'animation_2', scale: 1.28, z: 6 });
    const base = e.style.transform || '';
    e.animate([{ transform: base }, { transform: `${base} scale(1.1)`, offset: 0.33 }, { transform: `${base} scale(.2)`, offset: 0.83 }, { transform: `${base} scale(.01)` }], 600)
        .finished.catch(() => {}).then(() => { if (alive()) t.hide(type === TYPE.PIECE ? 'Image_prop' : 'Image_unique'); });
}

async function nextFloor() {
    busy = true;
    const at = toScreen(pos);
    if (await act(async () => {
        const next = await GameApi.chessNext();
        await once(211, at.x, at.y + 60, { anim: 'animation_3', scale: BOARD.scale }, 1500);
        apply(next);
        await drawFloor();
    }, 'Không lên được tầng sau') && alive()) fx?.play(211, toScreen(pos).x, toScreen(pos).y + 60, { anim: 'animation_3', scale: BOARD.scale, z: 6 });
    busy = false;
}

async function fight() {
    if (busy) return;
    busy = true;
    let r;
    try { r = await GameApi.chessChallenge(); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    await playBattle({ ...r.battle, originalAward: r.award }, {
        host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: `Mê Cung Bàn Cờ tầng ${data.floor}`, playerName: state.data?.profile?.username || 'Bạn',
        onClose: async () => {
            busy = false;
            if (alive()) { apply(r.chess); await drawFloor(); }
            await refreshState();
            if (!r.victory) showToast('Thủ Vệ đẩy bạn về ô đầu, buff đã nhận vẫn được cộng dồn.', true);
        },
    });
}

async function buyDice() {
    if (!data.running) { showToast('Chưa mở', true); return; }
    if (data.buyLeft <= 0) { showToast('Lượt mua hôm nay đã đạt giới hạn', true); return; }
    if (data.dice >= data.diceMax) { showToast('Lưu trữ đã đầy, không thể mua', true); return; }
    const qty = await openShopBuyModal({
        name: 'Xúc xắc trắng', icon: itemIcon(WHITE_DICE), quality: 4, unitPrice: data.dicePrice, currencyIcon: itemIcon(8002), balance: Number(state.data?.profile?.gems || 0),
        maxQty: data.buyLeft, stockText: `Hôm nay còn ${data.buyLeft} lượt mua`,
    });
    if (!qty) return;
    await act(async () => { apply(await GameApi.chessBuy(qty)); await refreshState(); showToast('Mua thành công'); }, 'Không mua được xúc xắc');
}

// ------------------------------------------------------------------ vũ khí chuyên thuộc

function paintWeapon(root, w) {
    const q = (n) => childOf(root, n);
    const set = (n, v) => { const e = q(n); if (e) { e.textContent = v; css(e, { whiteSpace: 'nowrap' }); } };
    css(q('Image_item_bg'), { backgroundImage: `url('${uiTex(`quality_bg_${w.quality}.png`)}')` });
    css(q('Image_unique'), { backgroundImage: `url('${ICON}UIHeroUnique/herounique_${w.icon}.png')` });
    set('Text_level', `Lv${w.level}`);
    set('Text_class', String(w.grade));
}

/** UIChessHero: chọn 1 anh hùng từ 10 sao có vũ khí chuyên thuộc. */
async function openHeroes() {
    let list;
    try { list = await GameApi.chessExclusives(); } catch (e) { showToast(e.message || 'Không tải được Anh Hùng', true); return; }
    const ui = await openHvbvScreen('UIChessHero');
    ui.hide('Panel_hero');
    css(ui.el('Text_tips'), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center', fontSize: '22px' });
    ['Text_sure', 'Text_close'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center', transform: 'none' }));
    let pick = null;
    const box = css(ui.el('ListView_list'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '4px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' });
    if (!list.length) box.innerHTML = '<div style="width:100%;text-align:center;padding-top:200px;color:#868686;font-size:24px">Chưa có anh hùng 10 sao trở lên có vũ khí chuyên thuộc</div>';
    const rows = list.map((h) => {
        const row = ui.clone('Panel_hero');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
        row.el('Panel_item').replaceChildren(heroCell(h, 110));
        row.show('CheckBox_selecte', !h.boosted);
        row.show('Image_already', h.boosted);
        css(row.el('Text_7'), { whiteSpace: 'nowrap', fontSize: '15px', left: '0', width: '113px', justifyContent: 'center', transform: 'none' });
        row.click(row.root, () => { if (h.boosted) { showToast('Đã tăng cường', true); return; } pick = h; draw(); });
        box.appendChild(row.root);
        return [row, h];
    });
    const draw = () => rows.forEach(([row, h]) => row.check('CheckBox_selecte', pick === h));
    draw();
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => { if (pick) openSure(pick, ui); else showToast('Hãy chọn Anh Hùng.', true); });
}

async function openSure(h, parent) {
    const ui = await openHvbvScreen('UIChessHeroSure');
    css(ui.el('Panel_hero'), { overflow: 'visible' }).replaceChildren(heroCell(h, 110));
    paintWeapon(ui.el('Panel_unique_1'), h.now || { ...h.next, level: 1, grade: 0 });
    ui.show(childOf(ui.el('Panel_unique_1'), 'Image_lock'), !h.now);
    paintWeapon(ui.el('Panel_unique_2'), h.next);
    css(ui.el('Text_tips'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '22px' });
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', async () => {
        if (!await act(async () => { apply(await GameApi.chessActivate(h.id)); }, 'Không tăng cường được')) return;
        ui.close();
        parent.close();
        await playWeapon(h.next);
    });
}

async function playWeapon(w) {
    const ui = mainUi;
    if (!ui) return;
    const parts = ['Image_unique_item', 'Image_unique_level', 'Image_unique_class'];
    ui.img('Image_unique_item', `${ICON}UIHeroUnique/herounique_r_${w.icon}.png`);
    ui.text('Text_level_num', `Lv${w.level}`);
    ui.text('Text_class_num', String(w.grade));
    parts.forEach(n => ui.hide(n));
    ui.show('Panel_uni');
    await once(212, 355, 602, { anim: 'animation_2', scale: 0.9 }, 3500);
    if (!alive()) return;
    parts.forEach(n => ui.show(n));
    await once(212, 355, 600, { anim: 'animation_3', scale: 0.9 }, 3000);
    if (alive()) ui.hide('Panel_uni');
}

// ------------------------------------------------------------------ buff

async function openBuffs() {
    const ui = await openHvbvScreen('UIChessResultList');
    ['Panel_gain', 'Panel_unique'].forEach(n => ui.hide(n));
    ['Text_tips_2', 'Text_tips_3'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '21px' }));
    const both = data.boosted.length > 0;
    ui.show('Panel_one', !both);
    ui.show('Panel_two', both);
    const column = (n, rows) => css(ui.el(n), { display: 'flex', flexDirection: 'column', overflowY: 'auto', overflowX: 'hidden' }).replaceChildren(...rows);
    const rel = (row) => css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
    const pieces = data.buffs.map((b) => {
        const row = ui.clone('Panel_gain');
        rel(row);
        row.img('Image_chess', `${ICON}UIChess/chess_${b.pic}.png`);
        css(row.text('Text_up_num', `${b.name} +${Math.round(b.value * 100)}%`), { whiteSpace: 'nowrap' });
        css(row.text('Text_num', `×${b.count}`), { whiteSpace: 'nowrap' });
        return row.root;
    });
    column(both ? 'ListView_page_1' : 'ListView_gain', pieces);
    column('ListView_page_2', data.boosted.map((h) => {
        const row = ui.clone('Panel_unique');
        rel(row);
        css(row.el('Panel_hero'), { overflow: 'visible' }).replaceChildren(heroCell(h, 110));
        css(row.el('Text_tips_4'), { whiteSpace: 'normal', fontSize: '21px' });
        paintWeapon(row.el('Panel_unique_2'), h.next);
        return row.root;
    }));
    const show = (weapons) => {
        paintTabs(ui, [['Button_rank', 'Text_rank', !weapons], ['Button_first', 'Text_week', weapons]]);
        css(ui.el('Text_week'), { fontSize: '16px' });
        ui.show('ListView_page_1', !weapons);
        ui.show('ListView_page_2', weapons);
        ui.show('Text_tips_2', !weapons);
        ui.show('Text_tips_3', weapons);
        ui.show('Image_no_list', !weapons && !pieces.length);
    };
    css(ui.text('Text_no_list', 'Chưa có BUFF tăng thêm'), { whiteSpace: 'nowrap', left: '0', width: '594px', justifyContent: 'center', transform: 'none' });
    ui.click('Button_rank', () => show(false));
    ui.click('Button_first', () => show(true));
    show(false);
}

// ------------------------------------------------------------------ bảng xếp hạng

async function openRank() {
    let board;
    let rewards;
    try { [board, rewards] = await Promise.all([GameApi.getRankBoard('CHESS'), GameApi.chessRankRewards()]); } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    const ui = await openHvbvScreen('UIChessRank');
    ['Panel_goods', 'Panel_get_item', 'Panel_player'].forEach(n => ui.hide(n));
    const column = (n, rows) => css(ui.el(n), { display: 'flex', flexDirection: 'column', overflowY: 'auto', overflowX: 'hidden' }).replaceChildren(...rows);
    const rel = (row) => css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
    const floorOf = (e) => String(e?.valueText || 0);
    column('ListView_player', board.entries.map((e) => {
        const row = ui.clone('Panel_player');
        rel(row);
        row.img('Image_1', `${ICON}UIRank/rank_black_${Math.min(e.rank, 4)}.png`);
        paintRank(row, childOf(row.root, 'Image_rank_player'), childOf(row.root, 'Text_rank_player'), e.rank);
        paintHead(childOf(row.root, 'Image_head_bg'), e);
        css(row.text('Text_name', e.name), { whiteSpace: 'nowrap' });
        css(row.text('Text_power', num(e.subtitle)), { whiteSpace: 'nowrap' });
        css(row.text('Text_customs', 'Số tầng đã vượt:'), { whiteSpace: 'nowrap' });
        row.text('Text_customs_num', floorOf(e));
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const my = ui.el('Panel_player_my');
    paintRank({ root: my, show: ui.show, img: ui.img, text: ui.text }, childOf(my, 'Image_rank_player'), childOf(my, 'Text_rank_player'), board.myRank);
    paintHead(childOf(my, 'Image_head_bg'), board.me);
    [['Text_name', board.me?.name || ''], ['Text_power', num(board.me?.subtitle)], ['Text_customs', 'Số tầng đã vượt:'], ['Text_customs_num', floorOf(board.me)]]
        .forEach(([n, v]) => css(ui.text(childOf(my, n), v), { whiteSpace: 'nowrap' }));
    column('ListView_reward', rewards.map((r) => {
        const row = ui.clone('Panel_get_item');
        rel(row);
        row.img('Image_11', `${ICON}UIRank/rank_black_${Math.min(r.from, 4)}.png`);
        paintRank(row, row.el('Image_rank'), row.el('Text_rank'), r.from);
        if (r.from !== r.to) css(row.text('Text_rank', `${r.from}-${r.to}`), { whiteSpace: 'nowrap' });
        rowOf(row.el('ListView_reward_item'), r.reward, 110);
        return row.root;
    }));
    css(ui.text('Text_time', 'Phát vào #C(#00D300)23:00 Chủ Nhật'), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    css(ui.text('Text_no_list_des', 'Không có xếp hạng'), { whiteSpace: 'nowrap', left: '0', width: '594px', justifyContent: 'center', transform: 'none' });
    const show = (reward) => {
        paintTabs(ui, [['Button_assist', 'Text_assist', !reward], ['Button_help', 'Text_help', reward]]);
        css(ui.el('Text_help'), { fontSize: '20px' });
        ui.show('Panel_reward_show', reward);
        ui.show('Panel_rank_show', !reward);
        ui.show('Image_no_list', !reward && !board.entries.length);
    };
    ui.click('Button_assist', () => show(false));
    ui.click('Button_help', () => show(true));
    show(false);
}
