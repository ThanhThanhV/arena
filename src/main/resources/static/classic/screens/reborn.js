// Classic — Edo Tensei. Dựng theo UIAdventureRebirth.lua (9 Boss), UIAdventureRebirthFight (khiêu chiến và BXH), UIAdventureRebirthWin.
// Nối /api/original/reborn.
import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { ICON, childOf, column, css, gray, midText, num, paintTabs, rowClone, rowOf, standOn } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead, paintRank } from './rank.js';

const FIGHT_GROUND = 3004;
const FX = 251;

/** TAB_Rule 109. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Đạt cấp 150 mở Edo Tensei. Mọi người chơi đánh chung HP của từng BOSS.',
        'Có 9 BOSS với độ khó và kỹ năng khác nhau, có thể chọn 1 BOSS bất kỳ để khiêu chiến. Có 5 lượt, mỗi 3 giờ hồi 1 lượt.',
        'Khi BOSS tử vong hoặc 18h mỗi ngày làm mới, thưởng xếp hạng sát thương gửi qua thư. Người ra đòn cuối cùng nhận thưởng kích sát.',
        'BOSS tử vong 4 giờ sau mới hồi sinh.'],
}];

let mainUi = null;
let data = null;
let fx = null;
let timer = 0;
let busy = false;
let loadedAt = 0;
let drawn = [];

const clock = (s) => [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
const left = (s) => Math.max(0, Math.round(s - (Date.now() - loadedAt) / 1000));
/** Panel_grid_1 là BOSS yếu nhất (RebirthCache.sortTable xếp ngược). */
const bossAt = (i) => data.bosses[data.bosses.length - i];

export function closeReborn() { mainUi?.close(); }

export async function openReborn() {
    closeReborn();
    let d;
    try { d = await GameApi.getReborn(); } catch (e) { showToast(e.message || 'Không tải được Edo Tensei', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIAdventureRebirth', { touchClose: false, onClose: () => { clearInterval(timer); fx?.dispose(); fx = null; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    busy = false;
    drawn = [];
    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Edo Tensei', sections: RULES }));
    fx = createUiSpineOverlay(ui.root, 2, 1);
    css(ui.el('Panel_root1'), { zIndex: 'auto' });
    for (let i = 1; i <= d.bosses.length; i++) {
        const box = css(ui.el(`Panel_grid_${i}`), { overflow: 'visible' });
        ui.click(box, () => openBoss(i));
        ['Image_name_bg', 'Image_blood', 'Image_black_bg', 'Text_my_num'].forEach(n => css(childOf(box, n), { zIndex: 3 }));
    }
    apply(d);
    fx?.play(258, 360, 918, { scale: 0.5, z: 8 });
    timer = setInterval(tick, 1000);
    return ui;
}

function apply(d) {
    data = d;
    loadedAt = Date.now();
    if (!mainUi) return;
    for (let i = 1; i <= data.bosses.length; i++) drawBoss(i);
    ['Text_last_time', 'Text_all_num', 'Text_last_time_num', 'Text_last_time_tips'].forEach(n => css(mainUi.el(n), { whiteSpace: 'nowrap', zIndex: 3 }));
    mainUi.text('Text_last_time_num', String(data.left));
    mainUi.text('Text_all_num', `/${data.max}`);
    tick();
}

function drawBoss(i) {
    const ui = mainUi;
    const b = bossAt(i);
    const box = ui.el(`Panel_grid_${i}`);
    const q = (n) => childOf(box, n);
    const x = 28 + parseFloat(box.style.left);
    const y = 136.6 + parseFloat(box.style.bottom);
    ui.hide(q('Image_floor_2'));
    midText(ui, q('Text_hero_name'), b.name, 124, { fontSize: b.name.length > 9 ? '16px' : '20px' });
    css(ui.text(q('Text_hero_level'), `Lv${b.level}`), { whiteSpace: 'nowrap' });
    ui.text(q('Text_blood'), fmtCompact(b.hp));
    css(q('Text_blood'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.bar(q('LoadingBar_blood'), (b.hp / b.maxHp) * 100);
    css(ui.text(q('Text_my_num'), b.rank ? `Xếp hạng: ${b.rank}` : 'Chưa vào bảng'), { whiteSpace: 'nowrap', justifyContent: 'center', color: b.rank ? '#ffd336' : '#fff', fontSize: '18px' });
    ui.show(q('Image_blood'), b.hp > 0);
    const key = `${b.modelId}_${b.hp > 0}`;
    if (drawn[i] === key) return;
    drawn[i] = key;
    fx?.clearPrefix(`b${i}-`);
    if (drawn[`hero${i}`]) drawn[`hero${i}`].done = true;
    drawn[`hero${i}`] = null;
    fx?.play(FX, x + 102, y + 74, { anim: b.hp > 0 ? 'animation_holdon' : `animation_hold_${i}`, loop: true, z: 3, tag: `b${i}-floor` });
    if (b.hp > 0) standOn(fx, b.modelId, x + 102, y + 74, 0.3, () => Boolean(mainUi) && drawn[i] === key).then((a) => { drawn[`hero${i}`] = a; });
}

function tick() {
    const ui = mainUi;
    if (!ui) return;
    let due = false;
    for (let i = 1; i <= data.bosses.length; i++) {
        const b = bossAt(i);
        const box = ui.el(`Panel_grid_${i}`);
        const wait = b.hp <= 0 ? left(b.reviveIn) : left(b.cooldownIn);
        const waiting = b.hp <= 0 || wait > 0;
        if (b.hp <= 0 && wait <= 0) due = true;
        ui.show(childOf(box, 'Text_no_hero'), waiting);
        ui.show(childOf(box, 'Text_hero_name'), !waiting);
        ui.show(childOf(box, 'Text_hero_level'), !waiting);
        if (waiting) midText(ui, childOf(box, 'Text_no_hero'), b.hp <= 0 ? `Sau ${clock(wait)} hồi sinh` : `${clock(wait)} sau đánh tiếp`, 202, { fontSize: '17px' });
    }
    const rec = left(data.recoverIn);
    ui.show('Text_last_time_tips', data.recoverIn > 0);
    ui.text('Text_last_time_tips', `(Sau ${clock(rec)} hồi phục 1 lần)`);
    if ((due || (data.recoverIn > 0 && rec <= 0)) && !busy) { busy = true; GameApi.getReborn().then(apply).catch(() => {}).finally(() => { busy = false; }); }
}

async function openBoss(i) {
    const b = bossAt(i);
    let stage = null;
    let clockId = 0;
    const ui = await openHvbvScreen('UIAdventureRebirthFight', { onClose: () => { clearInterval(clockId); stage?.dispose(); } });
    // hoạt cảnh gốc trượt bảng từ trái vào
    css(ui.el('Panel_action'), { left: '0' });
    ['Panel_item', 'Panel_rank_0', 'Text_last_time', 'Text_last_time_num', 'Text_all_num', 'Text_last_time_tips', 'Text_wait', 'Text_fight_time'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    css(ui.text('Text_hero_tips', b.des), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: b.des.length > 16 ? '17px' : '20px' });
    midText(ui, 'Text_hero_name', b.name, 124, { fontSize: b.name.length > 9 ? '16px' : '20px' });
    css(ui.text('Text_hero_level', `Lv${b.level}`), { whiteSpace: 'nowrap' });
    css(ui.text('Text_blood', fmtCompact(b.hp)), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.bar('LoadingBar_blood', (b.hp / b.maxHp) * 100);
    ui.show('Image_blood', b.hp > 0);
    ui.show('Image_name_bg', b.hp > 0);
    ['Text_first_reward', 'Text_sweep_reward'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    css(rowOf(ui.el('ListView_first_reward'), b.killReward, 110, 14), { justifyContent: 'center' });
    stage = createUiSpineOverlay(ui.el('Panel_challenge'), 2, 1);
    css(ui.el('Panel_grid'), { zIndex: 1, overflow: 'visible' });
    css(ui.el('Image_name_bg'), { zIndex: 4 });
    // lớp hiệu ứng nằm trong Panel_challenge (đáy 125) nên trừ vào tung độ
    if (b.hp > 0) standOn(stage, b.modelId, 353, 530, 0.36, () => ui.root.isConnected);
    else stage?.play(FX, 353, 530, { anim: `animation_hold_${i}`, loop: true, scale: 0.7 });
    let rank;
    try { rank = await GameApi.rebornRank(b.slot); } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    const rewardOf = (n) => rank.rewards.find(r => n >= r.from && n <= r.to)?.reward || [];
    const paintRow = (row, e, n) => {
        const q = (name) => childOf(row, name);
        ui.img(q('Image_rank_bg'), `${ICON}UIRank/rank_black_${n ? Math.min(n, 4) : 4}.png`);
        paintRank({ root: row, show: ui.show, img: ui.img, text: ui.text }, q('Image_rank_num'), q('Text_rank_num'), n);
        paintHead(q('Panel_head'), e);
        css(ui.text(q('Text_player_name'), e.name), { whiteSpace: 'nowrap' });
        css(ui.text(q('Text_186'), fmtCompact(Number(e.valueText || 0))), { whiteSpace: 'nowrap' });
        rowOf(q('ListView_reward'), rewardOf(n), 110);
    };
    paintRow(ui.el('Panel_rank'), rank.me, rank.myRank);
    column(ui.el('ListView_rank'), rank.rows.map((e) => {
        const row = rowClone(ui, 'Panel_rank_0');
        row.hide('Text_no_player');
        paintRow(row.root, e, e.rank);
        if (e.entityId) row.click('Panel_head', () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const my = ui.el('Panel_guild_my');
    paintRank({ root: my, show: ui.show, img: ui.img, text: ui.text }, childOf(my, 'Image_rank_all_my'), childOf(my, 'Text_rank_all_my'), rank.myRank);
    paintHead(childOf(my, 'Panel_head_my'), rank.me);
    css(ui.text('Text_rank_my_name', rank.me.name), { whiteSpace: 'nowrap' });
    css(ui.text('Text_rankpower_my_num', fmtCompact(Number(rank.me.valueText || 0))), { whiteSpace: 'nowrap' });
    rowOf(ui.el('ListView_reward_0'), rewardOf(rank.myRank), 110);
    css(ui.el('Text_rank_tips'), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '18px' });
    midText(ui, 'Text_no_list_des', 'Không có xếp hạng', 594);
    ui.show('Image_no_list', !rank.rows.length);
    const show = (list) => {
        paintTabs(ui, [['Button_challenge', 'Text_challenge', !list], ['Button_rank', 'Text_rank', list]]);
        ui.show('Panel_challenge', !list);
        ui.show('Panel_rank_list', list);
    };
    ui.click('Button_challenge', () => show(false));
    ui.click('Button_rank', () => show(true));
    show(false);
    const button = () => {
        const wait = b.hp <= 0 ? left(b.reviveIn) : left(b.cooldownIn);
        const waiting = b.hp <= 0 || wait > 0;
        midText(ui, 'Text_fight', `Khiêu chiến (${data.left})`, 162, { fontSize: '22px' });
        ui.show('Text_fight', !waiting);
        ui.show('Text_wait', waiting);
        ui.show('Text_fight_time', waiting);
        midText(ui, 'Text_wait', b.hp <= 0 ? 'Chờ hồi sinh' : 'Chờ đánh tiếp', 162, { fontSize: '18px' });
        midText(ui, 'Text_fight_time', clock(wait), 162, { fontSize: '22px' });
        gray(ui.el('Button_fight'), waiting || data.left <= 0);
    };
    button();
    clockId = setInterval(button, 1000);
    ui.click('Button_fight', async () => {
        if (data.left <= 0) { showToast('Chưa đủ lượt khiêu chiến', true); return; }
        if (b.hp <= 0 || left(b.cooldownIn) > 0) return;
        try { await openLine({ titleOverride: b.name, onBattle: () => { ui.close(); return fight(b); } }); } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
    });
}

async function fight(b) {
    if (busy) return;
    busy = true;
    let r;
    try { r = await GameApi.rebornFight(b.slot); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    const end = close => close(); // bảng kết quả riêng hiện sau khi rời trận
    await playBattle({ ...r.battle, originalAward: r.award }, {
        host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: b.name, enemyName: b.name, playerName: state.data?.profile?.username || 'Bạn',
        customWin: end, customLose: end,
        onClose: async () => { busy = false; apply(r.reborn); await refreshState(); await openWin(r, b); if (r.killed) showToast('Bạn đã kích sát BOSS, thưởng đã gửi qua thư!'); },
    });
}

/** UIAdventureRebirthWin: luôn tính là hoàn thành, hiện sát thương gây ra. */
function openWin(r, b) {
    return new Promise((resolve) => {
        let top = null;
        openHvbvScreen('UIAdventureRebirthWin', { onClose: () => { top?.dispose(); resolve(); } }).then((ui) => {
            ['Button_data', 'Panel_item', 'Panel_hero', 'Image_7'].forEach(n => ui.hide(n));
            css(ui.text('Text_fight_fun', `Chiến đấu hiện tại: ${b.name}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
            css(ui.text('Text_hurt_num', num(r.damage)), { whiteSpace: 'nowrap' });
            ['Text_devotion', 'Text_reward_tips'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap' }));
            css(ui.text('Text_devotion_num', r.rank ? String(r.rank) : 'Chưa vào bảng'), { whiteSpace: 'nowrap' });
            css(rowOf(ui.el('ListView_reward'), r.award.map(a => ({ ...a, id: a.itemId })), 110, 14), { justifyContent: 'center' });
            top = createUiSpineOverlay(ui.root, 6, 1, { band: [640, 400] });
            top?.play(7, 351, 829, { anim: 'animation_2', hold: true });
        }).catch(resolve);
    });
}
