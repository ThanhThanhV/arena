// Classic — Khiêu Chiến Giới Hạn. Dựng theo UIAdventureTrial.lua (màn chính), UIAdventureTrialSelect (chọn buff),
// UIAdventureTrialReward, UIAdventureTrialRank, UIAdventureTrialHelp (mượn tướng), UIAdventureTrialEnd. Nối /api/original/trial.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, addDot, childOf, css, heroCells, itemOf, num, paintTabs, rowOf, showAward } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openPlayerDetail } from './player-detail.js';
import { fitText, paintHead, paintRank } from './rank.js';

const LINEUP = 5; // lineup_pb INFINITE
const FIGHT_GROUND = 3001;
const LEASE_ID = -1;

/** TAB_Rule 10. Mục 2 gốc ghi "cộng thêm 10 ải" nhưng khởi điểm phải lùi lại mới đánh tiếp được (Q51). */
const RULES = [{
    heading: 'Hướng dẫn lối chơi',
    lines: [
        '1. Người chơi tổ đội (tối đa 5 Anh Hùng) liên tục chiến đấu nhiều trận, ải sau khó hơn ải trước; số lần vượt ải càng nhiều thưởng càng hậu hĩnh.',
        '2. Không giới hạn số lượt khiêu chiến mỗi ngày. 00:00 mỗi ngày làm mới ải khởi điểm: lấy ải cao nhất từng vượt rồi lùi lại 10 ải.',
        '3. Trước khi khiêu chiến có thể chọn 1 anh hùng mà bạn bè đã phái đi chi viện; lực chiến không được vượt quá 120% anh hùng mạnh nhất của bản thân.',
        '4. Khi anh hùng chi viện được bạn bè dùng, chủ anh hùng nhận thưởng điểm tình bạn qua thư.',
        '5. Trong quá trình chiến đấu không được đổi Anh Hùng và chiến thuật. HP đã mất và hồi chiêu được giữ sang ải tiếp theo, cho đến khi toàn bộ Anh Hùng tử vong.',
        '6. Có thể rời khiêu chiến giữa chừng, sau khi rời sẽ tổng kết thưởng theo thành tích vượt ải.',
        '7. Vào khiêu chiến được chọn 1 buff tăng cường, sau đó cứ 5 ải được chọn 1 lần.',
    ],
}, {
    heading: 'Hướng dẫn thưởng',
    lines: [
        '1. Thưởng ngày: tính từ ải khởi điểm, mỗi ải mỗi ngày chỉ được cộng 1 lần; 00:00 cài lại. Thưởng gồm Vàng, EXP Anh Hùng.',
        '2. Thưởng vượt ải lần đầu: cứ 5 ải được nhận một phần thưởng, nhận thủ công, chỉ nhận 1 lần.',
        '3. Thưởng BXH: 00:00 mỗi ngày phát theo xếp hạng số ải khiêu chiến, dành cho người có khiêu chiến trong ngày.',
    ],
}];

let mainUi = null;
let trial = null;
let heroCell = null;
let busy = false;

export function closeTrial() { mainUi?.close(); }

export async function openTrial() {
    closeTrial();
    let data;
    try {
        [data, heroCell] = await Promise.all([GameApi.getTrial(), heroCells()]);
    } catch (e) { showToast(e.message || 'Không tải được Khiêu Chiến Giới Hạn', true); return null; }
    if (!data.open) { showToast(data.openText, true); return null; }
    let fx = null;
    const ui = await openHvbvScreen('UIAdventureTrial', { touchClose: false, onClose: () => { fx?.dispose(); if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ['Button_colligate', 'Button_type', 'Button_notify', 'Image_hero_type', 'Panel_reminder_tips', 'Text_accounts', 'Panel_reward_item',
        'Panel_player_level', 'Image_18add'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy tắc', sections: RULES }));
    ui.click('Text_look_reward', openRewards);
    ui.click('Text_look_hurt', openRank);
    ui.click('Button_get', () => act(async () => {
        const r = await GameApi.claimTrialFirst();
        apply(r.trial);
        await refreshState();
        showAward(r.award, 'THƯỞNG VƯỢT LẦN ĐẦU');
    }, 'Không nhận được thưởng'));
    ui.click('Button_again', go);
    ui.click('Button_start', quit);
    ui.click('Button_firend_help', openHelp);
    css(ui.el('Text_look_reward'), { translate: '-14px 0' });
    fx = createUiSpineOverlay(ui.root, 1, 1);
    [[92, 758.4, 1159.5, 1], [92, 214.5, 1202.7, 0.5], [93, 577.3, 900.9, 0.8], [93, 707, 1117.5, 0.4]]
        .forEach(([id, x, y, scale]) => fx?.play(id, x - 180, y - 320, { anim: 'animation', loop: true, scale }));
    apply(data);
    return ui;
}

function apply(next) {
    trial = next;
    const ui = mainUi;
    if (!ui) return;
    ui.text('Text_records_num', String(trial.maxLevel));
    ui.text('Text_from_level', trial.active ? `Đang ở ải ${trial.nextLevel} • Đề xuất lực chiến: ${num(trial.nextPower)}` : `Bắt đầu từ ải ${trial.startLevel}`);
    ui.text('Text_today', `Hôm nay đã vượt ${trial.clearedToday} ải`);
    ['Text_from_level', 'Text_today'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    // đang đi dở: nút xanh đi tiếp ở giữa, nút dừng và nhận thưởng bên trái
    css(ui.text('Text_again', trial.active ? 'Tiếp tục' : 'Bắt đầu'), { fontSize: '22px', whiteSpace: 'nowrap' });
    ui.show('Button_start', trial.active);
    css(ui.el('Button_start'), { left: '168px', width: '136px' });
    css(ui.el('Button_again'), { left: trial.active ? '312px' : '279px' });
    css(ui.text('Text_start', 'Kết thúc'), { fontSize: '20px', left: '0', width: '136px', justifyContent: 'center' });
    ui.show('Button_firend_help', !trial.active);
    addDot(ui.el('Button_firend_help'), trial.canLend, 4, 2);
    ui.show('Panel_has_helped', !trial.active && Boolean(trial.borrowed));
    ui.show('Panel_help_alert', !trial.active && !trial.borrowed);
    if (trial.borrowed) {
        ui.el('Panel_hero_head').replaceChildren(heroCell(trial.borrowed));
        ui.text('Text_select_power', num(trial.borrowed.power));
    }
    // thưởng vượt lần đầu
    const f = trial.first;
    ui.show('Text_get_over', !f);
    ui.show('ListView_first_reward', Boolean(f));
    css(ui.text('Text_first_reward', f ? `Vượt lần đầu (Ải ${f.level})` : ''), { whiteSpace: 'nowrap', fontSize: '18px' });
    ui.show('Button_get', Boolean(f?.claimable));
    ui.show('Text_get_level', Boolean(f && !f.claimable));
    if (f) {
        css(ui.text('Text_get_level', `Ải ${f.level} nhận`), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
        rowOf(ui.el('ListView_first_reward'), f.reward, 110);
    }
    drawBoard();
}

/** Ba hạng đầu, hạng của mình và thưởng hạng tương ứng. */
async function drawBoard() {
    const ui = mainUi;
    const [board, rewards] = await Promise.all([GameApi.getRankBoard('TRIAL'), GameApi.getTrialRankRewards()]).catch(() => [null, null]);
    if (!board || ui !== mainUi) return;
    const top = board.entries.slice(0, 3);
    ui.show('Text_no', !top.length);
    css(ui.el('ListView_level_rank'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...top.map((e) => {
        const row = ui.clone('Panel_player_level');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.img('Image_rank_num', uiTex(`number_${e.rank}.png`));
        fitText(row, 'Text_player_name', e.name, 118);
        css(row.text('Text_level_num', `Ải ${e.valueText}`), { whiteSpace: 'nowrap' });
        return row.root;
    }));
    const mine = rewards.find(r => board.myRank >= r.from && board.myRank <= r.to);
    css(ui.text('Text_my_rank', board.myRank ? `Hạng: ${board.myRank}` : 'Chưa vào BXH'), { whiteSpace: 'nowrap' });
    ui.show('Text_21', !mine);
    rowOf(ui.el('ListView_rank_reward'), mine ? mine.reward : [], 110);
}

// =====================================================================
// chặng khiêu chiến
// =====================================================================
async function go() {
    if (busy) return;
    if (trial.active) { await next(); return; }
    const lease = trial.borrowed;
    try {
        await openLine({
            lineupType: LINEUP,
            leaseHero: lease && {
                id: LEASE_ID, originalHeroId: lease.originalHeroId, displayName: `${lease.name} (${lease.playerName})`, modelId: lease.modelId,
                stars: lease.stars, level: lease.level, quality: lease.quality, race: lease.race, combatPower: lease.power,
            },
            saveFn: async (slots, pattern, relief) => {
                if (relief === LEASE_ID) throw new Error('Tướng mượn chỉ xếp được vào đội chính.');
                const team = { pattern, slots: slots.map((id, i) => ({ slotIndex: i, originalHeroInstanceId: id > 0 ? id : null })), reliefOriginalHeroInstanceId: relief };
                if (slots.some(id => id > 0)) await GameApi.updateOriginalHeroFormation(team, LINEUP);
                apply(await GameApi.startTrial(team, slots.indexOf(LEASE_ID)));
            },
            onBattle: next,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

/** Đi tiếp chặng: chọn buff nếu đang chờ chọn, rồi đánh. */
async function next() {
    if (busy) return;
    if (trial.choices.length && !await chooseBuff()) return;
    await fight();
}

async function fight() {
    busy = true;
    let res;
    try {
        res = await GameApi.challengeTrial();
    } catch (e) {
        busy = false;
        showToast(e.message || 'Không thể khiêu chiến', true);
        return;
    }
    let onward = false;
    const settle = async (close) => { await openEnd(res); close(); };
    await playBattle({ ...res.battle, originalAward: res.award }, {
        host: document.getElementById('classicRoot'),
        ground: FIGHT_GROUND,
        title: res.battle.stageTitle,
        playerName: state.data?.profile?.username || 'Bạn',
        customWin: async (close) => {
            if (res.over) { await settle(close); return; }
            onward = true;
            close();
        },
        customLose: settle,
        onClose: async () => {
            busy = false;
            apply(res.trial);
            await refreshState();
            if (onward) await next();
        },
    });
}

/** UIAdventureTrialEnd: tổng kết chặng. */
async function openEnd(res) {
    const last = res.trial.nextLevel - 1;
    let done;
    let fx = null;
    const closed = new Promise((r) => { done = r; });
    const ui = await openHvbvScreen('UIAdventureTrialEnd', { zIndex: 1500, onClose: () => { fx?.dispose(); done(); } });
    ['Panel_goods', 'Button_data', 'Text_close_time', 'Button_back'].forEach(n => ui.hide(n));
    css(ui.el('Button_sure'), { left: '279px' });
    ui.click('Button_sure', () => ui.close());
    css(ui.text('Text_fight_fun', `Chặng này dừng ở ải ${res.level} • Kỷ lục: ải ${res.trial.maxLevel}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_des', res.award.length ? 'Nhận vật phẩm' : 'Các ải này đã cộng thưởng hôm nay'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(rowOf(ui.el('ListView_reward'), res.award, 110), { justifyContent: 'center' });
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [700, 260] });
    fx?.play(59, 351, 829, { anim: 'animation_1', hold: true });
    if (last < 1) ui.hide('Text_des');
    await closed;
}

async function quit() {
    const ok = await openComicConfirmModal({
        title: 'Kết thúc khiêu chiến', desc: 'Dừng ở đây và nhận thưởng tổng kết? Lần sau sẽ bắt đầu lại từ ải khởi điểm.', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
    });
    if (!ok) return;
    await act(async () => {
        const r = await GameApi.quitTrial();
        apply(r.trial);
        await refreshState();
        if (r.award.length) showAward(r.award, 'TỔNG KẾT', `Hôm nay đã vượt ${r.trial.clearedToday} ải`);
        else showToast('Các ải này đã cộng thưởng hôm nay.');
    }, 'Không kết thúc được');
}

/** UIAdventureTrialSelect; trả về true khi đã chọn xong. */
async function chooseBuff() {
    let ok = false;
    let done;
    const closed = new Promise((r) => { done = r; });
    const ui = await openHvbvScreen('UIAdventureTrialSelect', { onClose: () => done() });
    ['Panel_equip', 'Panel_shards', 'Image_87', 'Text_61_0'].forEach(n => ui.hide(n));
    css(ui.text('Text_61_1', `Sắp khiêu chiến ải ${trial.nextLevel}`), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    css(ui.el('Text_61_2'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('ListView_equip_0'), { display: 'flex', flexDirection: 'row', overflowX: 'auto' }).replaceChildren(...trial.team.map((m) => {
        const cell = ui.clone('Panel_shards');
        css(cell.root, { position: 'relative', flex: '0 0 auto' });
        cell.el('Panel_heroitem').replaceChildren(heroCell(m));
        cell.bar('LoadingBar_num', m.hpPercent);
        cell.show('Image_killed', m.dead);
        return cell.root;
    }));
    css(ui.el('ListView_equip'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...trial.choices.map((b) => {
        const row = ui.clone('Panel_equip');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.el('Panel_equip_item').replaceChildren(css(itemCell({ icon: `${ICON}Skill/skill_${b.icon}.png`, quality: b.quality, count: '', size: 80 }), { position: 'relative' }));
        css(row.text('Text_equip_name', b.name), { whiteSpace: 'nowrap' });
        css(row.text('Text_equip_name_0', b.attr ? 'Có hiệu lực đến hết chặng, cộng dồn với buff đã chọn.' : 'Hồi ngay cho mọi Anh Hùng còn sống.'), { fontSize: '17px' });
        row.click('Button_puton', () => act(async () => {
            apply(await GameApi.chooseTrialBuff(b.id));
            ok = true;
            ui.close();
        }, 'Không chọn được buff'));
        return row.root;
    }));
    await closed;
    return ok;
}

// =====================================================================
// UIAdventureTrialReward / UIAdventureTrialRank
// =====================================================================
async function openRewards() {
    let data;
    try {
        data = await Promise.all([GameApi.getTrialDaily(), GameApi.getTrialRankRewards(), GameApi.getTrialFirstRewards()]);
    } catch (e) { showToast(e.message || 'Không tải được thưởng', true); return; }
    const ui = await openHvbvScreen('UIAdventureTrialReward');
    ['Panel_goods', 'Panel_get_item', 'Button_item'].forEach(n => ui.hide(n));
    const firstAt = Math.max(0, data[2].findIndex(f => f.level > trial.maxLevel) - 1);
    const pages = [
        data[0].map(r => [`Ải ${r.from}`, r.reward, '']),
        data[1].map(r => [`Hạng ${r.from === r.to ? r.from : `${r.from}-${r.to >= 9999 ? 'sau' : r.to}`}`, r.reward, '']),
        data[2].slice(firstAt, firstAt + 12).map(f => [`Lần đầu vượt ải ${f.level}`, f.reward, f.level <= trial.maxLevel ? 'Đã đạt' : `Sau ${f.level - trial.maxLevel} ải nhận`]),
    ];
    const tabs = ['Button_colligate', 'Button_rank', 'Button_synth'];
    // chữ tiếng Việt dài nên ba nút thẻ rộng bằng nhau
    tabs.forEach((n, i) => css(ui.el(n), { left: `${i * 180}px`, width: '178px' }));
    const select = (page) => {
        paintTabs(ui, tabs.map((n, i) => [n, ui.el(n).querySelector('.hvu-text'), i === page]));
        ui.show('Text_22', page === 0);
        css(ui.el('ListView_reward'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...pages[page].map(([title, items, note]) => {
            const row = ui.clone('Panel_get_item');
            css(row.root, { position: 'relative', flex: '0 0 auto' });
            css(row.text('Text_rank', title), { whiteSpace: 'nowrap' });
            css(row.text('Text_21', note), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
            rowOf(row.el('ListView_reward'), items, 104);
            return row.root;
        }));
        ui.el('ListView_reward').scrollTop = 0;
    };
    tabs.forEach((n, i) => ui.click(n, () => select(i)));
    select(0);
}

async function openRank() {
    let board;
    let rewards;
    try {
        [board, rewards] = await Promise.all([GameApi.getRankBoard('TRIAL'), GameApi.getTrialRankRewards()]);
    } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    const ui = await openHvbvScreen('UIAdventureTrialRank');
    ['Panel_goods', 'Panel_get_item', 'Panel_player'].forEach(n => ui.hide(n));
    css(ui.el('Text_time'), { whiteSpace: 'normal', textAlign: 'center', fontSize: '18px' });
    const bg = (rank) => `${ICON}UIRank/rank_black_${Math.min(rank, 4)}.png`;
    const fill = (row, e, rank) => {
        paintRank(row, childOf(row.root, 'Image_rank_player'), childOf(row.root, 'Text_rank_player'), rank);
        const q = (n) => childOf(row.root, n);
        ui.text(q('Text_level'), '');
        paintHead(q('Image_head'), e);
        css(ui.text(q('Text_name'), e?.name || ''), { whiteSpace: 'nowrap' });
        css(ui.text(q('Text_power'), num(e?.subtitle)), { whiteSpace: 'nowrap' });
        css(ui.text(q('Text_customs'), 'Số ải vượt tối đa:'), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '17px' });
        ui.text(q('Text_customs_num'), String(e?.valueText || 0));
    };
    css(ui.el('ListView_player'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...board.entries.map((e) => {
        const row = ui.clone('Panel_player');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.img('Image_1', bg(e.rank));
        fill(row, e, e.rank);
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const my = ui.el('Panel_player_my');
    fill({ root: my, show: ui.show, img: ui.img, text: ui.text }, board.me, board.myRank);
    css(ui.el('ListView_reward'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...rewards.map((r, i) => {
        const row = ui.clone('Panel_get_item');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.img('Image_11', bg(i + 1));
        paintRank(row, 'Image_rank', 'Text_rank', i + 1);
        if (r.from !== r.to) row.text('Text_rank', `${r.from}-${r.to >= 9999 ? 'sau' : r.to}`);
        css(row.el('ListView_reward'), { display: 'flex', gap: '10px' }).replaceChildren(...r.reward.map(it => itemOf(it)));
        return row.root;
    }));
    const select = (rank) => {
        paintTabs(ui, [['Button_assist', 'Text_assist', rank], ['Button_help', 'Text_help', !rank]]);
        ui.show('Panel_rank_show', rank);
        ui.show('Panel_reward_show', !rank);
        ui.show('Image_no_list', rank && !board.entries.length);
    };
    ui.click('Button_assist', () => select(true));
    ui.click('Button_help', () => select(false));
    select(true);
}

// =====================================================================
// UIAdventureTrialHelp — mượn tướng bạn bè và phái tướng chi viện
// =====================================================================
async function openHelp() {
    let data;
    try { data = await GameApi.getTrialLease(); } catch (e) { showToast(e.message || 'Không tải được danh sách chi viện', true); return; }
    const ui = await openHvbvScreen('UIAdventureTrialHelp', { onClose: () => GameApi.getTrial().then(apply).catch(() => {}) });
    ui.hide('Panel_hero_help');
    css(ui.el('Text_assist_tips'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '15px' });
    css(ui.el('Text_help_tips'), { whiteSpace: 'normal', textAlign: 'center', fontSize: '15px' });
    ui.text('Text_help_tips', 'Mỗi ngày phái được 1 Anh Hùng. Bạn bè dùng Anh Hùng của bạn thì bạn nhận Quà Bạn Bè qua thư.');
    css(ui.text('Text_no_hero', 'Chưa phái Anh Hùng, hãy chọn Anh Hùng giúp đỡ bạn bè'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    const fillHero = (row, h) => {
        row.el('Panel_hero').replaceChildren(heroCell(h));
        row.img('Image_type', uiTex(RACE_TEX[h.race]));
        row.hide('Text_job');
        css(row.text('Text_name', h.name), { left: '155px', whiteSpace: 'nowrap' });
        css(row.text('Text_power', num(h.power)), { left: '166px', whiteSpace: 'nowrap' });
    };
    let assist = true;
    const draw = () => {
        paintTabs(ui, [['Button_assist', 'Text_assist', assist], ['Button_help', 'Text_help', !assist]]);
        ui.show('Panel_assist', assist);
        ui.show('Panel_help', !assist);
        ui.show('Image_no_list', assist && !data.borrow.length);
        css(ui.text('Text_no_list_des', 'Bạn bè chưa phái Anh Hùng'), { whiteSpace: 'nowrap', justifyContent: 'center' });
        addDot(ui.el('Button_help'), !data.myLeaseHeroId);
        const mine = data.mine.find(h => h.selected);
        ui.show('Panel_my_hero_go', Boolean(mine));
        if (mine) {
            const p = ui.el('Panel_my_hero_go');
            fillHero({ el: n => childOf(p, n), img: ui.img, text: (n, v) => ui.text(childOf(p, n), v), hide: n => ui.hide(childOf(p, n)) }, mine);
            // tên trùng với hàng mẫu nên đặt hình hệ trực tiếp
            ui.img(childOf(p, 'Image_type'), uiTex(RACE_TEX[mine.race]));
        }
        const rows = (assist ? data.borrow : data.mine.filter(h => !h.selected)).map((h) => {
            const row = ui.clone('Panel_hero_help');
            css(row.root, { position: 'relative', flex: '0 0 auto' });
            fillHero(row, h);
            css(row.text('Text_from_friend', assist ? `Từ bạn bè: ${h.playerName}` : ''), { whiteSpace: 'nowrap' });
            row.show('Button_cancels', assist && h.selected);
            row.show('Button_select', !(assist && (h.selected || h.tooStrong)));
            row.show('Text_beyond', assist && h.tooStrong && !h.selected);
            css(row.el('Text_beyond'), { whiteSpace: 'nowrap', fontSize: '16px' });
            row.click('Button_select', () => act(async () => {
                data = assist ? await GameApi.borrowTrialHero(h.playerId) : await GameApi.lendTrialHero(h.heroId);
                showToast(assist ? 'Chọn thành công' : 'Đã phái chi viện');
                draw();
            }, 'Không chọn được'));
            row.click('Button_cancels', () => act(async () => { data = await GameApi.borrowTrialHero(null); showToast('Hủy thành công'); draw(); }, 'Không hủy được'));
            return row.root;
        });
        css(ui.el(assist ? 'ListView_assist' : 'ListView_can_select'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...rows);
    };
    ui.click('Button_assist', () => { assist = true; draw(); });
    ui.click('Button_help', () => { assist = false; draw(); });
    draw();
}
