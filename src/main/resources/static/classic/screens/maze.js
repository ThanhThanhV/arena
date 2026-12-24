// Classic — Mê Cung Ảo Cảnh. Dựng theo UIMazeLine (chọn 5 tướng), UIMaze (bản đồ 5×5), UIMazeFight, UIMazeEvent (Đố Vui), UIMazeDivine (Poker),
// UIMazeOpenBox, UIMazeHp (thuốc), UIMazeShop, UIMazeStore, UIMazeReward, UIMazeGet, UIMazeRank. Nối /api/original/maze.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, act, addDot, childOf, css, gray, heroCells, itemIcon, itemOf, num, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead, paintRank } from './rank.js';

const FIGHT_GROUND = 9000;
const EV = `${ICON}UIMaze/maze_event_`;
const TYPE = { QUIZ: 1, BOX: 2, KEY: 8, SHOP: 9, DIVINE: 10, GUARD: 11 };
const RACES = { Button_type_6: null, Button_type_1: 1, Button_type_2: 2, Button_type_3: 3, Button_type_4: 4, Button_type_5: 5, Button_type_7: 7 };

/** TAB_Rule 20. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Mê Cung Ảo Cảnh cứ 2 ngày mở 1 vòng, chọn 5 anh hùng tiến hành Khám Phá, giữa đường không thể đổi anh hùng.',
        'Mỗi lần Mê Cung Ảo Cảnh mở, quay lại 5 tầng theo tầng cao nhất lịch sử.'],
}, {
    heading: 'Tầng và chiến đấu',
    lines: ['Mỗi Thủ Vệ bảo vệ một số khu vực, đánh bại Thủ Vệ xong ô gần bên tự động mở khóa.',
        'Tiêu diệt tất cả Thủ Vệ xong Boss xuất hiện, đánh bại Boss thì vào tầng tiếp theo qua cổng dịch chuyển; sau đó không thể trở về tầng trước.',
        'Tất cả chiến đấu đều là 1 đấu 1; khi HP một phe là 0 hoặc hết lượt thì kết thúc, hai bên giữ nguyên HP còn lại. HP về 0 không thể tiếp tục chiến đấu.'],
}, {
    heading: 'Sự kiện',
    lines: ['Thưởng: khám phá xong tự động nhận.', 'Đố Vui: trả lời đúng có thưởng tốt hơn, trả lời sai không bị phạt.',
        'Buff: vòng này có hiệu quả với tất cả anh hùng.', 'Chúc phúc: nhận Thuốc HP, Thuốc Thanh Tẩy và Tiệm Thời Không.',
        'Poker: đặt cược, nhận lại 1.1, 1.2 hoặc 1.3 lần.', 'Kho báu: cần Chìa Khóa Bí Bảo để mở.'],
}, {
    heading: 'Càn quét và Tiệm',
    lines: ['Lực chiến từ 2.000.000 mở tự động trả lời và đặt cược, từ 4.000.000 mở càn quét.',
        'Mỗi lần càn quét tốn 1 lượt, tiêu diệt tất cả Thủ Vệ của tầng này; mỗi vòng chỉ càn quét được 6 lần.',
        'Vật phẩm của các Tiệm gặp được gom vào Tiệm Ảo Cảnh, biến mất khi vòng này cài lại.'],
}];

let mainUi = null;
let popUi = null;
let maze = null;
let heroCell = null;
let fx = null;
let busy = false;
let timer = 0;
let endAt = 0;
let layerKey = '';

const store = (k) => `maze-${k}-${state.data?.profile?.id || 0}`;
const flag = (k) => { try { return localStorage.getItem(store(k)) === '1'; } catch { return false; } };
const setFlag = (k, on) => { try { localStorage.setItem(store(k), on ? '1' : '0'); } catch { /* chế độ riêng tư */ } };

export function closeMaze() { popUi?.close(); mainUi?.close(); }

export async function openMaze() {
    closeMaze();
    let d;
    try { [d, heroCell] = await Promise.all([GameApi.getMaze(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Mê Cung Ảo Cảnh', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    if (!d.started) return openPick(d);
    return openMap(d);
}

// =====================================================================
// UIMazeLine — chọn 5 anh hùng
// =====================================================================
async function openPick(d) {
    let list;
    try {
        const all = await GameApi.getOriginalHeroCollection();
        list = all.heroes.filter(h => h.owned && h.source?.playable).flatMap(h => h.instances.map(i => ({
            id: Number(i.instanceId ?? i.id), originalHeroId: h.originalHeroId, name: h.source.originalName || h.source.name, modelId: i.selectedModelId || h.source.modelId,
            stars: i.stars, level: i.level, quality: h.source.quality, race: Number(h.source.race), power: Number(i.combatPower || i.fightValue || 0) || i.stars * 850 + i.level * 45,
        }))).sort((a, b) => b.power - a.power);
    } catch (e) { showToast(e.message || 'Không tải được Anh Hùng', true); return null; }
    const ui = await openHvbvScreen('UIMazeLine', { onClose: () => { if (popUi === ui) popUi = null; } });
    popUi = ui;
    ui.hide('Panel_hero_show');
    ui.img('Image_title', `${ICON}UITitle/title_64.png`);
    css(ui.text('Text_titledes', `Vòng này bắt đầu từ tầng ${d.layer} • Kỷ lục: tầng ${d.maxLayer || 1}`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '20px' });
    css(ui.el('Text_line'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
    css(ui.el('Text_battle'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
    let team = [];
    let race = null;
    const slot = (h, on) => {
        const cell = ui.clone('Panel_hero_show');
        css(cell.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
        if (h) cell.el('Panel_hero').replaceChildren(heroCell({ ...h, selected: on }));
        return cell.root;
    };
    const draw = () => {
        Object.entries(RACES).forEach(([n, r]) => ui.show(childOf(ui.el(n), 'Image_select'), race === r));
        ui.text('Text_power', num(team.reduce((n, h) => n + h.power, 0)));
        css(ui.el('ListView_line_hero'), { display: 'flex', flexDirection: 'row', gap: '12px' }).replaceChildren(...[0, 1, 2, 3, 4].map((i) => {
            const el = slot(team[i], false);
            if (team[i]) ui.click(el, () => { team = team.filter((_, k) => k !== i); draw(); });
            return el;
        }));
        const box = css(ui.el('ListView_hero'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '8px 11px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' });
        const top = box.scrollTop;
        box.replaceChildren(...list.filter(h => race === null || h.race === race).map((h) => {
            const on = team.includes(h);
            const el = slot(h, on);
            ui.click(el, () => {
                if (on) team = team.filter(x => x !== h);
                else if (team.some(x => x.originalHeroId === h.originalHeroId)) { showToast('Không thể chọn trùng Anh Hùng.', true); return; }
                else if (team.length >= 5) { showToast('Đội hình đã đủ 5 Anh Hùng.', true); return; }
                else team = [...team, h];
                draw();
            });
            return el;
        }));
        box.scrollTop = top;
    };
    Object.entries(RACES).forEach(([n, r]) => ui.click(n, () => { race = r; draw(); }));
    ui.click('Button_line', () => {
        const seen = new Set();
        team = list.filter(h => !seen.has(h.originalHeroId) && seen.add(h.originalHeroId)).slice(0, 5);
        draw();
    });
    ui.click('Button_battle', async () => {
        if (!team.length) { showToast('Hãy chọn Anh Hùng.', true); return; }
        if (team.length < 5 && !await openComicConfirmModal({ title: 'Vào Ảo Cảnh', desc: 'Chưa đủ 5 Anh Hùng, giữa đường không thể đổi. Vẫn vào?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return;
        let next;
        if (await act(async () => { next = await GameApi.startMaze(team.map(h => h.id)); }, 'Không vào được Ảo Cảnh')) { ui.close(); await openMap(next); }
    });
    draw();
    return ui;
}

// =====================================================================
// UIMaze
// =====================================================================
async function openMap(d) {
    const ui = await openHvbvScreen('UIMaze', { touchClose: false, onClose: () => { clearInterval(timer); fx?.dispose(); fx = null; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    layerKey = '';
    ['Panel_pos', 'Panel_hero_show', 'Panel_buff_show', 'Text_activity_add', 'Panel_buff', 'Panel_act_limit'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_tips', () => openRuleModal({ title: 'Mê Cung Ảo Cảnh', sections: RULES }));
    ui.click('Button_rank_show', openRank);
    ui.click('Button_att_add', () => { drawBuffs(ui); ui.show('Panel_buff', ui.el('Panel_buff').classList.contains('hvu-hide')); });
    ui.click('Panel_buff', () => ui.hide('Panel_buff'));
    ui.click('Button_reward', reward);
    ui.click('Panel_reward_effect', reward);
    ui.click('Button_hp', () => openPotion(true));
    ui.click('Button_kill', () => openPotion(false));
    ui.click('Button_fast_shop', summon);
    ui.click('Button_shop', () => openGoods('UIMazeShop'));
    ui.click('Button_raiding', sweep);
    ui.click('CheckBox_aut', () => { setFlag('auto', !flag('auto')); ui.check('CheckBox_aut', flag('auto')); if (flag('auto')) autoEvents(); });
    ui.check('CheckBox_aut', flag('auto'));
    [['Text_att_add', 'Tăng thuộc tính', 140], ['Text_reward', 'Thắng Thủ Vệ', 130], ['Text_hp', 'Thuốc HP', 130], ['Text_kill', 'Thanh Tẩy', 130], ['Text_fast_shop', 'Tiệm Thời Không', 130],
        ['Text_shop', 'Tiệm Ảo Cảnh', 130], ['Text_raiding', 'Càn quét', 162]].forEach(([n, t, w]) => css(ui.text(n, t), { whiteSpace: 'nowrap', left: '0', width: `${w}px`, justifyContent: 'center', transform: 'none' }));
    fx = createUiSpineOverlay(ui.el('Panel_root1'), 2, 1);
    ['Panel_operate', 'Button_back', 'Button_raiding', 'Text_raiding_num', 'CheckBox_aut', 'Text_reset', 'Image_title', 'Button_tips', 'Button_rank_show', 'Button_att_add']
        .forEach(n => css(ui.el(n), { zIndex: 4 }));
    css(ui.el('Panel_buff'), { zIndex: 6 });
    apply(d);
    timer = setInterval(tick, 1000);
    tick();
    if (flag('auto')) autoEvents();
    return ui;
}

function tick() {
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    const t = [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
    css(mainUi?.text('Text_reset', `Cài lại Ảo Cảnh: #C(#00FF00)${t}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    if (!s && mainUi && !busy) { clearInterval(timer); showToast('Lối chơi này đã được cập nhật.'); mainUi.close(); }
}

function apply(next) {
    maze = next;
    const ui = mainUi;
    if (!ui) return;
    endAt = Date.now() + maze.secondsLeft * 1000;
    css(ui.text('Text_title', `Ảo Cảnh tầng ${maze.layer}`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '26px' });
    const key = String(maze.layer);
    if (key !== layerKey) { fx?.clearPrefix(''); (fx?.stage?.actors || []).forEach?.(() => {}); guardsOn.forEach((g) => { if (g?.fx) g.fx.done = true; }); guardsOn.clear(); layerKey = key; }
    maze.cells.forEach(c => drawCell(ui, c));
    css(ui.el('ListView_hero'), { display: 'flex', flexDirection: 'row', gap: '12px' }).replaceChildren(...maze.heroes.map(h => heroCard(ui, h, () => select(h))));
    [['Text_hp_num', maze.potion], ['Text_kill_num', maze.poison], ['Text_fast_shop_num', maze.summon]].forEach(([n, v]) => ui.text(n, String(v)));
    const goal = maze.goals.find(g => !g.claimed);
    css(ui.text('Text_reward_num', goal ? `${maze.kills}/${goal.need}` : 'Đã nhận'), { whiteSpace: 'nowrap' });
    addDot(ui.el('Button_reward'), maze.goalReady, 16, 16);
    fx?.clearTag('goal');
    if (maze.goalReady) fx?.play(97, 66, 434, { anim: 'box_1', loop: true, tag: 'goal' });
    ui.show('Panel_reward_effect', maze.goalReady);
    ui.show('Button_raiding', maze.canSweep);
    ui.show('Text_raiding_num', maze.canSweep);
    css(ui.text('Text_raiding_num', `Lượt càn quét: #C(#00FF00)${maze.sweepLeft}/${maze.sweepMax}`), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    ui.show('CheckBox_aut', maze.canAuto);
}

const guardsOn = new Map();

function heroCard(ui, h, onClick) {
    const card = ui.clone('Panel_hero_show');
    css(card.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
    card.el('Panel_hero').replaceChildren(heroCell(h));
    card.bar('LoadingBar_hp', h.hpPercent);
    if (h.dead) gray(card.root, true);
    ui.click(card.root, onClick);
    return card.root;
}

function drawCell(ui, c) {
    const box = css(ui.el(`Panel_box_${c.pos}`), { zIndex: 3, overflow: 'visible' });
    const x = parseFloat(box.style.left);
    const y = parseFloat(box.style.bottom);
    const cover = ui.el(`Image_box_${c.pos}`);
    if (cover) { ui.show(cover, c.state === 0); ui.click(cover, () => showToast('Đánh bại Thủ Vệ xung quanh xong có thể khám phá')); }
    fx?.clearTag(`c${c.pos}`);
    box.replaceChildren();
    const guard = maze.guards.find(g => g.pos === c.pos);
    const portal = c.pos === 13 && c.state === 2 && maze.layer < maze.lastLayer;
    if (guard && c.state === 2 && guardsOn.get(c.pos)) { const g = guardsOn.get(c.pos); if (g.fx) g.fx.done = true; guardsOn.delete(c.pos); }
    if (c.state === 0 && !guard) return;
    if (c.state === 2 && !portal && c.type !== TYPE.SHOP) return;
    if (!guard && !c.type) return;
    const cell = ui.clone('Panel_pos');
    css(cell.root, { position: 'absolute', left: '0', bottom: '0', overflow: 'visible' });
    cell.hide('Panel_monster_hp');
    cell.hide('Image_type');
    box.appendChild(cell.root);
    ui.click(cell.root, () => touch(c));
    if (portal) { fx?.play(66, x + 50, y - 33, { loop: true, scale: 0.8, tag: `c${c.pos}` }); return; }
    if (guard) {
        if (!guard.visible) { cell.show('Image_type'); cell.img('Image_type', `${EV}11.png`); return; }
        cell.show('Panel_monster_hp');
        cell.bar('LoadingBar_hp_monster', guard.hpPercent);
        cell.img('Image_monster', uiTex(`monster_${{ 17: 1, 7: 2, 9: 3, 19: 4, 13: 5 }[c.pos]}.png`));
        if (!guardsOn.has(c.pos)) {
            const slot = { fx: null };
            guardsOn.set(c.pos, slot);
            const ui0 = ui;
            standOn(fx, guard.modelId, x + 50, y + 17, 0.3, () => mainUi === ui0 && guardsOn.get(c.pos) === slot).then((f) => { slot.fx = f; });
        }
        return;
    }
    cell.show('Image_type');
    cell.img('Image_type', `${EV}${c.type}.png`);
    if (c.effect && c.state === 1) fx?.play(c.effect, x + 50, y, { loop: true, tag: `c${c.pos}` });
}

function touch(c) {
    if (busy) return;
    if (c.pos === 13 && c.state === 2) { nextLayer(); return; }
    const guard = maze.guards.find(g => g.pos === c.pos);
    if (guard) { if (guard.visible) openFight(guard); else showToast('Đánh bại 4 Thủ Vệ xung quanh thì Boss xuất hiện'); return; }
    if (c.type === TYPE.QUIZ) openQuiz(c.pos);
    else if (c.type === TYPE.BOX) openBox(c.pos);
    else if (c.type === TYPE.KEY) step(() => GameApi.mazeKey(c.pos));
    else if (c.type === TYPE.SHOP) openGoods('UIMazeRiddles', maze.goods.filter((_, i) => maze.goodsPos[i] === c.pos).map(g => g.index));
    else if (c.type === TYPE.DIVINE) openDivine(c.pos);
}

/** Báo những gì vừa nhận bằng dòng chữ như UITipsList. */
function announce(r) {
    const lines = [...(r.gained || []), ...(r.award || []).map(a => `Nhận ${a.name} ×${num(a.count)}`)];
    if (lines.length) showToast(lines.slice(0, 6).join('\n'));
}

async function step(call, quiet = false) {
    let r = null;
    await act(async () => {
        r = await call();
        apply(r.maze);
        if (r.award.length) await refreshState();
        if (!quiet) announce(r);
    }, 'Không thực hiện được');
    return r;
}

const select = (h) => {
    if (h.selected) return;
    if (h.dead) { showToast('Đã tử vong', true); return; }
    act(async () => apply(await GameApi.mazeSelect(h.id)), 'Không đổi được Anh Hùng');
};

/** Tự động trả lời và đặt cược (cần 2.000.000 lực chiến): đáp án đúng luôn được chọn, cược mức cao nhất còn đủ tiền. */
async function autoEvents() {
    if (!maze?.canAuto) return;
    for (const c of maze.cells.filter(x => x.state === 1 && (x.type === TYPE.QUIZ || x.type === TYPE.DIVINE))) {
        if (!mainUi) return;
        if (c.type === TYPE.QUIZ) await step(() => GameApi.mazeAnswer(c.pos, 1));
        else {
            const p = state.data?.profile || {};
            const have = d => Number((d.costId === 8001 ? p.gold : p.gems) || 0);
            const card = maze.divines.map((d, i) => i + 1).reverse().find(i => have(maze.divines[i - 1]) >= maze.divines[i - 1].cost);
            if (card) await step(() => GameApi.mazeDivine(c.pos, card));
        }
    }
}

async function nextLayer() {
    if (!await openComicConfirmModal({ title: 'Cổng dịch chuyển', desc: 'Vào tầng sau, sẽ không thể trở về tầng này, xác nhận vào?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return;
    const r = await step(() => GameApi.mazeNext(), true);
    if (r?.summary.length) openGet(r.summary);
}

async function openGet(list) {
    let over = null;
    const ui = await openHvbvScreen('UIMazeGet', { onClose: () => over?.dispose() });
    ui.hide('Panel_reward');
    css(ui.el('ListView_reward'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...list.map((it) => {
        const row = ui.clone('Panel_reward');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
        row.img('Image_item', itemIcon(it.icon));
        css(row.text('Text_item_name', it.name), { whiteSpace: 'nowrap' });
        css(row.text('Text_item_num', num(it.count)), { whiteSpace: 'nowrap' });
        return row.root;
    }));
    over = createUiSpineOverlay(ui.root, 6, 1, { band: [700, 260] });
    over?.play(78, 351, 829, { anim: 'animation_1', hold: true });
}

// =====================================================================
// UIMazeFight
// =====================================================================
async function openFight(guard) {
    if (maze.heroes.every(h => h.dead)) { showToast('Toàn bộ anh hùng tử trận, Mạo Hiểm vòng này đã kết thúc', true); return; }
    const ui = await openHvbvScreen('UIMazeFight', { onClose: () => { if (popUi === ui) popUi = null; } });
    popUi = ui;
    ui.hide('Panel_hero_show');
    ui.img('Image_18', `${ICON}UITitle/title_94.png`);
    css(ui.el('Text_fight'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
    css(ui.text('Text_enemy_name', guard.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.show('CheckBox_jump', maze.canSkip);
    ui.check('CheckBox_jump', flag('skip'));
    ui.click('CheckBox_jump', () => { setFlag('skip', !flag('skip')); ui.check('CheckBox_jump', flag('skip')); });
    const foe = ui.el('Panel_hero_enemy');
    childOf(foe, 'Panel_hero').replaceChildren(heroCell({ ...guard, stars: guard.star }));
    ui.bar(childOf(foe, 'LoadingBar_hp'), guard.hpPercent);
    const draw = () => {
        const h = maze.heroes.find(x => x.selected) || maze.heroes[0];
        const my = ui.el('Panel_hero_my');
        childOf(my, 'Panel_hero').replaceChildren(heroCell({ ...h, selected: false }));
        ui.bar(childOf(my, 'LoadingBar_hp'), h.hpPercent);
        ui.text('Text_power', num(h.power));
        css(ui.el('ListView_all_hero'), { display: 'flex', flexDirection: 'row', gap: '12px' }).replaceChildren(...maze.heroes.map(x => heroCard(ui, x, async () => {
            if (x.dead) { showToast('Đã tử vong', true); return; }
            await act(async () => { apply(await GameApi.mazeSelect(x.id)); draw(); }, 'Không đổi được Anh Hùng');
        })));
    };
    ui.click('Button_fight', () => fight(guard, ui));
    draw();
}

async function fight(guard, ui) {
    if (busy) return;
    busy = true;
    const skip = maze.canSkip && flag('skip');
    let res;
    try { res = await GameApi.mazeFight(guard.index, skip); } catch (e) { busy = false; showToast(e.message || 'Không thể chiến đấu', true); return; }
    ui.close();
    const settle = async () => {
        busy = false;
        apply(res.maze);
        await refreshState();
        if (res.victory) announce(res);
        else showToast('Chưa hạ được Thủ Vệ, HP hai bên được giữ lại.', true);
        if (flag('auto')) await autoEvents();
    };
    if (skip) { await settle(); return; }
    await playBattle({ ...res.battle, originalAward: res.award }, {
        host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: guard.name, playerName: state.data?.profile?.username || 'Bạn', onClose: settle,
    });
}

// =====================================================================
// Ô sự kiện
// =====================================================================
async function openQuiz(pos) {
    const q = maze.quizzes.find(x => x.pos === pos);
    if (!q) return;
    const ui = await openHvbvScreen('UIMazeEvent');
    ui.hide('Panel_answer');
    ui.img('Image_18', `${ICON}UITitle/title_93.png`);
    css(ui.text('Text_problem', q.question), { whiteSpace: 'normal', justifyContent: 'center', alignItems: 'center', textAlign: 'center' });
    // bảng gốc luôn để đáp án đúng ở vị trí 1 nên xáo thứ tự khi hiện
    const order = [1, 2, 3].map(i => [Math.random(), i]).sort((a, b) => a[0] - b[0]).map(x => x[1]);
    let locked = false;
    const rows = order.map((i) => {
        const row = ui.clone('Panel_answer');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
        css(row.text('Text_answer', q.answers[i - 1]), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: q.answers[i - 1].length > 34 ? '18px' : '22px' });
        row.hide('Image_right');
        row.hide('Image_wrong');
        ui.click(row.root, async () => {
            if (locked) return;
            locked = true;
            const r = await step(() => GameApi.mazeAnswer(pos, i));
            if (!r) { locked = false; return; }
            rows.forEach(([row2, k]) => { row2.show('Image_right', k === r.correct); row2.show('Image_wrong', k === i && i !== r.correct); });
            setTimeout(() => ui.close(), 900);
        });
        return [row, i];
    });
    css(ui.el('ListView_all_hero'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...rows.map(r => r[0].root));
}

async function openBox(pos) {
    const ui = await openHvbvScreen('UIMazeOpenBox');
    ui.hide('Panel_item');
    ui.img('Image_title', `${ICON}UITitle/title_93.png`);
    ui.img('Image_key', `${EV}8.png`);
    css(ui.el('Text_des'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_key_num', `${maze.keys}/1`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    rowOf(ui.el('ListView_item'), maze.boxPreview, 110);
    ui.click('Button_relinquish', async () => {
        if (!maze.keys) { showToast('Chưa có Chìa Khóa Bí Bảo', true); return; }
        const r = await step(() => GameApi.mazeBox(pos), true);
        if (r) { ui.close(); showAward(r.award, 'VIỄN CỔ BÍ BẢO'); }
    });
}

async function openDivine(pos) {
    let glow = null;
    const ui = await openHvbvScreen('UIMazeDivine', { onClose: () => glow?.dispose() });
    css(ui.text('Text_10', 'Nhận lại ngẫu nhiên 1.3, 1.2 hoặc 1.1 lần số đã đặt'), { justifyContent: 'center' });
    css(ui.el('Text_9'), { whiteSpace: 'nowrap', left: '0', width: '218px', justifyContent: 'center' });
    glow = createUiSpineOverlay(ui.root, 6, 0.8);
    let card = 0;
    const cards = maze.divines.map((d, i) => {
        const el = ui.el(`Panel_card_${i + 1}`);
        ui.hide(childOf(el, 'Image_fold'));
        ui.img(childOf(el, 'Image_coin'), itemIcon(d.costId));
        css(ui.text(childOf(el, 'Text_coin'), num(d.cost)), { whiteSpace: 'nowrap', fontSize: '20px' });
        ui.click(el, () => pick(i + 1));
        return el;
    });
    function pick(n) {
        card = n;
        cards.forEach((el, i) => ui.show(childOf(el, 'Image_select'), i + 1 === n));
        const el = cards[n - 1];
        glow?.play(61, parseFloat(el.style.left) + 81, parseFloat(el.style.bottom) + 136, { loop: true, tag: 'card' });
    }
    ui.click('Button_3', async () => {
        const chosen = cards[card - 1];
        const r = await step(() => GameApi.mazeDivine(pos, card), true);
        if (!r) return;
        glow?.clearTag('card');
        ui.hide(childOf(chosen, 'Image_card'));
        ui.show(childOf(chosen, 'Image_fold'));
        css(ui.text(childOf(chosen, 'Text_fold'), `x${r.multiple / 100}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        setTimeout(() => { ui.close(); showAward(r.award, `POKER x${r.multiple / 100}`); }, 1000);
    });
    pick(1);
}

// =====================================================================
// Thuốc, tiệm, càn quét, mốc thưởng
// =====================================================================
async function openPotion(heal) {
    if (heal && maze.heroes.every(h => h.dead)) { showToast('Toàn bộ anh hùng tử trận, Mạo Hiểm vòng này đã kết thúc', true); return; }
    const targets = heal ? maze.heroes : maze.guards.filter(g => g.visible && g.hpPercent > 0);
    if (!targets.length) { showToast('Không có quái để thanh tẩy', true); return; }
    const ui = await openHvbvScreen('UIMazeHp');
    ['Panel_hero_show', 'Panel_monster'].forEach(n => ui.hide(n));
    ui.img('Image_useitem', `${EV}${heal ? 5 : 6}.png`);
    const line = (n, t) => css(ui.text(n, t), { whiteSpace: 'nowrap' });
    line('Text_item_name', heal ? 'Thuốc HP' : 'Thuốc Thanh Tẩy');
    css(ui.text('Text_result', heal ? 'Hiệu quả: hồi 50% HP cho 1 Anh Hùng' : 'Hiệu quả: hạ ngay 1 Thủ Vệ'), { whiteSpace: 'normal', alignItems: 'flex-start' });
    line('Text_residue', `Lượt dùng vòng này còn: ${heal ? maze.potionLeft : maze.poisonLeft}`);
    line('Text_surplus', `Số thuốc còn: ${heal ? maze.potion : maze.poison}`);
    line('Text_des', 'Vui lòng chọn mục tiêu');
    ui.show('Image_cost', !heal && !maze.poison);
    ui.text('Text_cost', String(maze.poisonCost));
    let chosen = heal ? maze.heroes.find(h => h.selected)?.id : 0;
    const draw = () => css(ui.el('ListView_hero'), { display: 'flex', flexDirection: 'row', justifyContent: 'center', gap: '0' }).replaceChildren(...targets.map((t) => {
        if (heal) return heroCard(ui, { ...t, selected: t.id === chosen }, () => { if (t.dead) { showToast('Đã tử vong', true); return; } chosen = t.id; draw(); });
        const cell = ui.clone('Panel_monster');
        css(cell.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
        cell.img('Image_monster_head', `${ICON}HeroHead/herohead_${t.modelId}.png`);
        cell.img('Image_monster', uiTex(`monster_${{ 17: 1, 7: 2, 9: 3, 19: 4, 13: 5 }[t.pos]}.png`));
        cell.show('Image_selected', t.index === chosen);
        ui.click(cell.root, () => { chosen = t.index; draw(); });
        return cell.root;
    }));
    ui.click('Button_close', () => ui.close());
    ui.click('Button_use', async () => {
        if (!chosen) { showToast('Vui lòng chọn mục tiêu', true); return; }
        const ok = heal ? await act(async () => apply(await GameApi.mazePotion(chosen)), 'Không dùng được thuốc') : await step(() => GameApi.mazePoison(chosen));
        if (ok) { ui.close(); if (heal) showToast('Dùng Thuốc HP thành công'); else if (flag('auto')) await autoEvents(); }
    });
    draw();
}

async function summon() {
    if (!maze.summon) { showToast('Chưa phát hiện Tiệm, tiếp tục tiến lên có thể phát hiện', true); return; }
    await act(async () => {
        apply(await GameApi.mazeSummon());
        showToast('Tiệm Thời Không dùng thành công, vật phẩm xem ở Tiệm Ảo Cảnh');
        openGoods('UIMazeStore', maze.goods.filter((_, i) => maze.goodsPos[i] === -1).map(g => g.index));
    }, 'Không dùng được');
}

/** Ba màn tiệm cùng dữ liệu: UIMazeShop (tất cả), UIMazeRiddles (ô tiệm), UIMazeStore (Tiệm Thời Không). only: chỉ hiện các món này. */
async function openGoods(screen, only = null) {
    const ui = await openHvbvScreen(screen);
    const all = screen === 'UIMazeShop';
    const tpl = all ? 'Panel_rank_show' : 'Panel_myhero';
    ui.hide(tpl);
    ui.img('Image_title', `${ICON}UITitle/title_${all ? 101 : 84}.png`);
    if (all) {
        css(ui.text('Text_no_list_des', 'Không có vật phẩm, đi tìm Tiệm Ảo Cảnh'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '22px' });
        ui.show('Image_no_list', !maze.goods.length);
        css(ui.text('Text_4', 'Vật phẩm mất khi Ảo Cảnh cài lại'), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    } else css(ui.text('Text_des', 'Vật phẩm cũng có trong Tiệm Ảo Cảnh'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    const names = all ? ['ListView_rank', 'Panel_item', 'Image_icon', 'Text_cost_num', 'Image_sale', 'Text_sale', 'Image_over'] : ['ListView_item', 'Panel_myhero_item', 'Image_coin', 'Text_costbuy', 'Image_discount', 'Text_discount', 'Image_soldout'];
    const draw = () => {
        const list = maze.goods.filter(g => !only || only.includes(g.index)).sort((a, b) => Number(a.soldOut) - Number(b.soldOut));
        css(ui.el(names[0]), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' }).replaceChildren(...list.map((g) => {
            const row = ui.clone(tpl);
            css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', width: '49%', cursor: 'pointer' });
            row.el(names[1]).replaceChildren(itemOf(g.item));
            css(row.text('Text_item_name', g.item.name), { whiteSpace: 'nowrap', fontSize: g.item.name.length > 15 ? '14px' : '17px' });
            row.img(names[2], itemIcon(g.costIcon));
            row.text(names[3], fmtCompact(g.price));
            row.show(names[4], g.discount < 10000);
            css(row.text(names[5], `-${Math.round(100 - g.discount / 100)}%`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '15px' });
            row.show(names[6], g.soldOut);
            css(row.text('Text_soldout', 'Bán hết'), { whiteSpace: 'nowrap', justifyContent: 'center', left: '0', width: '120px', fontSize: '20px' });
            if (!all) row.show('Button_costbuy', !g.soldOut);
            if (g.soldOut) gray(row.el(names[1]), true);
            else ui.click(row.root, () => buy(g, draw));
            return row.root;
        }));
    };
    draw();
}

async function buy(g, after) {
    if (!await openComicConfirmModal({ title: 'Mua vật phẩm', desc: `Mua ${g.item.name} ×${num(g.item.count)} với ${num(g.price)} ${g.costId === 8001 ? 'Vàng' : 'Kim Cương'}?`, confirmLabel: 'Mua', cancelLabel: 'Hủy' })) return;
    const r = await step(() => GameApi.mazeBuy(g.index), true);
    if (r) { after(); showAward(r.award, 'MUA THÀNH CÔNG'); }
}

async function sweep() {
    if (!maze.sweepLeft) { showToast('Lượt càn quét không đủ', true); return; }
    if (maze.guards.every(g => g.hpPercent <= 0)) { showToast('Tầng này đã không còn đối thủ, vui lòng đến tầng sau', true); return; }
    if (!await openComicConfirmModal({ title: 'Càn quét nhanh', desc: 'Càn quét nhanh Thủ Vệ ở tầng này?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return;
    const r = await step(() => GameApi.mazeSweep());
    if (r && flag('auto')) await autoEvents();
}

async function reward() {
    if (maze.goalReady) {
        const r = await step(() => GameApi.mazeGoal(), true);
        if (r) showAward(r.award, 'THẮNG THỦ VỆ');
        return;
    }
    const ui = await openHvbvScreen('UIMazeReward');
    ['Panel_goods', 'Panel_get_item'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_51.png`);
    css(ui.el('ListView_chapter_reward'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...maze.goals.map((g) => {
        const row = ui.clone('Panel_get_item');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
        css(row.text('Text_chapter', `${g.name} (${Math.min(maze.kills, g.need)}/${g.need})`), { whiteSpace: 'nowrap' });
        row.hide('Button_get');
        row.show('Button_goto', !g.claimed);
        row.show('Image_ready_reward', g.claimed);
        css(row.text('Text_5', 'Đã nhận'), { whiteSpace: 'nowrap' });
        row.click('Button_goto', () => ui.close());
        rowOf(row.el('ListView_reward'), g.reward, 90);
        return row.root;
    }));
}

function drawBuffs(ui) {
    ui.show('Text_no_buff', !maze.buffs.length);
    const list = css(ui.el('ListView_buff'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', height: '95px', overflowY: 'auto', overflowX: 'hidden' });
    list.replaceChildren(...maze.buffs.map((b) => {
        const row = ui.clone('Panel_buff_show');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', width: '214px' });
        row.img('Image_42', `${ICON}UIAttribute/attribute_${b.icon}.png`);
        css(row.text('Text_buff_des', `${b.name} +${Math.round(b.value * 1000) / 10}%`), { whiteSpace: 'nowrap' });
        return row.root;
    }));
}

/** Điểm bảng xếp hạng = tầng cao nhất × 100000 + số ô khám phá. */
async function openRank() {
    let board;
    try { board = await GameApi.getRankBoard('MAZE'); } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    let stage = null;
    const ui = await openHvbvScreen('UIMazeRank', { onClose: () => stage?.dispose() });
    ui.hide('Panel_layer_show');
    ui.img('Image_title', `${ICON}UITitle/title_91.png`);
    ui.show('Image_no_list', !board.entries.length);
    ['Text_des_1', 'Text_des_2', 'Text_des_3', 'Text_des_4'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' }));
    const parts = (e) => [Math.floor(Number(e?.valueText || 0) / 100000), Number(e?.valueText || 0) % 100000];
    css(ui.el('ListView_layer_rank'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...board.entries.map((e) => {
        const row = ui.clone('Panel_layer_show');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
        row.img('Image_1', `${ICON}UIRank/rank_black_${Math.min(e.rank, 4)}.png`);
        paintRank(row, childOf(row.root, 'Image_rank_all'), childOf(row.root, 'Text_rank_all'), e.rank);
        paintHead(childOf(row.root, 'Image_24'), e);
        css(row.text('Text_all_name', e.name), { whiteSpace: 'nowrap' });
        row.text('Text_layers_all', String(parts(e)[0]));
        row.text('Text_explore_all', String(parts(e)[1]));
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const my = ui.el('Panel_layer_my');
    paintRank({ root: my, show: ui.show, img: ui.img, text: ui.text }, childOf(my, 'Image_rank_my'), childOf(my, 'Text_rank_my'), board.myRank);
    paintHead(childOf(my, 'Image_24_0'), board.me);
    css(ui.text('Text_my_name', board.me?.name || ''), { whiteSpace: 'nowrap' });
    ui.text('Text_my_layers', String(parts(board.me)[0]));
    ui.text('Text_explore_my', String(parts(board.me)[1]));
    stage = createUiSpineOverlay(ui.root, 6, 0.8, { band: [780, 260] });
    [[1, 360, 859], [2, 177, 869], [3, 542, 869]].forEach(([r, x, y]) => {
        const e = board.entries[r - 1];
        css(ui.text(childOf(ui.el(`Panel_hero_${r}`), 'Text_guild_name'), e?.name || 'Chưa có'), { whiteSpace: 'nowrap', left: '-30px', width: '160px', justifyContent: 'center', zIndex: 8 });
        if (e?.modelId) standOn(stage, e.modelId, x, y, 0.3, () => ui.root.isConnected);
    });
}
