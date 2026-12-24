// Classic — Thế Giới Hỗn Loạn. Dựng theo UIChaos.lua (bản đồ 5 thế giới), UIChaosMain (10 tầng), UIChaosTips (mua lượt),
// UIMartialArtsBuy (số lần càn quét), UIChaosRank (BXH tuần, xem thưởng). Nối /api/original/chaos.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openInfoTips } from './itemtips.js';
import { openPlayerDetail } from './player-detail.js';
import { fitText, paintHead, paintRank } from './rank.js';

const ICON = '/classic-game/res/icon/';
const LINEUP_CHAOS = 13; // lineup_pb.LINEUPTYPE
const FIGHT_GROUND = 6001; // TAB_ChaosLevel.FightGround
const BUTTONS = ['science', 'ice', 'combat', 'god', 'devil']; // theo TAB_ChaosType 1..5
const itemIcon = (id) => `${ICON}Item/item_${id}.png`;
const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
const gray = (el, on) => css(el, { filter: on ? 'grayscale(1)' : '' });

/** TAB_Rule 32. Bản gốc viết 12 tầng nhưng TAB_ChaosLevel chỉ có 10. */
const RULES = [{
    heading: 'Thế Giới Hỗn Loạn',
    lines: [
        '1. Tổng cộng có 5 phụ bản lớn gồm Khoa Học, Ma Pháp, Chiến Đấu, Thần Minh, Ác Ma, lần lượt mở từ thứ 2 đến thứ 6, cuối tuần mọi phụ bản đều mở.',
        '2. Mỗi phụ bản có 10 tầng, sau khi vượt mỗi tầng có thể mở càn quét tương ứng.',
        '3. Khi phụ bản mở cuối tuần thì tiếp tục tiến độ các phụ bản từ thứ 2 đến thứ 6.',
        '4. 0h thứ 2 cài lại phụ bản, tiến độ mọi phụ bản sẽ được xóa.',
        '5. Vật liệu nhận trong phụ bản có thể dùng tăng cấp và tiến bậc trong Thánh Văn các phe.',
    ],
}, {
    heading: 'Lượt khiêu chiến',
    lines: [
        '1. Lượt khiêu chiến dùng chung cho mọi phụ bản.',
        '2. Khiêu chiến thất bại không tốn lượt.',
        '3. Lượt khiêu chiến cập nhật 0 giờ mỗi ngày.',
        '4. Mỗi ngày có thể dùng thêm Kim Cương mua 2 lần lượt khiêu chiến.',
    ],
}, {
    heading: 'BXH',
    lines: [
        '1. Mỗi tuần ghi chép tổng lượt vượt ải phụ bản của người chơi, càn quét không tính.',
        '2. 0h thứ 2 dựa vào xếp hạng phát thưởng tương ứng, đồng thời cài lại số lần vượt ải.',
    ],
}];

let mapUi = null;
let mainUi = null;
let chaos = null;
let race = 1;
let midnight = 0;
let timer = 0;
let busy = false;

const worldOf = (r) => chaos.worlds.find(w => w.race === r);

export function closeChaos() {
    mainUi?.close();
    mapUi?.close();
}

function cellOf(it, size = 110) {
    const c = itemCell({ icon: itemIcon(it.icon), quality: it.quality, count: it.count > 1 ? fmtCompact(it.count) : '', size });
    c.title = `${it.name} ×${it.count}`;
    return css(c, { position: 'relative', flex: '0 0 auto' });
}

const award = (list, title, subtitle = '') => showRewardPopup(null, {
    title, subtitle, items: list.map(a => ({ itemId: a.itemId, name: a.name, quality: a.quality, icon: itemIcon(a.icon), count: a.count })),
});

function apply(next) {
    chaos = next;
    midnight = Date.now() + next.secondsToMidnight * 1000;
    drawMap();
    drawMain();
}

async function act(fn, fallback) {
    let ok = false;
    await withActionLock(async () => {
        try { await fn(); ok = true; } catch (e) { showToast(e.message || fallback, true); }
    });
    return ok;
}

// =====================================================================
// UIChaos — bản đồ 5 thế giới
// =====================================================================
export async function openChaos() {
    closeChaos();
    let data;
    try {
        data = await GameApi.getChaos();
    } catch (e) {
        showToast(e.message || 'Không tải được Thế Giới Hỗn Loạn', true);
        return null;
    }
    if (!data.open) { showToast(data.openText, true); return null; }
    const ui = await openHvbvScreen('UIChaos', {
        touchClose: false,
        onClose: () => { if (mapUi === ui) { mapUi = null; clearInterval(timer); } },
    });
    mapUi = ui;
    ui.click('Button_back', () => ui.close());
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy tắc', sections: RULES }));
    ui.click('Button_rank', openChaosRank);
    ui.click('Button_buy', () => buyCount());
    BUTTONS.forEach((n, i) => {
        const enter = () => {
            const w = worldOf(i + 1);
            if (w.openToday) openChaosMain(i + 1); else showToast(w.openText, true);
        };
        ui.click(`Button_${n}`, enter);
        ui.click(`Panel_${n}_touch`, enter);
    });
    apply(data);
    clearInterval(timer);
    timer = setInterval(tick, 1000);
    return ui;
}

function tick() {
    if (!mapUi) return;
    const left = Math.max(0, Math.round((midnight - Date.now()) / 1000));
    if (!left) {
        // sang ngày: thế giới mở và lượt đều đổi
        midnight = Date.now() + 5000;
        if (!busy) GameApi.getChaos().then(apply).catch(() => {});
        return;
    }
    const p = (n) => String(Math.floor(n)).padStart(2, '0');
    const text = `Kết thúc sau ${p(left / 3600)}:${p((left % 3600) / 60)}:${p(left % 60)}`;
    BUTTONS.forEach((n, i) => { if (worldOf(i + 1).openToday) mapUi.text(timeText(n), text); });
}

const timeText = (n) => mapUi.el(`Button_${n}`).querySelector('[data-n="Text_time"]');

function drawCounts(ui) {
    ui.text('Text_frequency', `${chaos.count}/${chaos.maxCount}`);
    css(ui.text('Text_cost', `#C(#FFFFFF)Lượt mua còn: #C(#07F407)${chaos.buyLeft}`), { whiteSpace: 'nowrap' });
}

function drawMap() {
    if (!mapUi) return;
    drawCounts(mapUi);
    chaos.worlds.forEach((w, i) => {
        const n = BUTTONS[i];
        const btn = mapUi.el(`Button_${n}`);
        fitText(mapUi, `Text_${n}`, w.name, 122);
        css(mapUi.el(`Text_${n}`), { whiteSpace: 'nowrap' });
        const head = btn.querySelector('[data-n="Image_head"]');
        mapUi.img(head, `${ICON}Race/race_${w.race}.png`);
        gray(head, !w.openToday);
        css(timeText(n), { whiteSpace: 'nowrap', fontSize: '15px', color: w.openToday ? '#00e400' : '#ff4040' });
        if (!w.openToday) mapUi.text(timeText(n), w.openText);
        // moveAction: nhấp nhô 6px, 1,2 giây mỗi chiều
        btn.getAnimations().forEach(a => a.cancel());
        if (w.openToday) btn.animate([{ translate: '0 0' }, { translate: '0 -6px' }], { duration: 1200, iterations: Infinity, direction: 'alternate' });
    });
    tick();
}

// =====================================================================
// UIChaosTips — mua lượt
// =====================================================================
/** Trả về số lượt vừa mua (0 nếu hủy). use: câu báo thêm khi lượt mua dùng ngay. */
async function buyCount() {
    if (chaos.buyLeft <= 0) { showToast('Lượt mua không đủ', true); return 0; }
    if (chaos.count >= chaos.maxCount) { showToast('Lượt khiêu chiến hiện tại đã đầy', true); return 0; }
    const max = Math.min(chaos.buyLeft, chaos.maxCount - chaos.count);
    const prices = chaos.buyPrices;
    let n = 1;
    let bought = 0;
    let done;
    const closed = new Promise((r) => { done = r; });
    const ui = await openHvbvScreen('UIChaosTips', { onClose: () => done() });
    // Đặc quyền Hỗn Loạn là gói nạp, bản này không có
    ['Text_tips', 'Text_activate', 'Button_go', 'Text_des'].forEach(x => ui.hide(x));
    ui.img('Image_title', `${ICON}UITitle/title_4.png`);
    ui.text('Text_buy_des', 'Số lượt mua:');
    css(ui.el('Text_buy_num'), { left: '262px' });
    css(ui.el('Text_buy_num_last'), { left: '298px' });
    css(ui.el('Text_total_num'), { left: '262px' });
    css(ui.el('Image_diamond'), { left: '218px' });
    ['Text_buy_des', 'Text_buy_last', 'Text_total'].forEach(x => css(ui.el(x), { whiteSpace: 'nowrap', justifyContent: 'flex-start' }));
    ui.text('Text_buy_num_last', String(chaos.buyLeft));
    const track = ui.el('Panel_slippage');
    const knob = ui.el('Button_slippage');
    const left = parseFloat(track.style.left);
    const width = parseFloat(track.style.width);
    const draw = () => {
        ui.text('Text_buy_num', String(n));
        ui.text('Text_total_num', String(prices.slice(0, n).reduce((a, b) => a + b, 0)));
        ui.bar('LoadingBar_slippage', (n / max) * 100);
        knob.style.left = `${left + (n / max) * width - 10}px`;
        gray(ui.el('Button_minus'), n <= 1);
        ['Button_add', 'Button_max'].forEach(b => gray(ui.el(b), n >= max));
    };
    const set = (v) => { n = Math.max(1, Math.min(max, v)); draw(); };
    ui.click('Button_minus', () => set(n - 1));
    ui.click('Button_add', () => set(n + 1));
    ui.click('Button_max', () => set(max));
    css(knob, { pointerEvents: 'auto', touchAction: 'none' });
    knob.onpointerdown = (ev) => {
        knob.setPointerCapture(ev.pointerId);
        knob.onpointermove = (e) => {
            const r = track.getBoundingClientRect();
            set(Math.round(((e.clientX - r.left) / r.width) * max));
        };
        knob.onpointerup = () => { knob.onpointermove = null; };
    };
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => act(async () => {
        apply(await GameApi.buyChaos(n));
        bought = n;
        ui.close();
        await refreshState();
    }, 'Không mua được lượt'));
    draw();
    await closed;
    return bought;
}

// =====================================================================
// UIChaosMain — 10 tầng của một thế giới
// =====================================================================
async function openChaosMain(r) {
    mainUi?.close();
    race = r;
    const w = worldOf(r);
    const ui = await openHvbvScreen('UIChaosMain', { touchClose: false, onClose: () => { if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ui.hide('Panel_list');
    ui.hide('Panel_orange');
    ui.img('Image_combatbg', `/classic-game/res/images/UIChaosMain/chaosmain_bg_${r}.png`);
    ui.img('Image_combat', uiTex(`ui_chaosmain_${r}.png`));
    css(ui.text('Text_combat', `${w.heroName}       ${w.name}`), { whiteSpace: 'pre', justifyContent: 'flex-end' });
    css(ui.text('Text_injury', w.describe), { whiteSpace: 'nowrap', width: '360px', left: '356px', justifyContent: 'flex-end', textAlign: 'right' });
    for (let i = 1; i <= 4; i++) {
        const s = w.skills[i - 1];
        const slot = ui.el(`Panel_skill_${i}`);
        ui.show(slot, Boolean(s));
        if (!s) continue;
        const cell = () => itemCell({ icon: `${ICON}Skill/skill_${s.icon}.png`, quality: 0, count: '', size: 110 });
        slot.replaceChildren(cell());
        ui.click(slot, () => openInfoTips({ cell: cell(), name: s.name, sub: `Cấp ${s.level}`, blocks: [['Mô tả', s.desc]] }));
    }
    ui.click('Button_back', () => ui.close());
    ui.click('Button_buy', () => buyCount());
    // chữ "Lượt khiêu chiến" tiếng Việt dài hơn bản gốc nên nút nhanh lùi sang trái
    css(ui.el('Button_fast'), { left: '166px', width: '184px' });
    css(ui.el('Text_fast'), { fontSize: '20px', whiteSpace: 'nowrap', left: '0', width: '184px', justifyContent: 'center' });
    ui.click('Button_fast', fastRun);
    const list = css(ui.el('ListView_list'), { overflowY: 'auto', overflowX: 'hidden' });
    list.onscroll = () => ui.show('Image_down', list.scrollTop + list.clientHeight < list.scrollHeight - 8);
    drawMain(true);
}

function drawMain(jump = false) {
    const ui = mainUi;
    if (!ui) return;
    const w = worldOf(race);
    drawCounts(ui);
    ui.show('Button_fast', w.maxLevel >= w.levels.length);
    gray(ui.el('Button_fast'), chaos.count <= 0);
    const list = ui.el('ListView_list');
    const top = list.scrollTop;
    const level = Number(list.dataset.level ?? -1);
    list.dataset.level = w.level;
    list.replaceChildren(...w.levels.map((l) => {
        const row = ui.clone('Panel_list');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        const passed = l.level <= w.level;
        const next = l.level === w.level + 1;
        row.hide('Text_require');
        row.show('Image_red', !passed);
        row.text(row.el('Text_difficulty'), 'Vượt lần đầu');
        css(row.el('Text_difficulty'), { whiteSpace: 'nowrap' });
        row.text('BitmapFontLabel_num', String(l.level));
        row.text('Text_power', l.power.toLocaleString('vi-VN'));
        row.show('Image_lock', !passed && !next);
        row.show('Button_mop', passed);
        row.show('Button_open', next);
        row.click('Button_mop', () => sweep(l.level));
        row.click('Button_open', () => challenge(l.level));
        const rewards = passed ? l.sweepReward : l.firstReward;
        // thu nhỏ một chút để nhãn "Vượt lần đầu" (dài hơn chữ gốc) không đè lên ô thưởng
        css(row.el('ListView_reward'), { display: 'flex', flexDirection: 'row', gap: '10px', overflow: 'visible', transform: 'scale(.7)', transformOrigin: '0 100%', left: '180px', bottom: '16px' })
            .replaceChildren(...rewards.map(it => cellOf(it, 106)));
        return row.root;
    }));
    if (jump || level !== w.level) list.children[Math.min(w.level, w.levels.length - 1)]?.scrollIntoView({ block: 'center' });
    else list.scrollTop = top;
    list.onscroll?.();
}

/** Còn lượt thì đi tiếp, hết lượt thì mở bảng mua như bản gốc. */
const ensureCount = async () => chaos.count > 0 || (await buyCount()) > 0;

async function challenge(level) {
    if (busy || !await ensureCount()) return;
    try {
        await openLine({ lineupType: LINEUP_CHAOS, onBattle: () => fight(race, level) });
    } catch (e) {
        showToast(e.message || 'Không mở được đội hình', true);
    }
}

async function fight(r, level) {
    if (busy) return;
    busy = true;
    try {
        const res = await GameApi.challengeChaos(r, level);
        const finish = async () => { busy = false; apply(res.chaos); await refreshState(); };
        await playBattle({ ...res.battle, originalAward: res.award }, {
            host: document.getElementById('classicRoot'),
            ground: FIGHT_GROUND,
            title: res.battle.stageTitle,
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: finish,
            // thắng rồi thì "đánh lại" là lên tầng kế tiếp
            onReplay: async () => {
                await finish();
                if (!res.victory) { await fight(r, level); return; }
                if (level < worldOf(r).levels.length && chaos.count > 0) await fight(r, level + 1);
            },
        });
    } catch (e) {
        busy = false;
        if (String(e?.message || '').includes('Chưa bày trận')) {
            showToast('Chưa bày trận — hãy xếp đội hình trước khi chiến đấu.', true);
            await openLine({ lineupType: LINEUP_CHAOS, onBattle: () => fight(r, level) });
        } else showToast(e.message || 'Không thể khiêu chiến', true);
    }
}

const sweepNow = (level, n) => act(async () => {
    const r = await GameApi.sweepChaos(race, level, n);
    apply(r.chaos);
    await refreshState();
    award(r.award, 'CÀN QUÉT', `Tầng ${level} × ${n}`);
}, 'Không càn quét được');

/** UIMartialArtsBuy: chọn số lần càn quét. */
async function sweep(level) {
    if (chaos.count <= 0) {
        const n = await buyCount();
        if (n > 0) await sweepNow(level, n);
        return;
    }
    const max = chaos.count;
    let n = 1;
    const ui = await openHvbvScreen('UIMartialArtsBuy');
    ['Text_des', 'Text_vip_activated', 'Text_activate'].forEach(x => ui.hide(x));
    ui.img('Image_title', `${ICON}UITitle/title_111.png`);
    const box = ui.el('TextField_number');
    const input = document.createElement('input');
    input.type = 'text';
    input.inputMode = 'numeric';
    input.maxLength = 2;
    input.setAttribute('aria-label', 'Số lần càn quét');
    input.style.cssText = "width:100%;height:100%;border:0;background:none;text-align:center;color:#fff;font:700 22px 'HVBV-UTM',sans-serif;outline:none;pointer-events:auto";
    box.replaceChildren(input);
    css(box, { pointerEvents: 'auto', zIndex: 3 });
    ui.hide('Text_number');
    const set = (v) => {
        n = Math.max(1, Math.min(max, v || 1));
        input.value = String(n);
        ['Button_reduce', 'Button_min'].forEach(b => gray(ui.el(b), n <= 1));
        ['Button_add', 'Button_max'].forEach(b => gray(ui.el(b), n >= max));
    };
    input.onchange = () => set(parseInt(input.value, 10));
    ui.click('Button_reduce', () => set(n - 1));
    ui.click('Button_add', () => set(n + 1));
    ui.click('Button_min', () => set(1));
    ui.click('Button_max', () => set(max));
    ui.click('Button_Sure', async () => { if (await sweepNow(level, n)) ui.close(); });
    set(1);
}

async function fastRun() {
    if (chaos.count <= 0) { showToast('Chưa đủ lượt khiêu chiến', true); return; }
    const w = worldOf(race);
    const first = Math.min(chaos.count, w.levels.length - w.level);
    const ok = await openComicConfirmModal({
        title: 'Khiêu chiến nhanh',
        desc: `Dùng ${chaos.count} lượt khiêu chiến: vượt ${first} tầng mới và càn quét tầng cao nhất ${chaos.count - first} lần?`,
        confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
    });
    if (!ok) return;
    await act(async () => {
        const r = await GameApi.fastChaos(race);
        apply(r.chaos);
        await refreshState();
        award(r.award, 'KHIÊU CHIẾN NHANH', `Vượt ${r.firstClears} tầng, càn quét ${r.sweeps} lần`);
    }, 'Không khiêu chiến nhanh được');
}

// =====================================================================
// UIChaosRank — BXH tuần và thưởng hạng
// =====================================================================
async function openChaosRank() {
    let board;
    let rewards;
    try {
        [board, rewards] = await Promise.all([GameApi.getRankBoard('CHAOS'), GameApi.getChaosRankRewards()]);
    } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    const ui = await openHvbvScreen('UIChaosRank');
    ['Panel_list', 'Panel_reward', 'Panel_reward_item'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_35.png`);
    const total = (n) => `Tổng số ải đã vượt: ${n}`;
    const nowrap = (row, n, text) => css(row.text(n, text), { whiteSpace: 'nowrap' });
    const bg = (row, rank) => row.img('Image_numbg', `${ICON}UIRank/rank_black_${Math.min(rank, 4)}.png`);

    const list = css(ui.el('ListView_list'), { overflowY: 'auto' });
    list.replaceChildren(...board.entries.map((e) => {
        const row = ui.clone('Panel_list');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        bg(row, e.rank);
        paintRank(row, 'Image_num', 'Text_rank', e.rank);
        paintHead(row.el('Image_head'), e);
        fitText(row, 'Text_name', e.name, 190);
        css(row.text('Text_power', Number(e.subtitle).toLocaleString('vi-VN')), { left: '299px' });
        css(nowrap(row, 'Text_clear', total(e.valueText)), { fontSize: '16px' });
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const rewardList = css(ui.el('ListView_list_reward'), { overflowY: 'auto' });
    rewardList.replaceChildren(...rewards.map((r, i) => {
        const row = ui.clone('Panel_reward');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        bg(row, i + 1);
        paintRank(row, 'Image_num', 'Text_rank', i + 1);
        if (r.from !== r.to) row.text('Text_rank', `${r.from}-${r.to}`);
        css(row.el('ListView_reward'), { display: 'flex', flexDirection: 'row', gap: '10px', overflow: 'visible' })
            .replaceChildren(...r.reward.map(it => cellOf(it)));
        return row.root;
    }));

    // hàng của mình: tên trong Panel_self trùng tên với hàng mẫu
    const self = ui.el('Panel_self');
    const q = (n) => self.querySelector(`[data-n="${n}"]`);
    const me = board.me;
    paintRank(ui, q('Image_my_rank'), q('Text_my_rank'), board.myRank);
    ui.text(q('Text_name'), me?.name || '');
    css(ui.text(q('Text_power'), Number(me?.subtitle || 0).toLocaleString('vi-VN')), { left: '311px' });
    css(ui.text(q('Text_clear'), total(me?.valueText || 0)), { whiteSpace: 'nowrap' });
    paintHead(q('Image_head'), me);

    const select = (page) => {
        const rank = page === 1;
        ui.show('Image_rankword', rank);
        ui.show('Image_ranktitle', !rank);
        ui.show('ListView_list', rank);
        ui.show('ListView_list_reward', !rank);
        ui.show('Image_no_list', rank && !board.entries.length);
        [['Button_rank', 'Text_rank', rank], ['Button_preview', 'Text_preview', !rank]].forEach(([b, t, on]) => {
            const el = ui.el(b);
            ui.img(el, uiTex(`common_${on ? 143 : 142}.png`));
            css(el, { backgroundSize: '100% 100%' });
            css(el.querySelector(`[data-n="${t}"]`), { whiteSpace: 'nowrap', color: on ? '#71310b' : '#f2e2b0' });
        });
    };
    ui.click('Button_rank', () => select(1));
    ui.click('Button_preview', () => select(2));
    select(1);
}
